import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/haptics.dart';
import '../../../core/widgets/glass_sheet.dart';
import '../../backup/presentation/data_backup_sheet.dart';
import '../../quests/application/quest_generator.dart';
import '../../progression/application/progression_controller.dart';
import '../../progression/application/stats_providers.dart';
import '../../progression/domain/xp_rules.dart';
import '../../settings/application/settings_controller.dart';
import '../../settings/domain/app_settings.dart';
import '../../../core/services/notification_service.dart';
import '../../social/application/social_providers.dart';
import '../../social/presentation/friends_sheet.dart';
import '../../sync/application/sync_controller.dart';
import '../../sync/presentation/cloud_sync_sheet.dart';

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prog = ref.watch(progressionStateProvider);
    final displayName = ref.watch(displayNameProvider);
    final initials = ref.watch(initialsProvider);
    final mode = ref.watch(difficultyModeProvider);
    final questsDone = ref.watch(questsDoneProvider);
    final badgeCount = ref.watch(earnedBadgeCountProvider);
    final friendCode = ref.watch(friendCodeProvider).valueOrNull ?? '……';
    final friendCount = ref.watch(friendsProvider).valueOrNull?.length ?? 0;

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
                  Text('Profile', style: AppType.screenTitle),

                  const SizedBox(height: Gap.xl),

                  // Identity row
                  Row(
                    children: [
                      Container(
                        width: 64,
                        height: 64,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          gradient: AppColors.heroCard,
                          borderRadius: BorderRadius.circular(Radii.panel),
                          border: Border.all(color: AppColors.accentBorder),
                        ),
                        child: Text(
                          initials,
                          style: AppType.heroLevel.copyWith(
                            color: AppColors.accent,
                            fontSize: 20,
                          ),
                        ),
                      ),
                      const SizedBox(width: Gap.lg),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(displayName, style: AppType.sheetTitle),
                            const SizedBox(height: 2),
                            Text('Disciplined Adventurer', style: AppType.body),
                            const SizedBox(height: 4),
                            GestureDetector(
                              onTap: () {
                                Clipboard.setData(
                                  ClipboardData(
                                    text:
                                        'My LifeQuest friend code: $friendCode',
                                  ),
                                );
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Code copied.'),
                                    duration: Duration(seconds: 2),
                                  ),
                                );
                              },
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    friendCode,
                                    style: AppType.metaLabel.copyWith(
                                      color: AppColors.accent,
                                      letterSpacing: 2,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  const Icon(
                                    Icons.copy_outlined,
                                    size: 12,
                                    color: AppColors.muted,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: Gap.xl),

                  // Stat tiles
                  Row(
                    children: [
                      Expanded(
                        child: _ProfileStat(
                          value: Formatters.thousands(prog.lifetimeXp),
                          label: 'LIFETIME XP',
                          color: AppColors.accent,
                        ),
                      ),
                      const SizedBox(width: Gap.sm),
                      Expanded(
                        child: _ProfileStat(
                          value: questsDone.toString(),
                          label: 'QUESTS DONE',
                        ),
                      ),
                      const SizedBox(width: Gap.sm),
                      Expanded(
                        child: _ProfileStat(
                          value: badgeCount.toString(),
                          label: 'BADGES',
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: Gap.md),

                  // Streak freeze section
                  _StreakFreezeCard(
                    freezes: prog.streakFreezes,
                    canUse: prog.canUseStreakFreeze,
                    streak: prog.streak,
                    onUseFreeze: () => ref
                        .read(progressionProvider.notifier)
                        .useStreakFreeze(),
                    onBuyFreeze: () => _showBuyFreezeSheet(context, ref),
                  ),

                  const SizedBox(height: Gap.xl),

                  // Settings list
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(Radii.panel),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      children: [
                        _SettingsRow(
                          icon: Icons.dark_mode_outlined,
                          name: 'Appearance',
                          hint: ref.watch(themeModeProvider).label,
                          onTap: () => _showThemePicker(context, ref),
                        ),
                        _SettingsRow(
                          icon: Icons.notifications_outlined,
                          name: 'Notifications',
                          hint: 'Reminders, alerts',
                          onTap: () => _showNotificationSettings(context, ref),
                        ),
                        _SettingsRow(
                          icon: Icons.vibration,
                          name: 'Sound & Haptics',
                          hint: ref.watch(hapticsEnabledProvider)
                              ? 'Haptics on'
                              : 'Haptics off',
                          onTap: () => _showSoundHapticsSheet(context, ref),
                        ),
                        _SettingsRow(
                          icon: Icons.favorite_outline,
                          name: 'Health Data',
                          hint: ref.watch(healthEnabledProvider)
                              ? 'Connected'
                              : 'Not connected',
                          onTap: () => _toggleHealth(context, ref),
                        ),
                        _SettingsRow(
                          icon: Icons.signal_cellular_alt,
                          name: 'Difficulty',
                          hint: mode.label,
                          onTap: () =>
                              _showDifficultyPicker(context, ref, mode),
                        ),
                        _SettingsRow(
                          icon: Icons.backup_outlined,
                          name: 'Data & Backup',
                          hint: 'Export & restore JSON',
                          onTap: () => showDataBackupSheet(context),
                        ),
                        _SettingsRow(
                          icon: Icons.cloud_sync_outlined,
                          name: 'Cloud sync',
                          hint: ref.watch(cloudSyncHintProvider),
                          accent: ref.watch(cloudSyncAccentProvider),
                          onTap: () => showCloudSyncSheet(context),
                        ),
                        _SettingsRow(
                          icon: Icons.group_outlined,
                          name: 'Friends',
                          hint: friendCount == 0
                              ? 'No friends yet'
                              : '$friendCount adventurer${friendCount == 1 ? '' : 's'}',
                          onTap: () => showFriendsSheet(context),
                        ),
                        _SettingsRow(
                          icon: Icons.auto_awesome_outlined,
                          name: 'AI Quest Generator',
                          hint: ref
                              .watch(aiConfigProvider)
                              .when(
                                data: (cfg) => cfg.isEnabled
                                    ? 'Connected · ${cfg.model}'
                                    : 'Not configured',
                                loading: () => 'Loading…',
                                error: (e, st) => 'Not configured',
                              ),
                          accent: ref
                              .watch(aiConfigProvider)
                              .maybeWhen(
                                data: (cfg) => cfg.isEnabled,
                                orElse: () => false,
                              ),
                          onTap: () => _showAiSettingsSheet(context, ref),
                        ),
                        _SettingsRow(
                          icon: Icons.replay,
                          name: 'Replay intro',
                          hint: 'Run onboarding again',
                          onTap: () => ref
                              .read(settingsProvider.notifier)
                              .replayOnboarding(),
                        ),
                        _SettingsRow(
                          icon: Icons.person_outline,
                          name: 'Account',
                          hint: 'Email, password',
                          showDivider: false,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: Gap.xl),

                  // Footer
                  Center(
                    child: Text(
                      'LIFEQUEST 1.0 · LEVEL UP YOUR REAL LIFE',
                      style: AppType.microLabel.copyWith(
                        color: AppColors.faint,
                      ),
                    ),
                  ),

                  const SizedBox(height: 100), // bottom nav clearance
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileStat extends StatelessWidget {
  const _ProfileStat({required this.value, required this.label, this.color});

  final String value;
  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(Radii.card),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: AppType.value.copyWith(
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

class _StreakFreezeCard extends StatelessWidget {
  const _StreakFreezeCard({
    required this.freezes,
    required this.canUse,
    required this.streak,
    required this.onUseFreeze,
    required this.onBuyFreeze,
  });

  final int freezes;
  final bool canUse;
  final int streak;
  final VoidCallback onUseFreeze;
  final VoidCallback onBuyFreeze;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(Radii.card),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('❄️', style: TextStyle(fontSize: 20)),
              const SizedBox(width: Gap.sm),
              Text('Streak Freezes', style: AppType.cardTitle),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.accentSurface,
                  borderRadius: BorderRadius.circular(Radii.iconTile),
                ),
                child: Text(
                  '$freezes',
                  style: AppType.value.copyWith(color: AppColors.accent),
                ),
              ),
            ],
          ),
          const SizedBox(height: Gap.sm),
          Text(
            'Protect your $streak-day streak if you miss a day.',
            style: AppType.bodySmall.copyWith(color: AppColors.slate),
          ),
          const SizedBox(height: Gap.md),
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: canUse ? onUseFreeze : null,
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: canUse
                          ? AppColors.accent
                          : AppColors.trackInactive,
                      borderRadius: BorderRadius.circular(Radii.button),
                    ),
                    child: Text(
                      'Use freeze',
                      style: AppType.buttonPrimary.copyWith(
                        color: canUse ? AppColors.canvas : AppColors.muted,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: Gap.sm),
              Expanded(
                child: GestureDetector(
                  onTap: onBuyFreeze,
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(Radii.button),
                      border: Border.all(color: AppColors.borderStrong),
                    ),
                    child: Text('Get more', style: AppType.buttonSecondary),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.icon,
    required this.name,
    required this.hint,
    this.onTap,
    this.showDivider = true,
    this.accent = false,
  });

  final IconData icon;
  final String name;
  final String hint;
  final VoidCallback? onTap;
  final bool showDivider;

  /// Tints the icon with the accent — used when the row carries live state
  /// (e.g. cloud sync connected).
  final bool accent;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap ?? () {},
            highlightColor: AppColors.accentSurface,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 18),
              child: Row(
                children: [
                  Icon(
                    icon,
                    size: 20,
                    color: accent ? AppColors.accent : AppColors.slate,
                  ),
                  const SizedBox(width: Gap.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: AppType.body.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(hint, style: AppType.body),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right, size: 20, color: AppColors.muted),
                ],
              ),
            ),
          ),
        ),
        if (showDivider)
          Divider(
            height: 1,
            color: AppColors.borderHairline,
            indent: 17,
            endIndent: 17,
          ),
      ],
    );
  }
}

/// Live difficulty picker — changing it re-computes every reward immediately.
void _showDifficultyPicker(
  BuildContext context,
  WidgetRef ref,
  DifficultyMode current,
) {
  showGlassSheet(
    context,
    builder: (_) => GlassSheet(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('DIFFICULTY SETS THE REWARD', style: AppType.eyebrow),
          const SizedBox(height: Gap.md),
          ...DifficultyMode.values.map((m) {
            final selected = m == current;
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                AppHaptics.selection();
                ref.read(settingsProvider.notifier).setDifficulty(m);
                Navigator.of(context).pop();
              },
              child: Container(
                margin: const EdgeInsets.only(bottom: Gap.sm),
                padding: const EdgeInsets.all(Pad.card),
                decoration: BoxDecoration(
                  color: selected ? AppColors.accentSurface : AppColors.surface,
                  borderRadius: BorderRadius.circular(Radii.input),
                  border: Border.all(
                    color: selected ? AppColors.accent : AppColors.border,
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            m.label,
                            style: AppType.cardTitle.copyWith(
                              color: selected
                                  ? AppColors.accent
                                  : AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(m.blurb, style: AppType.bodySmall),
                        ],
                      ),
                    ),
                    Text(
                      '×${m.multiplier}',
                      style: AppType.metaLabel.copyWith(
                        color: selected ? AppColors.accent : AppColors.slate,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
          SizedBox(height: MediaQuery.of(context).viewInsets.bottom),
        ],
      ),
    ),
  );
}

void _showBuyFreezeSheet(BuildContext context, WidgetRef ref) {
  showGlassSheet(
    context,
    builder: (_) => GlassSheet(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('STREAK FREEZES', style: AppType.eyebrow),
          const SizedBox(height: Gap.md),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.accentSurface,
              borderRadius: BorderRadius.circular(Radii.card),
              border: Border.all(color: AppColors.accentBorder),
            ),
            child: Row(
              children: [
                const Text('❄️', style: TextStyle(fontSize: 24)),
                const SizedBox(width: Gap.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Streak Freeze', style: AppType.cardTitle),
                      const SizedBox(height: 4),
                      Text(
                        'Protects your streak if you miss a day. Use it before midnight!',
                        style: AppType.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: Gap.lg),
          GestureDetector(
            onTap: () {
              ref.read(progressionProvider.notifier).addStreakFreeze();
              Navigator.of(context).pop();
            },
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.accent,
                borderRadius: BorderRadius.circular(Radii.buttonLarge),
              ),
              child: Text('Get a Freeze (+1)', style: AppType.buttonPrimary),
            ),
          ),
          const SizedBox(height: Gap.sm),
          Text(
            'Earn freezes by completing weekly challenges or purchase them.',
            style: AppType.bodySmall.copyWith(color: AppColors.muted),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: MediaQuery.of(context).viewInsets.bottom),
        ],
      ),
    ),
  );
}

void _showThemePicker(BuildContext context, WidgetRef ref) {
  final currentMode = ref.read(themeModeProvider);

  showGlassSheet(
    context,
    builder: (_) => GlassSheet(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('THEME MODE', style: AppType.eyebrow),
          const SizedBox(height: Gap.md),
          ...AppThemeMode.values.map((mode) {
            final selected = mode == currentMode;
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                AppHaptics.selection();
                ref.read(settingsProvider.notifier).setThemeMode(mode);
                Navigator.of(context).pop();
              },
              child: Container(
                margin: const EdgeInsets.only(bottom: Gap.sm),
                padding: const EdgeInsets.all(Pad.card),
                decoration: BoxDecoration(
                  color: selected ? AppColors.accentSurface : AppColors.surface,
                  borderRadius: BorderRadius.circular(Radii.input),
                  border: Border.all(
                    color: selected ? AppColors.accent : AppColors.border,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      mode == AppThemeMode.dark
                          ? Icons.dark_mode_outlined
                          : mode == AppThemeMode.light
                          ? Icons.light_mode_outlined
                          : Icons.phone_android_outlined,
                      size: 20,
                      color: selected ? AppColors.accent : AppColors.slate,
                    ),
                    const SizedBox(width: Gap.md),
                    Expanded(
                      child: Text(
                        mode.label,
                        style: AppType.cardTitle.copyWith(
                          color: selected
                              ? AppColors.accent
                              : AppColors.textPrimary,
                        ),
                      ),
                    ),
                    if (selected)
                      const Icon(
                        Icons.check,
                        size: 20,
                        color: AppColors.accent,
                      ),
                  ],
                ),
              ),
            );
          }),
          SizedBox(height: MediaQuery.of(context).viewInsets.bottom),
        ],
      ),
    ),
  );
}

void _showNotificationSettings(BuildContext context, WidgetRef ref) {
  final settings =
      ref.read(settingsProvider).valueOrNull ?? const AppSettings();

  showGlassSheet(
    context,
    builder: (_) => _NotificationSettingsSheet(settings: settings),
  );
}

class _NotificationSettingsSheet extends ConsumerStatefulWidget {
  const _NotificationSettingsSheet({required this.settings});

  final AppSettings settings;

  @override
  ConsumerState<_NotificationSettingsSheet> createState() =>
      _NotificationSettingsSheetState();
}

class _NotificationSettingsSheetState
    extends ConsumerState<_NotificationSettingsSheet> {
  late bool _notificationsEnabled;
  late int _reminderHour;
  late int _reminderMinute;

  @override
  void initState() {
    super.initState();
    _notificationsEnabled = widget.settings.notificationsEnabled;
    _reminderHour = widget.settings.reminderHour;
    _reminderMinute = widget.settings.reminderMinute;
  }

  @override
  Widget build(BuildContext context) {
    return GlassSheet(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('NOTIFICATION SETTINGS', style: AppType.eyebrow),
          const SizedBox(height: Gap.lg),

          // Enable/disable toggle
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Daily Reminders', style: AppType.cardTitle),
                    const SizedBox(height: 4),
                    Text(
                      'Get reminded to complete your quests',
                      style: AppType.bodySmall.copyWith(color: AppColors.slate),
                    ),
                  ],
                ),
              ),
              Switch(
                value: _notificationsEnabled,
                onChanged: (value) {
                  setState(() => _notificationsEnabled = value);
                  _updateNotificationSettings();
                },
                activeThumbColor: AppColors.accent,
                inactiveTrackColor: AppColors.trackInactive,
              ),
            ],
          ),

          const SizedBox(height: Gap.lg),

          // Time picker
          if (_notificationsEnabled) ...[
            Text('REMINDER TIME', style: AppType.eyebrow),
            const SizedBox(height: Gap.sm),
            GestureDetector(
              onTap: _pickTime,
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(Radii.input),
                  border: Border.all(color: AppColors.borderStrong),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.access_time,
                      size: 20,
                      color: AppColors.slate,
                    ),
                    const SizedBox(width: Gap.md),
                    Text(
                      '${_reminderHour.toString().padLeft(2, '0')}:${_reminderMinute.toString().padLeft(2, '0')}',
                      style: AppType.body.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const Spacer(),
                    Icon(Icons.chevron_right, size: 20, color: AppColors.muted),
                  ],
                ),
              ),
            ),
          ],

          const SizedBox(height: Gap.xl),

          // Save button
          GestureDetector(
            onTap: () {
              _updateNotificationSettings();
              Navigator.of(context).pop();
            },
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.accent,
                borderRadius: BorderRadius.circular(Radii.buttonLarge),
              ),
              child: Text('Save', style: AppType.buttonPrimary),
            ),
          ),

          SizedBox(height: MediaQuery.of(context).viewInsets.bottom),
        ],
      ),
    );
  }

  void _pickTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _reminderHour, minute: _reminderMinute),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            timePickerTheme: TimePickerThemeData(
              backgroundColor: AppColors.sheetTop,
              hourMinuteColor: AppColors.surface,
              hourMinuteTextColor: AppColors.textPrimary,
              dialHandColor: AppColors.accent,
              dialBackgroundColor: AppColors.surface,
              dialTextColor: AppColors.textPrimary,
              entryModeIconColor: AppColors.accent,
            ),
          ),
          child: child!,
        );
      },
    );
    if (time != null) {
      setState(() {
        _reminderHour = time.hour;
        _reminderMinute = time.minute;
      });
    }
  }

  void _updateNotificationSettings() {
    ref
        .read(settingsProvider.notifier)
        .toggleNotifications(_notificationsEnabled);
    ref
        .read(settingsProvider.notifier)
        .setReminderTime(_reminderHour, _reminderMinute);
    _applyNotificationSchedule();
  }

  Future<void> _applyNotificationSchedule() async {
    final service = NotificationService();
    await service.initialize();
    if (_notificationsEnabled) {
      final granted = await service.requestPermission();
      if (granted) {
        await service.scheduleDailyReminder(
          hour: _reminderHour,
          minute: _reminderMinute,
          title: 'Time for your quests!',
          body: 'Your daily adventure awaits. Keep your streak alive.',
        );
      }
    } else {
      await service.cancelAll();
    }
  }
}

void _showAiSettingsSheet(BuildContext context, WidgetRef ref) {
  showGlassSheet(context, builder: (_) => const _AiSettingsSheet());
}

class _AiSettingsSheet extends ConsumerStatefulWidget {
  const _AiSettingsSheet();

  @override
  ConsumerState<_AiSettingsSheet> createState() => _AiSettingsSheetState();
}

class _AiSettingsSheetState extends ConsumerState<_AiSettingsSheet> {
  late final TextEditingController _keyCtrl;
  late final TextEditingController _baseCtrl;
  late final TextEditingController _modelCtrl;
  bool _obscureKey = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _keyCtrl = TextEditingController();
    _baseCtrl = TextEditingController();
    _modelCtrl = TextEditingController();
    _load();
  }

  Future<void> _load() async {
    final cfg = await RemoteAiConfig.load();
    if (!mounted) return;
    setState(() {
      _keyCtrl.text = cfg.apiKey;
      _baseCtrl.text = cfg.baseUrl;
      _modelCtrl.text = cfg.model;
    });
  }

  @override
  void dispose() {
    _keyCtrl.dispose();
    _baseCtrl.dispose();
    _modelCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final cfg = RemoteAiConfig(
      apiKey: _keyCtrl.text.trim(),
      baseUrl: _baseCtrl.text.trim().isEmpty
          ? 'https://api.openai.com/v1'
          : _baseCtrl.text.trim(),
      model: _modelCtrl.text.trim().isEmpty
          ? 'gpt-4o-mini'
          : _modelCtrl.text.trim(),
    );
    await cfg.save();
    ref.invalidate(aiConfigProvider);
    if (!mounted) return;
    setState(() => _saving = false);
    Navigator.of(context).pop();
  }

  Future<void> _clear() async {
    await const RemoteAiConfig().save();
    ref.invalidate(aiConfigProvider);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return GlassSheet(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('AI QUEST GENERATOR', style: AppType.eyebrow),
            const SizedBox(height: Gap.sm),
            Text(
              'Plug in any OpenAI-compatible key — OpenAI, OpenRouter, Groq, Together, or your own gateway. Without a key the app uses its built-in template generator.',
              style: AppType.bodySmall,
            ),

            const SizedBox(height: Gap.lg),

            // API Key
            Text('API KEY', style: AppType.eyebrow),
            const SizedBox(height: Gap.sm),
            TextField(
              controller: _keyCtrl,
              obscureText: _obscureKey,
              style: AppType.body.copyWith(color: AppColors.textPrimary),
              decoration: InputDecoration(
                hintText: 'sk-…',
                suffixIcon: GestureDetector(
                  onTap: () => setState(() => _obscureKey = !_obscureKey),
                  child: Icon(
                    _obscureKey
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    size: 18,
                    color: AppColors.slate,
                  ),
                ),
              ),
            ),

            const SizedBox(height: Gap.lg),

            // Base URL
            Text('BASE URL', style: AppType.eyebrow),
            const SizedBox(height: Gap.sm),
            TextField(
              controller: _baseCtrl,
              style: AppType.body.copyWith(color: AppColors.textPrimary),
              decoration: const InputDecoration(
                hintText: 'https://api.openai.com/v1',
              ),
            ),

            const SizedBox(height: Gap.sm),
            Text(
              'OpenRouter: https://openrouter.ai/api/v1\nGroq: https://api.groq.com/openai/v1',
              style: AppType.bodySmall.copyWith(
                color: AppColors.muted,
                height: 1.6,
              ),
            ),

            const SizedBox(height: Gap.lg),

            // Model
            Text('MODEL', style: AppType.eyebrow),
            const SizedBox(height: Gap.sm),
            TextField(
              controller: _modelCtrl,
              style: AppType.body.copyWith(color: AppColors.textPrimary),
              decoration: const InputDecoration(hintText: 'gpt-4o-mini'),
            ),
            const SizedBox(height: Gap.sm),
            Text(
              'gpt-4o-mini · claude-haiku-4-5-20251001 · gemini-2.0-flash · llama3-8b-8192',
              style: AppType.bodySmall.copyWith(
                color: AppColors.muted,
                height: 1.6,
              ),
            ),

            const SizedBox(height: Gap.xl),

            GestureDetector(
              onTap: _saving ? null : _save,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.accent,
                  borderRadius: BorderRadius.circular(Radii.buttonLarge),
                ),
                child: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.canvas,
                        ),
                      )
                    : Text('Save', style: AppType.buttonPrimary),
              ),
            ),

            const SizedBox(height: Gap.sm),

            GestureDetector(
              onTap: _clear,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(Radii.buttonLarge),
                  border: Border.all(color: AppColors.borderStrong),
                ),
                child: Text(
                  'Clear & use local generator',
                  style: AppType.buttonSecondary,
                ),
              ),
            ),

            SizedBox(height: MediaQuery.of(context).viewInsets.bottom),
          ],
        ),
      ),
    );
  }
}

void _showSoundHapticsSheet(BuildContext context, WidgetRef ref) {
  showGlassSheet(context, builder: (_) => const _SoundHapticsSheet());
}

Future<void> _toggleHealth(BuildContext context, WidgetRef ref) async {
  final enabled = ref.read(healthEnabledProvider);
  if (enabled) {
    await ref.read(settingsProvider.notifier).disableHealth();
  } else {
    final granted = await ref.read(settingsProvider.notifier).enableHealth();
    if (context.mounted && !granted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Health permission not granted.'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }
}

class _SoundHapticsSheet extends ConsumerWidget {
  const _SoundHapticsSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final haptics = ref.watch(hapticsEnabledProvider);
    final sound = ref.watch(soundEnabledProvider);

    return GlassSheet(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('SOUND & HAPTICS', style: AppType.eyebrow),
          const SizedBox(height: Gap.lg),

          // Haptic Feedback Row
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Haptic Feedback', style: AppType.cardTitle),
                    const SizedBox(height: 4),
                    Text(
                      'Vibrations for quest complete, level-up & taps',
                      style: AppType.bodySmall.copyWith(color: AppColors.slate),
                    ),
                  ],
                ),
              ),
              Switch(
                value: haptics,
                onChanged: (val) {
                  ref.read(settingsProvider.notifier).toggleHaptics(val);
                },
                activeThumbColor: AppColors.accent,
                inactiveTrackColor: AppColors.trackInactive,
              ),
            ],
          ),

          const SizedBox(height: Gap.md),
          Divider(color: AppColors.border),
          const SizedBox(height: Gap.md),

          // Sound Effects Row
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Sound Effects', style: AppType.cardTitle),
                    const SizedBox(height: 4),
                    Text(
                      'Audio cues for achievements and progression',
                      style: AppType.bodySmall.copyWith(color: AppColors.slate),
                    ),
                  ],
                ),
              ),
              Switch(
                value: sound,
                onChanged: (val) {
                  ref.read(settingsProvider.notifier).toggleSound(val);
                },
                activeThumbColor: AppColors.accent,
                inactiveTrackColor: AppColors.trackInactive,
              ),
            ],
          ),

          const SizedBox(height: Gap.xl),

          // Test haptic pulse button
          GestureDetector(
            onTap: () {
              AppHaptics.levelUp();
            },
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(Radii.buttonLarge),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.vibration,
                    size: 18,
                    color: AppColors.accent,
                  ),
                  const SizedBox(width: Gap.sm),
                  Text(
                    'Test Haptic Pulse',
                    style: AppType.bodySmall.copyWith(color: AppColors.accent),
                  ),
                ],
              ),
            ),
          ),

          SizedBox(height: MediaQuery.of(context).viewInsets.bottom),
        ],
      ),
    );
  }
}
