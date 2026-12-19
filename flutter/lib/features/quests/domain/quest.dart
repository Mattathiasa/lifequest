import '../../progression/domain/xp_rules.dart';

/// A single quest in the adventure.
class Quest {
  const Quest({
    required this.id,
    required this.code,
    required this.name,
    required this.desc,
    required this.category,
    required this.difficulty,
    required this.time,
    required this.due,
    required this.schedule,
    this.done = false,
    this.completedAt,
    this.isBoss = false,
  });

  final int id;
  final String code;
  final String name;
  final String desc;
  final QuestCategory category;
  final QuestDifficulty difficulty;
  final String time;
  final String due;
  final QuestSchedule schedule;
  final bool done;

  /// ISO-8601 UTC timestamp set when the quest is marked done.
  final DateTime? completedAt;

  /// Boss quests are weekly auto-generated challenges with 5× XP.
  final bool isBoss;

  static const int bossXp = 2500;

  /// Computed XP reward for this quest (balanced mode; boss quests always 2500).
  int get xp =>
      isBoss ? bossXp : XpRules.reward(difficulty, DifficultyMode.balanced);

  Quest copyWith({
    String? code,
    String? name,
    String? desc,
    QuestCategory? category,
    QuestDifficulty? difficulty,
    String? time,
    String? due,
    QuestSchedule? schedule,
    bool? done,
    Object? completedAt = _sentinel,
    bool? isBoss,
  }) {
    return Quest(
      id: id,
      code: code ?? this.code,
      name: name ?? this.name,
      desc: desc ?? this.desc,
      category: category ?? this.category,
      difficulty: difficulty ?? this.difficulty,
      time: time ?? this.time,
      due: due ?? this.due,
      schedule: schedule ?? this.schedule,
      done: done ?? this.done,
      completedAt: completedAt == _sentinel
          ? this.completedAt
          : completedAt as DateTime?,
      isBoss: isBoss ?? this.isBoss,
    );
  }

  static const _sentinel = Object();

  Map<String, dynamic> toJson() => {
    'id': id,
    'code': code,
    'name': name,
    'desc': desc,
    'category': category.name,
    'difficulty': difficulty.name,
    'time': time,
    'due': due,
    'schedule': schedule.name,
    'done': done,
    if (completedAt != null) 'completedAt': completedAt!.toIso8601String(),
    if (isBoss) 'isBoss': true,
  };

  factory Quest.fromJson(Map<String, dynamic> json) => Quest(
    id: (json['id'] as num).toInt(),
    code: json['code'] as String,
    name: json['name'] as String,
    desc: json['desc'] as String,
    category: QuestCategory.values.firstWhere(
      (c) => c.name == json['category'],
      orElse: () => QuestCategory.productivity,
    ),
    difficulty: QuestDifficulty.values.firstWhere(
      (d) => d.name == json['difficulty'],
      orElse: () => QuestDifficulty.medium,
    ),
    time: json['time'] as String,
    due: json['due'] as String,
    schedule: QuestSchedule.values.firstWhere(
      (s) => s.name == json['schedule'],
      orElse: () => QuestSchedule.today,
    ),
    done: json['done'] as bool? ?? false,
    completedAt: json['completedAt'] != null
        ? DateTime.tryParse(json['completedAt'] as String)
        : null,
    isBoss: json['isBoss'] as bool? ?? false,
  );
}

enum QuestCategory {
  health,
  learning,
  productivity,
  social,
  finance,
  mindfulness;

  String get label => switch (this) {
    QuestCategory.health => 'Health',
    QuestCategory.learning => 'Learning',
    QuestCategory.productivity => 'Productivity',
    QuestCategory.social => 'Social',
    QuestCategory.finance => 'Finance',
    QuestCategory.mindfulness => 'Mindfulness',
  };

  String get uppercase => label.toUpperCase();
}

enum QuestSchedule { today, upcoming, recurring }
