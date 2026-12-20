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
import 'dialogs/report_post_dialog.dart';
import 'meta_line.dart';
import 'user_avatar.dart';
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

    final AppPalette p = context.palette;
    // Replies hang off a thin thread line under their parent comment.
    return Container(
      margin: EdgeInsets.only(left: comment.isReply ? 18 : 0),
      padding: EdgeInsets.only(left: comment.isReply ? AppSpacing.md : 0),
      decoration: comment.isReply
          ? BoxDecoration(
              border: Border(left: BorderSide(color: p.border, width: 2)),
            )
          : null,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: GestureDetector(
              onTap: () => AppRoutes.openUser(context, author.id),
              child: UserAvatar(
                name: author.username,
                radius: comment.isReply ? 13 : 16,
                photo: author.photo,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                MetaLine(parts: meta, showAlumniBadge: author.isAlumni),
                const SizedBox(height: 2),
                Text(comment.content, style: context.text.body),
                // Wrap instead of Row, so Edit and Delete move to a new
                // line on small phones instead of overflowing.
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    VoteControl(
                      score: comment.score,
                      userVote: comment.userVote,
                      onUpvote: () => state.voteComment(comment.id, 1),
                      onDownvote: () => state.voteComment(comment.id, -1),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    _CommentAction(
                      label: 'Reply',
                      icon: Icons.reply_rounded,
                      onPressed: onReply,
                    ),
                    if (isOwn && onEdit != null)
                      _CommentAction(label: 'Edit', onPressed: onEdit!),
                    if (isOwn || state.canModerateComment(comment))
                      _CommentAction(
                        label: isOwn ? 'Delete' : 'Remove',
                        onPressed: () => _delete(context),
                      ),
                    if (!isOwn && !comment.reportedByMe)
                      _CommentAction(
                        label: 'Report',
                        onPressed: () =>
                            showReportCommentDialog(context, comment.id),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Small text button in the bottom row of a comment.
class _CommentAction extends StatelessWidget {
  const _CommentAction({
    required this.label,
    required this.onPressed,
    this.icon,
  });

  final String label;
  final VoidCallback onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final ButtonStyle style = TextButton.styleFrom(
      foregroundColor: context.palette.textSecondary,
      textStyle: context.text.action.copyWith(fontWeight: FontWeight.w600),
      minimumSize: const Size(40, 34),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
    if (icon == null) {
      return TextButton(style: style, onPressed: onPressed, child: Text(label));
    }
    return TextButton.icon(
      style: style,
      onPressed: onPressed,
      icon: Icon(icon, size: 17),
      label: Text(label),
    );
  }
}
