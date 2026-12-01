import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../../services/report_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../shell/main_shell.dart';
import 'report_detail_screen.dart';

/// "My Reports" dashboard – status of all submitted reports.
class MyReportsScreen extends StatelessWidget {
  const MyReportsScreen({super.key});

  static const _tabs = <(String, ReportStatus?)>[
    ('All', null),
    ('Open', ReportStatus.open),
    ('Matched', ReportStatus.matched),
    ('Verified', ReportStatus.contactInitiated),
    ('Resolved', ReportStatus.resolved),
  ];

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Report>>(
      stream: ReportService.instance.mine(),
      builder: (context, snap) => _build(context, snap.data ?? const []),
    );
  }

  Widget _build(BuildContext context, List<Report> reports) {
    final lost = reports.where((r) => r.type == ReportType.lost).length;
    final found = reports.length - lost;
    final active = reports.where((r) => r.status.stage < 3).length;

    return DefaultTabController(
      length: _tabs.length,
      child: Scaffold(
        body: NestedScrollView(
          headerSliverBuilder: (_, _) => [
            SliverToBoxAdapter(
              child: GradientHeader(
                gradient: AppGradients.lost,
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text('My Reports',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 26,
                                  fontWeight: FontWeight.w900)),
                        ),
                        Material(
                          color: Colors.white.withValues(alpha: 0.22),
                          borderRadius: BorderRadius.circular(14),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () => showReportTypeSheet(context),
                            child: const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              child: Row(
                                children: [
                                  Icon(Icons.add_rounded, color: Colors.white, size: 18),
                                  SizedBox(width: 4),
                                  Text('New',
                                      style: TextStyle(
                                          color: Colors.white, fontWeight: FontWeight.w800)),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text('Track every item from report to reunion',
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.88))),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        _HeaderStat('$active', 'Active', Icons.radar_rounded),
                        const SizedBox(width: 10),
                        _HeaderStat('$lost', 'Lost', Icons.travel_explore_rounded),
                        const SizedBox(width: 10),
                        _HeaderStat('$found', 'Found', Icons.volunteer_activism_rounded),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            SliverPersistentHeader(
              pinned: true,
              delegate: _TabsDelegate(
                TabBar(
                  isScrollable: true,
                  tabAlignment: TabAlignment.start,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  indicator: BoxDecoration(
                    gradient: AppGradients.lost,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  indicatorSize: TabBarIndicatorSize.tab,
                  labelColor: Colors.white,
                  labelPadding: const EdgeInsets.symmetric(horizontal: 16),
                  splashBorderRadius: BorderRadius.circular(14),
                  tabs: [for (final t in _tabs) Tab(height: 38, text: t.$1)],
                ),
              ),
            ),
          ],
          body: TabBarView(
            children: [for (final t in _tabs) _list(context, reports, t.$2)],
          ),
        ),
      ),
    );
  }

  Widget _list(BuildContext context, List<Report> reports, ReportStatus? status) {
    final items = status == null
        ? reports
        : reports
            .where((r) =>
                r.status == status ||
                // Expired reports are listed with the resolved ones.
                (status == ReportStatus.resolved && r.status == ReportStatus.closed))
            .toList();
    if (items.isEmpty) {
      return EmptyState(
        icon: status?.icon ?? Icons.inventory_2_rounded,
        color: status?.color ?? AppColors.primary,
        title: 'Nothing here yet',
        message: 'Reports with this status will appear here.',
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 120),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 14),
      itemBuilder: (_, i) => ReportCard(
        report: items[i],
        showStatus: true,
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => ReportDetailScreen(report: items[i], isMine: true)),
        ),
      ),
    );
  }
}

class _HeaderStat extends StatelessWidget {
  final String value;
  final String label;
  final IconData icon;
  const _HeaderStat(this.value, this.label, this.icon);

  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Icon(icon, color: Colors.white, size: 20),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(value,
                      style: const TextStyle(
                          color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
                  Text(label,
                      style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.85), fontSize: 11.5)),
                ],
              ),
            ],
          ),
        ),
      );
}

class _TabsDelegate extends SliverPersistentHeaderDelegate {
  final TabBar tabBar;
  _TabsDelegate(this.tabBar);

  @override
  double get minExtent => 58;
  @override
  double get maxExtent => 58;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) =>
      Container(
        color: AppColors.bg,
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: tabBar,
      );

  @override
  bool shouldRebuild(covariant _TabsDelegate old) => false;
}
