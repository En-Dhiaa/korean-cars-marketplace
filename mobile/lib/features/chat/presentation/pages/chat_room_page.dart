import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../cubit/chat_cubit.dart';

class ChatRoomPage extends StatefulWidget {
  final String conversationId;
  final String title;
  const ChatRoomPage({super.key, required this.conversationId, required this.title});

  @override
  State<ChatRoomPage> createState() => _ChatRoomPageState();
}

class _ChatRoomPageState extends State<ChatRoomPage> {
  final _ctrl = TextEditingController();
  final _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    context.read<ChatCubit>().openRoom(widget.conversationId);
  }

  @override
  void dispose() {
    context.read<ChatCubit>().leaveRoom();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final myId = context.read<AuthCubit>().state.user?.id;

    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: Column(
        children: [
          Expanded(
            child: BlocBuilder<ChatCubit, ChatState>(
              builder: (context, state) {
                if (state.loading && state.messages.isEmpty) {
                  return const Center(child: CircularProgressIndicator());
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(14),
                  itemCount: state.messages.length,
                  itemBuilder: (_, i) {
                    final m = state.messages[i];
                    final isMine = m.senderId == myId;
                    return Align(
                      alignment: isMine ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
                        decoration: BoxDecoration(
                          color: isMine ? Theme.of(context).colorScheme.primary : Theme.of(context).cardColor,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (m.imageUrl != null && m.imageUrl!.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: CachedNetworkImage(imageUrl: m.imageUrl!, width: 200, fit: BoxFit.cover),
                                ),
                              ),
                            if (m.content.isNotEmpty)
                              Text(m.content, style: TextStyle(color: isMine ? Colors.white : null)),
                            const SizedBox(height: 4),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  m.createdAt.length >= 16 ? m.createdAt.substring(11, 16) : '',
                                  style: TextStyle(fontSize: 10, color: isMine ? Colors.white70 : Colors.grey),
                                ),
                                if (isMine && m.isRead) ...[
                                  const SizedBox(width: 4),
                                  const Icon(Icons.done_all_rounded, size: 13, color: Colors.white70),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          SafeArea(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(color: Theme.of(context).cardColor, border: Border(top: BorderSide(color: Colors.grey.shade300))),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.image_outlined),
                    onPressed: () async {
                      final xfile = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 75);
                      if (xfile != null && context.mounted) {
                        await context.read<ChatCubit>().sendImage(widget.conversationId, xfile.path);
                      }
                    },
                  ),
                  Expanded(
                    child: TextField(
                      controller: _ctrl,
                      decoration: InputDecoration(hintText: l10n.isAr ? 'اكتب رسالتك...' : 'Type a message...'),
                    ),
                  ),
                  const SizedBox(width: 6),
                  IconButton.filled(
                    icon: const Icon(Icons.send_rounded),
                    onPressed: () {
                      final txt = _ctrl.text.trim();
                      if (txt.isEmpty) return;
                      _ctrl.clear();
                      context.read<ChatCubit>().sendText(widget.conversationId, txt);
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
