import 'package:async/async.dart' show StreamGroup;
import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/models.dart';
import 'auth_service.dart';
import 'chat_service.dart';
import 'matching.dart';
import 'notification_service.dart';
import 'report_service.dart';

/// Thrown when a verification answer is wrong.
class WrongAnswer implements Exception {
  final int attemptsLeft;
  const WrongAnswer(this.attemptsLeft);
}

/// Stage 2 of the AI pipeline (compare → rank) plus the claim lifecycle:
///
/// pending → answered (claimant answered the finder's question correctly)
///         → verified (finder reviewed and approved the claim; chat opens)
///         → resolved (item handed back).
///
/// A claimant can dismiss a pending match ("not my item"); a finder can
/// decline an answered claim. There is one match per person per found item,
/// so a second lost report doesn't reset the 3 answer attempts.
class MatchService {
  MatchService._();
  static final instance = MatchService._();

  static const maxAttempts = 3;

  final _db = FirebaseFirestore.instance;
  final _reports = ReportService.instance;
  final _notify = NotificationService.instance;

  CollectionReference<Map<String, dynamic>> get _col => _db.collection('matches');

  String get _uid => AuthService.instance.uid;

  /// Scores [report] against every open report of the opposite type, saves
  /// matches above [MatchScorer.minScore] and notifies the other side.
  /// Returns the new matches, best first.
  Future<List<Match>> runFor(Report report) async {
    final candidates = (await _reports.candidates(report.type.opposite))
        .where((c) => c.userId != report.userId)
        .toList();

    // Best-scoring pair per (claimant, found item).
    final best = <String, Match>{};
    for (final c in candidates) {
      final lost = report.type == ReportType.lost ? report : c;
      final found = report.type == ReportType.found ? report : c;
      final breakdown = MatchScorer.breakdown(lost, found);
      final score = MatchScorer.finalScore(lost, breakdown);
      if (score < MatchScorer.minScore) continue;
      final id = Match.idFor(lost.userId, found.reportId);
      if ((best[id]?.finalScore ?? -1) >= score) continue;
      best[id] = Match(
        matchId: id,
        lostReport: lost,
        foundReport: found,
        scoreBreakdown: breakdown,
        finalScore: score,
        status: MatchStatus.pending,
        verificationQuestion: found.verificationQuestion,
      );
    }
    final top = best.values.toList()..sort((a, b) => b.finalScore.compareTo(a.finalScore));

    final created = <Match>[];
    for (final m in top.take(10)) {
      final ref = _col.doc(m.matchId);
      if ((await ref.get()).exists) continue; // this person already has a claim on it
      await ref.set({
        'lostReportId': m.lostReport.reportId,
        'foundReportId': m.foundReport.reportId,
        'lostUserId': m.lostReport.userId,
        'foundUserId': m.foundReport.userId,
        'scoreBreakdown': m.scoreBreakdown,
        'finalScore': m.finalScore,
        'status': MatchStatus.pending.name,
        'verificationQuestion': m.verificationQuestion,
        'attempts': 0,
        'createdAt': Timestamp.now(),
      });
      created.add(m);

      for (final r in [m.lostReport, m.foundReport]) {
        if (r.status == ReportStatus.open) {
          await _trySetStatus(r.reportId, ReportStatus.matched);
        }
      }
      final pct = (m.finalScore * 100).round();
      await _notify.send(
        m.lostReport.userId,
        AppNotification(
          kind: NotificationKind.match,
          title: 'Someone may have found your item ($pct%)',
          body: 'A found “${m.foundReport.title}” may match your lost “${m.lostReport.title}”.',
          time: DateTime.now(),
          reportId: m.lostReport.reportId,
          matchId: m.matchId,
        ),
      );
    }
    return created;
  }

  // ───────────────────────── queries

  /// Matches for one of my lost reports, best first.
  Stream<List<Match>> forLostReport(String reportId) => _col
      .where('lostUserId', isEqualTo: _uid)
      .where('lostReportId', isEqualTo: reportId)
      .snapshots()
      .asyncMap(_resolve);

  /// Claims on one of my found items (finder's view).
  Stream<List<Match>> forFoundReport(String reportId) => _col
      .where('foundUserId', isEqualTo: _uid)
      .where('foundReportId', isEqualTo: reportId)
      .snapshots()
      .asyncMap(_resolve);

  /// Matches where I am the owner of the lost item (I can claim these).
  Stream<List<Match>> myClaimable() =>
      _col.where('lostUserId', isEqualTo: _uid).snapshots().asyncMap(_resolve);

  /// All matches I am part of, as owner or finder.
  Stream<List<Match>> allMine() {
    final asOwner = _col.where('lostUserId', isEqualTo: _uid).snapshots();
    final asFinder = _col.where('foundUserId', isEqualTo: _uid).snapshots();
    QuerySnapshot<Map<String, dynamic>>? a, b;
    return StreamGroup.merge([
      asOwner.map((s) => a = s),
      asFinder.map((s) => b = s),
    ]).asyncMap((_) => _resolve(null, docs: [...?a?.docs, ...?b?.docs]));
  }

  /// My existing claim on [foundReportId], if any.
  Future<Match?> myMatchFor(String foundReportId) => get(Match.idFor(_uid, foundReportId));

  Future<Match?> get(String matchId) async {
    final d = await _col.doc(matchId).get();
    if (!d.exists) return null;
    return _fromDoc(d);
  }

  Stream<Match?> watch(String matchId) =>
      _col.doc(matchId).snapshots().asyncMap((d) => d.exists ? _fromDoc(d) : null);

  // ───────────────────────── claimant actions

  /// Checks the claimant's answer. The security rules compare it with the
  /// finder's private answer, so the expected answer never reaches this device.
  /// A correct answer moves the claim to "answered" and lets the finder see the
  /// claimant's lost report so they can review it. Throws [WrongAnswer].
  Future<void> answer(Match m, String answer) async {
    final ref = _col.doc(m.matchId);
    final current = (await ref.get()).data()?['status'];
    if (current != MatchStatus.pending.name) return; // already answered/decided
    try {
      await ref.update({
        'status': MatchStatus.answered.name,
        'claimAnswer': ' ${normalizeAnswer(answer)} ',
        'answeredAt': Timestamp.now(),
      });
    } on FirebaseException catch (e) {
      if (e.code != 'permission-denied') rethrow;
      final attempts = ((await ref.get()).data()?['attempts'] as num? ?? 0).toInt() + 1;
      await ref.update({'attempts': attempts});
      throw WrongAnswer(maxAttempts - attempts);
    }

    // Reveal my lost report (photos, description) to the finder for review.
    await _reports.addViewer(m.lostReport.reportId, m.foundReport.userId);
    await _notify.send(
      m.foundReport.userId,
      AppNotification(
        kind: NotificationKind.claim,
        title: 'Someone claims your found item',
        body: 'They answered your question for “${m.foundReport.title}” correctly. '
            'Review their claim to open the chat.',
        time: DateTime.now(),
        reportId: m.foundReport.reportId,
        matchId: m.matchId,
      ),
    );
  }

  Future<int> attemptsUsed(String matchId) async =>
      ((await _col.doc(matchId).get()).data()?['attempts'] as num? ?? 0).toInt();

  /// "Not my item".
  Future<void> dismiss(Match m) =>
      _col.doc(m.matchId).update({'status': MatchStatus.dismissed.name});

  // ───────────────────────── finder actions

  /// Finder approves a claim: the claimant can see the found item's details,
  /// both reports move to "Verified" and the chat opens.
  Future<ChatThread> approve(Match m) async {
    await _col.doc(m.matchId).update({
      'status': MatchStatus.verified.name,
      'verifiedAt': Timestamp.now(),
    });
    await _reports.addViewer(m.foundReport.reportId, m.lostReport.userId);
    await _trySetStatus(m.lostReport.reportId, ReportStatus.contactInitiated);
    await _trySetStatus(m.foundReport.reportId, ReportStatus.contactInitiated);
    final thread = await ChatService.instance.openForMatch(m);
    await _notify.send(
      m.lostReport.userId,
      AppNotification(
        kind: NotificationKind.verified,
        title: 'Claim approved – chat is open',
        body: 'The finder approved your claim on “${m.foundReport.title}”. '
            'Arrange the hand-back in the chat.',
        time: DateTime.now(),
        reportId: m.lostReport.reportId,
        chatId: m.matchId,
        matchId: m.matchId,
      ),
    );
    return thread;
  }

  /// Finder declines a claim.
  Future<void> decline(Match m) async {
    await _col.doc(m.matchId).update({
      'status': MatchStatus.declined.name,
      'declinedAt': Timestamp.now(),
    });
    await _notify.send(
      m.lostReport.userId,
      AppNotification(
        kind: NotificationKind.claim,
        title: 'Claim declined',
        body: 'The finder of “${m.foundReport.title}” didn’t confirm your claim.',
        time: DateTime.now(),
        reportId: m.lostReport.reportId,
        matchId: m.matchId,
      ),
    );
  }

  // ───────────────────────── both sides

  /// Marks the hand-back done: match, both reports and the chat are resolved,
  /// and a public success story is posted.
  Future<void> resolve(String matchId) async {
    final m = await get(matchId);
    if (m == null || m.status == MatchStatus.resolved) return;
    await _col.doc(matchId).update({
      'status': MatchStatus.resolved.name,
      'resolvedAt': Timestamp.now(),
    });
    await _trySetStatus(m.lostReport.reportId, ReportStatus.resolved);
    await _trySetStatus(m.foundReport.reportId, ReportStatus.resolved);
    await _db.collection('chats').doc(matchId).update({'resolved': true});

    final users = _db.collection('users');
    final owner = AppUser.fromDoc(await users.doc(m.lostReport.userId).get());
    final finder = AppUser.fromDoc(await users.doc(m.foundReport.userId).get());
    await _db.collection('stories').add({
      'item': m.lostReport.title,
      'category': m.lostReport.category,
      'owner': owner.shortName,
      'finder': finder.shortName,
      'location': m.foundReport.locationLabel,
      'minutesToReturn': DateTime.now().difference(m.lostReport.createdAt).inMinutes,
      'createdAt': Timestamp.now(),
    });
    final other = _uid == m.lostReport.userId ? m.foundReport.userId : m.lostReport.userId;
    await _notify.send(
      other,
      AppNotification(
        kind: NotificationKind.verified,
        title: 'Item marked as returned 🎉',
        body: '“${m.lostReport.title}” is back with its owner. Thank you!',
        time: DateTime.now(),
        chatId: matchId,
      ),
    );
  }

  // ───────────────────────── helpers

  /// Report status moves are best-effort: a report may already be further
  /// along (e.g. matched with another item), which the rules reject.
  Future<void> _trySetStatus(String reportId, ReportStatus status) async {
    try {
      await _reports.setStatus(reportId, status);
    } on FirebaseException catch (_) {}
  }

  Future<List<Match>> _resolve(QuerySnapshot<Map<String, dynamic>>? s,
      {List<QueryDocumentSnapshot<Map<String, dynamic>>>? docs}) async {
    final all = docs ?? s?.docs ?? const [];
    final seen = <String>{};
    final list = <Match>[];
    for (final d in all) {
      if (!seen.add(d.id)) continue;
      final m = await _fromDoc(d);
      if (m != null && m.status != MatchStatus.dismissed) list.add(m);
    }
    list.sort((a, b) => b.finalScore.compareTo(a.finalScore));
    return list;
  }

  Future<Match?> _fromDoc(DocumentSnapshot<Map<String, dynamic>> d) async {
    final data = d.data() ?? const {};
    Future<Report?> load(String id) async {
      final r = await _reports.get(id).catchError((_) => null);
      return r == null ? null : _reports.withDetails(r);
    }

    final lost = await load(data['lostReportId'] as String? ?? '');
    final found = await load(data['foundReportId'] as String? ?? '');
    if (lost == null || found == null) return null; // a report was deleted
    return Match(
      matchId: d.id,
      lostReport: lost,
      foundReport: found,
      scoreBreakdown: Match.breakdownFrom(data['scoreBreakdown'] as Map<String, dynamic>?),
      finalScore: (data['finalScore'] as num?)?.toDouble() ?? 0,
      status: MatchStatus.values.firstWhere((s) => s.name == data['status'],
          orElse: () => MatchStatus.pending),
      verificationQuestion: (data['verificationQuestion'] as String?) ?? '',
      attempts: (data['attempts'] as num?)?.toInt() ?? 0,
      claimAnswer: ((data['claimAnswer'] as String?) ?? '').trim(),
    );
  }
}
