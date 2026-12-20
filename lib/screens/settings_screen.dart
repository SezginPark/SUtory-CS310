import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_routes.dart';
import '../state/app_state.dart';
import '../state/app_state_scope.dart';
import '../state/auth_controller.dart';
import '../state/settings_controller.dart';
import '../state/settings_scope.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../widgets/responsive_center.dart';
import '../widgets/segmented_control.dart';

/// Settings, opened from the gear icon on the Profile tab: the theme
/// choice (System / Light / Dark), the snow effect, the notification
/// settings and Log out.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  /// Signs out of Firebase, then goes back to Login. The whole screen stack
  /// is removed, so Back cannot return to the app.
  Future<void> _logOut(BuildContext context) async {
    AppStateScope.read(context).selectTab(0);
    await context.read<AuthController>().signOut();
    if (!context.mounted) return;
    AppRoutes.logOut(context);
  }

  @override
  Widget build(BuildContext context) {
    final SettingsController settings = SettingsScope.of(context);
    final AppState state = AppStateScope.of(context);
    final AppPalette p = context.palette;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SafeArea(
        child: ResponsiveCenter(
          child: ListView(
            padding: AppSpacing.screen,
            children: <Widget>[
              const _SectionLabel('Appearance'),
              _SettingsGroup(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text('Theme', style: context.text.sectionTitle),
                      const SizedBox(height: 2),
                      Text(
                        'Follow your phone, or always use light or dark.',
                        style: context.text.meta,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      SegmentedControl<ThemeMode>(
                        value: settings.themeMode,
                        onChanged: settings.setThemeMode,
                        options: const <SegmentOption<ThemeMode>>[
                          SegmentOption<ThemeMode>(
                            value: ThemeMode.system,
                            label: 'System',
                            icon: Icons.brightness_auto_outlined,
                          ),
                          SegmentOption<ThemeMode>(
                            value: ThemeMode.light,
                            label: 'Light',
                            icon: Icons.light_mode_outlined,
                          ),
                          SegmentOption<ThemeMode>(
                            value: ThemeMode.dark,
                            label: 'Dark',
                            icon: Icons.dark_mode_outlined,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              _SettingsGroup(
                child: SwitchListTile(
                  value: settings.snowEnabled,
                  onChanged: settings.setSnowEnabled,
                  secondary: const Icon(Icons.ac_unit_rounded),
                  title: const Text('Christmas mode'),
                  subtitle: Text(
                    'Snow, lights and festive colours all over the app.',
                    style: context.text.meta,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              _SettingsGroup(
                child: ListTile(
                  leading: const Icon(Icons.notifications_none_rounded),
                  title: const Text('Notifications'),
                  subtitle: Text(
                    'Choose which notifications you get.',
                    style: context.text.meta,
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => AppRoutes.openNotificationSettings(context),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              _SettingsGroup(
                child: ListTile(
                  leading: const Icon(Icons.block_rounded),
                  title: const Text('Blocked users'),
                  subtitle: Text(
                    'People whose posts and messages you do not see.',
                    style: context.text.meta,
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => AppRoutes.openBlockedUsers(context),
                ),
              ),
              if (state.isModerator) ...<Widget>[
                const SizedBox(height: AppSpacing.md),
                _SettingsGroup(
                  child: ListTile(
                    leading: const Icon(Icons.shield_outlined),
                    title: const Text('Moderation'),
                    subtitle: Text(
                      'Reported posts and comments in every community.',
                      style: context.text.meta,
                    ),
                    trailing: Badge(
                      isLabelVisible: state.moderationQueue.isNotEmpty,
                      label: Text('${state.moderationQueue.length}'),
                      backgroundColor: p.error,
                      textColor: Colors.white,
                      child: const Icon(Icons.chevron_right_rounded),
                    ),
                    onTap: () => AppRoutes.openModeration(context),
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.xl),
              const _SectionLabel('Account'),
              _SettingsGroup(
                child: ListTile(
                  leading: Icon(Icons.logout_rounded, color: p.error),
                  title: Text('Log out', style: TextStyle(color: p.error)),
                  onTap: () => _logOut(context),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              Text(
                'SUtory 1.0 · CS310 Group 43',
                style: context.text.meta.copyWith(color: p.textTertiary),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Small grey title above a group of settings.
class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(
        left: AppSpacing.xs,
        bottom: AppSpacing.sm,
      ),
      child: Text(
        text.toUpperCase(),
        style: context.text.meta.copyWith(
          fontWeight: FontWeight.w600,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}

/// Rounded box around one or more settings rows.
class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(child: child);
  }
}
