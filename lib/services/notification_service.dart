import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/models.dart';
import 'auth_service.dart';

/// In-app notifications stored at `users/{uid}/notifications`.
class NotificationService {
  NotificationService._();
  static final instance = NotificationService._();

  final _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _col(String uid) =>
      _db.collection('users').doc(uid).collection('notifications');

  Stream<List<AppNotification>> mine() => _col(AuthService.instance.uid)
      .orderBy('time', descending: true)
      .limit(100)
      .snapshots()
      .map((s) => s.docs.map(AppNotification.fromDoc).toList());

  Stream<int> unreadCount() => mine().map((l) => l.where((n) => !n.read).length);

  /// Sends a notification to [uid] (can be another user).
  Future<void> send(String uid, AppNotification n) async {
    if (uid.isEmpty) return;
    await _col(uid).add(n.toMap());
  }

  Future<void> markRead(String id) =>
      _col(AuthService.instance.uid).doc(id).update({'read': true});

  Future<void> markAllRead(Iterable<AppNotification> items) async {
    final batch = _db.batch();
    for (final n in items.where((n) => !n.read)) {
      batch.update(_col(AuthService.instance.uid).doc(n.id), {'read': true});
    }
    await batch.commit();
  }

  Future<void> delete(String id) => _col(AuthService.instance.uid).doc(id).delete();
}
