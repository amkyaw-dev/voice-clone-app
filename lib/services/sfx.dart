import 'package:audioplayers/audioplayers.dart';

import '../theme.dart';

/// Lightweight UI click sound.
///
/// Plays a bundled chime only in Day mode (Night mode stays silent) and skips
/// taps that land within [debounce] of the previous one so rapid presses do
/// not pile up on the platform audio channel.
class Sfx {
  Sfx._();

  static final AudioPlayer _player = AudioPlayer();
  static DateTime _last = DateTime.fromMillisecondsSinceEpoch(0);
  static const int debounceMs = 90;

  static Future<void> click() async {
    if (!C.isDay) return;
    final DateTime now = DateTime.now();
    if (now.difference(_last).inMilliseconds < debounceMs) return;
    _last = now;
    try {
      await _player.stop();
      await _player.play(AssetSource('sounds/tap.wav'), volume: 0.6);
    } catch (_) {
      // No platform audio channel yet (widget tests / very early startup).
    }
  }
}