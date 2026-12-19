import '../../quests/domain/quest.dart';
import '../domain/completion_event.dart';
import '../domain/progression_state.dart';
import '../domain/stats.dart';

/// Derives a display title for the player based on their progression and
/// activity history. Returns the first title whose threshold is met.
String computeTitle(ProgressionState prog, List<CompletionEvent> history) {
  if (prog.streak >= 30) return 'the Unbroken';
  if (prog.streak >= 14) return 'the Dedicated';
  if (prog.streak >= 7) return 'the Persistent';
  if (GameStats.nightOwl(history)) return 'the Night Owl';
  final hpXp = GameStats.xpByCategory(history)[QuestCategory.health] ?? 0;
  if (hpXp > 1000) return 'the Strong';
  final learnXp = GameStats.xpByCategory(history)[QuestCategory.learning] ?? 0;
  if (learnXp > 1000) return 'the Scholar';
  if (prog.level >= 10) return 'the Veteran';
  if (prog.level >= 5) return 'the Seasoned';
  return 'the Adventurer';
}
