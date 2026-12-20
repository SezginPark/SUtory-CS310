import 'package:flutter/material.dart';

import '../app_routes.dart';
import '../models/app_user.dart';
import '../models/comment.dart';
import '../models/post.dart';
import '../state/app_state.dart';
import '../state/app_state_scope.dart';
import '../theme/app_spacing.dart';
import '../widgets/empty_state.dart';
import '../widgets/post_card.dart';
import '../widgets/profile_header.dart';
import '../widgets/responsive_center.dart';
import '../widgets/segmented_control.dart';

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
    final List<Post> posts = state.postsBy(user.id);
    final List<Comment> comments = state.commentsBy(user.id);
    final List<Post> saved = state.savedPosts;

    return ResponsiveCenter(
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
                Center(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      shape: const StadiumBorder(),
                    ),
                    onPressed: () => AppRoutes.openEditProfile(context),
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('Edit profile'),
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
                    SegmentOption<int>(
                      value: 2,
                      label: 'Saved',
                      icon: Icons.bookmark_border_rounded,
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
    );
  }

  Widget _postCard(BuildContext context, Post post) {
    return PostCard(
      key: ValueKey<String>(post.id),
      post: post,
      onTap: () => AppRoutes.openPost(context, post.id),
    );
  }
}
