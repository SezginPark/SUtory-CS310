import 'package:flutter/material.dart';

import '../data/sample_data.dart';
import '../models/app_user.dart';
import '../models/community.dart';
import '../state/app_state.dart';
import '../state/app_state_scope.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../widgets/app_buttons.dart';
import '../widgets/empty_state.dart';
import '../widgets/responsive_center.dart';
import '../widgets/user_avatar.dart';

/// Actions in the menu next to a member.
enum _MemberAction { makeAdmin, removeAdmin, remove }

/// "Members" on a community page, only for its admins. Join requests of a
/// private community come first, with Accept and Decline. Below is every
/// member: admins can give or take the admin role and remove members.
class MembersScreen extends StatelessWidget {
  const MembersScreen({super.key, required this.communityId});

  final String communityId;

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), duration: const Duration(seconds: 2)),
      );
  }

  void _answer(BuildContext context, AppUser user, {required bool accept}) {
    AppStateScope.read(
      context,
    ).answerJoinRequest(communityId, user.id, accept: accept);
    _showMessage(
      context,
      accept ? '@${user.username} is now a member' : 'Request declined',
    );
  }

  Future<void> _onAction(
    BuildContext context,
    Community community,
    AppUser user,
    _MemberAction action,
  ) async {
    final AppState state = AppStateScope.read(context);
    switch (action) {
      case _MemberAction.makeAdmin:
        state.setAdmin(communityId, user.id, admin: true);
        _showMessage(context, '@${user.username} is now an admin');
      case _MemberAction.removeAdmin:
        state.setAdmin(communityId, user.id, admin: false);
        _showMessage(context, '@${user.username} is no longer an admin');
      case _MemberAction.remove:
        final bool confirmed = await _confirmRemove(context, community, user);
        if (!confirmed || !context.mounted) return;
        state.removeMember(communityId, user.id);
        _showMessage(context, '@${user.username} was removed');
    }
  }

  Future<bool> _confirmRemove(
    BuildContext context,
    Community community,
    AppUser user,
  ) async {
    final bool? result = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: Text('Remove @${user.username}?'),
          content: Text(
            'They will leave ${community.displayName}. They can ask to join '
            'again later.',
          ),
          actionsAlignment: MainAxisAlignment.center,
          actions: <Widget>[
            SecondaryButton(
              label: 'Cancel',
              onPressed: () => Navigator.of(dialogContext).pop(false),
            ),
            PillFilledButton(
              label: 'Remove',
              onPressed: () => Navigator.of(dialogContext).pop(true),
            ),
          ],
        );
      },
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final AppState state = AppStateScope.of(context);
    final Community? community = state.communityById(communityId);
    if (community == null || !state.isAdminOf(communityId)) {
      return Scaffold(
        appBar: AppBar(title: const Text('Members')),
        body: const Center(
          child: EmptyState(
            icon: Icons.lock_outline_rounded,
            message: 'Only admins can manage the members.',
          ),
        ),
      );
    }

    final List<AppUser> requests = state.joinRequests(communityId);
    final List<AppUser> members = state.members(communityId);

    return Scaffold(
      appBar: AppBar(title: const Text('Members')),
      body: SafeArea(
        child: ResponsiveCenter(
          child: ListView(
            padding: const EdgeInsets.only(bottom: AppSpacing.xl),
            children: <Widget>[
              if (requests.isNotEmpty) ...<Widget>[
                _SectionTitle('Join requests · ${requests.length}'),
                for (final AppUser user in requests)
                  _PersonRow(
                    user: user,
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        IconButton(
                          tooltip: 'Decline',
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () =>
                              _answer(context, user, accept: false),
                        ),
                        PillFilledButton(
                          label: 'Accept',
                          onPressed: () => _answer(context, user, accept: true),
                        ),
                      ],
                    ),
                  ),
              ],
              _SectionTitle('Members · ${members.length}'),
              for (final AppUser user in members)
                _PersonRow(
                  user: user,
                  isAdmin: community.isAdmin(user.id),
                  isYou: user.id == SampleData.currentUserId,
                  trailing: user.id == SampleData.currentUserId
                      ? null
                      : _MemberMenu(
                          user: user,
                          isAdmin: community.isAdmin(user.id),
                          onSelected: (_MemberAction action) =>
                              _onAction(context, community, user, action),
                        ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.xs,
      ),
      child: Text(text, style: context.text.sectionTitle),
    );
  }
}

/// Avatar, username and an "Admin" line, with buttons at the end.
class _PersonRow extends StatelessWidget {
  const _PersonRow({
    required this.user,
    this.isAdmin = false,
    this.isYou = false,
    this.trailing,
  });

  final AppUser user;
  final bool isAdmin;
  final bool isYou;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: <Widget>[
          UserAvatar(name: user.username),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  isYou ? '@${user.username} (you)' : '@${user.username}',
                  style: context.text.cardTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (isAdmin)
                  Row(
                    children: <Widget>[
                      Icon(Icons.shield_outlined, size: 14, color: p.accent),
                      const SizedBox(width: 4),
                      Text(
                        'Admin',
                        style: context.text.meta.copyWith(
                          color: p.accent,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          if (trailing != null) ...<Widget>[
            const SizedBox(width: AppSpacing.sm),
            trailing!,
          ],
        ],
      ),
    );
  }
}

/// The "..." menu next to a member.
class _MemberMenu extends StatelessWidget {
  const _MemberMenu({
    required this.user,
    required this.isAdmin,
    required this.onSelected,
  });

  final AppUser user;
  final bool isAdmin;
  final ValueChanged<_MemberAction> onSelected;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<_MemberAction>(
      tooltip: 'Options for @${user.username}',
      icon: Icon(
        Icons.more_horiz_rounded,
        color: context.palette.textSecondary,
      ),
      onSelected: onSelected,
      itemBuilder: (BuildContext context) => <PopupMenuEntry<_MemberAction>>[
        if (isAdmin)
          const PopupMenuItem<_MemberAction>(
            value: _MemberAction.removeAdmin,
            child: Text('Remove admin'),
          )
        else ...<PopupMenuEntry<_MemberAction>>[
          const PopupMenuItem<_MemberAction>(
            value: _MemberAction.makeAdmin,
            child: Text('Make admin'),
          ),
          const PopupMenuItem<_MemberAction>(
            value: _MemberAction.remove,
            child: Text('Remove from community'),
          ),
        ],
      ],
    );
  }
}
