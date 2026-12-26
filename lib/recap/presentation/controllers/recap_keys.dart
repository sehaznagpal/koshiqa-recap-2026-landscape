import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart' show Rect;
import 'package:flutter/services.dart';
import 'package:koshiqa/recap/presentation/audio/recap_sound.dart';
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

  /// Whether the story has left the console for the full screen. Set by the
  /// player.
  bool full = false;

  /// Moves the story's world along. Set by the player.
  void Function(double seconds)? onTick;

  /// For the way out of the welcome: where its button is on the phone once it
  /// can be pressed, taking it off the screen, and a jump to what is behind.
  /// Set by the player.
  Rect? Function()? buttonAt;
  VoidCallback? onLift, onTurn;

  /// Takes a press for that way out. Set by the screen.
  bool Function(RecapKey key)? onStart;

  /// What the O button does. Set by the player.
  VoidCallback? onConfirm;

  bool _lit = false;

  /// Set while left and right choose something on the screen instead of
  /// moving the story: they alone light up.
  void Function(int way)? onPick;

  /// The arrows glow while a beat waits for a tap.
  set ready(bool value) {
    if (_lit == value) return;
    _lit = value;
    notifyListeners();
  }

  bool get _waiting => _lit && !playback.paused;

  /// An arrow's invitation to carry on: how far it has sunk and how brightly
  /// it is lit, 0 to 1. The right one is brightest and dips as if pressed.
  (double, double)? glow(RecapKey key) {
    if (!_waiting || key == RecapKey.o) return null;
    final wave = 0.5 - 0.5 * cos(_clock * 2 * pi / RecapTimings.keyPulse);
    if (onPick != null) {
      return key == RecapKey.left || key == RecapKey.right
          ? (0, 0.6 + 0.3 * wave)
          : null;
    }
    if (key != RecapKey.right) return (0, 0.3 + 0.3 * wave);
    return (3 * wave, 0.8 + 0.2 * wave);
  }

  final Map<RecapKey, _Press> _presses = {};
  final Set<RecapKey> _fingers = {};
  _Move? _move;
  double _clock = 0;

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

  /// Torty's typing, which is silent.
  void typed() {}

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
    final sound = RecapSound.current?..start();
    _haptic();
    final started = onStart?.call(key) ?? false;
    // The way out of the welcome has its own click.
    if (!(sound?.muted ?? false) && !(started && sound != null)) {
      onButtonSound?.call(
          key == RecapKey.o ? RecapButtonSound.pressO : RecapButtonSound.press);
    }
    if (started) {
      notifyListeners();
      return;
    }
    final pick = onPick;
    if (pick != null && (key == RecapKey.left || key == RecapKey.right)) {
      pick(key == RecapKey.left ? -1 : 1);
      notifyListeners();
      return;
    }
    // A tap during an entrance is dropped, never queued.
    final moves = key == RecapKey.left ||
        playback.ready ||
        (key == RecapKey.o && playback.isLast);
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
    if (RecapSound.current?.muted ?? false) return notifyListeners();
    onButtonSound?.call(key == RecapKey.o
        ? RecapButtonSound.releaseO
        : RecapButtonSound.release);
    notifyListeners();
  }

  void tick(double seconds) {
    _clock += seconds;
    playback.tick(seconds);
    if (_waiting) notifyListeners();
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
