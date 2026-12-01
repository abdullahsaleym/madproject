import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../models/models.dart';
import 'notification_service.dart';

/// Phone notifications (sound + notification tray) for new in-app
/// notifications – a match, a claim to review, an approval, a chat message.
///
/// This is free: it listens to the user's Firestore notifications while the
/// app is open or in the background and shows them locally. Notifications
/// while the app is fully closed would need a server (Cloud Functions + FCM,
/// Firebase's paid Blaze plan).
class PushService {
  PushService._();
  static final instance = PushService._();

  final _plugin = FlutterLocalNotificationsPlugin();
  StreamSubscription<List<AppNotification>>? _sub;
  bool _ready = false;

  /// Phones only (the web build shows notifications inside the app).
  bool get supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  static const _channel = AndroidNotificationDetails(
    'findback_alerts',
    'FindBack alerts',
    channelDescription: 'Matches, claims and chat messages',
    importance: Importance.high,
    priority: Priority.high,
  );

  Future<void> _init() async {
    if (_ready) return;
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(),
      ),
    );
    await _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
    _ready = true;
  }

  /// Starts showing phone notifications for the signed-in user.
  Future<void> start() async {
    if (!supported) return;
    try {
      await _init();
    } catch (e) {
      debugPrint('Notifications unavailable: $e');
      return;
    }
    await _sub?.cancel();
    Set<String>? seen; // the first snapshot is history, not news
    _sub = NotificationService.instance.mine().listen((items) {
      if (seen == null) {
        seen = {for (final n in items) n.id};
        return;
      }
      for (final n in items.where((n) => !n.read && !seen!.contains(n.id))) {
        _plugin.show(
          id: n.id.hashCode & 0x7fffffff,
          title: n.title,
          body: n.body,
          notificationDetails: const NotificationDetails(
            android: _channel,
            iOS: DarwinNotificationDetails(),
          ),
        );
      }
      seen!.addAll(items.map((n) => n.id));
    }, onError: (_) {});
  }

  Future<void> stop() async {
    await _sub?.cancel();
    _sub = null;
  }
}
