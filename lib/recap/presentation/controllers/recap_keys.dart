import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:koshiqa/recap/constants/recap_timings.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_key_sound.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_playback_controller.dart';

enum RecapKey { left, right, up, down, o }

class _Move {
  _Move(this.key, this.from);

  final RecapKey key;
  final int from;
  double age = 0;
}

/// A key's travel: when it went down and when it comes back up.
class _Press {
  _Press(this.at, this.until);

  final double at;

  /// Infinite while something holds it.
  double until;
}

/// Pressing a key is one action: art, sound, haptic and navigation all start
/// here and run on the same clock.
class RecapKeys extends ChangeNotifier {
  RecapKeys({
    required this.playback,
    this.onButtonSound,
    VoidCallback? haptic,
  }) : _haptic = haptic ?? HapticFeedback.lightImpact;

  final RecapPlaybackController playback;
  final RecapButtonSoundCallback? onButtonSound;
  final VoidCallback _haptic;

  /// Moves the story's world along. Set by the player.
  void Function(double seconds)? onTick;

  /// What the O button does. Set by the player.
  VoidCallback? onConfirm;

  bool _lit = false;

  /// The right key stays lit while a beat waits for a tap.
  set ready(bool value) {
    if (_lit == value) return;
    _lit = value;
    _light();
  }

  final Map<RecapKey, _Press> _presses = {};
  final Set<RecapKey> _fingers = {};
  _Move? _move;
  double _clock = 0;

  void _light() {
    final want = _lit && !playback.paused;
    final press = _presses[RecapKey.right];
    if (_fingers.contains(RecapKey.right)) return;
    final holding = press != null && press.until == double.infinity;
    if (want && !holding) {
      _presses[RecapKey.right] = _Press(_clock, double.infinity);
    } else if (!want && holding) {
      press.until = max(_clock, press.at + RecapTimings.pressDownKey);
    } else {
      return;
    }
    notifyListeners();
  }

  bool isDown(RecapKey key) {
    final press = _presses[key];
    return press != null && _clock < press.until - 1e-9;
  }

  /// How far the key has sunk, -1 to 4, and whether it is lit. Null at rest.
  (double, bool)? pose(RecapKey key) {
    final press = _presses[key];
    if (press == null) return null;
    if (isDown(key)) {
      final t =
          ((_clock - press.at) / RecapTimings.pressDownKey).clamp(0.0, 1.0);
      return (4 * (1 - (1 - t) * (1 - t)), true);
    }
    // Springs back, a pixel too far, then settles.
    final t =
        ((_clock - press.until) / RecapTimings.keyRelease).clamp(0.0, 1.0);
    if (t < 0.7) {
      final up = 1 - t / 0.7;
      return (-1 + 5 * up * up, false);
    }
    return (t < 0.9 ? -1 : 0, false);
  }

  /// A light tap in the hand.
  void buzz() => _haptic();

  /// Presses a key for something Torty does: silent, with no haptic.
  void cue(RecapKey key) {
    _presses[key] = _Press(_clock, _clock + RecapTimings.keyHold);
    notifyListeners();
  }

  /// A real touch. A [held] key stays down until [lift].
  void press(RecapKey key, {bool held = false}) {
    _presses[key] =
        _Press(_clock, held ? double.infinity : _clock + RecapTimings.keyHold);
    if (held) _fingers.add(key);
    onButtonSound?.call(
        key == RecapKey.o ? RecapButtonSound.pressO : RecapButtonSound.press);
    _haptic();
    // A tap during an entrance is dropped, never queued.
    final moves = key == RecapKey.left ||
        playback.ready ||
        (key == RecapKey.o && playback.isLast);
    playback.touched();
    switch (key) {
      case RecapKey.down:
        playback.pause();
      case RecapKey.up:
        playback.resume();
      case RecapKey.left || RecapKey.right || RecapKey.o:
        // One move at a time, so a double press cannot skip a beat.
        if (moves) _move ??= _Move(key, playback.index);
    }
    notifyListeners();
  }

  void lift(RecapKey key) {
    if (!_fingers.remove(key)) return;
    final press = _presses[key];
    if (press != null) {
      press.until = max(_clock, press.at + RecapTimings.pressDownKey);
    }
    onButtonSound?.call(key == RecapKey.o
        ? RecapButtonSound.releaseO
        : RecapButtonSound.release);
    notifyListeners();
  }

  void tick(double seconds) {
    _clock += seconds;
    playback.tick(seconds);
    _light();
    if (_presses.isNotEmpty) {
      _presses.removeWhere(
          (_, press) => _clock >= press.until + RecapTimings.keyRelease);
      notifyListeners();
    }
    _advance(seconds);
    if (!playback.paused)
      onTick?.call(seconds * playback.speed * playback.rate);
  }

  void _advance(double seconds) {
    final move = _move;
    if (move == null) return;
    move.age += seconds;
    if (move.age < RecapTimings.keyNavigate - 1e-9) return;
    _move = null;
    // The story may have moved on by itself in the meantime.
    if (playback.index != move.from) return;
    if (move.key == RecapKey.left) {
      playback.previous();
    } else if (move.key == RecapKey.o && onConfirm != null) {
      onConfirm!();
    } else {
      playback.next();
    }
  }
}
