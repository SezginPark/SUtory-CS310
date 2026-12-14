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

/// Wireframe 3 - Home Feed. Posts as cards, by default only from the
/// communities the user joined plus the user's own posts. The bar on top
/// switches to all communities, sorts the posts (New / Vote Count) and
/// filters them by tag. Shown inside the main shell.
class HomeFeedScreen extends StatefulWidget {
  const HomeFeedScreen({super.key});

  @override
  State<HomeFeedScreen> createState() => _HomeFeedScreenState();
}

class _HomeFeedScreenState extends State<HomeFeedScreen> {
  FeedScope _scope = FeedScope.joined;
  PostSort _sort = PostSort.newest;
  PostTag? _tag;

  String get _emptyMessage {
    if (_tag != null) return 'No posts tagged "${_tag!.label}" yet.';
    if (_scope == FeedScope.joined) {
      return 'Nothing here yet. Join communities to see their posts, '
          'or switch to All communities.';
    }
    return 'No posts yet. Tap + to write the first one.';
  }

  @override
  Widget build(BuildContext context) {
    final AppState state = AppStateScope.of(context);
    final List<Post> posts = state.homeFeed(
      scope: _scope,
      sort: _sort,
      tag: _tag,
    );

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
              scope: _scope,
              onScopeChanged: (FeedScope scope) =>
                  setState(() => _scope = scope),
              sort: _sort,
              onSortChanged: (PostSort sort) => setState(() => _sort = sort),
              tag: _tag,
              onTagChanged: (PostTag? tag) => setState(() => _tag = tag),
            );
          }
          if (posts.isEmpty) {
            return EmptyState(
              icon: Icons.forum_outlined,
              message: _emptyMessage,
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
