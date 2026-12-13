import 'package:flutter/widgets.dart';

import 'settings_controller.dart';

/// Makes the [SettingsController] available to every widget below it.
class SettingsScope extends InheritedNotifier<SettingsController> {
  const SettingsScope({
    super.key,
    required SettingsController super.notifier,
    required super.child,
  });

  /// Reads the settings and subscribes the calling widget to changes.
  static SettingsController of(BuildContext context) {
    final SettingsScope? scope = context
        .dependOnInheritedWidgetOfExactType<SettingsScope>();
    assert(scope != null, 'No SettingsScope found above this widget.');
    return scope!.notifier!;
  }

  /// Reads the settings without subscribing (for callbacks).
  static SettingsController read(BuildContext context) {
    final SettingsScope? scope = context
        .getInheritedWidgetOfExactType<SettingsScope>();
    assert(scope != null, 'No SettingsScope found above this widget.');
    return scope!.notifier!;
  }
}
