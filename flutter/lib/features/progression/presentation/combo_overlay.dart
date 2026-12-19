import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/haptics.dart';

/// Full-screen overlay celebrating a session combo milestone (3, 5, 7, 10
/// quests completed back-to-back). Auto-dismisses after 2000ms.
class ComboOverlay extends StatefulWidget {
  const ComboOverlay({
    super.key,
    required this.count,
    required this.onDismiss,
  });

  final int count;
  final VoidCallback onDismiss;

  @override
  State<ComboOverlay> createState() => _ComboOverlayState();
}

class _ComboOverlayState extends State<ComboOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  static const _labels = {
    3: 'ON FIRE',
    5: 'UNSTOPPABLE',
    7: 'LEGEND',
    10: 'TRANSCENDENT',
  };

  @override
  void initState() {
    super.initState();
    AppHaptics.levelUp();

    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    );

    _ctrl.addStatusListener((status) {
      if (status == AnimationStatus.completed) widget.onDismiss();
    });

    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final label = _labels[widget.count] ?? 'COMBO';

    return Center(
      child: Material(
        color: Colors.transparent,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Combo counter
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.accent, width: 2),
                borderRadius: BorderRadius.circular(28),
              ),
              alignment: Alignment.center,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '×${widget.count}',
                    style: AppType.heroLevel.copyWith(
                      color: AppColors.accent,
                      fontSize: 32,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: Gap.lg),
            Text('COMBO CHAIN', style: AppType.eyebrow),
            const SizedBox(height: Gap.xs),
            Text(
              label,
              style: AppType.sheetTitle.copyWith(color: AppColors.accent),
            ),
          ],
        ),
      ),
    );
  }
}
