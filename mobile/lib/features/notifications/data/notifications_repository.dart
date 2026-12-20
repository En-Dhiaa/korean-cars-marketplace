import '../../../../core/storage/secure_storage_service.dart';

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
        category: (m['category'] ?? 'PriceDrop').toString(),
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

  Map<String, dynamic> toMap() => {
        'id': id,
        'category': category,
        'title_ar': titleAr,
        'title_en': titleEn,
        'body_ar': bodyAr,
        'body_en': bodyEn,
        'target_type': targetType,
        'target_id': targetId,
        'is_read': isRead,
        'fcm_delivered': fcmDelivered,
        'created_at': createdAt,
      };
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

  Map<String, dynamic> toMap() => {
        'new_cars': newCars,
        'price_drop': priceDrop,
        'favorites': favorites,
        'orders': orders,
        'chat': chat,
        'promotions': promotions,
      };
}

/// 100% Local On-Device Notifications Inbox & Alert Preferences.
class NotificationsRepository {
  final SecureStorageService _storage;
  NotificationsRepository(this._storage);

  Future<List<UserNotificationItem>> fetchNotifications() async =>
      _storage.loadNotificationsJson().map(UserNotificationItem.fromMap).toList();

  Future<void> addLocalNotification(UserNotificationItem item) async {
    final rows = _storage.loadNotificationsJson();
    rows.insert(0, item.toMap());
    if (rows.length > 80) rows.removeRange(80, rows.length);
    await _storage.saveNotificationsJson(rows);
  }

  Future<void> markAllRead() async {
    final rows = _storage.loadNotificationsJson();
    for (final r in rows) {
      r['is_read'] = true;
    }
    await _storage.saveNotificationsJson(rows);
  }

  Future<void> markSingleRead(String id) async {
    final rows = _storage.loadNotificationsJson();
    for (final r in rows) {
      if (r['id']?.toString() == id) r['is_read'] = true;
    }
    await _storage.saveNotificationsJson(rows);
  }

  Future<NotificationPrefsModel> fetchPreferences() async =>
      NotificationPrefsModel.fromMap(_storage.loadNotificationPrefsJson());

  Future<void> savePreferences(NotificationPrefsModel p) =>
      _storage.saveNotificationPrefsJson(p.toMap());
}
