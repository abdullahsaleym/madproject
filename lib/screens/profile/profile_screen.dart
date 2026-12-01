import 'package:flutter/material.dart';

import '../../main.dart';
import '../../models/models.dart';
import '../../services/auth_service.dart';
import '../../services/notification_service.dart';
import '../../services/report_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/app_logo.dart';
import '../../widgets/common.dart';
import '../info/info_screens.dart';
import '../notifications/notifications_screen.dart';
import 'edit_profile_screen.dart';
import 'settings_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  static const _badges = [
    (Icons.rocket_launch_rounded, AppColors.sky, 'First report'),
    (Icons.volunteer_activism_rounded, AppColors.found, 'Good Samaritan'),
    (Icons.bolt_rounded, AppColors.amber, 'Quick return'),
    (Icons.verified_rounded, AppColors.ai, 'Verified'),
    (Icons.emoji_events_rounded, AppColors.textSecondary, 'Campus hero'),
  ];

  static const _levels = [(0, 'Newcomer'), (50, 'Helper'), (150, 'Campus Hero'), (300, 'Legend')];

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AppUser>(
      stream: AuthService.instance.currentUser,
      builder: (context, user) => StreamBuilder<List<Report>>(
        stream: ReportService.instance.mine(),
        builder: (context, reports) => StreamBuilder<int>(
          stream: NotificationService.instance.unreadCount(),
          builder: (context, unread) => user.hasData
              ? _build(context, user.data!, reports.data ?? const [], unread.data ?? 0)
              : const Center(child: CircularProgressIndicator()),
        ),
      ),
    );
  }

  Widget _build(BuildContext context, AppUser user, List<Report> reports, int unread) {
    final lost = reports.where((r) => r.type == ReportType.lost).length;
    final found = reports.length - lost;
    final reunited = reports.where((r) => r.status == ReportStatus.resolved).length;
    final verified = reports.any((r) => r.status.stage >= 2 && r.status != ReportStatus.closed);
    // Karma rewards finders most: a found report helps someone else.
    final karma = lost * 5 + found * 20 + reunited * 30;
    final level = _levels.lastIndexWhere((l) => karma >= l.$1);
    final next = level + 1 < _levels.length ? _levels[level + 1] : null;
    final progress = next == null
        ? 1.0
        : (karma - _levels[level].$1) / (next.$1 - _levels[level].$1);
    final unlocked = [
      reports.isNotEmpty,
      found > 0,
      reunited > 0,
      verified,
      karma >= 150,
    ];

    return ListView(
      padding: const EdgeInsets.only(bottom: 120),
      children: [
        GradientHeader(
          padding: const EdgeInsets.fromLTRB(20, 8, 8, 70),
          child: Column(
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text('Profile',
                        style: TextStyle(
                            color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900)),
                  ),
                  IconButton(
                    icon: const Icon(Icons.settings_rounded, color: Colors.white),
                    onPressed: () => _push(context, const SettingsScreen()),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white.withValues(alpha: 0.6), width: 2),
                ),
                child: Avatar(user.name, radius: 44),
              ),
              const SizedBox(height: 12),
              Text(user.name,
                  style: const TextStyle(
                      color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900)),
              const SizedBox(height: 2),
              Text(user.email,
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.85))),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                children: [
                  if (user.department.isNotEmpty)
                    _glassPill(Icons.school_rounded, user.department),
                  _glassPill(Icons.calendar_month_rounded,
                      'Since ${formatDate(user.createdAt)}'),
                ],
              ),
            ],
          ),
        ),
        Transform.translate(
          offset: const Offset(0, -48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SoftCard(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Row(
                    children: [
                      _Stat('$lost', 'Lost', AppColors.lost),
                      _Stat('$found', 'Found', AppColors.found),
                      _Stat('$reunited', 'Reunited', AppColors.ai),
                      _Stat('$karma', 'Karma', AppColors.amber),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                SoftCard(
                  gradient: const LinearGradient(
                      colors: [Color(0xFFFFF7E0), Color(0xFFFFEDF5)]),
                  shadowColor: AppColors.amber,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const IconBox(Icons.military_tech_rounded,
                              color: AppColors.amber, size: 44, filled: true),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Level ${level + 1} · ${_levels[level].$2}',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w900, fontSize: 16)),
                                Text(
                                    next == null
                                        ? 'Top level reached – thank you!'
                                        : '${next.$1 - karma} karma to reach ${next.$2}',
                                    style: const TextStyle(
                                        fontSize: 12, color: AppColors.textSecondary)),
                              ],
                            ),
                          ),
                          Text('${(progress * 100).round()}%',
                              style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  color: Color.lerp(AppColors.amber, Colors.black, 0.2))),
                        ],
                      ),
                      const SizedBox(height: 12),
                      GradientBar(value: progress, color: AppColors.amber, height: 10),
                      const SizedBox(height: 16),
                      SizedBox(
                        height: 74,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: _badges.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 10),
                          itemBuilder: (_, i) {
                            final b = _badges[i];
                            final locked = !unlocked[i];
                            return SizedBox(
                              width: 72,
                              child: Column(
                                children: [
                                  Opacity(
                                    opacity: locked ? 0.4 : 1,
                                    child: IconBox(locked ? Icons.lock_rounded : b.$1,
                                        color: b.$2, size: 46, filled: !locked),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(b.$3,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          fontSize: 10.5, fontWeight: FontWeight.w700)),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                MenuGroup([
                  MenuItemData(Icons.person_rounded, AppColors.primary, 'Edit profile',
                      onTap: () => _push(context, const EditProfileScreen())),
                  MenuItemData(Icons.notifications_rounded, AppColors.accent, 'Notifications',
                      subtitle: '$unread unread',
                      onTap: () => _push(context, const NotificationsScreen())),
                  MenuItemData(Icons.settings_rounded, AppColors.sky, 'Settings',
                      onTap: () => _push(context, const SettingsScreen())),
                ]),
                const SizedBox(height: 14),
                MenuGroup([
                  MenuItemData(Icons.shield_rounded, AppColors.warning, 'Safety tips',
                      onTap: () => _push(context, const SafetyTipsScreen())),
                  MenuItemData(Icons.support_agent_rounded, AppColors.found, 'Help & FAQ',
                      onTap: () => _push(context, const HelpFaqScreen())),
                  MenuItemData(Icons.info_rounded, AppColors.ai, 'About FindBack',
                      onTap: () => showAboutDialog(
                            context: context,
                            applicationName: 'FindBack',
                            applicationIcon: const AppLogo(size: 48, shadow: false),
                            applicationVersion: '1.0.0',
                            applicationLegalese: 'Bahria University Islamabad – MAD BS-IT 6',
                          )),
                ]),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.danger,
                    side: BorderSide(color: AppColors.danger.withValues(alpha: 0.3)),
                  ),
                  onPressed: () => _confirmLogout(context),
                  icon: const Icon(Icons.logout_rounded),
                  label: const Text('Log out'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _glassPill(IconData icon, String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: Colors.white),
            const SizedBox(width: 5),
            Text(text,
                style: const TextStyle(
                    color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
          ],
        ),
      );

  void _push(BuildContext context, Widget page) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => page));

  void _confirmLogout(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const IconBox(Icons.logout_rounded, color: AppColors.danger, size: 56, filled: true),
        title: const Text('Log out?'),
        content: const Text('You’ll stop receiving match alerts on this device.',
            textAlign: TextAlign.center),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: AppColors.danger, minimumSize: const Size(100, 44)),
            onPressed: () async {
              await AuthService.instance.signOut();
              if (!context.mounted) return;
              Navigator.of(context).pushNamedAndRemoveUntil(Routes.login, (_) => false);
            },
            child: const Text('Log out'),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String value;
  final String label;
  final Color color;
  const _Stat(this.value, this.label, this.color);

  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(
          children: [
            Text(value,
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: color)),
            Text(label, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      );
}
