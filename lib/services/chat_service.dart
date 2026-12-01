import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/models.dart';
import 'auth_service.dart';
import 'notification_service.dart';

/// Chats (`chats/{matchId}`) unlock once ownership is verified on a match.
class ChatService {
  ChatService._();
  static final instance = ChatService._();

  final _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _col => _db.collection('chats');

  String get _uid => AuthService.instance.uid;

  Stream<List<ChatThread>> mine() => _col
      .where('participants', arrayContains: _uid)
      .snapshots()
      .map((s) => s.docs.map((d) => ChatThread.fromDoc(d, _uid)).toList()
        ..sort((a, b) => b.lastTime.compareTo(a.lastTime)));

  Stream<int> unreadTotal() => mine().map((l) => l.fold(0, (a, c) => a + c.unread));

  Future<ChatThread?> get(String chatId) async {
    final d = await _col.doc(chatId).get();
    return d.exists ? ChatThread.fromDoc(d, _uid) : null;
  }

  Stream<ChatThread?> watch(String chatId) => _col
      .doc(chatId)
      .snapshots()
      .map((d) => d.exists ? ChatThread.fromDoc(d, _uid) : null);

  /// Creates (or returns) the chat for a verified match.
  Future<ChatThread> openForMatch(Match m) async {
    final ref = _col.doc(m.matchId);
    final existing = await ref.get();
    if (!existing.exists) {
      final users = _db.collection('users');
      final owner = AppUser.fromDoc(await users.doc(m.lostReport.userId).get());
      final finder = AppUser.fromDoc(await users.doc(m.foundReport.userId).get());
      final now = Timestamp.now();
      await ref.set({
        'matchId': m.matchId,
        'participants': [owner.userId, finder.userId],
        'names': {owner.userId: owner.name, finder.userId: finder.name},
        'itemTitle': m.foundReport.title,
        'category': m.foundReport.category,
        'lastMessage': 'Ownership verified – say hi 👋',
        'lastTime': now,
        'unread': {owner.userId: 0, finder.userId: 1},
        'resolved': false,
        'createdAt': now,
      });
    }
    return ChatThread.fromDoc(await ref.get(), _uid);
  }

  Stream<List<ChatMessage>> messages(String chatId) => _col
      .doc(chatId)
      .collection('messages')
      .orderBy('time')
      .limitToLast(300)
      .snapshots()
      .map((s) => s.docs.map((d) => ChatMessage.fromDoc(d, _uid)).toList());

  Future<void> send(ChatThread thread, String text, {required String myName}) async {
    final now = Timestamp.now();
    final chat = _col.doc(thread.id);
    final batch = _db.batch()
      ..set(chat.collection('messages').doc(), {
        'senderId': _uid,
        'text': text,
        'time': now,
      })
      ..update(chat, {
        'lastMessage': text,
        'lastTime': now,
        'unread.${thread.otherUserId}': FieldValue.increment(1),
      });
    await batch.commit();

    await NotificationService.instance.send(
      thread.otherUserId,
      AppNotification(
        kind: NotificationKind.message,
        title: 'New message from $myName',
        body: text,
        time: now.toDate(),
        chatId: thread.id,
      ),
    );
  }

  Future<void> markRead(String chatId) => _col.doc(chatId).update({'unread.$_uid': 0});
}
