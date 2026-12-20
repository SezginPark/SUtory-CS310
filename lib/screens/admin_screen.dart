import 'package:flutter/material.dart';

import '../app_routes.dart';
import '../models/app_user.dart';
import '../models/community.dart';
import '../models/report_record.dart';
import '../state/app_state.dart';
import '../state/app_state_scope.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/community_avatar.dart';
import '../widgets/dialogs/ban_user_dialog.dart';
import '../widgets/empty_state.dart';
import '../widgets/responsive_center.dart';
import '../widgets/segmented_control.dart';
import '../widgets/user_avatar.dart';
import '../utils/turkish_text.dart';
import 'moderation_screen.dart';

/// The parts of the Admin panel.
enum _AdminTab { reports, users, communities }

/// The Admin panel: the Home tab of the app moderators (and of the admin
/// account, see `AppAdmin`). A new report shows up here as soon as a user
/// files it. The admin removes the reported content, dismisses the reports
/// or bans the author; bans and unbans any user; and deletes communities.
class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  _AdminTab _tab = _AdminTab.reports;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final AppState state = AppStateScope.of(context);
    final List<ReportedItem> reports = state.moderationQueue;
    final List<Community> communities = state.communities;

    final List<Widget> items = <Widget>[
      Text('Admin panel', style: context.text.heading),
      const SizedBox(height: 2),
      Text(
        'Signed in as ${state.currentUser.handle}',
        style: context.text.meta,
      ),
      const SizedBox(height: AppSpacing.md),
      Row(
        children: <Widget>[
          Expanded(
            child: _StatTile(
              icon: Icons.flag_rounded,
              label: 'Open reports',
              value: reports.length,
              highlighted: reports.isNotEmpty,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: _StatTile(
              icon: Icons.block_rounded,
              label: 'Banned',
              value: state.bannedUsers.length,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: _StatTile(
              icon: Icons.groups_rounded,
              label: 'Communities',
              value: communities.length,
            ),
          ),
        ],
      ),
      const SizedBox(height: AppSpacing.lg),
      SegmentedControl<_AdminTab>(
        value: _tab,
        onChanged: (_AdminTab tab) => setState(() => _tab = tab),
        options: const <SegmentOption<_AdminTab>>[
          SegmentOption<_AdminTab>(
            value: _AdminTab.reports,
            label: 'Reports',
            icon: Icons.flag_outlined,
          ),
          SegmentOption<_AdminTab>(
            value: _AdminTab.users,
            label: 'Users',
            icon: Icons.people_outline_rounded,
          ),
          SegmentOption<_AdminTab>(
            value: _AdminTab.communities,
            label: 'Groups',
            icon: Icons.groups_outlined,
          ),
        ],
      ),
      const SizedBox(height: AppSpacing.md),
      ...switch (_tab) {
        _AdminTab.reports => _reportItems(reports),
        _AdminTab.users => _userItems(state),
        _AdminTab.communities => _communityItems(communities),
      },
    ];

    return ResponsiveCenter(
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: items,
      ),
    );
  }

  List<Widget> _reportItems(List<ReportedItem> reports) {
    if (reports.isEmpty) {
      return const <Widget>[
        EmptyState(
          icon: Icons.verified_user_outlined,
          message: 'No open reports. All clear!',
        ),
      ];
    }
    return <Widget>[
      for (final ReportedItem item in reports)
        ReportedItemCard(
          key: ValueKey<String>('admin-report-${item.targetId}'),
          item: item,
        ),
    ];
  }

  List<Widget> _userItems(AppState state) {
    final String query = _query.trim();
    final List<AppUser> users = <AppUser>[
      for (final AppUser user in state.allUsers)
        if (query.isEmpty ||
            TurkishText.matches(user.username, query) ||
            TurkishText.matches(user.email, query))
          user,
    ];
    return <Widget>[
      TextField(
        decoration: const InputDecoration(
          hintText: 'Search users',
          prefixIcon: Icon(Icons.search_rounded),
        ),
        onChanged: (String value) => setState(() => _query = value),
      ),
      const SizedBox(height: AppSpacing.sm),
      if (users.isEmpty)
        const EmptyState(
          icon: Icons.people_outline_rounded,
          message: 'No users found.',
        ),
      for (final AppUser user in users)
        _UserRow(key: ValueKey<String>('admin-user-${user.id}'), user: user),
    ];
  }

  List<Widget> _communityItems(List<Community> communities) {
    if (communities.isEmpty) {
      return const <Widget>[
        EmptyState(
          icon: Icons.groups_outlined,
          message: 'There are no communities.',
        ),
      ];
    }
    return <Widget>[
      for (final Community community in communities)
        _CommunityRow(
          key: ValueKey<String>('admin-community-${community.id}'),
          community: community,
        ),
    ];
  }
}

/// A number with a label, at the top of the Admin panel.
class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.label,
    required this.value,
    this.highlighted = false,
  });

  final IconData icon;
  final String label;
  final int value;

  /// Drawn in red, e.g. while there are open reports.
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Color color = highlighted ? p.error : p.accent;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 18, color: color),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '$value',
            style: context.text.heading.copyWith(color: p.textPrimary),
          ),
          Text(
            label,
            style: context.text.meta,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

/// One user with the reports against them and Ban / Unban.
class _UserRow extends StatelessWidget {
  const _UserRow({super.key, required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context) {
    final AppState state = AppStateScope.of(context);
    final AppPalette p = context.palette;
    final bool banned = state.isBanned(user.id);
    final int reports = state.reportsAgainst(user.id);
    final String details = <String>[
      if (user.email.isNotEmpty) user.email,
      if (reports > 0) '$reports ${reports == 1 ? 'report' : 'reports'}',
    ].join(' · ');

    return InkWell(
      onTap: () => AppRoutes.openUser(context, user.id),
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Row(
          children: <Widget>[
            UserAvatar(name: user.username, photo: user.photo),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    user.handle,
                    style: context.text.cardTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (details.isNotEmpty)
                    Text(
                      details,
                      style: context.text.meta.copyWith(
                        color: reports > 0 ? p.error : null,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
            if (state.canBan(user.id)) ...<Widget>[
              const SizedBox(width: AppSpacing.sm),
              if (banned)
                OutlinedButton(
                  onPressed: () => _setBanned(context, state, false),
                  child: const Text('Unban'),
                )
              else
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: p.error,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () => _setBanned(context, state, true),
                  child: const Text('Ban'),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _setBanned(
    BuildContext context,
    AppState state,
    bool banned,
  ) async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    if (banned && !await confirmBan(context, user.handle)) return;
    state.setBanned(user.id, banned: banned);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            banned
                ? '${user.handle} was banned.'
                : '${user.handle} was unbanned.',
          ),
        ),
      );
  }
}

/// One community with Delete.
class _CommunityRow extends StatelessWidget {
  const _CommunityRow({super.key, required this.community});

  final Community community;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return InkWell(
      onTap: () => AppRoutes.openCommunity(context, community.id),
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Row(
          children: <Widget>[
            CommunityAvatar(name: community.name),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    community.displayName,
                    style: context.text.cardTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    '${Formatters.compactCount(community.memberCount)} members',
                    style: context.text.meta,
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Delete community',
              icon: Icon(Icons.delete_outline_rounded, color: p.error),
              onPressed: () => _delete(context),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _delete(BuildContext context) async {
    final AppState state = AppStateScope.read(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final bool confirmed =
        await showDialog<bool>(
          context: context,
          builder: (BuildContext dialogContext) => AlertDialog(
            scrollable: true,
            title: Text('Delete ${community.displayName}?'),
            content: const Text(
              "The community and all of its posts are deleted for everyone. "
              "This can't be undone.",
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: dialogContext.palette.error,
                  foregroundColor: Colors.white,
                ),
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: const Text('Delete'),
              ),
            ],
          ),
        ) ??
        false;
    if (!confirmed) return;
    state.deleteCommunity(community.id);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text('${community.displayName} was deleted.')),
      );
  }
}
