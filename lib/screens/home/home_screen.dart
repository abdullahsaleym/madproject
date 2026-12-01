import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../../services/auth_service.dart';
import '../../services/match_service.dart';
import '../../services/notification_service.dart';
import '../../services/report_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../browse/browse_screen.dart';
import '../info/info_screens.dart';
import '../matches/matches_screen.dart';
import '../notifications/notifications_screen.dart';
import '../report/report_form_screen.dart';
import '../reports/report_detail_screen.dart';
import '../shell/main_shell.dart';

void _push(BuildContext context, Widget page) =>
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _user = AuthService.instance.currentUser;
  final _unread = NotificationService.instance.unreadCount();
  final _board = ReportService.instance.publicBoard();
  final _mine = ReportService.instance.mine();
  final _matches = MatchService.instance.myClaimable();
  final _stories = ReportService.instance.stories();

  @override
  Widget build(BuildContext context) {
    // One StreamBuilder per live source; each rebuilds only what it feeds.
    return StreamBuilder<AppUser>(
      stream: _user,
      builder: (context, user) => StreamBuilder<int>(
        stream: _unread,
        builder: (context, unread) => StreamBuilder<List<Report>>(
          stream: _mine,
          builder: (context, mine) => StreamBuilder<List<Match>>(
            stream: _matches,
            builder: (context, matches) => StreamBuilder<List<Report>>(
              stream: _board,
              builder: (context, board) => StreamBuilder<List<SuccessStory>>(
                stream: _stories,
                builder: (context, stories) => _build(
                  context,
                  name: user.data?.name ?? AuthService.instance.firebaseUser?.displayName ?? '',
                  unread: unread.data ?? 0,
                  myReports: mine.data ?? const [],
                  matches: (matches.data ?? const <Match>[])
                      .where((m) => m.status == MatchStatus.pending)
                      .toList(),
                  feed: (board.data ?? const <Report>[])
                      .where((r) =>
                          r.type == ReportType.found &&
                          r.userId != AuthService.instance.uid)
                      .take(6)
                      .toList(),
                  stories: stories.data ?? const [],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _build(
    BuildContext context, {
    required String name,
    required int unread,
    required List<Report> myReports,
    required List<Match> matches,
    required List<Report> feed,
    required List<SuccessStory> stories,
  }) {
    final reunited = myReports.where((r) => r.status == ReportStatus.resolved).length;
    final top = matches.isEmpty ? null : matches.first;

    return ListView(
      padding: const EdgeInsets.only(bottom: 110),
      children: [
        // ───────── Header
        GradientHeader(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 70),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(2),
                    decoration: const BoxDecoration(
                        color: Colors.white, shape: BoxShape.circle),
                    child: Avatar(name.isEmpty ? '?' : name, radius: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Hello, ${name.split(' ').first} 👋',
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.w800)),
                        Text('Let’s get things back where they belong',
                            style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.85),
                                fontSize: 12.5)),
                      ],
                    ),
                  ),
                  _GlassButton(
                    onTap: () => _push(context, const NotificationsScreen()),
                    child: Badge(
                      isLabelVisible: unread > 0,
                      label: Text('$unread'),
                      backgroundColor: const Color(0xFFFFC53D),
                      textColor: AppColors.textPrimary,
                      child: const Icon(Icons.notifications_rounded, color: Colors.white),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              // search bar
              Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => _push(context, const BrowseScreen(autofocus: true)),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    child: Row(
                      children: [
                        const Icon(Icons.search_rounded, color: AppColors.primary),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text('Search lost & found items…',
                              style: TextStyle(color: AppColors.textSecondary)),
                        ),
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            gradient: AppGradients.brand,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.tune_rounded,
                              color: Colors.white, size: 18),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        // ───────── Stats (overlapping header)
        Transform.translate(
          offset: const Offset(0, -46),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: SoftCard(
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
              child: Row(
                children: [
                  _Stat(
                    icon: Icons.inventory_2_rounded,
                    value: '${myReports.length}',
                    label: 'My reports',
                    color: AppColors.sky,
                    onTap: () => MainShell.of(context)?.goTo(1),
                  ),
                  _divider(),
                  _Stat(
                    icon: Icons.auto_awesome_rounded,
                    value: '${matches.length}',
                    label: 'Matches',
                    color: AppColors.ai,
                    onTap: () => top == null
                        ? MainShell.of(context)?.goTo(1)
                        : _push(context, MatchesScreen(report: top.lostReport)),
                  ),
                  _divider(),
                  _Stat(
                    icon: Icons.celebration_rounded,
                    value: '$reunited',
                    label: 'Reunited',
                    color: AppColors.found,
                    onTap: () => MainShell.of(context)?.goTo(1),
                  ),
                ],
              ),
            ),
          ),
        ),

        Transform.translate(
          offset: const Offset(0, -26),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (top != null) ...[
                  _MatchBanner(
                      top: top,
                      count: matches.where((m) => m.lostReport.reportId == top.lostReport.reportId).length,
                      onTap: () => _push(context, MatchesScreen(report: top.lostReport))),
                  const SizedBox(height: 22),
                ],
                Row(
                  children: [
                    Expanded(
                      child: TypeTile(
                        type: ReportType.lost,
                        subtitle: 'Report a lost item',
                        height: 140,
                        onTap: () =>
                            _push(context, const ReportFormScreen(type: ReportType.lost)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TypeTile(
                        type: ReportType.found,
                        subtitle: 'Report a found item',
                        height: 140,
                        onTap: () =>
                            _push(context, const ReportFormScreen(type: ReportType.found)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const SectionHeader('Browse by category',
                    icon: Icons.grid_view_rounded, iconColor: AppColors.accent),
                SizedBox(
                  height: 96,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: categories.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 12),
                    itemBuilder: (_, i) {
                      final c = categories[i];
                      return InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => _push(context, BrowseScreen(initialCategory: c.name)),
                        child: SizedBox(
                          width: 70,
                          child: Column(
                            children: [
                              Container(
                                width: 60,
                                height: 60,
                                decoration: BoxDecoration(
                                  gradient: AppGradients.of(c.color),
                                  borderRadius: BorderRadius.circular(20),
                                  boxShadow: [
                                    BoxShadow(
                                      color: c.color.withValues(alpha: 0.3),
                                      blurRadius: 12,
                                      offset: const Offset(0, 6),
                                    ),
                                  ],
                                ),
                                child: Icon(c.icon, color: Colors.white, size: 28),
                              ),
                              const SizedBox(height: 8),
                              Text(c.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontSize: 12, fontWeight: FontWeight.w700)),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 12),
                SectionHeader(
                  'Recently found nearby',
                  icon: Icons.near_me_rounded,
                  iconColor: AppColors.found,
                  action: 'See all',
                  onAction: () =>
                      _push(context, const BrowseScreen(initialType: ReportType.found)),
                ),
              ],
            ),
          ),
        ),
        Transform.translate(
          offset: const Offset(0, -26),
          child: feed.isEmpty
              ? const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20),
                  child: EmptyState(
                    icon: Icons.inventory_2_outlined,
                    title: 'No found items yet',
                    message: 'Items people find on campus will show up here.',
                    color: AppColors.found,
                  ),
                )
              : SizedBox(
            height: 236,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
              itemCount: feed.length,
              separatorBuilder: (_, _) => const SizedBox(width: 14),
              itemBuilder: (_, i) => ReportTile(
                report: feed[i],
                width: 170,
                onTap: () => _push(context, ReportDetailScreen(report: feed[i])),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (stories.isNotEmpty)
                const SectionHeader('Recently reunited',
                    icon: Icons.favorite_rounded, iconColor: AppColors.accent),
              for (final s in stories)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _StoryCard(story: s),
                ),
              const SizedBox(height: 8),
              _TipCard(onTap: () => _push(context, const SafetyTipsScreen())),
            ],
          ),
        ),
      ],
    );
  }

  Widget _divider() => Container(width: 1, height: 44, color: AppColors.border);
}

class _GlassButton extends StatelessWidget {
  final Widget child;
  final VoidCallback onTap;
  const _GlassButton({required this.child, required this.onTap});

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(padding: const EdgeInsets.all(10), child: child),
        ),
      );
}

class _Stat extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _Stat({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Column(
          children: [
            IconBox(icon, color: color, size: 38),
            const SizedBox(height: 8),
            Text(value,
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: color)),
            Text(label, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

class _MatchBanner extends StatelessWidget {
  final Match top;
  final int count;
  final VoidCallback onTap;
  const _MatchBanner({required this.top, required this.count, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: AppGradients.ai,
        borderRadius: BorderRadius.circular(24),
        boxShadow: AppShadows.glow(AppColors.ai),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(24),
          child: Stack(
            children: [
              Positioned(
                right: -30,
                bottom: -40,
                child: Container(
                  width: 140,
                  height: 140,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.12),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding:
                                const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.22),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.auto_awesome_rounded,
                                    color: Color(0xFFFFE27A), size: 14),
                                SizedBox(width: 5),
                                Text('AI found a likely match',
                                    style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700)),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(top.lostReport.title,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 19,
                                  fontWeight: FontWeight.w900)),
                          const SizedBox(height: 4),
                          Text(
                              '$count potential match${count == 1 ? '' : 'es'} · tap to review',
                              style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.85),
                                  fontSize: 12.5)),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              _thumb(top.lostReport),
                              const Padding(
                                padding: EdgeInsets.symmetric(horizontal: 6),
                                child: Icon(Icons.sync_alt_rounded,
                                    color: Colors.white, size: 18),
                              ),
                              _thumb(top.foundReport),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: const BoxDecoration(
                          color: Colors.white, shape: BoxShape.circle),
                      child: ScoreRing(score: top.finalScore, size: 64),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _thumb(Report r) => Container(
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
        ),
        child: ItemThumb(report: r, size: 38, radius: 10, showSwatch: false),
      );
}

class _StoryCard extends StatelessWidget {
  final SuccessStory story;
  const _StoryCard({required this.story});

  String get _time {
    final d = story.timeToReturn;
    return d.inHours >= 1 ? '${d.inHours}h' : '${d.inMinutes}m';
  }

  @override
  Widget build(BuildContext context) {
    final cat = categoryByName(story.category);
    return SoftCard(
      padding: const EdgeInsets.all(14),
      shadowColor: cat.color,
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              gradient: AppGradients.of(cat.color),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(cat.icon, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(story.item,
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                const SizedBox(height: 3),
                Text.rich(
                  TextSpan(children: [
                    TextSpan(
                        text: story.finder,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, color: AppColors.found)),
                    const TextSpan(text: ' returned it to '),
                    TextSpan(
                        text: story.owner,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, color: AppColors.primary)),
                  ]),
                  style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          Column(
            children: [
              Text(_time,
                  style: const TextStyle(
                      fontWeight: FontWeight.w900, fontSize: 16, color: AppColors.accent)),
              const Text('to return',
                  style: TextStyle(fontSize: 10.5, color: AppColors.textSecondary)),
            ],
          ),
        ],
      ),
    );
  }
}

class _TipCard extends StatelessWidget {
  final VoidCallback onTap;
  const _TipCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      onTap: onTap,
      gradient: const LinearGradient(
        colors: [Color(0xFFFFF7E6), Color(0xFFFFEEF4)],
      ),
      shadowColor: AppColors.warning,
      child: const Row(
        children: [
          IconBox(Icons.shield_rounded, color: AppColors.warning, size: 46, filled: true),
          SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Stay safe during hand-backs',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                SizedBox(height: 3),
                Text('Meet in busy campus spots and never share passwords or PINs.',
                    style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: AppColors.warning),
        ],
      ),
    );
  }
}
