import 'package:dio/dio.dart';
import 'package:equatable/equatable.dart';
import 'package:signalr_netcore/signalr_client.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/network/api_client.dart';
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

  factory ConversationEntity.fromJson(Map<String, dynamic> j) => ConversationEntity(
        id: (j['id'] ?? '').toString(),
        carRequestId: j['carRequestId']?.toString(),
        externalCarId: j['externalCarId']?.toString(),
        carTitle: j['carTitle']?.toString(),
        lastMessagePreview: j['lastMessagePreview']?.toString(),
        lastMessageAt: (j['lastMessageAt'] ?? '').toString(),
        unreadCount: (j['unreadByCustomerCount'] as num?)?.toInt() ?? 0,
      );

  @override
  List<Object?> get props => [id, lastMessagePreview, unreadCount];
}

class ChatMessageEntity extends Equatable {
  final String id;
  final String conversationId;
  final String senderId;
  final String senderName;
  final String senderRole;
  final int messageType; // 0=Text, 1=Image
  final String content;
  final String? imageUrl;
  final bool isRead;
  final String createdAt;

  const ChatMessageEntity({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.senderName,
    required this.senderRole,
    required this.messageType,
    required this.content,
    this.imageUrl,
    required this.isRead,
    required this.createdAt,
  });

  factory ChatMessageEntity.fromJson(Map<String, dynamic> j) => ChatMessageEntity(
        id: (j['id'] ?? '').toString(),
        conversationId: (j['conversationId'] ?? '').toString(),
        senderId: (j['senderId'] ?? '').toString(),
        senderName: (j['senderName'] ?? '').toString(),
        senderRole: (j['senderRole'] ?? 'Customer').toString(),
        messageType: (j['messageType'] as num?)?.toInt() ?? 0,
        content: (j['content'] ?? '').toString(),
        imageUrl: j['imageUrl']?.toString(),
        isRead: j['isRead'] == true,
        createdAt: (j['createdAt'] ?? '').toString(),
      );

  @override
  List<Object?> get props => [id, isRead];
}

class ChatRepository {
  final ApiClient _api;
  final SecureStorageService _storage;
  HubConnection? _hub;

  ChatRepository(this._api, this._storage);

  Future<(List<ConversationEntity>, AppFailure?)> listConversations() async {
    try {
      final res = await _api.dio.get('/api/chat/conversations');
      final list = (res.data['data'] as List? ?? const [])
          .map((e) => ConversationEntity.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      return (list, null);
    } catch (e) {
      return (<ConversationEntity>[], _api.mapError(e));
    }
  }

  Future<(ConversationEntity?, AppFailure?)> createOrGet({String? carRequestId, String? externalCarId, String? carTitle}) async {
    try {
      final res = await _api.dio.post('/api/chat/conversations', data: {
        'carRequestId': carRequestId,
        'externalCarId': externalCarId,
        'carTitle': carTitle,
      });
      return (ConversationEntity.fromJson(Map<String, dynamic>.from(res.data['data'] as Map)), null);
    } catch (e) {
      return (null, _api.mapError(e));
    }
  }

  Future<(List<ChatMessageEntity>, AppFailure?)> getMessages(String conversationId) async {
    try {
      final res = await _api.dio.get('/api/chat/conversations/$conversationId/messages');
      final list = (res.data['data'] as List? ?? const [])
          .map((e) => ChatMessageEntity.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      return (list, null);
    } catch (e) {
      return (<ChatMessageEntity>[], _api.mapError(e));
    }
  }

  Future<(ChatMessageEntity?, AppFailure?)> sendMessage({
    required String conversationId,
    required String content,
    int messageType = 0,
    String? imageUrl,
  }) async {
    try {
      final res = await _api.dio.post('/api/chat/messages', data: {
        'conversationId': conversationId,
        'content': content,
        'messageType': messageType,
        'imageUrl': imageUrl,
      });
      return (ChatMessageEntity.fromJson(Map<String, dynamic>.from(res.data['data'] as Map)), null);
    } catch (e) {
      return (null, _api.mapError(e));
    }
  }

  Future<(String?, AppFailure?)> uploadImage(String filePath) async {
    try {
      final form = FormData.fromMap({'file': await MultipartFile.fromFile(filePath)});
      final res = await _api.dio.post('/api/chat/upload-image', data: form);
      return (res.data['data']['url']?.toString(), null);
    } catch (e) {
      return (null, _api.mapError(e));
    }
  }

  Future<void> markRead(String conversationId) async {
    try {
      await _api.dio.post('/api/chat/conversations/$conversationId/read');
    } catch (_) {}
  }

  Future<void> connectHub(String conversationId, void Function(ChatMessageEntity) onMessage) async {
    try {
      final token = await _storage.getToken();
      if (token == null || token.isEmpty) return;
      await disconnectHub();
      _hub = HubConnectionBuilder()
          .withUrl(
            '${_api.baseUrl}/hubs/chat',
            options: HttpConnectionOptions(accessTokenFactory: () async => token),
          )
          .withAutomaticReconnect()
          .build();

      _hub!.on('ReceiveMessage', (args) {
        if (args != null && args.isNotEmpty && args.first is Map) {
          onMessage(ChatMessageEntity.fromJson(Map<String, dynamic>.from(args.first as Map)));
        }
      });

      await _hub!.start();
      await _hub!.invoke('JoinConversation', args: [conversationId]);
    } catch (_) {
      // Fallback remains REST send/refresh seamlessly
    }
  }

  Future<void> disconnectHub() async {
    try {
      await _hub?.stop();
    } catch (_) {}
    _hub = null;
  }
}
