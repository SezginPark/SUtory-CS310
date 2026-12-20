import 'package:flutter/material.dart';

import '../models/app_user.dart';
import '../models/comment.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import 'alumni_badge.dart';
import 'user_avatar.dart';

/// Top of a profile: photo, username, join date, alumni badge, bio and
/// the karma / posts / comments numbers. Used on the user's own Profile tab and
/// on other users' profiles.
class ProfileHeader extends StatelessWidget {
  const ProfileHeader({
    super.key,
    required this.user,
    required this.postCount,
    required this.commentCount,
    this.karma,
  });

  final AppUser user;

  /// Karma to show; defaults to the karma saved on the user.
  final int? karma;
  final int postCount;
  final int commentCount;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const SizedBox(height: AppSpacing.sm),
        Center(
          child: _AvatarRing(name: user.username, photo: user.photo),
        ),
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
        if (user.bio.isNotEmpty) ...<Widget>[
          const SizedBox(height: AppSpacing.md),
          Text(
            user.bio,
            key: const ValueKey<String>('profile-bio'),
            style: context.text.body,
            textAlign: TextAlign.center,
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        _StatsRow(
          stats: <(String, String)>[
            (Formatters.compactCount(karma ?? user.karma), 'Karma'),
            ('$postCount', 'Posts'),
            ('$commentCount', 'Comments'),
          ],
        ),
      ],
    );
  }
}

/// The avatar inside a thin accent ring.
class _AvatarRing extends StatelessWidget {
  const _AvatarRing({required this.name, required this.photo});

  final String name;
  final String photo;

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
        child: UserAvatar(name: name, radius: 40, photo: photo),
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

/// One comment on a profile, with the title of the post it belongs to.
class ProfileCommentCard extends StatelessWidget {
  const ProfileCommentCard({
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
