import 'package:flutter/material.dart';

import '../app_routes.dart';
import '../models/post.dart';
import '../models/post_tag.dart';
import '../state/app_state.dart';
import '../state/app_state_scope.dart';
import '../theme/app_spacing.dart';
import '../widgets/empty_state.dart';
import '../widgets/feed_filter_bar.dart';
import '../widgets/post_card.dart';
import '../widgets/responsive_center.dart';

/// Wireframe 3 - Home Feed. Posts from all communities as cards. The bar
/// on top sorts them (New / Vote Count) and filters them by tag. Shown
/// inside the main shell.
class HomeFeedScreen extends StatefulWidget {
  const HomeFeedScreen({super.key});

  @override
  State<HomeFeedScreen> createState() => _HomeFeedScreenState();
}

class _HomeFeedScreenState extends State<HomeFeedScreen> {
  PostSort _sort = PostSort.newest;
  PostTag? _tag;

  @override
  Widget build(BuildContext context) {
    final AppState state = AppStateScope.of(context);
    final List<Post> posts = state.posts(sort: _sort, tag: _tag);

    return ResponsiveCenter(
      child: ListView.separated(
        // No side padding, so the filter bar can scroll edge to edge.
        padding: const EdgeInsets.only(
          top: AppSpacing.md,
          bottom: AppSpacing.fabClearance,
        ),
        // Item 0 is the filter bar, the posts follow.
        itemCount: posts.isEmpty ? 2 : posts.length + 1,
        separatorBuilder: (BuildContext context, int index) {
          return const SizedBox(height: AppSpacing.md);
        },
        itemBuilder: (BuildContext context, int index) {
          if (index == 0) {
            return FeedFilterBar(
              sort: _sort,
              onSortChanged: (PostSort sort) => setState(() => _sort = sort),
              tag: _tag,
              onTagChanged: (PostTag? tag) => setState(() => _tag = tag),
            );
          }
          if (posts.isEmpty) {
            return EmptyState(
              icon: Icons.forum_outlined,
              message: _tag == null
                  ? 'No posts yet. Tap + to write the first one.'
                  : 'No posts tagged "${_tag!.label}" yet.',
            );
          }
          final Post post = posts[index - 1];
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: PostCard(
              key: ValueKey<String>(post.id),
              post: post,
              onTap: () => AppRoutes.openPost(context, post.id),
            ),
          );
        },
      ),
    );
  }
}
