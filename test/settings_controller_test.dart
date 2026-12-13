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

  test('snow is on by default only in winter', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    Future<bool> snowOn(DateTime now) async {
      return (await SettingsController.load(now: now)).snowEnabled;
    }

    expect(await snowOn(DateTime(2026, 12, 13)), isTrue);
    expect(await snowOn(DateTime(2027, 2, 1)), isTrue);
    expect(await snowOn(DateTime(2026, 6, 1)), isFalse);
  });

  test('turning the snow off is remembered, also in winter', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SettingsController settings = await SettingsController.load(
      now: DateTime(2026, 12, 13),
    );
    await settings.setSnowEnabled(false);
    expect(settings.snowEnabled, isFalse);

    final SettingsController reloaded = await SettingsController.load(
      now: DateTime(2026, 12, 20),
    );
    expect(reloaded.snowEnabled, isFalse);
  });

  test('ignores an unknown saved value', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'theme_mode': 'sepia',
    });
    final SettingsController settings = await SettingsController.load();
    expect(settings.themeMode, ThemeMode.system);
  });
}
