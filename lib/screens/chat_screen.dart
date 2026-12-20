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
import '../utils/validators.dart';
import '../widgets/dialogs/block_user_dialog.dart';
import '../widgets/responsive_center.dart';
import '../widgets/user_avatar.dart';

/// A private chat with one user. Opened from Messages or with the Message
/// button on someone's profile. The user's own messages are on the right.
class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.otherUserId});

  final String otherUserId;

  /// Longest message that can be sent.
  static const int maxLength = 1000;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _controller = TextEditingController();
  late ChatService _service;
  late String _me;
  late String _chatId;
  Stream<List<ChatMessage>>? _messages;
  String? _error;
  bool _sending = false;

  /// The last message that was marked read, so it is not marked again on
  /// every rebuild.
  String? _readUpTo;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_messages != null) return;
    _service = context.read<ChatService>();
    _me = AppStateScope.read(context).currentUser.id;
    _chatId = Conversation.idFor(_me, widget.otherUserId);
    _messages = _service.watchMessages(_chatId);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Marks the chat read when a new message from the other user arrives
  /// while it is open.
  void _markRead(List<ChatMessage> messages) {
    if (messages.isEmpty) return;
    final ChatMessage last = messages.last;
    if (last.senderId == _me || last.id == _readUpTo) return;
    _readUpTo = last.id;
    _service.markRead(_chatId, _me).catchError((Object _) {});
  }

  Future<void> _send() async {
    final String text = _controller.text.trim();
    if (text.isEmpty || _sending) return;
    final String? error = Validators.cleanText(text);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    setState(() {
      _error = null;
      _sending = true;
    });
    try {
      await _service.sendMessage(
        senderId: _me,
        receiverId: widget.otherUserId,
        text: text,
      );
      _controller.clear();
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'The message could not be sent. Try again.');
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppState state = AppStateScope.of(context);
    final AppUser other = state.userById(widget.otherUserId);
    final AppPalette p = context.palette;
    final bool blocked = state.isBlocked(other.id);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: InkWell(
          onTap: () => AppRoutes.openUser(context, other.id),
          child: Row(
            children: <Widget>[
              UserAvatar(
                name: other.username,
                radius: 16,
                photo: other.photo,
              ),
              const SizedBox(width: AppSpacing.sm),
              Flexible(
                child: Text(other.handle, overflow: TextOverflow.ellipsis),
              ),
            ],
          ),
        ),
      ),
      body: SafeArea(
        child: ResponsiveCenter(
          child: Column(
            children: <Widget>[
              Expanded(
                child: StreamBuilder<List<ChatMessage>>(
                  stream: _messages,
                  builder:
                      (
                        BuildContext context,
                        AsyncSnapshot<List<ChatMessage>> snapshot,
                      ) {
                        if (snapshot.hasError) {
                          return Center(
                            child: Text(
                              'Messages could not be loaded.',
                              style: context.text.bodyMuted,
                            ),
                          );
                        }
                        if (!snapshot.hasData) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }
                        final List<ChatMessage> messages = snapshot.data!;
                        _markRead(messages);
                        if (messages.isEmpty) {
                          return _EmptyChat(user: other);
                        }
                        // Reversed, so the list starts at the newest
                        // message and stays there when one arrives.
                        return ListView.builder(
                          reverse: true,
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          itemCount: messages.length,
                          itemBuilder: (BuildContext context, int index) {
                            final ChatMessage message =
                                messages[messages.length - 1 - index];
                            return _Bubble(
                              key: ValueKey<String>(message.id),
                              message: message,
                              mine: message.senderId == _me,
                            );
                          },
                        );
                      },
                ),
              ),
              if (blocked)
                Container(
                  key: const ValueKey<String>('chat-blocked'),
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    border: Border(top: BorderSide(color: p.border)),
                  ),
                  child: Column(
                    children: <Widget>[
                      Text(
                        'You blocked ${other.handle}. Unblock them to send '
                        'messages.',
                        style: context.text.bodyMuted,
                        textAlign: TextAlign.center,
                      ),
                      TextButton(
                        onPressed: () => toggleBlockUser(context, other),
                        child: const Text('Unblock'),
                      ),
                    ],
                  ),
                )
              else ...<Widget>[
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                  ),
                  child: Text(_error!, style: context.text.error),
                ),
              Container(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.sm,
                  AppSpacing.sm,
                  AppSpacing.sm,
                ),
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: p.border)),
                ),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: TextField(
                        key: const ValueKey<String>('chat-input'),
                        controller: _controller,
                        minLines: 1,
                        maxLines: 4,
                        maxLength: ChatScreen.maxLength,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: const InputDecoration(
                          hintText: 'Write a message',
                          counterText: '',
                        ),
                        onChanged: (String _) {
                          if (_error != null) setState(() => _error = null);
                        },
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    IconButton.filled(
                      tooltip: 'Send',
                      icon: const Icon(Icons.send_rounded),
                      onPressed: _sending ? null : _send,
                    ),
                  ],
                ),
              ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Shown before the first message.
class _EmptyChat extends StatelessWidget {
  const _EmptyChat({required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            UserAvatar(name: user.username, radius: 36, photo: user.photo),
            const SizedBox(height: AppSpacing.md),
            Text(user.handle, style: context.text.heading),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Say hi to ${user.handle}. Only the two of you can see '
              'this chat.',
              textAlign: TextAlign.center,
              style: context.text.bodyMuted,
            ),
          ],
        ),
      ),
    );
  }
}

/// One message. The user's own are on the right in the accent colour.
class _Bubble extends StatelessWidget {
  const _Bubble({super.key, required this.message, required this.mine});

  final ChatMessage message;
  final bool mine;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Color foreground = mine ? p.onAccent : p.textPrimary;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.75,
        ),
        child: Container(
          margin: const EdgeInsets.only(bottom: AppSpacing.sm),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            color: mine ? p.accent : p.surfaceMuted,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(AppRadius.lg),
              topRight: const Radius.circular(AppRadius.lg),
              bottomLeft: Radius.circular(mine ? AppRadius.lg : AppRadius.sm),
              bottomRight: Radius.circular(mine ? AppRadius.sm : AppRadius.lg),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                message.text,
                style: context.text.body.copyWith(color: foreground),
              ),
              const SizedBox(height: 2),
              Text(
                Formatters.timeAgo(message.sentAt),
                style: context.text.meta.copyWith(
                  color: foreground.withValues(alpha: 0.7),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
