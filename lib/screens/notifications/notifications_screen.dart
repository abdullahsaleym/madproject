import 'package:flutter/material.dart';

import '../../data/mock_data.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';
import '../chat/chat_screen.dart';
import '../matches/matches_screen.dart';
import '../reports/report_detail_screen.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late final List<AppNotification> _items = [...MockData.notifications]
    ..sort((a, b) => b.time.compareTo(a.time));
  final Set<AppNotification> _read = {};

  bool _isRead(AppNotification n) => n.read || _read.contains(n);

  (IconData, Color) _style(NotificationKind k) => switch (k) {
        NotificationKind.match => (Icons.auto_awesome_rounded, AppColors.ai),
        NotificationKind.verified => (Icons.verified_rounded, AppColors.found),
        NotificationKind.message => (Icons.chat_bubble_rounded, AppColors.sky),
        NotificationKind.expiry => (Icons.hourglass_bottom_rounded, AppColors.warning),
      };

  void _open(AppNotification n) {
    setState(() => _read.add(n));
    final Widget page = switch (n.kind) {
      NotificationKind.match => MatchesScreen(report: MockData.lostBackpack),
      NotificationKind.message => ChatScreen(thread: MockData.chats.first),
      NotificationKind.verified => ChatScreen(thread: MockData.chats[1]),
      NotificationKind.expiry =>
        ReportDetailScreen(report: MockData.lostKeys, isMine: true),
    };
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    final today = _items
        .where((n) => DateTime.now().difference(n.time).inHours < 24)
        .toList();
    final earlier = _items.where((n) => !today.contains(n)).toList();
    final unread = _items.where((n) => !_isRead(n)).length;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Text('Notifications'),
            if (unread > 0) ...[
              const SizedBox(width: 8),
              Pill('$unread new', color: AppColors.accent, solid: true),
            ],
          ],
        ),
        actions: [
          TextButton.icon(
            onPressed: unread == 0 ? null : () => setState(() => _read.addAll(_items)),
            icon: const Icon(Icons.done_all_rounded, size: 18),
            label: const Text('Read all'),
          ),
        ],
      ),
      body: _items.isEmpty
          ? const EmptyState(
              icon: Icons.notifications_off_rounded,
              title: 'All caught up',
              message: 'Match alerts and messages will show up here.',
              color: AppColors.ai,
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
              children: [
                if (today.isNotEmpty) _group('Today'),
                for (final n in today) _tile(n),
                if (earlier.isNotEmpty) _group('Earlier'),
                for (final n in earlier) _tile(n),
                const SizedBox(height: 8),
                const Center(
                  child: Text('Swipe a notification to dismiss it',
                      style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                ),
              ],
            ),
    );
  }

  Widget _group(String t) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 12, 4, 10),
        child: Text(t.toUpperCase(),
            style: const TextStyle(
                fontSize: 12,
                letterSpacing: 1,
                fontWeight: FontWeight.w800,
                color: AppColors.textSecondary)),
      );

  Widget _tile(AppNotification n) {
    final (icon, color) = _style(n.kind);
    final read = _isRead(n);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Dismissible(
        key: ObjectKey(n),
        direction: DismissDirection.endToStart,
        background: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 24),
          decoration: BoxDecoration(
            gradient: AppGradients.lost,
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Icon(Icons.delete_rounded, color: Colors.white),
        ),
        onDismissed: (_) => setState(() => _items.remove(n)),
        child: SoftCard(
          onTap: () => _open(n),
          shadowColor: color,
          color: read ? Colors.white : Color.lerp(Colors.white, color, 0.06)!,
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconBox(icon, color: color, size: 44, filled: !read),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(n.title,
                              style: TextStyle(
                                  fontWeight: read ? FontWeight.w600 : FontWeight.w800)),
                        ),
                        if (!read)
                          Container(
                            width: 9,
                            height: 9,
                            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(n.body,
                        style: const TextStyle(
                            fontSize: 13, color: AppColors.textSecondary, height: 1.35)),
                    const SizedBox(height: 6),
                    Text(timeAgo(n.time),
                        style: TextStyle(
                            fontSize: 11.5, color: color, fontWeight: FontWeight.w700)),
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
