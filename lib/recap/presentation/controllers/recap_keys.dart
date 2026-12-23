import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:koshiqa/recap/constants/recap_timings.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_key_sound.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_playback_controller.dart';

enum RecapKey { left, right, up, down, a, b }

class _Move {
  _Move(this.key, this.from, {required this.auto});

  final RecapKey key;
  final int from;
  final bool auto;
  double age = 0;
}

/// Pressing a key is one action: art, sound, haptic and navigation all start
/// here and run on the same clock.
class RecapKeys extends ChangeNotifier {
  RecapKeys({
    required this.playback,
    required this.sound,
    VoidCallback? haptic,
  }) : _haptic = haptic ?? HapticFeedback.lightImpact;

  final RecapPlaybackController playback;
  final RecapKeySound sound;
  final VoidCallback _haptic;

  /// How golden the sky on screen is now. Set by the player.
  double Function() skyNow = () => 0;

  final Map<RecapKey, double> _held = {};
  _Move? _move;
  int? _announced;

  bool isDown(RecapKey key) => _held.containsKey(key);

  /// [auto] marks a press made by autoplay rather than a finger.
  void press(RecapKey key, {bool auto = false}) {
    _held[key] = 0;
    sound.play(auto ? RecapTimings.autoVolume : 1);
    if (!auto) _haptic();
    final navigates = key == RecapKey.left || key == RecapKey.right;
    // One move at a time, so a double press cannot skip a scene. A finger
    // overrides autoplay.
    if (navigates && (_move == null || (_move!.auto && !auto))) {
      _move = _Move(key, playback.index, auto: auto);
    }
    notifyListeners();
  }

  void tick(double seconds) {
    playback.tick(seconds);
    _release(seconds);
    _advance(seconds);
    _autoplay();
  }

  void _release(double seconds) {
    if (_held.isEmpty) return;
    final before = _held.length;
    _held.updateAll((_, age) => age + seconds);
    _held.removeWhere((_, age) => age >= RecapTimings.keyRelease - 1e-9);
    if (_held.length != before) notifyListeners();
  }

  void _advance(double seconds) {
    final move = _move;
    if (move == null) return;
    move.age += seconds;
    if (move.age < RecapTimings.keyNavigate - 1e-9) return;
    _move = null;
    // The story may have moved on by itself in the meantime.
    if (playback.index != move.from) return;
    if (move.key == RecapKey.right) {
      playback.next();
    } else {
      playback.previous(sky: skyNow());
      _announced = null;
    }
  }

  /// Presses the right key just before the story moves forward by itself.
  void _autoplay() {
    final timeline = playback.timeline;
    if (timeline == null) return;
    final due = timeline.leaveAt - RecapTimings.keyNavigate * playback.speed;
    if (playback.time < due) {
      if (_announced == playback.index) _announced = null;
      return;
    }
    if (playback.paused ||
        playback.isLast ||
        playback.time >= timeline.leaveAt ||
        _announced == playback.index) {
      return;
    }
    _announced = playback.index;
    press(RecapKey.right, auto: true);
  }
}
