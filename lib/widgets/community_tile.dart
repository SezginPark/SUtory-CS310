import 'package:flutter/material.dart';

import '../models/community.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import 'community_avatar.dart';
import 'join_button.dart';
import 'official_badge.dart';
import 'private_badge.dart';

/// One community row: avatar, name, member count, description and a Join
/// button.
/// Used on the Communities screen and in search results.
class CommunityTile extends StatelessWidget {
  const CommunityTile({
    super.key,
    required this.community,
    required this.onTap,
    this.onJoinPressed,
  });

  final Community community;
  final VoidCallback onTap;

  /// When null the Join button is hidden (search results).
  final VoidCallback? onJoinPressed;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        child: Row(
          children: <Widget>[
            CommunityAvatar(name: community.name, radius: 22),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Flexible(
                        child: Text(
                          community.displayName,
                          style: context.text.cardTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (community.isOfficial) ...<Widget>[
                        const SizedBox(width: 4),
                        const OfficialBadge(),
                      ],
                      if (community.isPrivate) ...<Widget>[
                        const SizedBox(width: 4),
                        const PrivateBadge(),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${Formatters.compactCount(community.memberCount)} members',
                    style: context.text.meta,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (community.description.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 2),
                    Text(
                      community.description,
                      style: context.text.meta.copyWith(
                        color: context.palette.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
            if (onJoinPressed != null) ...<Widget>[
              const SizedBox(width: AppSpacing.sm),
              JoinButton(
                isJoined: community.isJoined,
                isPrivate: community.isPrivate,
                isRequested: community.isRequested,
                onPressed: onJoinPressed!,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
