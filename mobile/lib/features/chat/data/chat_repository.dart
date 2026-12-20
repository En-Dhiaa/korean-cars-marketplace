import 'dart:async';
import 'dart:io';
import 'package:equatable/equatable.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/network/api_client.dart';

class ConversationEntity extends Equatable {
  final String id;
  final String? carRequestId;
  final String? externalCarId;
  final String? carTitle;
  final String? lastMessagePreview;
  final String lastMessageAt;
  final int unreadCount;

  const ConversationEntity({
    required this.id,
    this.carRequestId,
    this.externalCarId,
    this.carTitle,
    this.lastMessagePreview,
    required this.lastMessageAt,
    this.unreadCount = 0,
  });

  factory ConversationEntity.fromMap(Map<String, dynamic> j) => ConversationEntity(
        id: (j['id'] ?? '').toString(),
        carRequestId: j['car_request_id']?.toString(),
        externalCarId: j['external_car_id']?.toString(),
        carTitle: j['car_title']?.toString(),
        lastMessagePreview: j['last_message_preview']?.toString(),
        lastMessageAt: (j['last_message_at'] ?? '').toString(),
        unreadCount: (j['unread_by_customer_count'] as num?)?.toInt() ?? 0,
      );

  @override
  List<Object?> get props => [id, lastMessagePreview, unreadCount];
}

class ChatMessageEntity extends Equatable {
  final String id;
  final String conversationId;
  final String senderId;
  final String senderRole;
  final String messageType; // text | image
  final String content;
  final String? imageUrl;
  final bool isRead;
  final String createdAt;

  const ChatMessageEntity({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.senderRole,
    required this.messageType,
    required this.content,
    this.imageUrl,
    required this.isRead,
    required this.createdAt,
  });

  factory ChatMessageEntity.fromMap(Map<String, dynamic> j) => ChatMessageEntity(
        id: (j['id'] ?? '').toString(),
        conversationId: (j['conversation_id'] ?? '').toString(),
        senderId: (j['sender_id'] ?? '').toString(),
        senderRole: (j['sender_role'] ?? 'customer').toString(),
        messageType: (j['message_type'] ?? 'text').toString(),
        content: (j['content'] ?? '').toString(),
        imageUrl: j['image_url']?.toString(),
        isRead: j['is_read'] == true,
        createdAt: (j['created_at'] ?? '').toString(),
      );

  @override
  List<Object?> get props => [id, isRead, content, imageUrl];
}

class ChatRepository {
  final ApiClient _api;
  StreamSubscription<List<Map<String, dynamic>>>? _msgSub;

  ChatRepository(this._api);

  Future<(List<ConversationEntity>, AppFailure?)> listConversations() async {
    final uid = _api.isInitialized ? _api.client.auth.currentUser?.id : null;
    if (uid == null) return (<ConversationEntity>[], null);

    try {
      final rows = await _api.client
          .from('chat_conversations')
          .select()
          .eq('customer_id', uid)
          .order('last_message_at', ascending: false);
      final list = rows.map<ConversationEntity>((r) => ConversationEntity.fromMap(r)).toList();
      return (list, null);
    } catch (e) {
      return (<ConversationEntity>[], _api.mapError(e));
    }
  }

  Future<(ConversationEntity?, AppFailure?)> createOrGet({
    String? carRequestId,
    String? externalCarId,
    String? carTitle,
  }) async {
    final uid = _api.isInitialized ? _api.client.auth.currentUser?.id : null;
    if (uid == null) {
      return (null, const AppFailure(code: 'UNAUTHORIZED', message: 'Sign in required'));
    }

    try {
      if (carRequestId != null && carRequestId.isNotEmpty) {
        final existing = await _api.client
            .from('chat_conversations')
            .select()
            .eq('customer_id', uid)
            .eq('car_request_id', carRequestId)
            .maybeSingle();
        if (existing != null) return (ConversationEntity.fromMap(existing), null);
      } else if (externalCarId != null && externalCarId.isNotEmpty) {
        final existing = await _api.client
            .from('chat_conversations')
            .select()
            .eq('customer_id', uid)
            .eq('external_car_id', externalCarId)
            .maybeSingle();
        if (existing != null) return (ConversationEntity.fromMap(existing), null);
      }

      final inserted = await _api.client
          .from('chat_conversations')
          .insert({
            'customer_id': uid,
            'car_request_id': ?carRequestId,
            'external_car_id': ?externalCarId,
            'car_title': ?carTitle,
          })
          .select()
          .single();
      return (ConversationEntity.fromMap(inserted), null);
    } catch (e) {
      return (null, _api.mapError(e));
    }
  }

  Future<(List<ChatMessageEntity>, AppFailure?)> getMessages(String conversationId) async {
    try {
      final rows = await _api.client
          .from('chat_messages')
          .select()
          .eq('conversation_id', conversationId)
          .order('created_at', ascending: true);
      return (
        rows.map<ChatMessageEntity>((r) => ChatMessageEntity.fromMap(r)).toList(),
        null,
      );
    } catch (e) {
      return (<ChatMessageEntity>[], _api.mapError(e));
    }
  }

  Future<(ChatMessageEntity?, AppFailure?)> sendMessage({
    required String conversationId,
    required String content,
    String messageType = 'text',
    String? imageUrl,
  }) async {
    final uid = _api.isInitialized ? _api.client.auth.currentUser?.id : null;
    if (uid == null) {
      return (null, const AppFailure(code: 'UNAUTHORIZED', message: 'Sign in required'));
    }

    try {
      final inserted = await _api.client
          .from('chat_messages')
          .insert({
            'conversation_id': conversationId,
            'sender_id': uid,
            'sender_role': 'customer',
            'message_type': messageType,
            'content': content.trim(),
            'image_url': ?imageUrl,
          })
          .select()
          .single();
      return (ChatMessageEntity.fromMap(inserted), null);
    } catch (e) {
      return (null, _api.mapError(e));
    }
  }

  Future<(String?, AppFailure?)> uploadImage(String filePath) async {
    final uid = _api.isInitialized ? _api.client.auth.currentUser?.id : null;
    if (uid == null) {
      return (null, const AppFailure(code: 'UNAUTHORIZED', message: 'Sign in required'));
    }

    try {
      final file = File(filePath);
      final bytes = await file.readAsBytes();
      final name = filePath.split(Platform.pathSeparator).last.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
      final storagePath = '$uid/${DateTime.now().millisecondsSinceEpoch}_$name';
      await _api.client.storage.from('chat-attachments').uploadBinary(
            storagePath,
            bytes,
            fileOptions: const FileOptions(contentType: 'image/jpeg', upsert: true),
          );
      final url = _api.client.storage.from('chat-attachments').getPublicUrl(storagePath);
      return (url, null);
    } catch (e) {
      return (null, _api.mapError(e));
    }
  }

  Future<void> markRead(String conversationId) async {
    if (!_api.isInitialized) return;
    try {
      await _api.client.rpc(
        'mark_conversation_read',
        params: {'p_conversation_id': conversationId},
      );
    } catch (_) {}
  }

  Future<void> subscribeRealtime(
    String conversationId,
    void Function(List<ChatMessageEntity>) onSnapshot,
  ) async {
    await unsubscribeRealtime();
    if (!_api.isInitialized) return;
    _msgSub = _api.client
        .from('chat_messages')
        .stream(primaryKey: ['id'])
        .eq('conversation_id', conversationId)
        .order('created_at', ascending: true)
        .listen((rows) {
          onSnapshot(rows.map<ChatMessageEntity>((r) => ChatMessageEntity.fromMap(r)).toList());
        });
  }

  Future<void> unsubscribeRealtime() async {
    await _msgSub?.cancel();
    _msgSub = null;
  }
}
