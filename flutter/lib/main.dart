import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/services/firebase_options.dart';
import 'core/services/notification_service.dart';
import 'features/settings/data/settings_repository.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await NotificationService().initialize();

  // Re-schedule daily reminder on startup (handles reinstall / app update).
  if (!kIsWeb) {
    try {
      final settings = await PrefsSettingsRepository().load();
      if (settings.notificationsEnabled) {
        await NotificationService().scheduleDailyReminder(
          hour: settings.reminderHour,
          minute: settings.reminderMinute,
          title: 'Time for your quests',
          body: 'Your adventure awaits. What will you conquer today?',
        );
        await NotificationService().scheduleStreakWarning(
          hour: (settings.reminderHour + 2) % 24,
          minute: settings.reminderMinute,
        );
      }
    } catch (_) {
      // Notifications are non-critical — continue without them.
    }
  }

  // Firebase: initialise and wire Crashlytics. Skipped gracefully when the
  // placeholder firebase_options.dart is still in use (before `flutterfire
  // configure` is run). Replace firebase_options.dart with real credentials
  // from the Firebase console to activate crash reporting and analytics.
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    FlutterError.onError =
        FirebaseCrashlytics.instance.recordFlutterFatalError;
    PlatformDispatcher.instance.onError = (error, stack) {
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
      return true;
    };
  } catch (_) {
    // Firebase not configured yet — app continues without crash reporting.
  }

  runApp(const ProviderScope(child: LifeQuestApp()));
}
