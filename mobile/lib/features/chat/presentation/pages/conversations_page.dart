import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../cubit/chat_cubit.dart';

class ConversationsPage extends StatefulWidget {
  const ConversationsPage({super.key});
  @override
  State<ConversationsPage> createState() => _ConversationsPageState();
}

class _ConversationsPageState extends State<ConversationsPage> {
  @override
  void initState() {
    super.initState();
    if (context.read<AuthCubit>().state.isAuthenticated) {
      context.read<ChatCubit>().loadConversations();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final auth = context.watch<AuthCubit>().state;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.chatSupport)),
      floatingActionButton: auth.isAuthenticated
          ? FloatingActionButton.extended(
              onPressed: () async {
                final conv = await context.read<ChatCubit>().createOrOpenForCar(carTitle: l10n.chatSupport);
                if (conv != null && context.mounted) {
                  context.push('/chat/${conv.id}?title=${Uri.encodeComponent(l10n.chatSupport)}');
                }
              },
              icon: const Icon(Icons.add_comment_rounded),
              label: Text(l10n.isAr ? 'محادثة جديدة' : 'New Chat'),
            )
          : null,
      body: !auth.isAuthenticated
          ? EmptyStateView(
              icon: Icons.chat_bubble_outline_rounded,
              title: l10n.loginRequired,
              actionLabel: l10n.login,
              onAction: () => context.push('/login'),
            )
          : BlocBuilder<ChatCubit, ChatState>(
              builder: (context, state) {
                if (state.loading && state.conversations.isEmpty) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (state.conversations.isEmpty) {
                  return EmptyStateView(
                    icon: Icons.forum_outlined,
                    title: l10n.isAr ? 'لا توجد محادثات بعد' : 'No conversations yet',
                  );
                }
                return ListView.separated(
                  itemCount: state.conversations.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final c = state.conversations[i];
                    return ListTile(
                      leading: const CircleAvatar(child: Icon(Icons.support_agent_rounded)),
                      title: Text(c.carTitle ?? l10n.chatSupport, style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text(c.lastMessagePreview ?? '—', maxLines: 1, overflow: TextOverflow.ellipsis),
                      trailing: c.unreadCount > 0 ? Badge(label: Text('${c.unreadCount}')) : null,
                      onTap: () => context.push('/chat/${c.id}?title=${Uri.encodeComponent(c.carTitle ?? l10n.chatSupport)}'),
                    );
                  },
                );
              },
            ),
    );
  }
}
