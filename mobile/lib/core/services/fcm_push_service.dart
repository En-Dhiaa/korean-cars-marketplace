import 'dart:convert';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../network/api_client.dart';

@pragma('vm:entry-point')
Future<void> koryanaFirebaseBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp();
  } catch (_) {}
}

class FcmPushService {
  final ApiClient _api;
  final FlutterLocalNotificationsPlugin _local = FlutterLocalNotificationsPlugin();
  bool _firebaseReady = false;
  String? _currentToken;
  void Function(String route)? onDeepLinkNavigate;

  FcmPushService(this._api);

  bool get isFirebaseReady => _firebaseReady;
  String? get currentToken => _currentToken;

  static const List<AndroidNotificationChannel> _channels = [
    AndroidNotificationChannel(
      'koryana_orders',
      'تحديثات طلبات الاستيراد | Order Updates',
      description: 'Saudi vehicle import stages, quotes, and shipping milestones.',
      importance: Importance.high,
    ),
    AndroidNotificationChannel(
      'koryana_chat',
      'رسائل مستشاري الاستيراد | Advisor Chat',
      description: 'Direct messages from Koryana import advisors.',
      importance: Importance.high,
    ),
    AndroidNotificationChannel(
      'koryana_alerts',
      'تنبيهات السيارات والأسعار | Smart Car Alerts',
      description: 'Saved search matches and favorite price drops.',
      importance: Importance.defaultImportance,
    ),
    AndroidNotificationChannel(
      'koryana_promos',
      'العروض المميزة | Special Promotions',
      description: 'Opt-in featured Korean & Saudi showroom offers.',
      importance: Importance.defaultImportance,
    ),
  ];

  Future<void> initialize() async {
    if (kIsWeb) return;

    await _initLocalNotifications();

    try {
      await Firebase.initializeApp();
      _firebaseReady = true;
    } catch (_) {
      // Honest state: google-services.json has not been added yet; never crash or fake FCM.
      _firebaseReady = false;
      return;
    }

    FirebaseMessaging.onBackgroundMessage(koryanaFirebaseBackgroundHandler);

    final messaging = FirebaseMessaging.instance;
    await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    _currentToken = await messaging.getToken();
    await syncDeviceTokenWithSupabase();

    messaging.onTokenRefresh.listen((newToken) {
      _currentToken = newToken;
      syncDeviceTokenWithSupabase();
    });

    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);
    FirebaseMessaging.onMessageOpenedApp.listen((msg) => _routeFromData(msg.data));

    final initialMsg = await messaging.getInitialMessage();
    if (initialMsg != null) {
      _routeFromData(initialMsg.data);
    }
  }

  Future<void> syncDeviceTokenWithSupabase() async {
    if (!_api.isInitialized || _currentToken == null || _currentToken!.isEmpty) return;
    final user = _api.client.auth.currentUser;
    if (user == null) return;

    try {
      final platform = defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android';
      await _api.client.from('user_device_tokens').upsert(
        {
          'user_id': user.id,
          'token': _currentToken!,
          'platform': platform,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        },
        onConflict: 'token',
      );
    } catch (_) {}
  }

  Future<void> removeDeviceTokenOnLogout() async {
    if (!_api.isInitialized || _currentToken == null || _currentToken!.isEmpty) return;
    final user = _api.client.auth.currentUser;
    if (user == null) return;
    try {
      await _api.client
          .from('user_device_tokens')
          .delete()
          .eq('user_id', user.id)
          .eq('token', _currentToken!);
    } catch (_) {}
  }

  Future<void> _initLocalNotifications() async {
    const androidInit = AndroidInitializationSettings('ic_stat_notify');
    const iosInit = DarwinInitializationSettings();
    await _local.initialize(
      settings: const InitializationSettings(android: androidInit, iOS: iosInit),
      onDidReceiveNotificationResponse: (resp) {
        if (resp.payload != null && resp.payload!.isNotEmpty) {
          try {
            final data = Map<String, dynamic>.from(jsonDecode(resp.payload!) as Map);
            _routeFromData(data);
          } catch (_) {}
        }
      },
    );

    final androidPlugin =
        _local.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin != null) {
      for (final ch in _channels) {
        await androidPlugin.createNotificationChannel(ch);
      }
    }
  }

  Future<void> _handleForegroundMessage(RemoteMessage msg) async {
    final notif = msg.notification;
    if (notif == null) return;
    final category = (msg.data['category'] ?? 'Orders').toString();
    final channelId = category == 'Chat'
        ? 'koryana_chat'
        : category == 'Promotions'
            ? 'koryana_promos'
            : category == 'Orders'
                ? 'koryana_orders'
                : 'koryana_alerts';

    await _local.show(
      id: msg.hashCode,
      title: notif.title,
      body: notif.body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          channelId,
          channelId,
          icon: 'ic_stat_notify',
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
      payload: jsonEncode(msg.data),
    );
  }

  void _routeFromData(Map<String, dynamic> data) {
    final targetType = (data['targetType'] ?? '').toString();
    final targetId = (data['targetId'] ?? '').toString();
    if (onDeepLinkNavigate == null) return;

    if (targetType == 'car' && targetId.isNotEmpty) {
      onDeepLinkNavigate!('/car/$targetId');
    } else if (targetType == 'chat' && targetId.isNotEmpty) {
      onDeepLinkNavigate!('/chat/$targetId');
    } else if (targetType == 'order') {
      onDeepLinkNavigate!('/requests');
    } else if (targetType == 'showroom') {
      onDeepLinkNavigate!('/showroom');
    }
  }
}
