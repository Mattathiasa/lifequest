import '../../quests/domain/quest.dart';

/// A player added as a friend — stored locally.
class Friend {
  const Friend({
    required this.code,
    required this.name,
    required this.level,
    required this.streak,
    this.topCategories = const [],
  });

  final String code;
  final String name;
  final int level;
  final int streak;
  final List<QuestCategory> topCategories;

  String get initials {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((s) => s.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '??';
    if (parts.length == 1) {
      final w = parts.first;
      return (w.length >= 2 ? w.substring(0, 2) : w).toUpperCase();
    }
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  Map<String, dynamic> toJson() => {
    'code': code,
    'name': name,
    'level': level,
    'streak': streak,
    'topCategories': topCategories.map((c) => c.name).toList(),
  };

  factory Friend.fromJson(Map<String, dynamic> json) => Friend(
    code: json['code'] as String? ?? '??????',
    name: json['name'] as String? ?? 'Adventurer',
    level: (json['level'] as num?)?.toInt() ?? 1,
    streak: (json['streak'] as num?)?.toInt() ?? 0,
    topCategories:
        (json['topCategories'] as List<dynamic>?)
            ?.map(
              (e) => QuestCategory.values.firstWhere(
                (c) => c.name == e,
                orElse: () => QuestCategory.productivity,
              ),
            )
            .toList() ??
        [],
  );
}
