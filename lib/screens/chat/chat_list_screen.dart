import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../../services/chat_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';
import 'chat_screen.dart';

class ChatListScreen extends StatefulWidget {
  const ChatListScreen({super.key});

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  String _q = '';
  final _stream = ChatService.instance.mine();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<ChatThread>>(
      stream: _stream,
      builder: (context, snap) => _build(context, snap.data, loading: !snap.hasData),
    );
  }

  Widget _build(BuildContext context, List<ChatThread>? data, {required bool loading}) {
    final all = data ?? const <ChatThread>[];
    final chats = all
        .where((c) =>
            _q.isEmpty ||
            c.otherUserName.toLowerCase().contains(_q) ||
            c.itemTitle.toLowerCase().contains(_q))
        .toList();
    final online = all.where((c) => c.online).toList();

    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.only(bottom: 120),
        children: [
          GradientHeader(
            gradient: AppGradients.found,
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Chats',
                    style: TextStyle(
                        color: Colors.white, fontSize: 26, fontWeight: FontWeight.w900)),
                const SizedBox(height: 4),
                Text('Only verified owners & finders can message',
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.88))),
                const SizedBox(height: 16),
                TextField(
                  onChanged: (v) => setState(() => _q = v.trim().toLowerCase()),
                  decoration: InputDecoration(
                    hintText: 'Search conversations',
                    prefixIcon: const Icon(Icons.search_rounded, color: AppColors.found),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(18),
                      borderSide: BorderSide.none,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(18),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (online.isNotEmpty && _q.isEmpty) ...[
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 18, 20, 10),
              child: Text('Online now',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
            ),
            SizedBox(
              height: 78,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                children: [
                  for (final c in online)
                    Padding(
                      padding: const EdgeInsets.only(right: 16),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(30),
                        onTap: () => _open(c),
                        child: Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(2.5),
                              decoration: const BoxDecoration(
                                gradient: AppGradients.found,
                                shape: BoxShape.circle,
                              ),
                              child: Container(
                                padding: const EdgeInsets.all(2),
                                decoration: const BoxDecoration(
                                    color: Colors.white, shape: BoxShape.circle),
                                child: Avatar(c.otherUserName, radius: 22, online: true),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(c.otherUserName.split(' ').first,
                                style: const TextStyle(
                                    fontSize: 12, fontWeight: FontWeight.w700)),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 14, 20, 10),
            child: Text('Conversations',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
          ),
          if (loading)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (chats.isEmpty)
            const EmptyState(
              icon: Icons.chat_bubble_outline_rounded,
              title: 'No conversations',
              message: 'Chats unlock after ownership is verified on a match.',
              color: AppColors.found,
            ),
          for (final c in chats)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: _ChatTile(thread: c, onTap: () => _open(c)),
            ),
        ],
      ),
    );
  }

  void _open(ChatThread c) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => ChatScreen(thread: c)));
}

class _ChatTile extends StatelessWidget {
  final ChatThread thread;
  final VoidCallback onTap;
  const _ChatTile({required this.thread, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = thread;
    final cat = categoryByName(c.category);
    return SoftCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      shadowColor: cat.color,
      child: Row(
        children: [
          Avatar(c.otherUserName, radius: 26, online: c.online),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(c.otherUserName,
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                    ),
                    Text(timeAgo(c.lastTime),
                        style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: c.unread > 0 ? FontWeight.w800 : FontWeight.w500,
                            color: c.unread > 0 ? AppColors.found : AppColors.textSecondary)),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(cat.icon, size: 13, color: cat.color),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(c.itemTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: 12, color: cat.color, fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Expanded(
                      child: Text(c.lastMessage,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              color: c.unread > 0
                                  ? AppColors.textPrimary
                                  : AppColors.textSecondary,
                              fontWeight: c.unread > 0 ? FontWeight.w600 : FontWeight.w400)),
                    ),
                    if (c.unread > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          gradient: AppGradients.found,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text('${c.unread}',
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w800)),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
