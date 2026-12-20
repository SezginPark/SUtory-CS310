import 'package:flutter/material.dart';

import '../app_routes.dart';
import '../models/app_user.dart';
import '../state/app_state.dart';
import '../state/app_state_scope.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../widgets/dialogs/block_user_dialog.dart';
import '../widgets/empty_state.dart';
import '../widgets/responsive_center.dart';
import '../widgets/user_avatar.dart';

/// Settings -> Blocked users. Lists the users the current user blocked,
/// each with an Unblock button.
class BlockedUsersScreen extends StatelessWidget {
  const BlockedUsersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppState state = AppStateScope.of(context);
    final List<AppUser> users = state.blockedUsers
      ..sort((AppUser a, AppUser b) => a.username.compareTo(b.username));

    return Scaffold(
      appBar: AppBar(title: const Text('Blocked users')),
      body: SafeArea(
        child: ResponsiveCenter(
          child: users.isEmpty
              ? const EmptyState(
                  icon: Icons.block_rounded,
                  message:
                      'You have not blocked anyone. To block someone, open '
                      'their profile and tap ⋯.',
                )
              : ListView.separated(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                  itemCount: users.length,
                  separatorBuilder: (BuildContext context, int index) =>
                      const Divider(height: 1, indent: 72),
                  itemBuilder: (BuildContext context, int index) {
                    final AppUser user = users[index];
                    return ListTile(
                      key: ValueKey<String>(user.id),
                      leading: UserAvatar(
                        name: user.username,
                        photo: user.photo,
                      ),
                      title: Text(user.handle, style: context.text.cardTitle),
                      onTap: () => AppRoutes.openUser(context, user.id),
                      trailing: OutlinedButton(
                        onPressed: () => toggleBlockUser(context, user),
                        child: const Text('Unblock'),
                      ),
                    );
                  },
                ),
        ),
      ),
    );
  }
}
