import 'package:flutter/material.dart';

import '../../data/mock_data.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';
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

  @override
  Widget build(BuildContext context) {
    final r = widget.report;
    final cat = r.cat;
    final daysLeft = r.expiresAt.difference(DateTime.now()).inDays;
    final matchCount =
        MockData.matches.where((m) => m.lostReport.reportId == r.reportId).length;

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
                _circleBtn(Icons.flag_rounded, () => showFlagSheet(context)),
              const SizedBox(width: 10),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  PageView.builder(
                    itemCount: r.photoCount,
                    onPageChanged: (i) => setState(() => _photo = i),
                    itemBuilder: (_, _) =>
                        ItemThumb(
                            report: r, size: double.infinity, radius: 0, showSwatch: false),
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
                              Text('${_photo + 1}/${r.photoCount}',
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700)),
                            ],
                          ),
                        ),
                        const Spacer(),
                        for (var i = 0; i < r.photoCount; i++)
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
                  Text(r.description,
                      style: const TextStyle(
                          fontSize: 15, height: 1.55, color: AppColors.textSecondary)),
                  const SizedBox(height: 20),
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
                  const SizedBox(height: 16),
                  AiDataCard(data: r.aiExtractedData),
                  if (!widget.isMine) ...[
                    const SizedBox(height: 16),
                    SoftCard(
                      child: Row(
                        children: [
                          Avatar(r.type == ReportType.found ? 'Abdul Wahab' : 'Sara Iqbal',
                              radius: 22),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                    r.type == ReportType.found
                                        ? 'Posted by a finder'
                                        : 'Posted by the owner',
                                    style: const TextStyle(fontWeight: FontWeight.w800)),
                                const SizedBox(height: 2),
                                const Text('Identity hidden until verification',
                                    style: TextStyle(
                                        fontSize: 12, color: AppColors.textSecondary)),
                              ],
                            ),
                          ),
                          const Pill('4 returns',
                              color: AppColors.found, icon: Icons.star_rounded),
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
                        showSnack(context, '${s.$3}: share link ready (demo).');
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
                onPressed: () => _confirmResolve(context),
                icon: const Icon(Icons.task_alt_rounded, color: AppColors.found),
                label: const Text('Resolved'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        TextButton.icon(
          style: TextButton.styleFrom(foregroundColor: AppColors.danger),
          onPressed: () => _confirmDelete(context),
          icon: const Icon(Icons.delete_outline_rounded),
          label: const Text('Delete report'),
        ),
      ];
    }
    return [
      GradientButton(
        gradient: r.type == ReportType.found ? AppGradients.found : AppGradients.lost,
        onPressed: () {
          if (r.type == ReportType.lost) {
            showSnack(context, 'The owner has been notified that you may have found it!',
                icon: Icons.volunteer_activism_rounded);
            return;
          }
          final match = MockData.matches.firstWhere(
            (m) => m.foundReport.reportId == r.reportId,
            orElse: () => MockData.matches.first,
          );
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => MatchDetailScreen(match: match)),
          );
        },
        icon: r.type == ReportType.found
            ? Icons.front_hand_rounded
            : Icons.volunteer_activism_rounded,
        label: r.type == ReportType.found ? 'This is mine – Claim it' : 'I found this item',
      ),
    ];
  }

  void _confirmResolve(BuildContext context) {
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
            onPressed: () {
              Navigator.pop(ctx);
              showSnack(context, 'Report marked as resolved. 🎉');
            },
            child: const Text('Resolve'),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(BuildContext context) {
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
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pop(context);
              showSnack(context, 'Report deleted.',
                  icon: Icons.delete_rounded, color: AppColors.danger);
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}
