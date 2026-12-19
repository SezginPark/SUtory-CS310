import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// User settings that stay on the device between app launches: the theme
/// (follow the phone, always light or always dark) and the snow effect.
///
/// Widgets read it through `SettingsScope.of(context)` and rebuild when it
/// changes, the same way as `AppState`.
class SettingsController extends ChangeNotifier {
  SettingsController({
    ThemeMode themeMode = ThemeMode.system,
    bool snowEnabled = false,
  }) : _themeMode = themeMode,
       _snowEnabled = snowEnabled;

  static const String _themeModeKey = 'theme_mode';
  static const String _snowKey = 'snow_enabled';

  /// Reads the saved settings. Falls back to the defaults when nothing was
  /// saved yet or the storage cannot be read. The snow stays off until the
  /// user turns it on in Settings, so the app looks clean on first launch.
  static Future<SettingsController> load() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final String? savedTheme = prefs.getString(_themeModeKey);
      return SettingsController(
        themeMode: ThemeMode.values.firstWhere(
          (ThemeMode mode) => mode.name == savedTheme,
          orElse: () => ThemeMode.system,
        ),
        snowEnabled: prefs.getBool(_snowKey) ?? false,
      );
    } catch (_) {
      return SettingsController();
    }
  }

  ThemeMode _themeMode;
  bool _snowEnabled;

  ThemeMode get themeMode => _themeMode;

  /// Whether light snow falls over the app.
  bool get snowEnabled => _snowEnabled;

  /// Applies [mode] right away and saves it for the next launch.
  Future<void> setThemeMode(ThemeMode mode) async {
    if (mode == _themeMode) return;
    _themeMode = mode;
    notifyListeners();
    await _save((SharedPreferences prefs) {
      return prefs.setString(_themeModeKey, mode.name);
    });
  }

  /// Turns the snow effect on or off and saves the choice.
  Future<void> setSnowEnabled(bool enabled) async {
    if (enabled == _snowEnabled) return;
    _snowEnabled = enabled;
    notifyListeners();
    await _save((SharedPreferences prefs) => prefs.setBool(_snowKey, enabled));
  }

  /// Saving is best effort: the setting still applies until the app is
  /// closed, it is only not remembered.
  Future<void> _save(
    Future<bool> Function(SharedPreferences prefs) write,
  ) async {
    try {
      await write(await SharedPreferences.getInstance());
    } catch (_) {
      // Ignored on purpose, see above.
    }
  }
}
