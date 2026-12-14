import 'package:flutter/material.dart';

import '../models/post_tag.dart';
import '../state/app_state.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import 'pill_dropdown.dart';
import 'pill_tabs.dart';

/// The row above a feed: the sort chip, then one chip per tag to show only
/// questions, items for sale and so on. Scrolls sideways on small phones.
/// Used on the Home Feed and on the Community Page. The Home Feed also
/// passes [scope] to show a chip that switches between the user's
/// communities and all communities.
class FeedFilterBar extends StatelessWidget {
  const FeedFilterBar({
    super.key,
    required this.sort,
    required this.onSortChanged,
    required this.tag,
    required this.onTagChanged,
    this.scope,
    this.onScopeChanged,
  });

  final PostSort sort;
  final ValueChanged<PostSort> onSortChanged;

  /// The selected tag, or null for all posts.
  final PostTag? tag;
  final ValueChanged<PostTag?> onTagChanged;

  /// Which communities the feed shows, or null to hide the scope chip.
  final FeedScope? scope;
  final ValueChanged<FeedScope>? onScopeChanged;

  @override
  Widget build(BuildContext context) {
    // Only a few chips, so a plain scrolling Row is enough (and builds
    // all of them, unlike a lazy ListView).
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: Row(
        children: <Widget>[
          if (scope != null && onScopeChanged != null) ...<Widget>[
            PillDropdown<FeedScope>(
              label: 'Feed',
              value: scope!,
              icon: Icons.dynamic_feed_outlined,
              options: <FeedScope, String>{
                for (final FeedScope option in FeedScope.values)
                  option: option.label,
              },
              onSelected: onScopeChanged!,
            ),
            const SizedBox(width: AppSpacing.sm),
          ],
          PillDropdown<PostSort>(
            label: 'Sort',
            value: sort,
            options: <PostSort, String>{
              for (final PostSort option in PostSort.values)
                option: option.label,
            },
            onSelected: onSortChanged,
          ),
          Container(
            width: 1,
            height: 20,
            margin: const EdgeInsets.symmetric(horizontal: 10),
            color: context.palette.border,
          ),
          ChoicePill(
            label: 'All',
            isSelected: tag == null,
            onTap: () => onTagChanged(null),
          ),
          for (final PostTag option in PostTag.values) ...<Widget>[
            const SizedBox(width: AppSpacing.sm),
            ChoicePill(
              label: option.filterLabel,
              isSelected: tag == option,
              onTap: () => onTagChanged(option),
            ),
          ],
        ],
      ),
    );
  }
}
