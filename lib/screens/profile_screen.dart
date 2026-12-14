import 'package:flutter/material.dart';

import '../app_routes.dart';
import '../models/app_user.dart';
import '../models/comment.dart';
import '../models/post.dart';
import '../state/app_state.dart';
import '../state/app_state_scope.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/alumni_badge.dart';
import '../widgets/empty_state.dart';
import '../widgets/post_card.dart';
import '../widgets/responsive_center.dart';
import '../widgets/segmented_control.dart';
import '../widgets/user_avatar.dart';

/// Wireframe 9 - Profile. The user's info and karma, with tabs for their
/// own posts, their comments and the posts they saved. Log out lives in
/// Settings (gear icon in the app bar). Shown inside the main shell.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  /// 0 = Posts, 1 = Comments, 2 = Saved.
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final AppState state = AppStateScope.of(context);
    final AppUser user = state.currentUser;
    final List<Post> posts = state.myPosts;
    final List<Comment> comments = state.myComments;
    final List<Post> saved = state.savedPosts;

    return ResponsiveCenter(
      child: ListView(
        padding: AppSpacing.screen,
        children: <Widget>[
          const SizedBox(height: AppSpacing.sm),
          Center(child: _AvatarRing(name: user.username)),
          const SizedBox(height: AppSpacing.md),
          Text(
            user.handle,
            style: context.text.heading,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 2),
          Text(
            'Joined ${Formatters.monthYear(user.joinedAt)}',
            style: context.text.meta,
            textAlign: TextAlign.center,
          ),
          if (user.isAlumni) ...<Widget>[
            const SizedBox(height: AppSpacing.sm),
            const Center(child: AlumniBadge(large: true)),
          ],
          const SizedBox(height: AppSpacing.lg),
          _StatsRow(
            stats: <(String, String)>[
              (Formatters.compactCount(user.karma), 'Karma'),
              ('${posts.length}', 'Posts'),
              ('${comments.length}', 'Comments'),
            ],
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
              SegmentOption<int>(
                value: 2,
                label: 'Saved',
                icon: Icons.bookmark_border_rounded,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (_tab == 0) ...<Widget>[
            if (posts.isEmpty)
              const EmptyState(
                icon: Icons.article_outlined,
                message: 'You have not posted anything yet.',
              ),
            for (final Post post in posts) _postCard(context, post),
          ] else if (_tab == 2) ...<Widget>[
            if (saved.isEmpty)
              const EmptyState(
                icon: Icons.bookmark_border_rounded,
                message: 'Tap the bookmark on a post to save it for later.',
              ),
            for (final Post post in saved) _postCard(context, post),
          ] else ...<Widget>[
            if (comments.isEmpty)
              const EmptyState(
                icon: Icons.chat_bubble_outline,
                message: 'You have not commented on anything yet.',
              ),
            for (final Comment comment in comments)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: _ProfileCommentCard(
                  key: ValueKey<String>(comment.id),
                  comment: comment,
                  postTitle: state.postById(comment.postId)?.title ?? '',
                  onTap: () => AppRoutes.openPost(context, comment.postId),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _postCard(BuildContext context, Post post) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: PostCard(
        key: ValueKey<String>(post.id),
        post: post,
        onTap: () => AppRoutes.openPost(context, post.id),
      ),
    );
  }
}

/// The avatar inside a thin accent ring.
class _AvatarRing extends StatelessWidget {
  const _AvatarRing({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Container(
      padding: const EdgeInsets.all(2.5),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[p.accent, p.upvote],
        ),
      ),
      child: Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(color: p.background, shape: BoxShape.circle),
        child: UserAvatar(name: name, radius: 40),
      ),
    );
  }
}

/// Numbers under the name (karma, posts, comments), split by thin lines.
class _StatsRow extends StatelessWidget {
  const _StatsRow({required this.stats});

  /// (value, label) pairs.
  final List<(String, String)> stats;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        for (int i = 0; i < stats.length; i++) ...<Widget>[
          if (i > 0)
            Container(width: 0.6, height: 28, color: context.palette.border),
          Expanded(
            child: Column(
              children: <Widget>[
                Text(stats[i].$1, style: context.text.heading),
                Text(stats[i].$2, style: context.text.meta),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// One of the user's comments on the profile, with the post it belongs to.
class _ProfileCommentCard extends StatelessWidget {
  const _ProfileCommentCard({
    super.key,
    required this.comment,
    required this.postTitle,
    required this.onTap,
  });

  final Comment comment;
  final String postTitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'On: $postTitle',
                style: context.text.meta,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(comment.content, style: context.text.body),
              const SizedBox(height: AppSpacing.xs),
              Text(
                '${comment.score} points · '
                '${Formatters.timeAgo(comment.createdAt)}',
                style: context.text.meta,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
