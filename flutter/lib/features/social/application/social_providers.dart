import 'dart:convert';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/friend.dart';

/// The local player's shareable friend code — 6-char uppercase alphanumeric.
/// Generated once and persisted; stable across restarts.
final friendCodeProvider = FutureProvider<String>((ref) async {
  final prefs = await SharedPreferences.getInstance();
  final stored = prefs.getString('social.friendCode');
  if (stored != null && stored.length == 6) return stored;
  const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'; // no ambiguous O/0, I/1
  final rng = Random.secure();
  final code = List.generate(6, (_) => chars[rng.nextInt(chars.length)]).join();
  await prefs.setString('social.friendCode', code);
  return code;
});

/// Local friends list — persisted in SharedPreferences.
class FriendsNotifier extends AsyncNotifier<List<Friend>> {
  static const _kFriends = 'social.friends';

  @override
  Future<List<Friend>> build() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kFriends);
    if (raw == null) return [];
    return (jsonDecode(raw) as List)
        .map((e) => Friend.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> addFriend(Friend friend) async {
    final current = state.valueOrNull ?? [];
    if (current.any((f) => f.code == friend.code)) return;
    final next = [...current, friend];
    await _persist(next);
    state = AsyncData(next);
  }

  Future<void> removeFriend(String code) async {
    final next = (state.valueOrNull ?? [])
        .where((f) => f.code != code)
        .toList();
    await _persist(next);
    state = AsyncData(next);
  }

  Future<void> _persist(List<Friend> friends) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kFriends,
      jsonEncode(friends.map((f) => f.toJson()).toList()),
    );
  }
}

final friendsProvider = AsyncNotifierProvider<FriendsNotifier, List<Friend>>(
  FriendsNotifier.new,
);
