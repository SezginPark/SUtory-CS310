import 'package:flutter/material.dart';

import '../app_routes.dart';
import '../models/app_user.dart';
import '../models/comment.dart';
import '../state/app_state.dart';
import '../state/app_state_scope.dart';
import '../theme/app_theme.dart';
import '../theme/app_spacing.dart';
import '../utils/formatters.dart';
import 'dialogs/delete_comment_dialog.dart';
import 'meta_line.dart';
import 'vote_control.dart';

/// One comment under a post. Replies are indented and marked with an arrow.
///
/// The current user's own comments also show Edit and Delete.
class CommentTile extends StatelessWidget {
  const CommentTile({
    super.key,
    required this.comment,
    required this.onReply,
    this.onEdit,
    this.onDeleted,
  });

  final Comment comment;
  final VoidCallback onReply;

  /// Called when the user taps Edit on their own comment.
  final VoidCallback? onEdit;

  /// Called after the user confirmed deleting their own comment.
  final VoidCallback? onDeleted;

  Future<void> _delete(BuildContext context) async {
    final bool deleted = await confirmAndDeleteComment(context, comment);
    if (deleted) onDeleted?.call();
  }

  @override
  Widget build(BuildContext context) {
    final AppState state = AppStateScope.of(context);
    final AppUser author = state.userById(comment.authorId);
    final bool isOwn = state.isOwnComment(comment);
    final List<MetaPart> meta = <MetaPart>[
      MetaPart(
        '${author.handle}${isOwn ? ' (you)' : ''}',
        onTap: () => AppRoutes.openUser(context, author.id),
      ),
      MetaPart(Formatters.timeAgo(comment.createdAt)),
      if (comment.isEdited) const MetaPart('edited'),
    ];

    return Padding(
      padding: EdgeInsets.only(left: comment.isReply ? AppSpacing.xl : 0),
      child: Container(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: context.palette.surface,
          borderRadius: BorderRadius.circular(AppRadius.sm),
          border: Border.all(color: context.palette.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                if (comment.isReply) ...<Widget>[
                  Icon(
                    Icons.subdirectory_arrow_right,
                    size: 14,
                    color: context.palette.textSecondary,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                ],
                Expanded(
                  child: MetaLine(
                    parts: meta,
                    showAlumniBadge: author.isAlumni,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(comment.content, style: context.text.body),
            // Wrap instead of Row, so Edit and Delete move to a new line
            // on small phones instead of overflowing.
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                VoteControl(
                  axis: Axis.horizontal,
                  score: comment.score,
                  userVote: comment.userVote,
                  onUpvote: () => state.voteComment(comment.id, 1),
                  onDownvote: () => state.voteComment(comment.id, -1),
                ),
                const SizedBox(width: AppSpacing.sm),
                _CommentAction(label: 'Reply', onPressed: onReply),
                if (isOwn && onEdit != null)
                  _CommentAction(label: 'Edit', onPressed: onEdit!),
                if (isOwn)
                  _CommentAction(
                    label: 'Delete',
                    onPressed: () => _delete(context),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Small text button in the bottom row of a comment.
class _CommentAction extends StatelessWidget {
  const _CommentAction({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      style: TextButton.styleFrom(
        textStyle: context.text.action,
        minimumSize: const Size(48, 36),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      ),
      onPressed: onPressed,
      child: Text(label),
    );
  }
}
