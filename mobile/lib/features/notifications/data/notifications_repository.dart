import '../../../../core/network/api_client.dart';

class UserNotificationItem {
  final String id;
  final String category;
  final String titleAr;
  final String titleEn;
  final String bodyAr;
  final String bodyEn;
  final String? targetType;
  final String? targetId;
  final bool isRead;
  final bool fcmDelivered;
  final String createdAt;

  const UserNotificationItem({
    required this.id,
    required this.category,
    required this.titleAr,
    required this.titleEn,
    required this.bodyAr,
    required this.bodyEn,
    this.targetType,
    this.targetId,
    required this.isRead,
    required this.fcmDelivered,
    required this.createdAt,
  });

  factory UserNotificationItem.fromMap(Map<String, dynamic> m) => UserNotificationItem(
        id: (m['id'] ?? '').toString(),
        category: (m['category'] ?? 'Orders').toString(),
        titleAr: (m['title_ar'] ?? '').toString(),
        titleEn: (m['title_en'] ?? '').toString(),
        bodyAr: (m['body_ar'] ?? '').toString(),
        bodyEn: (m['body_en'] ?? '').toString(),
        targetType: m['target_type']?.toString(),
        targetId: m['target_id']?.toString(),
        isRead: m['is_read'] == true,
        fcmDelivered: m['fcm_delivered'] == true,
        createdAt: (m['created_at'] ?? '').toString(),
      );
}

class NotificationPrefsModel {
  final bool newCars;
  final bool priceDrop;
  final bool favorites;
  final bool orders;
  final bool chat;
  final bool promotions;

  const NotificationPrefsModel({
    this.newCars = true,
    this.priceDrop = true,
    this.favorites = true,
    this.orders = true,
    this.chat = true,
    this.promotions = false,
  });

  factory NotificationPrefsModel.fromMap(Map<String, dynamic>? m) {
    if (m == null) return const NotificationPrefsModel();
    return NotificationPrefsModel(
      newCars: m['new_cars'] != false,
      priceDrop: m['price_drop'] != false,
      favorites: m['favorites'] != false,
      orders: m['orders'] != false,
      chat: m['chat'] != false,
      promotions: m['promotions'] == true,
    );
  }
}

class NotificationsRepository {
  final ApiClient _api;
  NotificationsRepository(this._api);

  Future<List<UserNotificationItem>> fetchNotifications() async {
    final uid = _api.isInitialized ? _api.client.auth.currentUser?.id : null;
    if (uid == null) return const [];
    try {
      final rows = await _api.client
          .from('user_notifications')
          .select()
          .eq('user_id', uid)
          .order('created_at', ascending: false)
          .limit(60);
      return rows.map<UserNotificationItem>((r) => UserNotificationItem.fromMap(r)).toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> markAllRead() async {
    final uid = _api.isInitialized ? _api.client.auth.currentUser?.id : null;
    if (uid == null) return;
    try {
      await _api.client
          .from('user_notifications')
          .update({
            'is_read': true,
            'read_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('user_id', uid)
          .eq('is_read', false);
    } catch (_) {}
  }

  Future<void> markSingleRead(String id) async {
    if (!_api.isInitialized) return;
    try {
      await _api.client
          .from('user_notifications')
          .update({
            'is_read': true,
            'read_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', id);
    } catch (_) {}
  }

  Future<NotificationPrefsModel> fetchPreferences() async {
    final uid = _api.isInitialized ? _api.client.auth.currentUser?.id : null;
    if (uid == null) return const NotificationPrefsModel();
    try {
      final row = await _api.client
          .from('notification_preferences')
          .select()
          .eq('user_id', uid)
          .maybeSingle();
      return NotificationPrefsModel.fromMap(row);
    } catch (_) {
      return const NotificationPrefsModel();
    }
  }

  Future<void> savePreferences(NotificationPrefsModel p) async {
    final uid = _api.isInitialized ? _api.client.auth.currentUser?.id : null;
    if (uid == null) return;
    await _api.client.from('notification_preferences').upsert({
      'user_id': uid,
      'new_cars': p.newCars,
      'price_drop': p.priceDrop,
      'favorites': p.favorites,
      'orders': p.orders,
      'chat': p.chat,
      'promotions': p.promotions,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    });
  }
}
