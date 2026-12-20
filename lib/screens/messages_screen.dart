import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_routes.dart';
import '../models/app_user.dart';
import '../models/chat.dart';
import '../services/chat_service.dart';
import '../state/app_state.dart';
import '../state/app_state_scope.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/empty_state.dart';
import '../widgets/responsive_center.dart';
import '../widgets/user_avatar.dart';

/// The chat icon in the app bar -> Messages. The user's private chats,
/// newest first. A dot marks a chat with a message the user has not read.
class MessagesScreen extends StatefulWidget {
  const MessagesScreen({super.key});

  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {
  Stream<List<Conversation>>? _chats;
  String? _userId;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final String userId = AppStateScope.of(context).currentUser.id;
    if (userId != _userId) {
      _userId = userId;
      _chats = context.read<ChatService>().watchConversations(userId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppState state = AppStateScope.of(context);
    final String me = state.currentUser.id;

    return Scaffold(
      appBar: AppBar(title: const Text('Messages')),
      body: SafeArea(
        child: ResponsiveCenter(
          child: StreamBuilder<List<Conversation>>(
            stream: _chats,
            builder:
                (
                  BuildContext context,
                  AsyncSnapshot<List<Conversation>> snapshot,
                ) {
                  if (snapshot.hasError) {
                    return const EmptyState(
                      icon: Icons.cloud_off_rounded,
                      message: 'Messages could not be loaded. Try again later.',
                    );
                  }
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  // Chats with blocked users are hidden.
                  final List<Conversation> chats = <Conversation>[
                    for (final Conversation chat in snapshot.data!)
                      if (!state.isBlocked(chat.otherUserId(me))) chat,
                  ];
                  if (chats.isEmpty) {
                    return const EmptyState(
                      icon: Icons.forum_outlined,
                      message:
                          'No messages yet. Open someone\'s profile and tap '
                          'Message to start a chat.',
                    );
                  }
                  state.loadUsers(
                    chats.map((Conversation chat) => chat.otherUserId(me)),
                  );
                  return ListView.separated(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.sm,
                    ),
                    itemCount: chats.length,
                    separatorBuilder: (BuildContext context, int index) =>
                        const Divider(height: 1, indent: 76),
                    itemBuilder: (BuildContext context, int index) {
                      final Conversation chat = chats[index];
                      return _ChatTile(
                        key: ValueKey<String>(chat.id),
                        chat: chat,
                        other: state.userById(chat.otherUserId(me)),
                        me: me,
                      );
                    },
                  );
                },
          ),
        ),
      ),
    );
  }
}

class _ChatTile extends StatelessWidget {
  const _ChatTile({
    super.key,
    required this.chat,
    required this.other,
    required this.me,
  });

  final Conversation chat;
  final AppUser other;
  final String me;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final bool unread = chat.isUnreadFor(me);
    final String preview = chat.lastSenderId == me
        ? 'You: ${chat.lastText}'
        : chat.lastText;

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.xs,
      ),
      leading: UserAvatar(
        name: other.username,
        radius: 24,
        photo: other.photo,
      ),
      title: Text(
        other.handle,
        style: context.text.cardTitle.copyWith(
          fontWeight: unread ? FontWeight.w700 : null,
        ),
      ),
      subtitle: Text(
        preview,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: unread
            ? context.text.body.copyWith(color: p.textPrimary)
            : context.text.bodyMuted,
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: <Widget>[
          Text(Formatters.timeAgo(chat.updatedAt), style: context.text.meta),
          const SizedBox(height: AppSpacing.xs),
          if (unread)
            Container(
              key: const ValueKey<String>('unread-dot'),
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: p.accent,
                shape: BoxShape.circle,
              ),
            )
          else
            const SizedBox(height: 10),
        ],
      ),
      onTap: () => AppRoutes.openChat(context, other.id),
    );
  }
}
