import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/models.dart';
import 'auth_service.dart';

/// Reports in Firestore (`reports/{id}`), with their compressed photos in the
/// `reports/{id}/photos` sub-collection.
class ReportService {
  ReportService._();
  static final instance = ReportService._();

  final _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _col => _db.collection('reports');

  DocumentReference<Map<String, dynamic>> newRef() => _col.doc();

  /// Everything on the public board that has not expired, newest first.
  Stream<List<Report>> publicBoard() => _col
      .orderBy('createdAt', descending: true)
      .limit(300)
      .snapshots()
      .map((s) => s.docs
          .map(Report.fromDoc)
          .where((r) => r.status != ReportStatus.closed && r.status != ReportStatus.resolved)
          .toList());

  Stream<List<Report>> mine() => _col
      .where('userId', isEqualTo: AuthService.instance.uid)
      .snapshots()
      .map((s) => s.docs.map(Report.fromDoc).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt)));

  Future<List<Report>> mineOnce() async {
    final s = await _col.where('userId', isEqualTo: AuthService.instance.uid).get();
    return s.docs.map(Report.fromDoc).toList();
  }

  Stream<Report?> watch(String id) =>
      _col.doc(id).snapshots().map((d) => d.exists ? Report.fromDoc(d) : null);

  Future<Report?> get(String id) async {
    final d = await _col.doc(id).get();
    return d.exists ? Report.fromDoc(d) : null;
  }

  /// Open/matched reports of [type] that a new report could be matched with.
  Future<List<Report>> candidates(ReportType type) async {
    final s = await _col
        .where('type', isEqualTo: type.name)
        .where('status', whereIn: [ReportStatus.open.name, ReportStatus.matched.name])
        .limit(300)
        .get();
    return s.docs.map(Report.fromDoc).where((r) => r.status != ReportStatus.closed).toList();
  }

  CollectionReference<Map<String, dynamic>> _photos(String reportId) =>
      _col.doc(reportId).collection('photos');

  /// Full-size photos, cached in memory once loaded.
  final _photoCache = <String, Uint8List>{};

  /// Saves full-size photos as `reports/{id}/photos/{0..n-1}` and removes any
  /// left over from a previous version with more photos.
  Future<void> savePhotos(String reportId, List<Uint8List> photos, {int previousCount = 0}) async {
    final batch = _db.batch();
    for (var i = 0; i < photos.length; i++) {
      batch.set(_photos(reportId).doc('$i'), {'data': Blob(photos[i]), 'index': i});
      _photoCache['$reportId/$i'] = photos[i];
    }
    for (var i = photos.length; i < previousCount; i++) {
      batch.delete(_photos(reportId).doc('$i'));
      _photoCache.remove('$reportId/$i');
    }
    await batch.commit();
  }

  /// Loads photo [index] of a report (null if missing).
  Future<Uint8List?> photo(String reportId, int index) async {
    final key = '$reportId/$index';
    if (_photoCache[key] case final cached?) return cached;
    final d = await _photos(reportId).doc('$index').get();
    final bytes = (d.data()?['data'] as Blob?)?.bytes;
    if (bytes != null) _photoCache[key] = bytes;
    return bytes;
  }

  /// Loads all of a report's full-size photos (used when editing).
  Future<List<Uint8List>> allPhotos(Report r) async => [
        for (var i = 0; i < r.photoCount; i++) ?await photo(r.reportId, i),
      ];

  DocumentReference<Map<String, dynamic>> _details(String reportId) =>
      _col.doc(reportId).collection('private').doc('details');

  final _detailsCache = <String, Map<String, dynamic>>{};

  /// Saves a report: the public document plus `private/details` (description
  /// and thumbnail, readable only by the owner and approved viewers). For found
  /// reports, [verificationAnswer] goes to `private/verification`, which only
  /// the finder (and the security rules) can read.
  Future<void> save(Report report, {String? verificationAnswer}) async {
    final ref = _col.doc(report.reportId);
    await ref.set(report.toMap());
    await _writePrivate(report, verificationAnswer);
  }

  Future<void> update(Report report, {String? verificationAnswer}) async {
    final ref = _col.doc(report.reportId);
    final data = report.toMap()
      ..remove('createdAt')
      ..remove('expiresAt')
      ..remove('userId')
      ..remove('userName')
      ..remove('type')
      ..remove('approvedViewers');
    await ref.update(data);
    await _writePrivate(report, verificationAnswer);
  }

  Future<void> _writePrivate(Report report, String? verificationAnswer) async {
    final details = report.detailsMap();
    await _details(report.reportId).set(details);
    _detailsCache[report.reportId] = details;
    if (verificationAnswer != null && verificationAnswer.isNotEmpty) {
      await _col
          .doc(report.reportId)
          .collection('private')
          .doc('verification')
          .set({'answer': verificationAnswer});
    }
  }

  /// [r] with its private description/thumbnail filled in when the current
  /// user may see them; otherwise [r] unchanged.
  Future<Report> withDetails(Report r) async {
    if (!r.canView(AuthService.instance.uid)) return r;
    try {
      final cached = _detailsCache[r.reportId];
      final d = cached ?? (await _details(r.reportId).get()).data();
      if (d != null) _detailsCache[r.reportId] = d;
      return r.withDetails(d);
    } on FirebaseException catch (_) {
      return r;
    }
  }

  /// Lets [uid] see this report's private details and photos (owner only).
  Future<void> addViewer(String reportId, String uid) =>
      _col.doc(reportId).update({
        'approvedViewers': FieldValue.arrayUnion([uid]),
      });

  Future<void> setStatus(String reportId, ReportStatus status) =>
      _col.doc(reportId).update({'status': status.name});

  Future<void> delete(Report report) async {
    final batch = _db.batch();
    for (var i = 0; i < report.photoCount; i++) {
      batch.delete(_photos(report.reportId).doc('$i'));
    }
    batch.delete(_col.doc(report.reportId).collection('private').doc('verification'));
    batch.delete(_details(report.reportId));
    await batch.commit();
    await _col.doc(report.reportId).delete();
  }

  /// Files a moderation flag on a report or user.
  Future<void> flag({required String reason, String reportId = '', String userId = ''}) =>
      _db.collection('flags').add({
        'reason': reason,
        'reportId': reportId,
        'userId': userId,
        'by': AuthService.instance.uid,
        'createdAt': Timestamp.now(),
      });

  /// Public "reunited" stories for the home screen.
  Stream<List<SuccessStory>> stories() => _db
      .collection('stories')
      .orderBy('createdAt', descending: true)
      .limit(3)
      .snapshots()
      .map((s) => s.docs.map(SuccessStory.fromDoc).toList());
}
