import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// User settings that stay on the device between app launches. For now
/// this is the theme: follow the phone, always light or always dark.
///
/// Widgets read it through `SettingsScope.of(context)` and rebuild when it
/// changes, the same way as [AppState].
class SettingsController extends ChangeNotifier {
  SettingsController({ThemeMode themeMode = ThemeMode.system})
    : _themeMode = themeMode;

  static const String _themeModeKey = 'theme_mode';

  /// Reads the saved settings. Falls back to the defaults when nothing was
  /// saved yet or the storage cannot be read.
  static Future<SettingsController> load() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final String? saved = prefs.getString(_themeModeKey);
      return SettingsController(
        themeMode: ThemeMode.values.firstWhere(
          (ThemeMode mode) => mode.name == saved,
          orElse: () => ThemeMode.system,
        ),
      );
    } catch (_) {
      return SettingsController();
    }
  }

  ThemeMode _themeMode;

  ThemeMode get themeMode => _themeMode;

  /// Applies [mode] right away and saves it for the next launch.
  Future<void> setThemeMode(ThemeMode mode) async {
    if (mode == _themeMode) return;
    _themeMode = mode;
    notifyListeners();
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString(_themeModeKey, mode.name);
    } catch (_) {
      // Saving is best effort: the theme still applies until the app is
      // closed, it is only not remembered.
    }
  }
}
