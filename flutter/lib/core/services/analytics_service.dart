import 'package:firebase_analytics/firebase_analytics.dart';

/// Thin wrapper around FirebaseAnalytics with typed event methods.
///
/// Every call is guarded with try/catch so the app never crashes if Firebase
/// is not configured (placeholder google-services.json) or the plugin is
/// unavailable on the current platform.
class AnalyticsService {
  static final AnalyticsService _instance = AnalyticsService._();
  factory AnalyticsService() => _instance;
  AnalyticsService._();

  FirebaseAnalytics get _fa => FirebaseAnalytics.instance;

  Future<void> logQuestCompleted({
    required String questId,
    required int xpEarned,
    required String difficulty,
  }) async {
    try {
      await _fa.logEvent(
        name: 'quest_completed',
        parameters: {
          'quest_id': questId,
          'xp_earned': xpEarned,
          'difficulty': difficulty,
        },
      );
    } catch (_) {}
  }

  Future<void> logLevelUp({
    required int level,
    required int totalXp,
  }) async {
    try {
      await _fa.logLevelUp(level: level);
      await _fa.logEvent(
        name: 'level_up',
        parameters: {'level': level, 'lifetime_xp': totalXp},
      );
    } catch (_) {}
  }

  Future<void> logAchievementEarned({required String achievementId}) async {
    try {
      await _fa.logUnlockAchievement(id: achievementId);
    } catch (_) {}
  }

  Future<void> logStreakMilestone({required int days}) async {
    try {
      await _fa.logEvent(
        name: 'streak_milestone',
        parameters: {'days': days},
      );
    } catch (_) {}
  }

  Future<void> logFocusSessionCompleted({required int durationSeconds}) async {
    try {
      await _fa.logEvent(
        name: 'focus_session_completed',
        parameters: {'duration_seconds': durationSeconds},
      );
    } catch (_) {}
  }
}
