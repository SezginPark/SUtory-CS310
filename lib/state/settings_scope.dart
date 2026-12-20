import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import 'settings_controller.dart';

/// Shortcuts for reading the [SettingsController].
///
/// The settings are provided with a
/// `ChangeNotifierProvider<SettingsController>` in `app.dart`; these helpers
/// only call Provider.
abstract final class SettingsScope {
  /// Reads the settings and subscribes the calling widget to changes.
  static SettingsController of(BuildContext context) =>
      context.watch<SettingsController>();

  /// Reads the settings without subscribing (for callbacks).
  static SettingsController read(BuildContext context) =>
      context.read<SettingsController>();
}
