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
import 'community_avatar.dart';
import 'dialogs/ban_user_dialog.dart';
import 'dialogs/delete_post_dialog.dart';
import 'dialogs/report_post_dialog.dart';
import 'double_tap_upvote.dart';
import 'meta_line.dart';
import 'poll_view.dart';
import 'post_image.dart';
import 'share_sheet.dart';
import 'tag_chip.dart';
import 'user_avatar.dart';
import 'vote_control.dart';

/// A [Post] in a feed, laid out like the big social apps: a header with
/// the community's avatar, name, author and age, then the title, tags,
/// text, poll and photo, and a row of actions at the bottom (vote pill,
/// comments, share, save). Posts in a list are separated by a thin line,
/// edge to edge, instead of being boxed in cards.
///
/// Share opens the phone's share menu with the installed apps. Less common
/// actions are in the "⋯" menu of the header: **Copy link**; **Report** on
/// other users' posts; **Edit**, **Delete** and Mark solved / sold / found
/// on the user's own posts; **Pin** for the community's admins. Double
/// tapping the text or the photo upvotes the post. The same widget is used
/// on the Home Feed, Community Page, Search, Profile and Post Detail.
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

  /// Called when the post is tapped (opens Post Detail from the lists).
  final VoidCallback? onTap;

  /// Whether the header names the community. On a community's own page it
  /// names the author instead.
  final bool showCommunity;

  /// Whether a pinned post says so above the header. Only the community
  /// page sets this, because pinned posts are on top only there.
  final bool showPinned;

  /// When true the whole text is shown and there is no line under the post
  /// (Post Detail). Otherwise the text is cut after three lines.
  final bool expanded;

  /// When set, an **Edit** action is offered on the user's own posts.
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
    final AppPalette p = context.palette;
    final AppUser author = state.userById(post.authorId);
    final Community? community = state.communityById(post.communityId);
    final bool isOwn = state.isOwnPost(post);
    final bool namesCommunity = showCommunity && community != null;

    final MetaPart authorPart = MetaPart(
      isOwn ? '${author.handle} (you)' : author.handle,
      onTap: () => AppRoutes.openUser(context, author.id),
    );
    final MetaPart agePart = MetaPart(Formatters.timeAgo(post.createdAt));

    return Material(
      color: p.background,
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: expanded
              ? null
              : BoxDecoration(
                  border: Border(bottom: BorderSide(color: p.border)),
                ),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.xs,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              if (showPinned && post.isPinned) const _PinnedLabel(),
              // Only the author and the admins still see a post hidden by
              // reports; they are told why the others do not.
              if (post.isHiddenByReports)
                _ReportedLabel(count: post.reportCount),
              Row(
                children: <Widget>[
                  if (namesCommunity)
                    GestureDetector(
                      onTap: () =>
                          AppRoutes.openCommunity(context, community.id),
                      child: CommunityAvatar(name: community.name, radius: 18),
                    )
                  else
                    GestureDetector(
                      onTap: () => AppRoutes.openUser(context, author.id),
                      child: UserAvatar(
                        name: author.username,
                        radius: 18,
                        photo: author.photo,
                      ),
                    ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        if (namesCommunity) ...<Widget>[
                          MetaLine(
                            parts: <MetaPart>[
                              MetaPart(
                                community.displayName,
                                onTap: () => AppRoutes.openCommunity(
                                  context,
                                  community.id,
                                ),
                              ),
                            ],
                            style: context.text.label,
                          ),
                          MetaLine(
                            parts: <MetaPart>[authorPart, agePart],
                            showAlumniBadge: author.isAlumni,
                          ),
                        ] else ...<Widget>[
                          MetaLine(
                            parts: <MetaPart>[authorPart],
                            showAlumniBadge: author.isAlumni,
                            style: context.text.label,
                          ),
                          MetaLine(parts: <MetaPart>[agePart]),
                        ],
                      ],
                    ),
                  ),
                  _MoreMenu(actions: _menuActions(context, state, isOwn)),
                ],
              ),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.only(right: AppSpacing.sm),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    DoubleTapUpvote(
                      onDoubleTap: () => _upvote(state),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            post.title,
                            style: context.text.cardTitle,
                            maxLines: expanded ? null : 3,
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
                          if (post.content.isNotEmpty) ...<Widget>[
                            const SizedBox(height: 6),
                            Text(
                              post.content,
                              style: context.text.bodyMuted,
                              maxLines: expanded ? null : 3,
                              overflow: expanded ? null : TextOverflow.ellipsis,
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (post.poll != null) ...<Widget>[
                      const SizedBox(height: AppSpacing.md),
                      PollView(
                        poll: post.poll!,
                        onVote: (int option) {
                          state.votePoll(post.id, option);
                        },
                      ),
                    ],
                    if (post.hasImage) ...<Widget>[
                      const SizedBox(height: AppSpacing.md),
                      DoubleTapUpvote(
                        onDoubleTap: () => _upvote(state),
                        child: PostImage(url: post.imageUrl!),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              LayoutBuilder(
                builder: (BuildContext context, BoxConstraints box) {
                  // Small phones show Share as an icon only.
                  final bool narrow = box.maxWidth < 330;
                  return Row(
                    children: <Widget>[
                      VoteControl(
                        pill: true,
                        score: post.score,
                        userVote: post.userVote,
                        onUpvote: () => state.votePost(post.id, 1),
                        onDownvote: () => state.votePost(post.id, -1),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      _ActionPill(
                        icon: Icons.mode_comment_outlined,
                        label: Formatters.compactCount(
                          state.commentCount(post.id),
                        ),
                        tooltip: Formatters.commentCount(
                          state.commentCount(post.id),
                        ),
                        onTap: onTap,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      _ActionPill(
                        icon: Icons.ios_share_rounded,
                        label: narrow ? null : 'Share',
                        tooltip: 'Share',
                        onTap: () => _share(context, state),
                      ),
                      const Spacer(),
                      _SaveButton(
                        isSaved: state.isSaved(post.id),
                        onPressed: () => _toggleSaved(context, state),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: AppSpacing.xs),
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

  /// Entries of the "⋯" menu for this post and user.
  List<_MenuAction> _menuActions(
    BuildContext context,
    AppState state,
    bool isOwn,
  ) {
    return <_MenuAction>[
      if (isOwn && (post.tag?.canBeSolved ?? false))
        _MenuAction(
          label: post.isSolved
              ? 'Reopen'
              : 'Mark ${post.tag!.solvedLabel!.toLowerCase()}',
          icon: post.isSolved
              ? Icons.replay_rounded
              : Icons.check_circle_outline_rounded,
          onSelected: () => state.toggleSolved(post.id),
        ),
      if (state.isAdminOf(post.communityId))
        _MenuAction(
          label: post.isPinned ? 'Unpin' : 'Pin',
          icon: post.isPinned
              ? Icons.push_pin_outlined
              : Icons.push_pin_rounded,
          onSelected: () => state.togglePinned(post.id),
        ),
      _MenuAction(
        label: 'Copy link',
        icon: Icons.link_rounded,
        onSelected: () => copyLink(context, ShareLinks.post(post.id)),
      ),
      if (isOwn && onEdit != null)
        _MenuAction(
          label: 'Edit',
          icon: Icons.edit_outlined,
          onSelected: onEdit!,
        ),
      if (isOwn)
        _MenuAction(
          label: 'Delete',
          icon: Icons.delete_outline_rounded,
          destructive: true,
          onSelected: () => _delete(context),
        )
      else ...<_MenuAction>[
        // Hidden after enough reports: the community's admins decide.
        if (post.isHiddenByReports && state.canModerate(post))
          _MenuAction(
            label: 'Make visible',
            icon: Icons.visibility_outlined,
            onSelected: () {
              state.keepReportedPost(post.id);
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(
                  const SnackBar(content: Text('The post is visible again.')),
                );
            },
          ),
        if (state.canBan(post.authorId) && !state.isBanned(post.authorId))
          _MenuAction(
            label: 'Ban user',
            icon: Icons.block_rounded,
            destructive: true,
            onSelected: () async {
              final String handle = state.userById(post.authorId).handle;
              if (!await confirmBan(context, handle)) return;
              state.setBanned(post.authorId, banned: true);
            },
          ),
        if (state.canModerate(post))
          _MenuAction(
            label: 'Remove post',
            icon: Icons.remove_circle_outline_rounded,
            destructive: true,
            onSelected: () => _delete(context),
          ),
        _MenuAction(
          label: 'Hide post',
          icon: Icons.visibility_off_outlined,
          onSelected: () => hidePost(context, state, post.id),
        ),
        if (!post.reportedByMe)
          _MenuAction(
            label: 'Report',
            icon: Icons.flag_outlined,
            destructive: true,
            onSelected: () => showReportDialog(context, post.id),
          ),
      ],
    ];
  }
}

/// One entry of the "⋯" menu of a post.
class _MenuAction {
  const _MenuAction({
    required this.label,
    required this.icon,
    required this.onSelected,
    this.destructive = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback onSelected;

  /// Delete and Report are shown in red.
  final bool destructive;
}

/// "⋯" button in the header of a post that opens its less common actions.
class _MoreMenu extends StatelessWidget {
  const _MoreMenu({required this.actions});

  final List<_MenuAction> actions;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return PopupMenuButton<_MenuAction>(
      tooltip: 'More options',
      icon: Icon(Icons.more_horiz_rounded, color: p.textSecondary),
      position: PopupMenuPosition.under,
      onSelected: (_MenuAction action) => action.onSelected(),
      itemBuilder: (BuildContext context) => <PopupMenuEntry<_MenuAction>>[
        for (final _MenuAction action in actions)
          PopupMenuItem<_MenuAction>(
            value: action,
            child: Row(
              children: <Widget>[
                Icon(
                  action.icon,
                  size: 20,
                  color: action.destructive ? p.error : p.textSecondary,
                ),
                const SizedBox(width: AppSpacing.md),
                Text(
                  action.label,
                  style: context.text.body.copyWith(
                    color: action.destructive ? p.error : p.textPrimary,
                  ),
                ),
              ],
            ),
          ),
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
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        children: <Widget>[
          Icon(Icons.push_pin_rounded, size: 14, color: color),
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

/// Shown on a post hidden after [Post.hideAfterReports] reports.
class _ReportedLabel extends StatelessWidget {
  const _ReportedLabel({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final Color color = context.palette.error;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        children: <Widget>[
          Icon(Icons.flag_rounded, size: 14, color: color),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              'Hidden after $count reports, waiting for an admin',
              overflow: TextOverflow.ellipsis,
              style: context.text.meta.copyWith(
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Grey pill in the action row with an icon and a short label, e.g. the
/// number of comments or "Share".
class _ActionPill extends StatelessWidget {
  const _ActionPill({
    required this.icon,
    required this.label,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;

  /// Shown next to the icon; null for an icon-only pill.
  final String? label;
  final String tooltip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final BorderRadius radius = BorderRadius.circular(AppRadius.pill);
    return Tooltip(
      message: tooltip,
      child: Material(
        color: p.surfaceMuted,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(icon, size: 17, color: p.textSecondary),
                if (label != null) ...<Widget>[
                  const SizedBox(width: 6),
                  Text(
                    label!,
                    style: context.text.label.copyWith(
                      color: p.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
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
      iconSize: 22,
      onPressed: onPressed,
      icon: Icon(
        isSaved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
        color: isSaved ? context.palette.accent : context.palette.textSecondary,
      ),
    );
  }
}

/// "Hide post" in the "⋯" menu: the post is no longer shown to the user,
/// without reporting it. The snack bar can undo it.
void hidePost(BuildContext context, AppState state, String postId) {
  state.setPostHidden(postId, hidden: true);
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: const Text("Post hidden. You won't see it again."),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () => state.setPostHidden(postId, hidden: false),
        ),
      ),
    );
}
