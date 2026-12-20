import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sutory/state/settings_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('starts with the phone theme when nothing was saved', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SettingsController settings = await SettingsController.load();
    expect(settings.themeMode, ThemeMode.system);
  });

  test('remembers the chosen theme for the next launch', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SettingsController settings = await SettingsController.load();

    int notifications = 0;
    settings.addListener(() => notifications++);
    await settings.setThemeMode(ThemeMode.dark);
    expect(settings.themeMode, ThemeMode.dark);
    expect(notifications, 1);

    // Choosing the same theme again changes nothing.
    await settings.setThemeMode(ThemeMode.dark);
    expect(notifications, 1);

    final SettingsController reloaded = await SettingsController.load();
    expect(reloaded.themeMode, ThemeMode.dark);
  });

  test('snow is off until the user turns it on', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SettingsController settings = await SettingsController.load();
    expect(settings.snowEnabled, isFalse);

    await settings.setSnowEnabled(true);
    expect((await SettingsController.load()).snowEnabled, isTrue);
  });

  test('turning the snow off again is remembered', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'snow_enabled': true,
    });
    final SettingsController settings = await SettingsController.load();
    expect(settings.snowEnabled, isTrue);

    await settings.setSnowEnabled(false);
    expect((await SettingsController.load()).snowEnabled, isFalse);
  });

  test('ignores an unknown saved value', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'theme_mode': 'sepia',
    });
    final SettingsController settings = await SettingsController.load();
    expect(settings.themeMode, ThemeMode.system);
  });
}
