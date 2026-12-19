import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// Plays short in-app sound effects. All calls are fire-and-forget; errors are
/// swallowed so a missing/corrupt asset never crashes the app.
///
/// Sound files live in `assets/sounds/`. Replace the placeholder MP3s with
/// real royalty-free audio to activate the effect.
class AppSounds {
  static final _player = AudioPlayer();

  static Future<void> _play(String asset) async {
    if (kIsWeb) return;
    try {
      await _player.play(AssetSource('sounds/$asset'));
    } catch (_) {
      // Missing or unreadable asset — degrade silently.
    }
  }

  static Future<void> questComplete() => _play('quest_complete.mp3');
  static Future<void> levelUp() => _play('level_up.mp3');
  static Future<void> combo() => _play('combo.mp3');
  static Future<void> dayClear() => _play('day_clear.mp3');
}
