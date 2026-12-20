import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/models/admin_models.dart';

class AdminSupabaseRepository {
  SupabaseClient get _db => Supabase.instance.client;

  // ---------------------------------------------------------------------------
  // AUTH & ROLE VERIFICATION
  // ---------------------------------------------------------------------------

  Future<AdminUserProfile> signInWithEmail(String email, String password) async {
    final res = await _db.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
    if (res.user == null) {
      throw Exception('Invalid credentials');
    }
    final profile = await fetchCurrentAdminProfile();
    if (!profile.isStaffOrAdmin) {
      await _db.auth.signOut();
      throw Exception('Access denied: Staff or Admin role in user_roles is required.');
    }
    return profile;
  }

  Future<void> signInWithGoogleOAuth() async {
    await _db.auth.signInWithOAuth(OAuthProvider.google);
  }

  Future<void> signOut() async {
    await _db.auth.signOut();
  }

  Future<AdminUserProfile> fetchCurrentAdminProfile() async {
    final user = _db.auth.currentUser;
    if (user == null) throw Exception('Not authenticated');

    final profileRow = await _db
        .from('profiles')
        .select()
        .eq('id', user.id)
        .maybeSingle();

    final roleRow = await _db
        .from('user_roles')
        .select('role')
        .eq('user_id', user.id)
        .maybeSingle();

    final role = (roleRow?['role'] ?? 'customer').toString();
    if (profileRow == null) {
      return AdminUserProfile(
        id: user.id,
        fullName: user.email?.split('@').first ?? 'Admin',
        email: user.email ?? '',
        phoneNumber: '',
        authProvider: 'email',
        role: role,
        preferredLanguage: 'ar',
        isActive: true,
        createdAt: DateTime.now(),
      );
    }
    return AdminUserProfile.fromMap(profileRow, roleOverride: role);
  }

  // ---------------------------------------------------------------------------
  // 1. DASHBOARD ANALYTICS
  // ---------------------------------------------------------------------------

  Future<DashboardStats> fetchDashboardStats() async {
    final todayUtc = DateTime.now().toUtc();
    final startOfDay = DateTime.utc(todayUtc.year, todayUtc.month, todayUtc.day).toIso8601String();

    final usersCount = await _db.from('profiles').count(CountOption.exact);
    final curatedCount = await _db.from('car_curations').count(CountOption.exact);
    final showroomCount = await _db.from('showroom_cars').count(CountOption.exact);
    final favCount = await _db.from('favorites').count(CountOption.exact);
    final savedSearchCount = await _db.from('saved_searches').count(CountOption.exact);
    final ordersCount = await _db.from('car_requests').count(CountOption.exact);
    final newOrdersCount = await _db
        .from('car_requests')
        .count(CountOption.exact)
        .eq('status', 'new');
    final activeChatsCount = await _db
        .from('chat_conversations')
        .count(CountOption.exact)
        .eq('is_closed', false);
    final reqToday = await _db
        .from('provider_quota_logs')
        .count(CountOption.exact)
        .gte('created_at', startOfDay);

    final lastLog = await _db
        .from('provider_quota_logs')
        .select('rate_limit_remaining')
        .order('created_at', ascending: false)
        .limit(1)
        .maybeSingle();

    return DashboardStats(
      totalUsers: usersCount,
      curatedCars: curatedCount,
      showroomCars: showroomCount,
      totalFavorites: favCount,
      savedSearches: savedSearchCount,
      totalOrders: ordersCount,
      newOrders: newOrdersCount,
      activeChats: activeChatsCount,
      requestsToday: reqToday,
      remainingQuota: lastLog?['rate_limit_remaining'] as int?,
    );
  }

  Future<List<Map<String, dynamic>>> fetchAuditLogs({int limit = 30}) async {
    final rows = await _db
        .from('audit_logs')
        .select()
        .order('created_at', ascending: false)
        .limit(limit);
    return List<Map<String, dynamic>>.from(rows);
  }

  // ---------------------------------------------------------------------------
  // 2. USER MANAGEMENT
  // ---------------------------------------------------------------------------

  Future<List<AdminUserProfile>> fetchUsers({String search = ''}) async {
    final profiles = await _db
        .from('profiles')
        .select()
        .order('created_at', ascending: false)
        .limit(200);
    final roles = await _db.from('user_roles').select('user_id, role');
    final roleMap = <String, String>{
      for (final r in roles) r['user_id'].toString(): r['role'].toString(),
    };

    final list = <AdminUserProfile>[];
    for (final p in profiles) {
      final u = AdminUserProfile.fromMap(
        p,
        roleOverride: roleMap[p['id'].toString()] ?? 'customer',
      );
      if (search.trim().isNotEmpty) {
        final q = search.trim().toLowerCase();
        if (!u.fullName.toLowerCase().contains(q) &&
            !u.email.toLowerCase().contains(q) &&
            !u.phoneNumber.toLowerCase().contains(q)) {
          continue;
        }
      }
      list.add(u);
    }
    return list;
  }

  Future<void> updateUserRole(String userId, String newRole) async {
    await _db.from('user_roles').upsert({
      'user_id': userId,
      'role': newRole,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
      'updated_by': _db.auth.currentUser?.id,
    });
    await _logAudit('UpdateUserRole', 'user_roles', userId, 'Role set to $newRole');
  }

  Future<void> toggleUserActive(String userId, bool isActive) async {
    await _db.from('profiles').update({'is_active': isActive}).eq('id', userId);
    await _logAudit('ToggleUserActive', 'profiles', userId, 'is_active=$isActive');
  }

  // ---------------------------------------------------------------------------
  // 3 & 4. ENCAR VEHICLES & FEATURED CURATIONS
  // ---------------------------------------------------------------------------

  Future<Map<String, dynamic>> searchEncarCatalog({
    String q = '',
    String manufacturer = '',
    int page = 0,
    int count = 24,
  }) async {
    final res = await _db.functions.invoke(
      'encar-catalog',
      body: {
        'action': 'search',
        if (q.trim().isNotEmpty) 'q': q.trim(),
        if (manufacturer.trim().isNotEmpty) 'manufacturer': manufacturer.trim(),
        'page': page,
        'count': count,
        'includeHidden': true,
      },
    );
    final payload = Map<String, dynamic>.from(res.data as Map);
    if (payload['success'] != true) {
      throw Exception(payload['message'] ?? 'ENCAR search failed');
    }
    return Map<String, dynamic>.from(payload['data'] as Map);
  }

  Future<List<Map<String, dynamic>>> fetchCuratedVehicles() async {
    final rows = await _db
        .from('car_curations')
        .select()
        .order('is_featured', ascending: false)
        .order('display_order', ascending: true)
        .order('view_count', ascending: false)
        .limit(150);
    return List<Map<String, dynamic>>.from(rows);
  }

  Future<void> upsertCarCuration({
    required String externalCarId,
    String provider = 'EncarApi',
    required bool isFeatured,
    required bool isSuggested,
    required bool isHidden,
    int displayOrder = 0,
    String? customNote,
    String? cachedTitle,
    String? cachedBrand,
    int? cachedYear,
    int? cachedPriceKrw,
    String? cachedThumbnailUrl,
  }) async {
    await _db.from('car_curations').upsert(
      {
        'external_car_id': externalCarId,
        'provider': provider,
        'is_featured': isFeatured,
        'is_suggested': isSuggested,
        'is_hidden': isHidden,
        'display_order': displayOrder,
        'custom_note': ?customNote,
        'cached_title': ?cachedTitle,
        'cached_brand': ?cachedBrand,
        'cached_year': ?cachedYear,
        'cached_price_krw': ?cachedPriceKrw,
        'cached_thumbnail_url': ?cachedThumbnailUrl,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      onConflict: 'provider,external_car_id',
    );
  }

  // ---------------------------------------------------------------------------
  // 5. LOCAL SAUDI SHOWROOM + STORAGE UPLOAD
  // ---------------------------------------------------------------------------

  Future<List<ShowroomVehicle>> fetchShowroomVehicles() async {
    final rows = await _db
        .from('showroom_cars')
        .select()
        .order('is_featured', ascending: false)
        .order('created_at', ascending: false);
    return rows.map<ShowroomVehicle>((r) => ShowroomVehicle.fromMap(r)).toList();
  }

  Future<String> uploadStorageFile({
    required String bucket,
    required String fileName,
    required Uint8List bytes,
    required String contentType,
  }) async {
    final uid = _db.auth.currentUser?.id ?? 'staff';
    final safeName = fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final path = '$uid/${DateTime.now().millisecondsSinceEpoch}_$safeName';
    await _db.storage.from(bucket).uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: contentType, upsert: true),
        );
    return _db.storage.from(bucket).getPublicUrl(path);
  }

  Future<void> saveShowroomVehicle(Map<String, dynamic> payload, {String? id}) async {
    payload['updated_at'] = DateTime.now().toUtc().toIso8601String();
    if (id == null || id.isEmpty) {
      await _db.from('showroom_cars').insert(payload);
      await _logAudit('CreateShowroomCar', 'showroom_cars', null, payload['title_ar']?.toString());
    } else {
      await _db.from('showroom_cars').update(payload).eq('id', id);
      await _logAudit('UpdateShowroomCar', 'showroom_cars', id, payload['title_ar']?.toString());
    }
  }

  Future<void> deleteShowroomVehicle(String id) async {
    await _db.from('showroom_cars').delete().eq('id', id);
    await _logAudit('DeleteShowroomCar', 'showroom_cars', id, null);
  }

  // ---------------------------------------------------------------------------
  // 6 & 7. SAVED SEARCHES & FAVORITES ANALYTICS
  // ---------------------------------------------------------------------------

  Future<List<Map<String, dynamic>>> fetchSavedSearches() async {
    final rows = await _db
        .from('saved_searches')
        .select()
        .order('created_at', ascending: false)
        .limit(150);
    return List<Map<String, dynamic>>.from(rows);
  }

  Future<List<Map<String, dynamic>>> fetchFavoritesAnalytics() async {
    final rows = await _db
        .from('favorites')
        .select()
        .order('created_at', ascending: false)
        .limit(500);

    final grouped = <String, Map<String, dynamic>>{};
    for (final r in rows) {
      final cid = (r['external_car_id'] ?? '').toString();
      if (cid.isEmpty) continue;
      final existing = grouped[cid];
      if (existing == null) {
        grouped[cid] = {
          'external_car_id': cid,
          'title': r['title'] ?? '',
          'brand': r['brand'] ?? '',
          'year': r['year'],
          'price_sar': r['price_sar'],
          'thumbnail_url': r['thumbnail_url'],
          'count': 1,
        };
      } else {
        existing['count'] = (existing['count'] as int) + 1;
      }
    }
    final list = grouped.values.toList()
      ..sort((a, b) => (b['count'] as int).compareTo(a['count'] as int));
    return list;
  }

  // ---------------------------------------------------------------------------
  // 8 & 9. ORDERS & 10-STAGE SAUDI IMPORT TRACKING
  // ---------------------------------------------------------------------------

  Future<List<OrderRecord>> fetchOrders({String? statusFilter}) async {
    var query = _db.from('car_requests').select();
    if (statusFilter != null && statusFilter.isNotEmpty) {
      query = query.eq('status', statusFilter);
    }
    final rows = await query.order('created_at', ascending: false).limit(200);
    return rows.map<OrderRecord>((r) => OrderRecord.fromMap(r)).toList();
  }

  Future<List<OrderTrackingStep>> fetchOrderTimeline(String requestId) async {
    final rows = await _db
        .from('order_tracking_events')
        .select()
        .eq('car_request_id', requestId)
        .order('created_at', ascending: true);
    return rows.map<OrderTrackingStep>((r) => OrderTrackingStep.fromMap(r)).toList();
  }

  Future<void> advanceOrderStage({
    required OrderRecord order,
    required String newStage,
    required String note,
    double? quotedPriceSar,
    String? documentTitle,
    String? documentUrl,
    required String staffName,
    required String stageLabelAr,
    required String stageLabelEn,
  }) async {
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final updates = <String, dynamic>{
      'status': newStage,
      'admin_note': note,
      'updated_at': nowIso,
      'assigned_staff_id': _db.auth.currentUser?.id,
    };
    if (quotedPriceSar != null) {
      updates['quoted_price_sar'] = quotedPriceSar;
    }

    await _db.from('car_requests').update(updates).eq('id', order.id);

    await _db.from('order_tracking_events').insert({
      'car_request_id': order.id,
      'stage': newStage,
      'note': note,
      if (documentTitle != null && documentTitle.isNotEmpty) 'document_title': documentTitle,
      if (documentUrl != null && documentUrl.isNotEmpty) 'document_url': documentUrl,
      'updated_by_id': _db.auth.currentUser?.id,
      'updated_by_name': staffName,
    });

    await _logAudit(
      'UpdateOrderStage',
      'car_requests',
      order.id,
      'Stage=$newStage Quoted=${quotedPriceSar ?? order.quotedPriceSar ?? ''}',
    );

    // Dispatch real FCM push notification to customer via privileged Edge Function
    try {
      await _db.functions.invoke(
        'push-dispatch',
        body: {
          'action': 'notify-user',
          'userId': order.userId,
          'category': 'Orders',
          'titleAr': 'تحديث حالة طلبك: $stageLabelAr',
          'titleEn': 'Order Status Update: $stageLabelEn',
          'bodyAr': '${order.carTitle} — $note',
          'bodyEn': '${order.carTitle} — $note',
          'targetType': 'order',
          'targetId': order.id,
        },
      );
    } catch (_) {}
  }

  // ---------------------------------------------------------------------------
  // 10. CUSTOMER REALTIME CHAT
  // ---------------------------------------------------------------------------

  Future<List<Map<String, dynamic>>> fetchConversations() async {
    final rows = await _db
        .from('chat_conversations')
        .select()
        .order('last_message_at', ascending: false)
        .limit(100);
    return List<Map<String, dynamic>>.from(rows);
  }

  Stream<List<Map<String, dynamic>>> watchMessages(String conversationId) {
    return _db
        .from('chat_messages')
        .stream(primaryKey: ['id'])
        .eq('conversation_id', conversationId)
        .order('created_at', ascending: true);
  }

  Future<void> markConversationRead(String conversationId) async {
    await _db.rpc('mark_conversation_read', params: {'p_conversation_id': conversationId});
  }

  Future<void> assignConversationToSelf(String conversationId) async {
    await _db
        .from('chat_conversations')
        .update({'assigned_staff_id': _db.auth.currentUser?.id})
        .eq('id', conversationId);
  }

  Future<void> sendStaffChatMessage({
    required String conversationId,
    required String customerId,
    required String senderRole,
    required String content,
    String? imageUrl,
  }) async {
    final uid = _db.auth.currentUser!.id;
    await _db.from('chat_messages').insert({
      'conversation_id': conversationId,
      'sender_id': uid,
      'sender_role': senderRole == 'admin' ? 'admin' : 'staff',
      'message_type': imageUrl != null && imageUrl.isNotEmpty ? 'image' : 'text',
      'content': content.trim(),
      if (imageUrl != null && imageUrl.isNotEmpty) 'image_url': imageUrl,
    });

    try {
      await _db.functions.invoke(
        'push-dispatch',
        body: {
          'action': 'notify-user',
          'userId': customerId,
          'category': 'Chat',
          'titleAr': 'رسالة جديدة من فريق كوريانا',
          'titleEn': 'New message from Koryana Support',
          'bodyAr': content.trim().isEmpty ? '📷 صورة مرفقة' : content.trim(),
          'bodyEn': content.trim().isEmpty ? '📷 Photo attachment' : content.trim(),
          'targetType': 'chat',
          'targetId': conversationId,
        },
      );
    } catch (_) {}
  }

  // ---------------------------------------------------------------------------
  // 11. PUSH NOTIFICATIONS BROADCAST & LOGS
  // ---------------------------------------------------------------------------

  Future<Map<String, dynamic>> fetchNotificationStats() async {
    final tokens = await _db.from('user_device_tokens').count(CountOption.exact);
    final optedIn = await _db
        .from('notification_preferences')
        .count(CountOption.exact)
        .eq('promotions', true);
    final recent = await _db
        .from('user_notifications')
        .select()
        .order('created_at', ascending: false)
        .limit(40);
    return {
      'registeredTokens': tokens,
      'optedInPromotions': optedIn,
      'recentNotifications': List<Map<String, dynamic>>.from(recent),
    };
  }

  Future<Map<String, dynamic>> broadcastPromotion({
    required String titleAr,
    required String titleEn,
    required String bodyAr,
    required String bodyEn,
  }) async {
    final res = await _db.functions.invoke(
      'push-dispatch',
      body: {
        'action': 'broadcast-promotion',
        'titleAr': titleAr,
        'titleEn': titleEn,
        'bodyAr': bodyAr,
        'bodyEn': bodyEn,
      },
    );
    final payload = Map<String, dynamic>.from(res.data as Map);
    if (payload['success'] != true) {
      throw Exception(payload['message'] ?? 'Broadcast failed');
    }
    return Map<String, dynamic>.from(payload['data'] as Map);
  }

  // ---------------------------------------------------------------------------
  // 12, 13 & 16. APP SETTINGS, SAUDI IMPORT RULES & EXCHANGE RATE
  // ---------------------------------------------------------------------------

  Future<Map<String, String>> fetchSettingsMap() async {
    final rows = await _db.from('app_settings').select('key, value');
    return {
      for (final r in rows) r['key'].toString(): (r['value'] ?? '').toString(),
    };
  }

  Future<void> saveSettings(Map<String, String> updates) async {
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final uid = _db.auth.currentUser?.id;
    final rows = updates.entries
        .map(
          (e) => {
            'key': e.key,
            'value': e.value,
            'updated_at': nowIso,
            'updated_by': uid,
          },
        )
        .toList();
    await _db.from('app_settings').upsert(rows, onConflict: 'key');
    await _logAudit('UpdateAppSettings', 'app_settings', null, updates.keys.join(', '));
  }

  Future<Map<String, dynamic>> syncLiveExchangeRate() async {
    final res = await _db.functions.invoke(
      'encar-catalog',
      body: {'action': 'sync-fx'},
    );
    final payload = Map<String, dynamic>.from(res.data as Map);
    if (payload['success'] != true) {
      throw Exception(payload['message'] ?? 'Exchange rate sync failed');
    }
    return Map<String, dynamic>.from(payload['data'] as Map);
  }

  Future<Map<String, dynamic>> previewSaudiImportCost({
    required double priceSar,
    required String bodyType,
  }) async {
    final res = await _db.functions.invoke(
      'encar-catalog',
      body: {
        'action': 'calculate-import',
        'priceSar': priceSar,
        'bodyType': bodyType,
      },
    );
    final payload = Map<String, dynamic>.from(res.data as Map);
    return Map<String, dynamic>.from((payload['data'] ?? const {}) as Map);
  }

  // ---------------------------------------------------------------------------
  // 14 & 15. API DIAGNOSTICS & API USAGE MONITORING
  // ---------------------------------------------------------------------------

  Future<Map<String, dynamic>> fetchDiagnostics() async {
    final res = await _db.functions.invoke(
      'encar-catalog',
      body: {'action': 'diagnostics'},
    );
    final payload = Map<String, dynamic>.from(res.data as Map);
    if (payload['success'] != true) {
      throw Exception(payload['message'] ?? 'Failed loading diagnostics');
    }
    return Map<String, dynamic>.from(payload['data'] as Map);
  }

  Future<Map<String, dynamic>> testEncarConnection() async {
    final res = await _db.functions.invoke(
      'encar-catalog',
      body: {'action': 'test-connection'},
    );
    final payload = Map<String, dynamic>.from(res.data as Map);
    if (payload['success'] != true) {
      throw Exception(payload['message'] ?? 'Connection test failed');
    }
    return Map<String, dynamic>.from(payload['data'] as Map);
  }

  Future<int> clearApiCache() async {
    final res = await _db.functions.invoke(
      'encar-catalog',
      body: {'action': 'clear-cache'},
    );
    final payload = Map<String, dynamic>.from(res.data as Map);
    return int.tryParse(((payload['data'] as Map?)?['cleared'] ?? '0').toString()) ?? 0;
  }

  Future<List<Map<String, dynamic>>> fetchQuotaLogs({int limit = 80}) async {
    final rows = await _db
        .from('provider_quota_logs')
        .select()
        .order('created_at', ascending: false)
        .limit(limit);
    return List<Map<String, dynamic>>.from(rows);
  }

  Future<void> _logAudit(
    String action,
    String entityType,
    String? entityId,
    String? details,
  ) async {
    try {
      await _db.from('audit_logs').insert({
        'user_id': _db.auth.currentUser?.id,
        'action': action,
        'entity_type': entityType,
        'entity_id': entityId,
        'details': details,
      });
    } catch (_) {}
  }
}
