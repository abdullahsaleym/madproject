import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../../services/auth_service.dart';
import '../../services/match_service.dart';
import '../../services/report_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';
import '../matches/claim_review_screen.dart';
import '../matches/match_detail_screen.dart';
import '../matches/matches_screen.dart';
import '../report/report_form_screen.dart';

class ReportDetailScreen extends StatefulWidget {
  final Report report;
  final bool isMine;

  const ReportDetailScreen({super.key, required this.report, this.isMine = false});

  @override
  State<ReportDetailScreen> createState() => _ReportDetailScreenState();
}

class _ReportDetailScreenState extends State<ReportDetailScreen> {
  int _photo = 0;
  bool _saved = false;

  // Live report, with private details filled in when this user may see them.
  late final Stream<Report?> _live = ReportService.instance
      .watch(widget.report.reportId)
      .asyncMap((r) => r == null ? null : ReportService.instance.withDetails(r));

  /// My lost report → its matches; my found report → claims on it.
  late final Stream<List<Match>>? _matches = !widget.isMine
      ? null
      : widget.report.type == ReportType.lost
          ? MatchService.instance.forLostReport(widget.report.reportId)
          : MatchService.instance.forFoundReport(widget.report.reportId);

  @override
  Widget build(BuildContext context) {
    // Follow live changes (status, edits) to the report while it's open.
    return StreamBuilder<Report?>(
      stream: _live,
      initialData: widget.report,
      builder: (context, snap) {
        final r = snap.data ?? widget.report;
        return StreamBuilder<List<Match>>(
          stream: _matches,
          builder: (context, m) => _build(context, r, m.data ?? const []),
        );
      },
    );
  }

  Widget _build(BuildContext context, Report r, List<Match> matches) {
    final matchCount = matches.length;
    final hidden = r.detailsHiddenFor(AuthService.instance.uid);
    final cat = r.cat;
    final daysLeft = r.expiresAt.difference(DateTime.now()).inDays;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 320,
            pinned: true,
            stretch: true,
            backgroundColor: cat.color,
            foregroundColor: Colors.white,
            leading: Padding(
              padding: const EdgeInsets.all(6),
              child: _circleBtn(Icons.arrow_back_rounded, () => Navigator.pop(context)),
            ),
            actions: [
              if (!widget.isMine)
                _circleBtn(
                  _saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                  () {
                    setState(() => _saved = !_saved);
                    showSnack(context, _saved ? 'Saved to your watchlist' : 'Removed from watchlist',
                        icon: Icons.bookmark_rounded, color: const Color(0xFFFFE27A));
                  },
                ),
              const SizedBox(width: 6),
              _circleBtn(Icons.share_rounded, () => _share(context)),
              const SizedBox(width: 6),
              if (!widget.isMine)
                _circleBtn(
                    Icons.flag_rounded, () => showFlagSheet(context, reportId: r.reportId)),
              const SizedBox(width: 10),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  PageView.builder(
                    itemCount: r.slideCount,
                    onPageChanged: (i) => setState(() => _photo = i),
                    itemBuilder: (_, i) => ItemThumb(
                        report: r,
                        size: double.infinity,
                        radius: 0,
                        showSwatch: false,
                        photoIndex: i,
                        full: true),
                  ),
                  Positioned(
                    bottom: 20,
                    left: 20,
                    right: 20,
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.3),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.photo_library_rounded,
                                  size: 14, color: Colors.white),
                              const SizedBox(width: 5),
                              Text('${_photo + 1}/${r.slideCount}',
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700)),
                            ],
                          ),
                        ),
                        const Spacer(),
                        for (var i = 0; i < r.slideCount; i++)
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            margin: const EdgeInsets.only(left: 5),
                            width: i == _photo ? 20 : 8,
                            height: 8,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(4),
                              color: i == _photo ? Colors.white : Colors.white54,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Container(
              transform: Matrix4.translationValues(0, -20, 0),
              decoration: const BoxDecoration(
                color: AppColors.bg,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      TypePill(r.type),
                      const SizedBox(width: 8),
                      StatusPill(r.status),
                      const Spacer(),
                      const Icon(Icons.schedule_rounded,
                          size: 14, color: AppColors.textSecondary),
                      const SizedBox(width: 3),
                      Text(timeAgo(r.createdAt),
                          style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(r.title, style: Theme.of(context).textTheme.headlineMedium),
                  const SizedBox(height: 10),
                  if (hidden)
                    const NoticeBanner(
                      icon: Icons.lock_rounded,
                      color: AppColors.ai,
                      text: 'Photos and details of found items stay hidden until the finder '
                          'approves a claim. If it’s yours, describe it in a lost report – '
                          'the AI will match it and you can prove it’s yours.',
                    )
                  else
                    Text(r.description,
                        style: const TextStyle(
                            fontSize: 15, height: 1.55, color: AppColors.textSecondary)),
                  const SizedBox(height: 20),
                  if (widget.isMine && r.type == ReportType.found && matches.isNotEmpty) ...[
                    _claims(context, matches),
                    const SizedBox(height: 14),
                  ],
                  if (widget.isMine) ...[
                    SoftCard(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Progress',
                              style: TextStyle(fontWeight: FontWeight.w800)),
                          const SizedBox(height: 14),
                          StatusTrack(status: r.status),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                  SoftCard(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    child: Column(
                      children: [
                        InfoRow(
                            icon: cat.icon,
                            color: cat.color,
                            label: 'Category',
                            value: r.category),
                        InfoRow(
                            icon: Icons.place_rounded,
                            color: AppColors.lost,
                            label: r.type == ReportType.lost ? 'Last seen at' : 'Found at',
                            value: r.locationLabel),
                        InfoRow(
                            icon: Icons.event_rounded,
                            color: AppColors.sky,
                            label: r.type == ReportType.lost ? 'Lost on' : 'Found on',
                            value: formatDateTime(r.timestamp)),
                        if (widget.isMine)
                          InfoRow(
                              icon: Icons.hourglass_bottom_rounded,
                              color: AppColors.warning,
                              label: 'Auto-expires',
                              value: '${formatDate(r.expiresAt)} ($daysLeft days left)'),
                      ],
                    ),
                  ),
                  if (!hidden) ...[
                    const SizedBox(height: 16),
                    AiDataCard(data: r.aiExtractedData),
                  ],
                  if (!widget.isMine) ...[
                    const SizedBox(height: 16),
                    SoftCard(
                      child: Row(
                        children: [
                          Avatar(r.displayName, radius: 22),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                    '${r.type == ReportType.found ? 'Found' : 'Lost'} by '
                                    '${r.displayName}',
                                    style: const TextStyle(fontWeight: FontWeight.w800)),
                                const SizedBox(height: 2),
                                const Text('Contact details hidden until verification',
                                    style: TextStyle(
                                        fontSize: 12, color: AppColors.textSecondary)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  ..._actions(context, r, matchCount),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Finder's list of people claiming this found item.
  Widget _claims(BuildContext context, List<Match> matches) {
    final waiting = matches.where((m) => m.status == MatchStatus.answered).length;
    String label(Match m) => switch (m.status) {
          MatchStatus.pending => 'Possible owner · hasn’t answered yet',
          MatchStatus.answered => 'Answered correctly · review now',
          MatchStatus.verified => 'Approved · chat open',
          MatchStatus.declined => 'Declined',
          MatchStatus.resolved => 'Returned 🎉',
          MatchStatus.dismissed => 'Not theirs',
        };
    return SoftCard(
      shadowColor: AppColors.warning,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.fact_check_rounded, color: AppColors.warning, size: 20),
              const SizedBox(width: 8),
              const Expanded(
                child: Text('Claims', style: TextStyle(fontWeight: FontWeight.w800)),
              ),
              if (waiting > 0)
                Pill('$waiting to review', color: AppColors.warning, solid: true),
            ],
          ),
          const SizedBox(height: 6),
          for (final m in matches)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Avatar(m.lostReport.displayName, radius: 18),
              title: Text(m.lostReport.displayName,
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(label(m), style: const TextStyle(fontSize: 12)),
              trailing: ScoreRing(score: m.finalScore, size: 36),
              onTap: () => Navigator.push(
                  context, MaterialPageRoute(builder: (_) => ClaimReviewScreen(match: m))),
            ),
        ],
      ),
    );
  }

  Widget _circleBtn(IconData icon, VoidCallback onTap) => Material(
        color: Colors.black.withValues(alpha: 0.25),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(9),
            child: Icon(icon, color: Colors.white, size: 21),
          ),
        ),
      );

  void _share(BuildContext context) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Share this report',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              const Text('More eyes = faster reunions.',
                  style: TextStyle(color: AppColors.textSecondary)),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  for (final s in const [
                    (Icons.chat_rounded, Color(0xFF25D366), 'WhatsApp'),
                    (Icons.groups_rounded, AppColors.sky, 'Class group'),
                    (Icons.qr_code_2_rounded, AppColors.ai, 'QR poster'),
                    (Icons.link_rounded, AppColors.lost, 'Copy link'),
                  ])
                    InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () {
                        Navigator.pop(ctx);
                        showSnack(context, '${s.$3} sharing is coming soon.',
                            icon: s.$1, color: s.$2);
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(6),
                        child: Column(
                          children: [
                            IconBox(s.$1, color: s.$2, size: 54, filled: true),
                            const SizedBox(height: 8),
                            Text(s.$3,
                                style: const TextStyle(
                                    fontSize: 12, fontWeight: FontWeight.w700)),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _actions(BuildContext context, Report r, int matchCount) {
    if (widget.isMine) {
      return [
        if (r.type == ReportType.lost && r.status.stage < 3)
          GradientButton(
            gradient: AppGradients.ai,
            onPressed: () => Navigator.push(
                context, MaterialPageRoute(builder: (_) => MatchesScreen(report: r))),
            icon: Icons.auto_awesome_rounded,
            label: matchCount > 0
                ? 'View $matchCount Potential Matches'
                : 'View Potential Matches',
          ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => ReportFormScreen(type: r.type, initial: r)),
                ),
                icon: const Icon(Icons.edit_rounded, color: AppColors.sky),
                label: const Text('Edit'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: r.status.stage >= 3 ? null : () => _confirmResolve(context, r),
                icon: const Icon(Icons.task_alt_rounded, color: AppColors.found),
                label: const Text('Resolved'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        TextButton.icon(
          style: TextButton.styleFrom(foregroundColor: AppColors.danger),
          onPressed: () => _confirmDelete(context, r),
          icon: const Icon(Icons.delete_outline_rounded),
          label: const Text('Delete report'),
        ),
      ];
    }
    return [
      GradientButton(
        gradient: r.type == ReportType.found ? AppGradients.found : AppGradients.lost,
        onPressed: () async {
          if (r.type == ReportType.lost) {
            // Reporting it as found lets the matcher pair it with this owner.
            Navigator.push(context,
                MaterialPageRoute(builder: (_) => const ReportFormScreen(type: ReportType.found)));
            showSnack(context, 'Report it as found – we’ll match it with the owner.',
                icon: Icons.volunteer_activism_rounded);
            return;
          }
          final match = await MatchService.instance.myMatchFor(r.reportId);
          if (!context.mounted) return;
          if (match != null) {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => MatchDetailScreen(match: match)),
            );
          } else {
            // Claims go through a lost report so the AI can compare the two.
            Navigator.push(context,
                MaterialPageRoute(builder: (_) => const ReportFormScreen(type: ReportType.lost)));
            showSnack(context, 'Describe your lost item first – we’ll match it and you can verify.',
                icon: Icons.auto_awesome_rounded, color: const Color(0xFFD8B4FE));
          }
        },
        icon: r.type == ReportType.found
            ? Icons.front_hand_rounded
            : Icons.volunteer_activism_rounded,
        label: r.type == ReportType.found ? 'This is mine – Claim it' : 'I found this item',
      ),
    ];
  }

  void _confirmResolve(BuildContext context, Report r) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const IconBox(Icons.celebration_rounded,
            color: AppColors.found, size: 56, filled: true),
        title: const Text('Mark as resolved?'),
        content: const Text('This closes the report and stops new match notifications.',
            textAlign: TextAlign.center),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: AppColors.found, minimumSize: const Size(100, 44)),
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await ReportService.instance.setStatus(r.reportId, ReportStatus.resolved);
                if (context.mounted) showSnack(context, 'Report marked as resolved. 🎉');
              } catch (e) {
                if (context.mounted) {
                  showSnack(context, friendlyError(e),
                      icon: Icons.error_rounded, color: AppColors.lost);
                }
              }
            },
            child: const Text('Resolve'),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(BuildContext context, Report r) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const IconBox(Icons.delete_forever_rounded,
            color: AppColors.danger, size: 56, filled: true),
        title: const Text('Delete this report?'),
        content: const Text('It will be removed from the board and from all matches.',
            textAlign: TextAlign.center),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: AppColors.danger, minimumSize: const Size(100, 44)),
            onPressed: () async {
              Navigator.pop(ctx);
              final messenger = ScaffoldMessenger.of(context);
              final nav = Navigator.of(context);
              try {
                await ReportService.instance.delete(r);
                nav.pop();
                messenger.showSnackBar(const SnackBar(content: Text('Report deleted.')));
              } catch (e) {
                messenger.showSnackBar(SnackBar(content: Text(friendlyError(e))));
              }
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}
