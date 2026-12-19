import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/formatters.dart';
import '../../progression/application/progression_controller.dart';
import '../../progression/domain/completion_event.dart';
import '../../progression/domain/stats.dart';
import '../../quests/domain/quest.dart';
import '../application/coach_advice_provider.dart';

class ProgressPage extends ConsumerWidget {
  const ProgressPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prog = ref.watch(progressionStateProvider);
    final history = ref.watch(historyProvider);
    final now = DateTime.now();

    // Compute real stats from history
    final weeklyXp = GameStats.weeklyXp(history, now);
    final totalWeeklyXp = weeklyXp.fold<int>(0, (sum, v) => sum + v);
    final dailyCounts = GameStats.dailyCounts(history, now, days: 42);
    final xpByCategory = GameStats.xpByCategory(history);
    final totalXp = xpByCategory.values.fold<int>(0, (sum, v) => sum + v);

    // Compute completion rate from daily counts (days with quests done)
    final daysActive = dailyCounts.where((c) => c > 0).length;
    final completionRate = daysActive > 0
        ? ((daysActive / dailyCounts.length) * 100).round()
        : 0;

    return Container(
      decoration: const BoxDecoration(gradient: AppColors.screen),
      child: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: Gap.gutter),
              sliver: SliverList.list(
                children: [
                  const SizedBox(height: Gap.md),
                  Text('Progress', style: AppType.screenTitle),

                  const SizedBox(height: Gap.xl),

                  // Stat tiles row
                  Row(
                    children: [
                      Expanded(
                        child: _StatPanel(
                          value: '$completionRate%',
                          label: 'COMPLETION',
                          color: AppColors.accent,
                        ),
                      ),
                      const SizedBox(width: Gap.sm),
                      Expanded(
                        child: _StatPanel(
                          value: '${prog.streak}',
                          label: 'STREAK',
                        ),
                      ),
                      const SizedBox(width: Gap.sm),
                      Expanded(
                        child: _StatPanel(
                          value: '${prog.recordStreak}',
                          label: 'RECORD',
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: Gap.xl),

                  // Weekly XP panel
                  _PanelCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${Formatters.thousands(totalWeeklyXp)} TOTAL',
                          style: AppType.eyebrow,
                        ),
                        const SizedBox(height: Gap.md),
                        _WeeklyXpChart(data: weeklyXp),
                      ],
                    ),
                  ),

                  const SizedBox(height: Gap.md),

                  // Consistency heatmap
                  _PanelCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _ConsistencyGrid(dailyCounts: dailyCounts),
                        const SizedBox(height: Gap.sm),
                        Text(
                          'LAST 6 WEEKS · LIME = QUESTS CLEARED',
                          style: AppType.microLabel,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: Gap.md),

                  // Where your XP goes
                  _PanelCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('WHERE YOUR XP GOES', style: AppType.eyebrow),
                        const SizedBox(height: Gap.md),
                        if (totalXp > 0) ...[
                          _XpBreakdown(
                            label: 'Health',
                            pct: _catPct(xpByCategory, 'health', totalXp),
                            color: AppColors.accent,
                          ),
                          const SizedBox(height: 10),
                          _XpBreakdown(
                            label: 'Learning',
                            pct: _catPct(xpByCategory, 'learning', totalXp),
                            color: AppColors.accent.withValues(alpha: 0.7),
                          ),
                          const SizedBox(height: 10),
                          _XpBreakdown(
                            label: 'Productivity',
                            pct: _catPct(xpByCategory, 'productivity', totalXp),
                            color: AppColors.slate,
                          ),
                          const SizedBox(height: 10),
                          _XpBreakdown(
                            label: 'Mindfulness',
                            pct: _catPct(xpByCategory, 'mindfulness', totalXp),
                            color: AppColors.slate.withValues(alpha: 0.7),
                          ),
                          const SizedBox(height: 10),
                          _XpBreakdown(
                            label: 'Social',
                            pct: _catPct(xpByCategory, 'social', totalXp),
                            color: AppColors.muted,
                          ),
                        ] else
                          Text(
                            'Complete quests to see your XP breakdown',
                            style: AppType.body,
                          ),
                      ],
                    ),
                  ),

                  const SizedBox(height: Gap.md),

                  // Coach card
                  const _CoachCard(),

                  const SizedBox(height: Gap.md),

                  // History
                  _HistorySection(history: history),

                  const SizedBox(height: 100), // bottom nav clearance
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  int _catPct(Map<dynamic, int> xpByCategory, String category, int totalXp) {
    if (totalXp == 0 || xpByCategory.isEmpty) return 0;
    try {
      final key = xpByCategory.keys.firstWhere((k) => k.name == category);
      final catXp = xpByCategory[key] ?? 0;
      return totalXp > 0 ? ((catXp / totalXp) * 100).round() : 0;
    } catch (_) {
      return 0;
    }
  }
}

class _StatPanel extends StatelessWidget {
  const _StatPanel({required this.value, required this.label, this.color});

  final String value;
  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(Radii.card),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: AppType.statValue.copyWith(
              color: color ?? AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(label, style: AppType.metaLabel),
        ],
      ),
    );
  }
}

class _PanelCard extends StatelessWidget {
  const _PanelCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(Radii.card),
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
  }
}

class _WeeklyXpChart extends StatelessWidget {
  const _WeeklyXpChart({required this.data});

  final List<int> data;

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty || data.every((v) => v == 0)) {
      return SizedBox(
        height: 112,
        child: Center(child: Text('No XP data yet', style: AppType.body)),
      );
    }

    final maxVal = data.reduce((a, b) => a > b ? a : b);
    final bestIdx = data.indexOf(maxVal);
    final labels = GameStats.weekdayLabels(DateTime.now());

    return Column(
      children: [
        // Bars
        SizedBox(
          height: 112,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: List.generate(7, (i) {
              final h = maxVal > 0 ? (data[i] / maxVal) * 112 : 0.0;
              final isBest = i == bestIdx && data[i] > 0;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: h),
                    duration: const Duration(milliseconds: 500),
                    curve: Curves.easeOut,
                    builder: (_, v, child) => Container(
                      height: v,
                      decoration: BoxDecoration(
                        color: isBest
                            ? AppColors.accent
                            : AppColors.trackInactive,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
        const SizedBox(height: Gap.xs),
        // Day labels
        Row(
          children: List.generate(7, (i) {
            final isBest = i == bestIdx && data[i] > 0;
            return Expanded(
              child: Text(
                labels[i],
                style: AppType.metaLabel.copyWith(
                  color: isBest ? AppColors.accent : AppColors.muted,
                ),
                textAlign: TextAlign.center,
              ),
            );
          }),
        ),
      ],
    );
  }
}

class _ConsistencyGrid extends StatelessWidget {
  const _ConsistencyGrid({required this.dailyCounts});

  final List<int> dailyCounts;

  @override
  Widget build(BuildContext context) {
    // Convert daily counts to intensity grid (14 columns × 3 rows)
    final intensities = <List<double>>[];
    for (var row = 0; row < 3; row++) {
      final rowData = <double>[];
      for (var col = 0; col < 14; col++) {
        final idx = row * 14 + col;
        if (idx < dailyCounts.length) {
          final count = dailyCounts[idx];
          // Map count to intensity: 0=none, 1-2=low, 3-4=medium, 5+=high
          final intensity = count == 0
              ? 0.0
              : count <= 2
              ? 0.15
              : count <= 4
              ? 0.75
              : 1.0;
          rowData.add(intensity);
        } else {
          rowData.add(0.0);
        }
      }
      intensities.add(rowData);
    }

    return Column(
      children: intensities.map((row) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 5),
          child: Row(
            children: row.map((intensity) {
              return Expanded(
                child: Container(
                  height: 14,
                  margin: const EdgeInsets.symmetric(horizontal: 2.5),
                  decoration: BoxDecoration(
                    color: intensity == 0
                        ? AppColors.surfaceIcon
                        : AppColors.accent.withValues(alpha: intensity),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              );
            }).toList(),
          ),
        );
      }).toList(),
    );
  }
}

class _XpBreakdown extends StatelessWidget {
  const _XpBreakdown({
    required this.label,
    required this.pct,
    required this.color,
  });

  final String label;
  final int pct;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: AppType.bodySmall),
            Text('$pct%', style: AppType.metaLabel),
          ],
        ),
        const SizedBox(height: 4),
        LayoutBuilder(
          builder: (_, constraints) {
            return Container(
              height: 5,
              width: constraints.maxWidth,
              decoration: BoxDecoration(
                color: AppColors.trackInactive,
                borderRadius: BorderRadius.circular(2.5),
              ),
              child: Align(
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: pct / 100,
                  child: Container(
                    height: 5,
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(2.5),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _CoachCard extends ConsumerWidget {
  const _CoachCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final advice = ref.watch(coachAdviceProvider);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: AppColors.heroCard,
        borderRadius: BorderRadius.circular(Radii.card),
        border: Border.all(color: AppColors.accentBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(advice.icon, style: const TextStyle(fontSize: 18)),
              const SizedBox(width: Gap.sm),
              Text(advice.tag, style: AppType.eyebrow),
            ],
          ),
          const SizedBox(height: Gap.sm),
          Text(
            advice.headline,
            style: AppType.cardTitle.copyWith(color: AppColors.textPrimary),
          ),
          const SizedBox(height: Gap.xs),
          Text(advice.body, style: AppType.body),
        ],
      ),
    );
  }
}

/// Collapsible history list showing the last 50 completion events.
class _HistorySection extends StatefulWidget {
  const _HistorySection({required this.history});

  final List<CompletionEvent> history;

  @override
  State<_HistorySection> createState() => _HistorySectionState();
}

class _HistorySectionState extends State<_HistorySection> {
  bool _expanded = false;
  static const _pageSize = 20;
  int _shown = _pageSize;

  @override
  Widget build(BuildContext context) {
    final reversed = widget.history.reversed.toList();
    final total = reversed.length;
    if (total == 0) return const SizedBox.shrink();

    final visible = reversed.take(_shown).toList();

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(Radii.card),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          // Header row (always visible)
          GestureDetector(
            onTap: () => setState(() => _expanded = !_expanded),
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  Expanded(child: Text('HISTORY', style: AppType.eyebrow)),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.canvas,
                      borderRadius: BorderRadius.circular(Radii.chip),
                    ),
                    child: Text(
                      '$total',
                      style: AppType.code.copyWith(
                        color: AppColors.accent,
                        fontSize: 11,
                      ),
                    ),
                  ),
                  const SizedBox(width: Gap.sm),
                  Icon(
                    _expanded ? Icons.expand_less : Icons.expand_more,
                    size: 18,
                    color: AppColors.slate,
                  ),
                ],
              ),
            ),
          ),

          if (_expanded) ...[
            Divider(height: 1, color: AppColors.border),
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: visible.length,
              separatorBuilder: (_, _) =>
                  Divider(height: 1, color: AppColors.border),
              itemBuilder: (_, i) => _HistoryRow(event: visible[i]),
            ),
            if (_shown < total)
              GestureDetector(
                onTap: () => setState(() => _shown += _pageSize),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  alignment: Alignment.center,
                  child: Text(
                    'Show older (${total - _shown} more)',
                    style: AppType.buttonSecondary.copyWith(
                      color: AppColors.slate,
                    ),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({required this.event});

  final CompletionEvent event;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      child: Row(
        children: [
          // Category code chip
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.canvas,
              borderRadius: BorderRadius.circular(Radii.chip),
              border: Border.all(color: AppColors.border),
            ),
            alignment: Alignment.center,
            child: Text(
              _categoryCode(event.category),
              style: AppType.code.copyWith(
                color: AppColors.accent,
                fontSize: 9,
              ),
            ),
          ),
          const SizedBox(width: Gap.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _categoryLabel(event.category),
                  style: AppType.bodySmall,
                ),
                Text(
                  _relativeDate(event.at),
                  style: AppType.metaLabel,
                ),
              ],
            ),
          ),
          Text(
            '+${event.xp} XP',
            style: AppType.code.copyWith(
              color: AppColors.accent,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  String _categoryLabel(QuestCategory cat) => cat.label;

  String _categoryCode(QuestCategory cat) {
    return switch (cat) {
      QuestCategory.health => 'HLT',
      QuestCategory.learning => 'LRN',
      QuestCategory.productivity => 'PRD',
      QuestCategory.social => 'SOC',
      QuestCategory.finance => 'FIN',
      QuestCategory.mindfulness => 'MND',
    };
  }

  String _relativeDate(DateTime at) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(at.year, at.month, at.day);
    final diff = today.difference(day).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    if (diff < 7) return '$diff days ago';
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${months[at.month - 1]} ${at.day}';
  }
}
