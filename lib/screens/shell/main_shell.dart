import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../../services/chat_service.dart';
import '../../services/maintenance_service.dart';
import '../../services/push_service.dart';
import '../../theme/app_theme.dart';
import '../chat/chat_list_screen.dart';
import '../home/home_screen.dart';
import '../profile/profile_screen.dart';
import '../report/report_form_screen.dart';
import '../reports/my_reports_screen.dart';

/// Bottom-navigation shell: Home · My Reports · (+) · Chats · Profile
class MainShell extends StatefulWidget {
  final int initialIndex;
  const MainShell({super.key, this.initialIndex = 0});

  static MainShellState? of(BuildContext context) =>
      context.findAncestorStateOfType<MainShellState>();

  @override
  State<MainShell> createState() => MainShellState();
}

class MainShellState extends State<MainShell> {
  late int _index = widget.initialIndex;

  static const _pages = [
    HomeScreen(),
    MyReportsScreen(),
    ChatListScreen(),
    ProfileScreen(),
  ];

  final _unreadChats = ChatService.instance.unreadTotal();

  @override
  void initState() {
    super.initState();
    MaintenanceService.instance.runOnce();
    PushService.instance.start();
  }

  void goTo(int i) => setState(() => _index = i);

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<int>(
      stream: _unreadChats,
      builder: (context, snap) => _build(context, snap.data ?? 0),
    );
  }

  Widget _build(BuildContext context, int unreadChats) {
    return Scaffold(
      extendBody: true,
      body: IndexedStack(index: _index, children: _pages),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: Container(
        width: 64,
        height: 64,
        decoration: BoxDecoration(
          gradient: AppGradients.brand,
          shape: BoxShape.circle,
          boxShadow: AppShadows.glow(AppColors.ai),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () => showReportTypeSheet(context),
            child: const Icon(Icons.add_rounded, color: Colors.white, size: 34),
          ),
        ),
      ),
      bottomNavigationBar: BottomAppBar(
        color: Colors.white,
        elevation: 0,
        height: 72,
        padding: EdgeInsets.zero,
        shape: const CircularNotchedRectangle(),
        notchMargin: 8,
        shadowColor: AppColors.primary.withValues(alpha: 0.2),
        child: Row(
          children: [
            _NavItem(
              icon: Icons.home_outlined,
              activeIcon: Icons.home_rounded,
              label: 'Home',
              color: AppColors.primary,
              selected: _index == 0,
              onTap: () => goTo(0),
            ),
            _NavItem(
              icon: Icons.inventory_2_outlined,
              activeIcon: Icons.inventory_2_rounded,
              label: 'Reports',
              color: AppColors.lost,
              selected: _index == 1,
              onTap: () => goTo(1),
            ),
            const SizedBox(width: 72),
            _NavItem(
              icon: Icons.chat_bubble_outline_rounded,
              activeIcon: Icons.chat_bubble_rounded,
              label: 'Chats',
              color: AppColors.found,
              badge: unreadChats,
              selected: _index == 2,
              onTap: () => goTo(2),
            ),
            _NavItem(
              icon: Icons.person_outline_rounded,
              activeIcon: Icons.person_rounded,
              label: 'Profile',
              color: AppColors.ai,
              selected: _index == 3,
              onTap: () => goTo(3),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final Color color;
  final bool selected;
  final int badge;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.color,
    required this.selected,
    required this.onTap,
    this.badge = 0,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkResponse(
        onTap: onTap,
        radius: 36,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
              decoration: BoxDecoration(
                color: selected ? color.withValues(alpha: 0.14) : Colors.transparent,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Badge(
                isLabelVisible: badge > 0,
                label: Text('$badge'),
                backgroundColor: AppColors.accent,
                child: Icon(selected ? activeIcon : icon,
                    color: selected ? color : AppColors.textSecondary, size: 24),
              ),
            ),
            const SizedBox(height: 3),
            Text(label,
                style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    color: selected ? color : AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }
}

/// Lets the user choose between reporting a lost or a found item.
Future<void> showReportTypeSheet(BuildContext context) {
  void open(BuildContext ctx, ReportType t) {
    Navigator.pop(ctx);
    Navigator.push(
        context, MaterialPageRoute(builder: (_) => ReportFormScreen(type: t)));
  }

  return showModalBottomSheet(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('What would you like to report?',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            const Text('Our AI starts looking for matches the moment you submit.',
                style: TextStyle(color: AppColors.textSecondary)),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: TypeTile(
                    type: ReportType.lost,
                    subtitle: 'I lost something',
                    onTap: () => open(ctx, ReportType.lost),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TypeTile(
                    type: ReportType.found,
                    subtitle: 'I found something',
                    onTap: () => open(ctx, ReportType.found),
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

/// Big gradient tile for Lost / Found.
class TypeTile extends StatelessWidget {
  final ReportType type;
  final String subtitle;
  final VoidCallback onTap;
  final double height;

  const TypeTile({
    super.key,
    required this.type,
    required this.subtitle,
    required this.onTap,
    this.height = 150,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        gradient: type.gradient,
        borderRadius: BorderRadius.circular(24),
        boxShadow: AppShadows.glow(type.color),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: onTap,
          child: Stack(
            children: [
              Positioned(
                right: -24,
                top: -24,
                child: Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.15),
                  ),
                ),
              ),
              Positioned(
                right: 14,
                bottom: 12,
                child: Icon(Icons.arrow_forward_rounded,
                    color: Colors.white.withValues(alpha: 0.9)),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.25),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(type.icon, color: Colors.white, size: 26),
                    ),
                    const Spacer(),
                    Text('${type.label} Item',
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w900, color: Colors.white)),
                    const SizedBox(height: 2),
                    Padding(
                      padding: const EdgeInsets.only(right: 26),
                      child: Text(subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: 12.5, color: Colors.white.withValues(alpha: 0.9))),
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
}
