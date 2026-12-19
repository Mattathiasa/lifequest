import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/health_service.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/utils/haptics.dart';
import '../../progression/domain/xp_rules.dart';
import '../../quests/domain/quest.dart';
import '../data/settings_repository.dart';
import '../domain/app_settings.dart';

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (_) => PrefsSettingsRepository(),
);

/// Loads and persists [AppSettings]. The app gates onboarding on this.
class SettingsController extends AsyncNotifier<AppSettings> {
  @override
  Future<AppSettings> build() async {
    final s = await ref.read(settingsRepositoryProvider).load();
    AppHaptics.enabled = s.hapticsEnabled;
    return s;
  }

  AppSettings get _current => state.valueOrNull ?? const AppSettings();

  Future<void> _update(AppSettings next) async {
    AppHaptics.enabled = next.hapticsEnabled;
    state = AsyncData(next);
    await ref.read(settingsRepositoryProvider).save(next);
  }

  /// Finish onboarding with the chosen difficulty and name.
  Future<void> completeOnboarding({
    required DifficultyMode difficulty,
    required String name,
  }) async {
    final trimmed = name.trim();
    await _update(
      _current.copyWith(
        onboarded: true,
        difficultyMode: difficulty,
        displayName: trimmed.isEmpty ? 'Adventurer' : trimmed,
      ),
    );
  }

  Future<void> setDifficulty(DifficultyMode mode) =>
      _update(_current.copyWith(difficultyMode: mode));

  Future<void> setDisplayName(String name) {
    final trimmed = name.trim();
    return _update(
      _current.copyWith(displayName: trimmed.isEmpty ? 'Adventurer' : trimmed),
    );
  }

  /// Send the user back through onboarding (keeps difficulty/name as defaults).
  Future<void> replayOnboarding() =>
      _update(_current.copyWith(onboarded: false));

  /// Toggle notifications on/off. Schedules or cancels the daily reminder.
  Future<void> toggleNotifications(bool enabled) async {
    await _update(_current.copyWith(notificationsEnabled: enabled));
    if (!kIsWeb) {
      if (enabled) {
        final granted = await NotificationService().requestPermission();
        if (granted) await _scheduleReminders(_current);
      } else {
        await NotificationService().cancelAll();
      }
    }
  }

  /// Set the reminder time and re-schedule if notifications are enabled.
  Future<void> setReminderTime(int hour, int minute) async {
    final next = _current.copyWith(reminderHour: hour, reminderMinute: minute);
    await _update(next);
    if (!kIsWeb && next.notificationsEnabled) {
      await _scheduleReminders(next);
    }
  }

  Future<void> _scheduleReminders(AppSettings s) async {
    await NotificationService().scheduleDailyReminder(
      hour: s.reminderHour,
      minute: s.reminderMinute,
      title: 'Time for your quests',
      body: 'Your adventure awaits. What will you conquer today?',
    );
    // Streak warning fires 2 hours after the daily reminder.
    await NotificationService().scheduleStreakWarning(
      hour: (s.reminderHour + 2) % 24,
      minute: s.reminderMinute,
    );
  }

  /// Set the theme mode.
  Future<void> setThemeMode(AppThemeMode mode) async {
    await _update(_current.copyWith(themeMode: mode));
  }

  /// Set the focus goals selected during onboarding.
  Future<void> setFocusGoals(List<QuestCategory> goals) async {
    await _update(_current.copyWith(focusGoals: goals));
  }

  /// Toggle haptic feedback on/off.
  Future<void> toggleHaptics(bool enabled) async {
    await _update(_current.copyWith(hapticsEnabled: enabled));
  }

  /// Toggle sound effects on/off.
  Future<void> toggleSound(bool enabled) async {
    await _update(_current.copyWith(soundEnabled: enabled));
  }

  /// Request health data permission and persist the result.
  Future<bool> enableHealth() async {
    if (kIsWeb) return false;
    final granted = await HealthService().requestPermission();
    if (granted) await _update(_current.copyWith(healthEnabled: true));
    return granted;
  }

  /// Disable health data access.
  Future<void> disableHealth() async {
    await _update(_current.copyWith(healthEnabled: false));
  }
}

final settingsProvider = AsyncNotifierProvider<SettingsController, AppSettings>(
  SettingsController.new,
);

/// The chosen difficulty mode — drives XP rewards everywhere. Defaults to
/// balanced while settings are still loading.
final difficultyModeProvider = Provider<DifficultyMode>((ref) {
  return ref.watch(settingsProvider).valueOrNull?.difficultyMode ??
      DifficultyMode.balanced;
});

/// The player's display name (defaults while loading).
final displayNameProvider = Provider<String>((ref) {
  return ref.watch(settingsProvider).valueOrNull?.displayName ?? 'Adventurer';
});

/// The player's avatar initials.
final initialsProvider = Provider<String>((ref) {
  return ref.watch(settingsProvider).valueOrNull?.initials ?? 'A';
});

/// The current theme mode.
final themeModeProvider = Provider<AppThemeMode>((ref) {
  return ref.watch(settingsProvider).valueOrNull?.themeMode ??
      AppThemeMode.dark;
});

/// The user's focus goals selected during onboarding.
final focusGoalsProvider = Provider<List<QuestCategory>>((ref) {
  return ref.watch(settingsProvider).valueOrNull?.focusGoals ?? [];
});

/// Whether haptic feedback is enabled.
final hapticsEnabledProvider = Provider<bool>((ref) {
  return ref.watch(settingsProvider).valueOrNull?.hapticsEnabled ?? true;
});

/// Whether sound effects are enabled.
final soundEnabledProvider = Provider<bool>((ref) {
  return ref.watch(settingsProvider).valueOrNull?.soundEnabled ?? true;
});

/// Whether health data access is enabled.
final healthEnabledProvider = Provider<bool>((ref) {
  return ref.watch(settingsProvider).valueOrNull?.healthEnabled ?? false;
});
