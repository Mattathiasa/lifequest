import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../health/domain/health_quest_service.dart';
import '../../progression/application/progression_controller.dart';
import '../../settings/application/settings_controller.dart';
import '../../sync/application/sync_controller.dart';
import '../../sync/domain/sync_models.dart';
import '../data/prefs_quest_repository.dart';
import '../data/synced_quest_repository.dart';
import '../domain/boss_quest.dart';
import '../domain/quest.dart';
import '../domain/quest_repository.dart';

/// The quest repository — local-first with cloud sync; the cloud gateway
/// lives behind the same interface.
final questRepositoryProvider = Provider<QuestRepository>((ref) {
  final local = PrefsQuestRepository();
  final sync = ref.watch(syncProvider.notifier);
  final repo = SyncedQuestRepository(local: local, sync: sync);
  // Register for pull-on-connect: apply the remote store, then reload the
  // notifier state so open screens reflect the merge immediately.
  sync.registerStore(questsStoreKey, (data) async {
    await repo.applyRemote(data);
    await ref.read(questListProvider.notifier).load();
  });
  return repo;
});

/// State holder for the list of quests with loading and error states.
class QuestListNotifier extends Notifier<List<Quest>> {
  bool _isLoading = false;
  String? _error;

  bool get isLoading => _isLoading;
  String? get error => _error;

  @override
  List<Quest> build() => [];

  Future<void> load() async {
    _isLoading = true;
    _error = null;
    state = List.from(state);

    try {
      final repo = ref.read(questRepositoryProvider);
      var quests = await repo.getAll();
      state = quests;

      // Inject weekly boss quest when the week rolls over.
      await _ensureBossQuest(quests);

      // Inject daily step quest when health is enabled.
      await _ensureStepQuest(state);
    } catch (e) {
      _error = 'Failed to load quests. Pull to refresh.';
    } finally {
      _isLoading = false;
      state = List.from(state);
    }
  }

  Future<void> _ensureStepQuest(List<Quest> quests) async {
    if (kIsWeb) return;
    final healthEnabled =
        ref.read(settingsProvider).valueOrNull?.healthEnabled ?? false;
    if (!healthEnabled) return;

    try {
      final repo = ref.read(questRepositoryProvider);

      if (await HealthQuestService.needsNewStepQuest()) {
        // Remove any undone step quest from a previous day.
        for (final q in quests.where(
          (q) => q.code == HealthQuestService.questCode && !q.done,
        )) {
          await repo.delete(q.id);
        }
        final stepQuest = await HealthQuestService.createAndMark();
        await repo.add(stepQuest);
        final updated = await repo.getAll();
        state = updated;
      } else {
        // Auto-complete when target is reached.
        final idToComplete = await HealthQuestService.stepQuestIdToComplete(
          quests,
        );
        if (idToComplete != null) {
          await repo.complete(idToComplete);
          state = [
            for (final q in state)
              q.id == idToComplete
                  ? q.copyWith(done: true, completedAt: DateTime.now().toUtc())
                  : q,
          ];
        }
      }
    } catch (_) {
      // Health quest is non-critical — silently skip on error.
    }
  }

  Future<void> _ensureBossQuest(List<Quest> quests) async {
    try {
      final isNew = await BossQuestService.isNewWeek();
      if (!isNew) return;

      final repo = ref.read(questRepositoryProvider);

      // Remove last week's undone boss quest (completed ones stay as history).
      for (final b in quests.where((q) => q.isBoss && !q.done)) {
        await repo.delete(b.id);
      }

      final history = ref.read(historyProvider);
      final boss = await BossQuestService.generateAndMark(history);
      await repo.add(boss);

      final updated = await repo.getAll();
      state = updated;
    } catch (_) {
      // Boss quest is non-critical — silently skip on error.
    }
  }

  /// Reload from the repository (used after a cloud pull replaces the store).
  Future<void> reload() => load();

  Future<void> complete(int questId) async {
    final repo = ref.read(questRepositoryProvider);
    await repo.complete(questId);
    state = [
      for (final q in state) q.id == questId ? q.copyWith(done: true) : q,
    ];
  }

  Future<void> add(Quest quest) async {
    final repo = ref.read(questRepositoryProvider);
    await repo.add(quest);
    state = [quest, ...state];
  }

  Future<void> delete(int questId) async {
    final repo = ref.read(questRepositoryProvider);
    await repo.delete(questId);
    state = [
      for (final q in state)
        if (q.id != questId) q,
    ];
  }

  Future<void> update(Quest quest) async {
    final repo = ref.read(questRepositoryProvider);
    await repo.update(quest);
    state = [
      for (final q in state)
        if (q.id == quest.id) quest else q,
    ];
  }

  /// Restore a completed quest back to the active board.
  ///
  /// Clears [Quest.done] and [Quest.completedAt], resets schedule to
  /// [QuestSchedule.today] so it appears in the Today tab immediately.
  Future<void> restore(int questId) async {
    final repo = ref.read(questRepositoryProvider);
    final quest = state.firstWhere((q) => q.id == questId);
    final restored = quest.copyWith(
      done: false,
      schedule: QuestSchedule.today,
      completedAt: null,
    );
    await repo.update(restored);
    state = [for (final q in state) q.id == questId ? restored : q];
  }
}

final questListProvider = NotifierProvider<QuestListNotifier, List<Quest>>(
  QuestListNotifier.new,
);
