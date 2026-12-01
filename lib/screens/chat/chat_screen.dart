import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../../services/auth_service.dart';
import '../../services/chat_service.dart';
import '../../services/match_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';

class ChatScreen extends StatefulWidget {
  final ChatThread thread;
  const ChatScreen({super.key, required this.thread});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _chats = ChatService.instance;
  late final Stream<List<ChatMessage>> _messages = _chats.messages(widget.thread.id);
  late final Stream<ChatThread?> _threadStream = _chats.watch(widget.thread.id);
  String _myName = 'FindBack user';
  int _lastCount = 0;

  @override
  void initState() {
    super.initState();
    _input.addListener(() => setState(() {}));
    _chats.markRead(widget.thread.id).ignore();
    AuthService.instance.loadCurrentUser().then((u) => _myName = u.name).ignore();
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send([String? preset]) async {
    final text = (preset ?? _input.text).trim();
    if (text.isEmpty) return;
    _input.clear();
    try {
      await _chats.send(widget.thread, text, myName: _myName);
    } catch (e) {
      if (mounted) {
        showSnack(context, friendlyError(e), icon: Icons.error_rounded, color: AppColors.lost);
      }
    }
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      }
    });
  }

  Future<void> _markReturned() async {
    try {
      await MatchService.instance.resolve(widget.thread.id);
      if (mounted) showSnack(context, 'Item marked as returned. 🎉');
    } catch (e) {
      if (mounted) {
        showSnack(context, friendlyError(e), icon: Icons.error_rounded, color: AppColors.lost);
      }
    }
  }

  void _attach() {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              for (final a in const [
                (Icons.photo_rounded, AppColors.accent, 'Photo'),
                (Icons.photo_camera_rounded, AppColors.sky, 'Camera'),
                (Icons.location_on_rounded, AppColors.lost, 'Meet-up spot'),
                (Icons.event_available_rounded, AppColors.found, 'Schedule'),
              ])
                InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () {
                    Navigator.pop(ctx);
                    if (a.$3 == 'Meet-up spot') {
                      _pickMeetup();
                    } else {
                      showSnack(context, '${a.$3} sharing coming soon.',
                          icon: a.$1, color: a.$2);
                    }
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(6),
                    child: Column(
                      children: [
                        IconBox(a.$1, color: a.$2, size: 54, filled: true),
                        const SizedBox(height: 8),
                        Text(a.$3,
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _pickMeetup() {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final p in popularPlaces)
              ListTile(
                leading: const Icon(Icons.location_on_rounded, color: AppColors.lost),
                title: Text(p),
                onTap: () {
                  Navigator.pop(ctx);
                  _send('📍 Let’s meet at: $p');
                },
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<ChatThread?>(
      stream: _threadStream,
      initialData: widget.thread,
      builder: (context, snap) => _build(context, snap.data ?? widget.thread),
    );
  }

  Widget _build(BuildContext context, ChatThread t) {
    final cat = categoryByName(t.category);
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        backgroundColor: Colors.white,
        title: Row(
          children: [
            Avatar(t.otherUserName, radius: 19, online: t.online),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t.otherUserName,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                  Text('Last message ${timeAgo(t.lastTime)}',
                      style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary)),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.call_rounded, color: AppColors.found),
            onPressed: () => showSnack(context, 'Calling is disabled – keep it in-app for safety.',
                icon: Icons.shield_rounded, color: AppColors.warning),
          ),
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'flag') showFlagSheet(context, userId: t.otherUserId);
              if (v == 'resolve') _markReturned();
            },
            itemBuilder: (_) => [
              if (!t.resolved)
                const PopupMenuItem(
                    value: 'resolve',
                    child: ListTile(
                        leading: Icon(Icons.celebration_rounded, color: AppColors.found),
                        title: Text('Mark item as returned'))),
              const PopupMenuItem(
                  value: 'flag',
                  child: ListTile(
                      leading: Icon(Icons.flag_rounded, color: AppColors.danger),
                      title: Text('Report user'))),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [
                  cat.color.withValues(alpha: 0.10),
                  AppColors.found.withValues(alpha: 0.10),
                ]),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      gradient: AppGradients.of(cat.color),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(cat.icon, color: Colors.white, size: 22),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(t.itemTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w800)),
                        const Row(
                          children: [
                            Icon(Icons.verified_rounded, color: AppColors.found, size: 13),
                            SizedBox(width: 3),
                            Text('Ownership verified',
                                style: TextStyle(
                                    fontSize: 11.5,
                                    color: AppColors.found,
                                    fontWeight: FontWeight.w700)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (t.resolved)
                    const Pill('Returned 🎉', color: AppColors.teal)
                  else
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.found,
                        minimumSize: const Size(0, 36),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        textStyle:
                            const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
                      ),
                      onPressed: _markReturned,
                      child: const Text('Returned'),
                    ),
                ],
              ),
            ),
          ),
          Expanded(
            child: StreamBuilder<List<ChatMessage>>(
              stream: _messages,
              builder: (context, snap) {
                final messages = snap.data ?? const <ChatMessage>[];
                if (messages.length != _lastCount) {
                  if (_lastCount != 0) _chats.markRead(t.id).ignore();
                  _lastCount = messages.length;
                  _scrollToEnd();
                }
                return ListView.builder(
                  controller: _scroll,
                  padding: const EdgeInsets.all(16),
                  itemCount: messages.length + 1,
                  itemBuilder: (_, i) {
                    if (i == 0) {
                      return const Padding(
                        padding: EdgeInsets.only(bottom: 12),
                        child: Center(
                          child: Pill('🔒 Meet in a public place on campus',
                              color: AppColors.warning),
                        ),
                      );
                    }
                    return _Bubble(message: messages[i - 1]);
                  },
                );
              },
            ),
          ),
          SizedBox(
            height: 42,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                for (final q in const [
                  ('Where can we meet?', AppColors.sky),
                  ('I’m on my way 🚶', AppColors.lost),
                  ('Got it, thank you! 🙏', AppColors.found),
                  ('Can you send a photo?', AppColors.ai),
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 8, bottom: 4),
                    child: ActionChip(
                      label: Text(q.$1,
                          style: TextStyle(color: q.$2, fontWeight: FontWeight.w700)),
                      backgroundColor: q.$2.withValues(alpha: 0.08),
                      side: BorderSide(color: q.$2.withValues(alpha: 0.3)),
                      onPressed: () => _send(q.$1),
                    ),
                  ),
              ],
            ),
          ),
          Container(
            color: Colors.white,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 12, 8),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: _attach,
                      icon: const Icon(Icons.add_circle_rounded,
                          color: AppColors.primary, size: 30),
                    ),
                    Expanded(
                      child: TextField(
                        controller: _input,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _send(),
                        decoration: InputDecoration(
                          hintText: 'Type a message…',
                          fillColor: AppColors.bg,
                          contentPadding:
                              const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24),
                            borderSide: BorderSide.none,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24),
                            borderSide: BorderSide.none,
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24),
                            borderSide: const BorderSide(color: AppColors.primary),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      decoration: BoxDecoration(
                        gradient: _input.text.trim().isEmpty ? null : AppGradients.brand,
                        color: _input.text.trim().isEmpty ? AppColors.border : null,
                        shape: BoxShape.circle,
                      ),
                      child: IconButton(
                        onPressed: _send,
                        icon: const Icon(Icons.send_rounded, color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  final ChatMessage message;
  const _Bubble({required this.message});

  @override
  Widget build(BuildContext context) {
    final mine = message.mine;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.75),
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
        decoration: BoxDecoration(
          gradient: mine ? AppGradients.brand : null,
          color: mine ? null : Colors.white,
          boxShadow: AppShadows.soft(mine ? AppColors.ai : AppColors.primary),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(20),
            topRight: const Radius.circular(20),
            bottomLeft: Radius.circular(mine ? 20 : 6),
            bottomRight: Radius.circular(mine ? 6 : 20),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(message.text,
                style: TextStyle(
                    color: mine ? Colors.white : AppColors.textPrimary, height: 1.35)),
            const SizedBox(height: 4),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(formatTime(message.time),
                    style: TextStyle(
                        fontSize: 10, color: mine ? Colors.white70 : AppColors.textSecondary)),
                if (mine) ...[
                  const SizedBox(width: 4),
                  const Icon(Icons.done_all_rounded, size: 13, color: Color(0xFFFFE27A)),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
