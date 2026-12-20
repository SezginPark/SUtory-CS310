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

/// Another user's profile: the same header as the Profile tab, with their
/// posts and comments. Opened by tapping a username on a post or comment.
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

    return Scaffold(
      appBar: AppBar(),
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
                    if (user.id != state.currentUser.id)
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
