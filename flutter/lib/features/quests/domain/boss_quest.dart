import 'package:shared_preferences/shared_preferences.dart';

import '../../progression/domain/completion_event.dart';
import '../../progression/domain/stats.dart';
import '../../progression/domain/xp_rules.dart';
import 'quest.dart';

/// Weekly boss quest — 5× XP, generated from the player's dominant category.
abstract final class BossQuestService {
  static const _kWeek = 'boss_quest.week';

  /// Stable integer that increments every 7 days since a fixed epoch.
  static int _weekIndex() =>
      DateTime.now().millisecondsSinceEpoch ~/ (7 * 24 * 60 * 60 * 1000);

  static QuestCategory _dominantCategory(List<CompletionEvent> history) {
    if (history.isEmpty) return QuestCategory.productivity;
    final map = GameStats.xpByCategory(history);
    QuestCategory best = QuestCategory.productivity;
    int bestXp = -1;
    for (final e in map.entries) {
      if (e.value > bestXp) {
        bestXp = e.value;
        best = e.key;
      }
    }
    return best;
  }

  /// True when the stored week index doesn't match the current one.
  static Future<bool> isNewWeek() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getInt(_kWeek) ?? -1) != _weekIndex();
  }

  static Future<void> _markWeek() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kWeek, _weekIndex());
  }

  static Quest generate(List<CompletionEvent> history) {
    final cat = _dominantCategory(history);
    final (name, desc, time) = _template(cat);
    return Quest(
      id: DateTime.now().millisecondsSinceEpoch,
      code: 'BSS',
      name: name,
      desc: desc,
      category: cat,
      difficulty: QuestDifficulty.epic,
      time: time,
      due: 'This week',
      schedule: QuestSchedule.today,
      isBoss: true,
    );
  }

  /// Generate a boss quest and persist the week number.
  static Future<Quest> generateAndMark(List<CompletionEvent> history) async {
    final q = generate(history);
    await _markWeek();
    return q;
  }

  static (String, String, String) _template(QuestCategory cat) =>
      switch (cat) {
        QuestCategory.health => (
          'Master Workout',
          'Complete a full 60-minute workout pushing past your usual limits.',
          '60 min',
        ),
        QuestCategory.learning => (
          'Deep Study Session',
          'Study for 3 uninterrupted hours on a topic you want to master.',
          '3 hr',
        ),
        QuestCategory.productivity => (
          'Conquer the Week',
          'Clear your entire task list before midnight without distractions.',
          '90 min',
        ),
        QuestCategory.social => (
          'Community Builder',
          'Have 5 meaningful conversations or intentional connections today.',
          '2 hr',
        ),
        QuestCategory.finance => (
          'Financial Audit',
          'Review your budget, track all expenses, and set next week\'s goals.',
          '45 min',
        ),
        QuestCategory.mindfulness => (
          'Inner Peace Marathon',
          'Complete 60 minutes of meditation, journaling, or breathwork.',
          '60 min',
        ),
      };
}
