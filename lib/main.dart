import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'app.dart';
import 'firebase_options.dart';
import 'state/settings_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Connect to Firebase before anything else uses it.
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  // Load the saved theme before the first frame, so the app does not
  // flash in the wrong theme on start.
  final SettingsController settings = await SettingsController.load();
  runApp(SutoryApp(settings: settings));
}