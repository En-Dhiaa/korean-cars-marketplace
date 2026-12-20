import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/chat_repository.dart';

class ChatState extends Equatable {
  final bool loading;
  final List<ConversationEntity> conversations;
  final List<ChatMessageEntity> messages;
  final String? error;

  const ChatState({
    this.loading = false,
    this.conversations = const [],
    this.messages = const [],
    this.error,
  });

  @override
  List<Object?> get props => [loading, conversations, messages, error];
}

class ChatCubit extends Cubit<ChatState> {
  final ChatRepository _repo;
  ChatCubit(this._repo) : super(const ChatState());

  Future<void> loadConversations() async {
    emit(ChatState(loading: true, conversations: state.conversations, messages: state.messages));
    final (list, err) = await _repo.listConversations();
    emit(ChatState(conversations: list, messages: state.messages, error: err?.message));
  }

  Future<void> openRoom(String conversationId) async {
    emit(ChatState(loading: true, conversations: state.conversations));
    final (msgs, err) = await _repo.getMessages(conversationId);
    emit(ChatState(conversations: state.conversations, messages: msgs, error: err?.message));
    await _repo.markRead(conversationId);
    await _repo.subscribeRealtime(conversationId, (snapshot) {
      if (!isClosed) {
        emit(ChatState(conversations: state.conversations, messages: snapshot));
      }
    });
  }

  Future<void> sendText(String conversationId, String text) async {
    final (msg, err) = await _repo.sendMessage(conversationId: conversationId, content: text);
    if (err != null) {
      emit(ChatState(conversations: state.conversations, messages: state.messages, error: err.message));
      return;
    }
    if (msg != null && !state.messages.any((m) => m.id == msg.id)) {
      emit(ChatState(conversations: state.conversations, messages: [...state.messages, msg]));
    }
  }

  Future<void> sendImage(String conversationId, String filePath) async {
    final (url, upErr) = await _repo.uploadImage(filePath);
    if (upErr != null || url == null) return;
    final (msg, _) = await _repo.sendMessage(
      conversationId: conversationId,
      content: '',
      messageType: 'image',
      imageUrl: url,
    );
    if (msg != null && !state.messages.any((m) => m.id == msg.id)) {
      emit(ChatState(conversations: state.conversations, messages: [...state.messages, msg]));
    }
  }

  Future<ConversationEntity?> createOrOpenForCar({
    String? carRequestId,
    String? externalCarId,
    String? carTitle,
  }) async {
    final (conv, _) = await _repo.createOrGet(
      carRequestId: carRequestId,
      externalCarId: externalCarId,
      carTitle: carTitle,
    );
    return conv;
  }

  Future<void> leaveRoom() => _repo.unsubscribeRealtime();
}
