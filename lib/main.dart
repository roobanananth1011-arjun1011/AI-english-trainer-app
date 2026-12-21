import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'app.dart';
import 'data/repositories/progress_repository.dart';
import 'data/repositories/settings_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase when native configuration files are present.
  // Otherwise, the app runs seamlessly with local persistent storage.
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp();
    }
  } catch (error) {
    debugPrint('Firebase not configured yet; using local cache: $error');
  }

  final progressRepository = FirestoreProgressRepository(
    userId: 'default_learner',
  );
  final settingsRepository = LocalSettingsRepository();

  runApp(
    KavyaApp(
      progressRepository: progressRepository,
      settingsRepository: settingsRepository,
    ),
  );
}
