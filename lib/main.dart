import 'package:flutter/material.dart';

import 'app.dart';
import 'state/settings_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Load the saved theme before the first frame, so the app does not
  // flash in the wrong theme on start.
  final SettingsController settings = await SettingsController.load();
  runApp(SutoryApp(settings: settings));
}
