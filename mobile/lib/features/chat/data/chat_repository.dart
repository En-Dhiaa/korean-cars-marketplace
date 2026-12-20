import 'package:equatable/equatable.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/storage/secure_storage_service.dart';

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

  @override
  List<Object?> get props => [id, lastMessagePreview, unreadCount];
}

class ChatMessageEntity extends Equatable {
  final String id;
  final String conversationId;
  final String senderId;
  final String senderRole;
  final String messageType;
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

  @override
  List<Object?> get props => [id, isRead, content, imageUrl];
}

/// Local inquiry draft repository (direct WhatsApp replaces Supabase Realtime chat server).
class ChatRepository {
  final SecureStorageService _storage;
  final List<ChatMessageEntity> _localMsgs = [];

  ChatRepository(this._storage);

  String get whatsAppNumber => _storage.getWhatsAppNumber();

  Future<(List<ConversationEntity>, AppFailure?)> listConversations() async =>
      (<ConversationEntity>[], null);

  Future<(ConversationEntity?, AppFailure?)> createOrGet({
    String? carRequestId,
    String? externalCarId,
    String? carTitle,
  }) async {
    return (
      ConversationEntity(
        id: 'local_${externalCarId ?? DateTime.now().millisecondsSinceEpoch}',
        carRequestId: carRequestId,
        externalCarId: externalCarId,
        carTitle: carTitle ?? 'استفسار عبر واتساب',
        lastMessagePreview: 'تواصل مباشر عبر واتساب',
        lastMessageAt: DateTime.now().toUtc().toIso8601String(),
      ),
      null,
    );
  }

  Future<(List<ChatMessageEntity>, AppFailure?)> getMessages(String conversationId) async =>
      (_localMsgs.where((m) => m.conversationId == conversationId).toList(), null);

  Future<(ChatMessageEntity?, AppFailure?)> sendMessage({
    required String conversationId,
    required String content,
    String messageType = 'text',
    String? imageUrl,
  }) async {
    final msg = ChatMessageEntity(
      id: 'm_${DateTime.now().millisecondsSinceEpoch}',
      conversationId: conversationId,
      senderId: 'local_user',
      senderRole: 'customer',
      messageType: messageType,
      content: content.trim(),
      imageUrl: imageUrl,
      isRead: true,
      createdAt: DateTime.now().toUtc().toIso8601String(),
    );
    _localMsgs.add(msg);
    return (msg, null);
  }

  Future<(String?, AppFailure?)> uploadImage(String filePath) async => (filePath, null);

  Future<void> markRead(String conversationId) async {}

  Future<void> subscribeRealtime(
    String conversationId,
    void Function(List<ChatMessageEntity>) onSnapshot,
  ) async {}

  Future<void> unsubscribeRealtime() async {}
}
