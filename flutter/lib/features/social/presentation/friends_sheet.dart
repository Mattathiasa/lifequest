import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/glass_sheet.dart';
import '../application/social_providers.dart';
import '../domain/friend.dart';

void showFriendsSheet(BuildContext context) {
  showGlassSheet(context, builder: (_) => const _FriendsSheet());
}

class _FriendsSheet extends ConsumerStatefulWidget {
  const _FriendsSheet();

  @override
  ConsumerState<_FriendsSheet> createState() => _FriendsSheetState();
}

class _FriendsSheetState extends ConsumerState<_FriendsSheet> {
  bool _adding = false;

  @override
  Widget build(BuildContext context) {
    final myCode = ref.watch(friendCodeProvider).valueOrNull ?? '……';
    final friends = ref.watch(friendsProvider).valueOrNull ?? [];

    return GlassSheet(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Friends', style: AppType.sheetTitle),
              GestureDetector(
                onTap: () => setState(() => _adding = !_adding),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: _adding ? null : AppColors.accent,
                    borderRadius: BorderRadius.circular(Radii.button),
                    border: _adding
                        ? Border.all(color: AppColors.borderStrong)
                        : null,
                  ),
                  child: Text(
                    _adding ? 'Cancel' : 'Add',
                    style: _adding
                        ? AppType.buttonSecondary
                        : AppType.buttonPrimary,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: Gap.lg),

          // Your friend code
          Container(
            padding: const EdgeInsets.all(Pad.card),
            decoration: BoxDecoration(
              gradient: AppColors.heroCard,
              borderRadius: BorderRadius.circular(Radii.card),
              border: Border.all(color: AppColors.accentBorder),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('YOUR FRIEND CODE', style: AppType.eyebrow),
                      const SizedBox(height: 4),
                      Text(
                        myCode,
                        style: AppType.statValue.copyWith(
                          letterSpacing: 4,
                          color: AppColors.accent,
                        ),
                      ),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: () => _copyCode(myCode),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(Radii.iconTile),
                      border: Border.all(color: AppColors.borderStrong),
                    ),
                    child: const Icon(
                      Icons.copy_outlined,
                      size: 18,
                      color: AppColors.muted,
                    ),
                  ),
                ),
              ],
            ),
          ),

          if (_adding) ...[
            const SizedBox(height: Gap.lg),
            _AddFriendForm(
              onAdd: (friend) {
                ref.read(friendsProvider.notifier).addFriend(friend);
                setState(() => _adding = false);
              },
            ),
          ],

          if (friends.isNotEmpty) ...[
            const SizedBox(height: Gap.lg),
            Text('ADVENTURERS', style: AppType.eyebrow),
            const SizedBox(height: Gap.sm),
            ...friends.map(
              (f) => Padding(
                padding: const EdgeInsets.only(bottom: Gap.sm),
                child: _FriendCard(
                  friend: f,
                  onRemove: () =>
                      ref.read(friendsProvider.notifier).removeFriend(f.code),
                ),
              ),
            ),
          ] else if (!_adding) ...[
            const SizedBox(height: Gap.lg),
            Center(
              child: Column(
                children: [
                  Text(
                    'No friends yet',
                    style: AppType.cardTitle.copyWith(color: AppColors.muted),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Share your code and add others to see their progress.',
                    style: AppType.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: Gap.md),
        ],
      ),
    );
  }

  void _copyCode(String code) {
    Clipboard.setData(ClipboardData(text: 'My LifeQuest friend code: $code'));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Friend code copied to clipboard.'),
        duration: Duration(seconds: 2),
      ),
    );
  }
}

class _AddFriendForm extends ConsumerStatefulWidget {
  const _AddFriendForm({required this.onAdd});

  final void Function(Friend) onAdd;

  @override
  ConsumerState<_AddFriendForm> createState() => _AddFriendFormState();
}

class _AddFriendFormState extends ConsumerState<_AddFriendForm> {
  final _codeCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _levelCtrl = TextEditingController();

  @override
  void dispose() {
    _codeCtrl.dispose();
    _nameCtrl.dispose();
    _levelCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('ADD FRIEND', style: AppType.eyebrow),
        const SizedBox(height: Gap.sm),
        _field(
          _codeCtrl,
          'Friend code (6 chars)',
          textCapitalization: TextCapitalization.characters,
        ),
        const SizedBox(height: Gap.sm),
        _field(_nameCtrl, 'Their name'),
        const SizedBox(height: Gap.sm),
        _field(_levelCtrl, 'Their level', keyboardType: TextInputType.number),
        const SizedBox(height: Gap.md),
        GestureDetector(
          onTap: _submit,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.accent,
              borderRadius: BorderRadius.circular(Radii.button),
            ),
            child: Text('Add', style: AppType.buttonPrimary),
          ),
        ),
      ],
    );
  }

  Widget _field(
    TextEditingController ctrl,
    String hint, {
    TextCapitalization textCapitalization = TextCapitalization.words,
    TextInputType? keyboardType,
  }) {
    return Material(
      type: MaterialType.transparency,
      child: TextField(
        controller: ctrl,
        style: AppType.body.copyWith(color: AppColors.textPrimary),
        textCapitalization: textCapitalization,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: AppType.body.copyWith(color: AppColors.muted),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 12,
          ),
          filled: true,
          fillColor: AppColors.surfaceIcon,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(Radii.input),
            borderSide: BorderSide(color: AppColors.border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(Radii.input),
            borderSide: BorderSide(color: AppColors.border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(Radii.input),
            borderSide: BorderSide(color: AppColors.accentBorder),
          ),
        ),
      ),
    );
  }

  void _submit() {
    final code = _codeCtrl.text.trim().toUpperCase();
    final name = _nameCtrl.text.trim();
    if (code.length != 6 || name.isEmpty) return;
    final level = int.tryParse(_levelCtrl.text.trim()) ?? 1;
    widget.onAdd(Friend(code: code, name: name, level: level, streak: 0));
  }
}

class _FriendCard extends StatelessWidget {
  const _FriendCard({required this.friend, required this.onRemove});

  final Friend friend;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(Radii.card),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          // Avatar
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.accent.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(Radii.iconTile),
              border: Border.all(color: AppColors.accentBorder),
            ),
            child: Text(
              friend.initials,
              style: AppType.value.copyWith(
                color: AppColors.accent,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(width: Gap.md),
          // Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(friend.name, style: AppType.cardTitle),
                const SizedBox(height: 2),
                Text(
                  'LVL ${friend.level} · ${friend.streak} day streak · ${friend.code}',
                  style: AppType.metaLabel,
                ),
                if (friend.topCategories.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: friend.topCategories
                        .take(3)
                        .map(
                          (c) => Container(
                            margin: const EdgeInsets.only(right: 4),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(3),
                              border: Border.all(color: AppColors.accentBorder),
                            ),
                            child: Text(
                              c.uppercase.substring(0, 3),
                              style: AppType.code.copyWith(
                                color: AppColors.accent,
                                fontSize: 9,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ],
              ],
            ),
          ),
          // Remove
          GestureDetector(
            onTap: onRemove,
            child: const Icon(
              Icons.person_remove_outlined,
              size: 20,
              color: AppColors.muted,
            ),
          ),
        ],
      ),
    );
  }
}
