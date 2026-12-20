import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Local on-device notification manager for Saved Search matches & Favorite Price Drops.
/// Operates offline/locally without requiring Supabase or a custom server.
class FcmPushService {
  final FlutterLocalNotificationsPlugin _local = FlutterLocalNotificationsPlugin();
  bool _ready = false;
  void Function(String route)? onDeepLinkNavigate;

  FcmPushService();

  bool get isFirebaseReady => _ready;

  Future<void> initialize() async {
    if (kIsWeb) return;
    try {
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
        await androidPlugin.requestNotificationsPermission();
        await androidPlugin.createNotificationChannel(
          const AndroidNotificationChannel(
            'koryana_alerts',
            'تنبيهات السيارات والأسعار | Smart Car Alerts',
            description: 'Local alerts for favorite price drops and saved searches.',
            importance: Importance.high,
          ),
        );
      }
      _ready = true;
    } catch (_) {
      _ready = false;
    }
  }

  Future<void> showLocalAlert({
    required int id,
    required String title,
    required String body,
    String? targetType,
    String? targetId,
  }) async {
    if (kIsWeb || !_ready) return;
    try {
      await _local.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'koryana_alerts',
            'تنبيهات السيارات والأسعار | Smart Car Alerts',
            icon: 'ic_stat_notify',
            importance: Importance.high,
            priority: Priority.high,
          ),
        ),
        payload: jsonEncode({
          'targetType': targetType ?? '',
          'targetId': targetId ?? '',
        }),
      );
    } catch (_) {}
  }

  void _routeFromData(Map<String, dynamic> data) {
    final targetType = (data['targetType'] ?? '').toString();
    final targetId = (data['targetId'] ?? '').toString();
    if (onDeepLinkNavigate == null) return;
    if (targetType == 'car' && targetId.isNotEmpty) {
      onDeepLinkNavigate!('/car/$targetId');
    } else if (targetType == 'order') {
      onDeepLinkNavigate!('/requests');
    }
  }
}
