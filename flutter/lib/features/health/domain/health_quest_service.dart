import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/services/health_service.dart';
import '../../progression/domain/xp_rules.dart';
import '../../quests/domain/quest.dart';

/// Auto-creates and auto-completes the daily step quest (code 'STP').
///
/// The step quest is recreated every calendar day. If the player reaches
/// [stepTarget] steps, the quest is marked for auto-completion (the caller
/// does the actual completion through [QuestListNotifier]).
abstract final class HealthQuestService {
  static const stepTarget = 10000;
  static const questCode = 'STP';
  static const _kDay = 'health_step_quest.day';
  static const _kId = 'health_step_quest.id';

  static String _dayKey(DateTime d) => '${d.year}-${d.month}-${d.day}';

  /// True when no step quest has been created for today yet.
  static Future<bool> needsNewStepQuest() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getString(_kDay) ?? '') != _dayKey(DateTime.now());
  }

  static Future<void> _markCreated(int questId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kDay, _dayKey(DateTime.now()));
    await prefs.setInt(_kId, questId);
  }

  static Future<int?> storedStepQuestId() async {
    final prefs = await SharedPreferences.getInstance();
    final day = prefs.getString(_kDay) ?? '';
    if (day != _dayKey(DateTime.now())) return null;
    return prefs.getInt(_kId);
  }

  static Quest buildStepQuest() {
    return Quest(
      id: DateTime.now().millisecondsSinceEpoch + 1,
      code: questCode,
      name: 'Walk 10,000 Steps',
      desc: 'Hit your daily step goal to stay active and earn XP.',
      category: QuestCategory.health,
      difficulty: QuestDifficulty.medium,
      time: 'All day',
      due: 'Today',
      schedule: QuestSchedule.today,
    );
  }

  /// Create the step quest and persist today's date.
  static Future<Quest> createAndMark() async {
    final q = buildStepQuest();
    await _markCreated(q.id);
    return q;
  }

  /// Fetch current step count; return the step quest ID to auto-complete
  /// (or null if the target hasn't been reached).
  static Future<int?> stepQuestIdToComplete(List<Quest> quests) async {
    final steps = await HealthService().fetchTodaySteps();
    if (steps < stepTarget) return null;
    final id = await storedStepQuestId();
    if (id == null) return null;
    final q = quests.where((q) => q.id == id && !q.done).firstOrNull;
    return q?.id;
  }
}
