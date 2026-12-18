import 'package:flutter/material.dart';

import '../app_routes.dart';
import '../models/app_user.dart';
import '../models/community.dart';
import '../models/post.dart';
import '../state/app_state.dart';
import '../state/app_state_scope.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../utils/share_links.dart';
import 'dialogs/delete_post_dialog.dart';
import 'dialogs/report_post_dialog.dart';
import 'double_tap_upvote.dart';
import 'meta_line.dart';
import 'poll_view.dart';
import 'post_image.dart';
import 'share_sheet.dart';
import 'tag_chip.dart';
import 'vote_control.dart';

/// A [Post] shown as a Card: votes on the left, then the meta line, title,
/// content, optional network image and the action row.
///
/// The action row shows **Report** on other users' posts and **Delete**
/// on the current user's own posts. Own posts with a tag such as Question
/// or For sale can also be marked solved / sold / found there. The bookmark
/// on the right saves the post to the Saved tab of the profile. Double
/// tapping the text or the image upvotes the post. The same card is reused
/// on the Home Feed, Community Page, Search, Profile and Post Detail
/// screens.
class PostCard extends StatelessWidget {
  const PostCard({
    super.key,
    required this.post,
    this.onTap,
    this.showCommunity = true,
    this.showPinned = false,
    this.expanded = false,
    this.onEdit,
    this.onDeleted,
  });

  final Post post;

  /// Called when the card is tapped (opens Post Detail from the lists).
  final VoidCallback? onTap;

  /// Whether the meta line starts with the community name.
  final bool showCommunity;

  /// Whether a pinned post says so above the meta line. Only the community
  /// page sets this, because pinned posts are on top only there.
  final bool showPinned;

  /// When true the whole content is shown (Post Detail). Otherwise the
  /// content is cut after two lines.
  final bool expanded;

  /// When set, an **Edit** action is shown on the user's own posts.
  final VoidCallback? onEdit;

  /// Called after the user confirmed deleting this post.
  final VoidCallback? onDeleted;

  Future<void> _delete(BuildContext context) async {
    final bool deleted = await confirmAndDeletePost(context, post);
    if (deleted) onDeleted?.call();
  }

  @override
  Widget build(BuildContext context) {
    final AppState state = AppStateScope.of(context);
    final AppUser author = state.userById(post.authorId);
    final Community? community = state.communityById(post.communityId);
    final bool isOwn = state.isOwnPost(post);

    final List<MetaPart> meta = <MetaPart>[
      if (showCommunity && community != null)
        MetaPart(
          community.displayName,
          onTap: () => AppRoutes.openCommunity(context, community.id),
        ),
      MetaPart(Formatters.timeAgo(post.createdAt)),
      MetaPart(
        isOwn ? '${author.handle} (you)' : author.handle,
        onTap: () => AppRoutes.openUser(context, author.id),
      ),
    ];

    return Card(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xs,
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.xs,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              VoteControl(
                score: post.score,
                userVote: post.userVote,
                onUpvote: () => state.votePost(post.id, 1),
                onDownvote: () => state.votePost(post.id, -1),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    if (showPinned && post.isPinned) const _PinnedLabel(),
                    MetaLine(parts: meta, showAlumniBadge: author.isAlumni),
                    const SizedBox(height: AppSpacing.xs),
                    DoubleTapUpvote(
                      onDoubleTap: () => _upvote(state),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            post.title,
                            style: context.text.cardTitle,
                            maxLines: expanded ? null : 2,
                            overflow: expanded ? null : TextOverflow.ellipsis,
                          ),
                          if (post.tag != null) ...<Widget>[
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              children: <Widget>[
                                TagChip(tag: post.tag!),
                                if (post.showsSolved)
                                  SolvedBadge(label: post.tag!.solvedLabel!),
                              ],
                            ),
                          ],
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            post.content,
                            style: context.text.bodyMuted,
                            maxLines: expanded ? null : 2,
                            overflow: expanded ? null : TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    if (post.poll != null) ...<Widget>[
                      const SizedBox(height: AppSpacing.sm),
                      PollView(
                        poll: post.poll!,
                        onVote: (int option) {
                          state.votePoll(post.id, option);
                        },
                      ),
                    ],
                    if (post.hasImage) ...<Widget>[
                      const SizedBox(height: AppSpacing.sm),
                      DoubleTapUpvote(
                        onDoubleTap: () => _upvote(state),
                        child: PostImage(url: post.imageUrl!),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.xs),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Expanded(child: _actions(context, state, isOwn)),
                        _IconAction(
                          icon: Icons.share_outlined,
                          tooltip: 'Share',
                          onPressed: () => _share(context, state),
                        ),
                        _SaveButton(
                          isSaved: state.isSaved(post.id),
                          onPressed: () => _toggleSaved(context, state),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Double tap only adds an upvote. It never takes the vote back, the
  /// arrows are there for that.
  void _upvote(AppState state) {
    if (post.userVote != 1) state.votePost(post.id, 1);
  }

  void _toggleSaved(BuildContext context, AppState state) {
    final bool saving = !state.isSaved(post.id);
    state.toggleSaved(post.id);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(saving ? 'Saved to your profile' : 'Removed from saved'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _share(BuildContext context, AppState state) {
    showShareSheet(
      context,
      title: 'Share post',
      link: ShareLinks.post(post.id),
      message: ShareLinks.postMessage(
        post,
        state.communityById(post.communityId),
      ),
    );
  }

  /// Comment count followed by the text actions.
  Widget _actions(BuildContext context, AppState state, bool isOwn) {
    final int commentCount = state.commentCount(post.id);
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        Text(Formatters.commentCount(commentCount), style: context.text.meta),
        if (isOwn && (post.tag?.canBeSolved ?? false))
          _CardAction(
            label: post.isSolved
                ? 'Reopen'
                : 'Mark ${post.tag!.solvedLabel!.toLowerCase()}',
            onTap: () => state.toggleSolved(post.id),
          ),
        if (state.isAdminOf(post.communityId))
          _CardAction(
            label: post.isPinned ? 'Unpin' : 'Pin',
            onTap: () => state.togglePinned(post.id),
          ),
        if (isOwn && onEdit != null) _CardAction(label: 'Edit', onTap: onEdit!),
        if (isOwn)
          _CardAction(label: 'Delete', onTap: () => _delete(context))
        else
          _CardAction(label: 'Report', onTap: () => showReportDialog(context)),
      ],
    );
  }
}

/// "Pinned by admins" line at the top of a pinned post.
class _PinnedLabel extends StatelessWidget {
  const _PinnedLabel();

  @override
  Widget build(BuildContext context) {
    final Color color = context.palette.success;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        children: <Widget>[
          Icon(Icons.push_pin_rounded, size: 13, color: color),
          const SizedBox(width: 4),
          Text(
            'Pinned by admins',
            style: context.text.meta.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Small grey icon button at the end of the action row, e.g. Share.
class _IconAction extends StatelessWidget {
  const _IconAction({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      visualDensity: VisualDensity.compact,
      iconSize: 20,
      onPressed: onPressed,
      icon: Icon(icon, color: context.palette.textSecondary),
    );
  }
}

/// Bookmark at the end of the action row. Filled when the post is saved.
class _SaveButton extends StatelessWidget {
  const _SaveButton({required this.isSaved, required this.onPressed});

  final bool isSaved;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: isSaved ? 'Unsave' : 'Save',
      visualDensity: VisualDensity.compact,
      iconSize: 20,
      onPressed: onPressed,
      icon: Icon(
        isSaved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
        color: isSaved ? context.palette.accent : context.palette.textSecondary,
      ),
    );
  }
}

/// Small text action in the bottom row of a post card, preceded by a dot.
class _CardAction extends StatelessWidget {
  const _CardAction({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(left: AppSpacing.sm),
          child: Text('·', style: context.text.meta),
        ),
        InkWell(
          borderRadius: BorderRadius.circular(AppRadius.sm),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.sm,
            ),
            child: Text(label, style: context.text.action),
          ),
        ),
      ],
    );
  }
}
