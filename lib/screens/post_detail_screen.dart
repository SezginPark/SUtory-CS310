import 'package:flutter/material.dart';

import '../app_routes.dart';
import '../models/comment.dart';
import '../models/post.dart';
import '../state/app_state.dart';
import '../state/app_state_scope.dart';
import '../theme/app_theme.dart';
import '../theme/app_spacing.dart';
import '../utils/validators.dart';
import '../widgets/comment_tile.dart';
import '../widgets/empty_state.dart';
import '../widgets/post_card.dart';
import '../widgets/responsive_center.dart';

/// Wireframe 6 - Post Detail. The full post, its comments (replies are
/// indented) and a box to write a comment or a reply.
///
/// Own posts show Edit and Delete, other users' posts show Report. Own
/// comments and replies can be edited in the comment box or deleted.
class PostDetailScreen extends StatefulWidget {
  const PostDetailScreen({super.key, required this.postId});

  final String postId;

  @override
  State<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends State<PostDetailScreen> {
  final TextEditingController _commentController = TextEditingController();
  final FocusNode _commentFocus = FocusNode();

  /// The comment the user is replying to, or null for a top-level comment.
  Comment? _replyTo;

  /// The user's own comment that is being edited in the comment box.
  Comment? _editing;

  /// Last version of the post that was found. Keeps the screen filled while
  /// it slides away after the post was deleted.
  Post? _lastPost;

  @override
  void dispose() {
    _commentController.dispose();
    _commentFocus.dispose();
    super.dispose();
  }

  void _startReply(Comment comment) {
    if (_editing != null) _commentController.clear();
    setState(() {
      _editing = null;
      _replyTo = comment;
    });
    _commentFocus.requestFocus();
  }

  void _startEdit(Comment comment) {
    setState(() {
      _replyTo = null;
      _editing = comment;
    });
    _commentController.value = TextEditingValue(
      text: comment.content,
      selection: TextSelection.collapsed(offset: comment.content.length),
    );
    _commentFocus.requestFocus();
  }

  /// Leaves reply or edit mode and empties the box if it held an edit.
  void _resetComposer() {
    if (_editing != null) _commentController.clear();
    setState(() {
      _replyTo = null;
      _editing = null;
    });
  }

  /// Leaves reply or edit mode when the comment it points to was deleted.
  void _onCommentDeleted(Comment deleted) {
    if (!mounted) return;
    bool affects(Comment? c) =>
        c != null && (c.id == deleted.id || c.parentId == deleted.id);
    if (affects(_replyTo) || affects(_editing)) _resetComposer();
  }

  void _sendComment() {
    final String text = _commentController.text.trim();
    if (text.isEmpty) return;

    // Keep the text in the box so the user can fix it.
    final String? error = Validators.comment(text);
    if (error != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(error)));
      return;
    }

    final AppState state = AppStateScope.read(context);
    if (_editing != null) {
      state.editComment(_editing!.id, text);
    } else {
      state.addComment(postId: widget.postId, content: text, replyTo: _replyTo);
    }
    _commentController.clear();
    _commentFocus.unfocus();
    setState(() {
      _replyTo = null;
      _editing = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppState state = AppStateScope.of(context);
    _lastPost = state.postById(widget.postId) ?? _lastPost;
    final Post? post = _lastPost;

    if (post == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Post')),
        body: const Center(
          child: EmptyState(
            icon: Icons.article_outlined,
            message: 'This post is no longer available.',
          ),
        ),
      );
    }

    // A post of a private community is only for its members, even when
    // it is opened from a link or an old notification.
    if (!state.canSeePost(post)) {
      return Scaffold(
        appBar: AppBar(title: const Text('Post')),
        body: Center(
          child: EmptyState(
            icon: Icons.lock_outline_rounded,
            message:
                'This post is in a private community. Only its members can '
                'read it.',
            actionLabel: 'Open the community',
            onAction: () => AppRoutes.openCommunity(context, post.communityId),
          ),
        ),
      );
    }

    final List<Comment> comments = state.commentsForPost(post.id);

    return Scaffold(
      appBar: AppBar(title: const Text('Post')),
      body: SafeArea(
        child: ResponsiveCenter(
          child: Column(
            children: <Widget>[
              Expanded(
                child: ListView(
                  // The post runs edge to edge; the comments keep the
                  // side margins.
                  padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                  children: <Widget>[
                    PostCard(
                      post: post,
                      expanded: true,
                      onEdit: () {
                        AppRoutes.openPostForm(context, editPostId: post.id);
                      },
                      onDeleted: () {
                        if (mounted) Navigator.of(context).pop();
                      },
                    ),
                    const Divider(height: 1),
                    const SizedBox(height: AppSpacing.md),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                      ),
                      child: Text(
                        'Comments (${comments.length})',
                        style: context.text.sectionTitle,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    if (comments.isEmpty)
                      const EmptyState(
                        icon: Icons.chat_bubble_outline,
                        message: 'No comments yet. Be the first to comment.',
                      ),
                    for (final Comment comment in comments)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.lg,
                          0,
                          AppSpacing.lg,
                          AppSpacing.sm,
                        ),
                        child: CommentTile(
                          key: ValueKey<String>(comment.id),
                          comment: comment,
                          onReply: () => _startReply(comment),
                          onEdit: () => _startEdit(comment),
                          onDeleted: () => _onCommentDeleted(comment),
                        ),
                      ),
                  ],
                ),
              ),
              _CommentComposer(
                controller: _commentController,
                focusNode: _commentFocus,
                replyingTo: _replyTo == null
                    ? null
                    : state.userById(_replyTo!.authorId).handle,
                isEditing: _editing != null,
                onCancel: _resetComposer,
                onSend: _sendComment,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Text box and Send button pinned to the bottom of the Post Detail screen.
class _CommentComposer extends StatelessWidget {
  const _CommentComposer({
    required this.controller,
    required this.focusNode,
    required this.replyingTo,
    required this.isEditing,
    required this.onCancel,
    required this.onSend,
  });

  final TextEditingController controller;
  final FocusNode focusNode;

  /// Handle of the user being replied to, or null.
  final String? replyingTo;

  /// True while one of the user's own comments is being edited.
  final bool isEditing;

  /// Leaves reply or edit mode.
  final VoidCallback onCancel;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final String? banner = isEditing
        ? 'Editing your comment'
        : (replyingTo == null ? null : 'Replying to $replyingTo');

    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: context.palette.background,
        border: Border(top: BorderSide(color: context.palette.border)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (banner != null)
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    banner,
                    style: context.text.meta,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, size: 18),
                  tooltip: isEditing ? 'Cancel edit' : 'Cancel reply',
                  visualDensity: VisualDensity.compact,
                  onPressed: onCancel,
                ),
              ],
            ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Expanded(
                child: TextField(
                  controller: controller,
                  focusNode: focusNode,
                  minLines: 1,
                  maxLines: 3,
                  maxLength: Validators.maxComment,
                  buildCounter: _hideCounter,
                  textInputAction: TextInputAction.newline,
                  style: context.text.body,
                  decoration: InputDecoration(
                    hintText: isEditing
                        ? 'Edit your comment'
                        : (replyingTo == null
                              ? 'Write a comment'
                              : 'Write a reply'),
                    border: _pillBorder(context.palette.border),
                    enabledBorder: _pillBorder(context.palette.border),
                    focusedBorder: _pillBorder(context.palette.accent),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: AppSpacing.md,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              // The button is disabled while the text box is empty.
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: controller,
                builder:
                    (
                      BuildContext context,
                      TextEditingValue value,
                      Widget? child,
                    ) {
                      return FilledButton(
                        style: FilledButton.styleFrom(
                          shape: const StadiumBorder(),
                        ),
                        onPressed: value.text.trim().isEmpty ? null : onSend,
                        child: Text(isEditing ? 'Save' : 'Send'),
                      );
                    },
              ),
            ],
          ),
        ],
      ),
    );
  }

  static OutlineInputBorder _pillBorder(Color color) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.xl),
      borderSide: BorderSide(color: color),
    );
  }
}

/// No "0/2000" under the comment box; the limit is only reached by pasting.
Widget? _hideCounter(
  BuildContext context, {
  required int currentLength,
  required bool isFocused,
  required int? maxLength,
}) => null;
