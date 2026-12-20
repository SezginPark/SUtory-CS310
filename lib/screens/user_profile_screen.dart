import 'package:flutter/material.dart';

import '../app_routes.dart';
import '../models/app_user.dart';
import '../models/comment.dart';
import '../models/post.dart';
import '../state/app_state.dart';
import '../state/app_state_scope.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../widgets/dialogs/block_user_dialog.dart';
import '../widgets/empty_state.dart';
import '../widgets/post_card.dart';
import '../widgets/profile_header.dart';
import '../widgets/responsive_center.dart';
import '../widgets/segmented_control.dart';

/// Another user's profile: the same header as the Profile tab, with their
/// posts and comments. Opened by tapping a username on a post or comment.
/// The "⋯" menu blocks or unblocks the user.
class UserProfileScreen extends StatefulWidget {
  const UserProfileScreen({super.key, required this.userId});

  final String userId;

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  /// 0 = Posts, 1 = Comments.
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final AppState state = AppStateScope.of(context);
    final AppUser user = state.userById(widget.userId);
    final List<Post> posts = state.postsBy(user.id);
    final List<Comment> comments = state.commentsBy(user.id);
    final bool isMe = user.id == state.currentUser.id;
    final bool blocked = state.isBlocked(user.id);

    return Scaffold(
      appBar: AppBar(
        actions: <Widget>[
          if (!isMe)
            PopupMenuButton<String>(
              tooltip: 'More',
              icon: const Icon(Icons.more_horiz_rounded),
              onSelected: (String _) => toggleBlockUser(context, user),
              itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                PopupMenuItem<String>(
                  value: 'block',
                  child: Row(
                    children: <Widget>[
                      Icon(
                        blocked ? Icons.lock_open_rounded : Icons.block_rounded,
                        size: 20,
                        color: blocked ? null : context.palette.error,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Flexible(
                        child: Text(
                          blocked
                              ? 'Unblock ${user.handle}'
                              : 'Block ${user.handle}',
                          overflow: TextOverflow.ellipsis,
                          style: blocked
                              ? null
                              : TextStyle(color: context.palette.error),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
      body: SafeArea(
        child: ResponsiveCenter(
          child: ListView(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
            children: <Widget>[
              // Posts run edge to edge; everything else keeps the side margins.
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: Column(
                  children: <Widget>[
                    ProfileHeader(
                      user: user,
                      postCount: posts.length,
                      commentCount: comments.length,
                      karma: state.karmaOf(user.id),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    if (blocked)
                      _BlockedNotice(
                        handle: user.handle,
                        onUnblock: () => toggleBlockUser(context, user),
                      )
                    else if (!isMe)
                      Center(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            shape: const StadiumBorder(),
                          ),
                          onPressed: () => AppRoutes.openChat(context, user.id),
                          icon: const Icon(Icons.chat_bubble_outline_rounded),
                          label: const Text('Message'),
                        ),
                      ),
                    const SizedBox(height: AppSpacing.lg),
                    SegmentedControl<int>(
                      value: _tab,
                      onChanged: (int tab) => setState(() => _tab = tab),
                      options: const <SegmentOption<int>>[
                        SegmentOption<int>(
                          value: 0,
                          label: 'Posts',
                          icon: Icons.article_outlined,
                        ),
                        SegmentOption<int>(
                          value: 1,
                          label: 'Comments',
                          icon: Icons.chat_bubble_outline_rounded,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              if (_tab != 1) const Divider(height: 1),
              if (_tab == 0) ...<Widget>[
                if (posts.isEmpty)
                  EmptyState(
                    icon: Icons.article_outlined,
                    message: '${user.handle} has not posted anything yet.',
                  ),
                for (final Post post in posts)
                  PostCard(
                    key: ValueKey<String>(post.id),
                    post: post,
                    onTap: () => AppRoutes.openPost(context, post.id),
                  ),
              ] else ...<Widget>[
                if (comments.isEmpty)
                  EmptyState(
                    icon: Icons.chat_bubble_outline,
                    message: '${user.handle} has not commented yet.',
                  ),
                for (final Comment comment in comments)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      0,
                      AppSpacing.lg,
                      AppSpacing.md,
                    ),
                    child: ProfileCommentCard(
                      key: ValueKey<String>(comment.id),
                      comment: comment,
                      postTitle: state.postById(comment.postId)?.title ?? '',
                      onTap: () => AppRoutes.openPost(context, comment.postId),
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

/// Shown on the profile of a user the current user blocked.
class _BlockedNotice extends StatelessWidget {
  const _BlockedNotice({required this.handle, required this.onUnblock});

  final String handle;
  final VoidCallback onUnblock;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Container(
      key: const ValueKey<String>('blocked-notice'),
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: p.surfaceMuted,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Column(
        children: <Widget>[
          Icon(Icons.block_rounded, color: p.textSecondary),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'You blocked $handle. Their posts, comments and messages are '
            'hidden.',
            style: context.text.bodyMuted,
            textAlign: TextAlign.center,
          ),
          TextButton(onPressed: onUnblock, child: const Text('Unblock')),
        ],
      ),
    );
  }
}
