import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import 'app_state.dart';

/// Shortcuts for reading the shared [AppState].
///
/// The state is provided to the whole app with a
/// `ChangeNotifierProvider<AppState>` in `app.dart`; these helpers only call
/// Provider, so screens can keep writing `AppStateScope.of(context)`.
abstract final class AppStateScope {
  /// Reads the state and subscribes the calling widget to changes, like
  /// `context.watch<AppState>()`.
  static AppState of(BuildContext context) => context.watch<AppState>();

  /// Reads the state without subscribing, like `context.read<AppState>()`.
  /// Use this inside callbacks such as `onPressed`.
  static AppState read(BuildContext context) => context.read<AppState>();
}
