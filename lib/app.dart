import 'package:flutter/material.dart';

import 'app_routes.dart';
import 'state/app_state.dart';
import 'state/app_state_scope.dart';
import 'state/settings_controller.dart';
import 'state/settings_scope.dart';
import 'theme/app_theme.dart';
import 'widgets/snowfall.dart';

/// Root widget of SUtory. It owns the shared [AppState] and the user's
/// [SettingsController] and exposes them to every screen.
class SutoryApp extends StatefulWidget {
  const SutoryApp({super.key, this.settings});

  /// Settings loaded in `main`. Tests leave it out and get the defaults.
  final SettingsController? settings;

  @override
  State<SutoryApp> createState() => _SutoryAppState();
}

class _SutoryAppState extends State<SutoryApp> {
  final AppState _appState = AppState();
  late final SettingsController _settings =
      widget.settings ?? SettingsController();

  @override
  void dispose() {
    _appState.dispose();
    _settings.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SettingsScope(
      notifier: _settings,
      child: AppStateScope(
        notifier: _appState,
        // Only the theme mode rebuilds MaterialApp, not every state change.
        child: ListenableBuilder(
          listenable: _settings,
          builder: (BuildContext context, Widget? child) {
            return MaterialApp(
              title: 'SUtory',
              debugShowCheckedModeBanner: false,
              theme: AppTheme.light,
              darkTheme: AppTheme.dark,
              themeMode: _settings.themeMode,
              initialRoute: AppRoutes.login,
              routes: AppRoutes.routes,
              // The snow is drawn above every screen. It is skipped when
              // the phone asks for fewer animations.
              builder: (BuildContext context, Widget? child) {
                final bool showSnow =
                    _settings.snowEnabled &&
                    !MediaQuery.of(context).disableAnimations;
                return Stack(
                  fit: StackFit.expand,
                  children: <Widget>[child!, if (showSnow) const Snowfall()],
                );
              },
            );
          },
        ),
      ),
    );
  }
}
