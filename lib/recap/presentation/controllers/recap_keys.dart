import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:koshiqa/recap/constants/recap_timings.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_key_sound.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_playback_controller.dart';

enum RecapKey { left, right, up, down, a, b }

class _Move {
  _Move(this.key, this.from);

  final RecapKey key;
  final int from;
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

  /// Moves the story's world along. Set by the player.
  void Function(double seconds)? onTick;

  bool _walking = false;

  /// The right key stays lit while Torty walks.
  set walking(bool value) {
    if (_walking == value) return;
    _walking = value;
    notifyListeners();
  }

  final Map<RecapKey, double> _held = {};
  _Move? _move;

  bool isDown(RecapKey key) =>
      _held.containsKey(key) || (_walking && key == RecapKey.right);

  /// A light tap in the hand.
  void buzz() => _haptic();

  /// Lights a key for something Torty does, without navigating.
  void cue(RecapKey key) {
    _held[key] = 0;
    sound.play(RecapTimings.autoVolume);
    notifyListeners();
  }

  void press(RecapKey key) {
    _held[key] = 0;
    sound.play(1);
    _haptic();
    final navigates = key == RecapKey.left || key == RecapKey.right;
    // One move at a time, so a double press cannot skip a scene.
    if (navigates) _move ??= _Move(key, playback.index);
    notifyListeners();
  }

  void tick(double seconds) {
    playback.tick(seconds);
    _release(seconds);
    _advance(seconds);
    if (!playback.paused) onTick?.call(seconds * playback.speed);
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
      playback.previous();
    }
  }
}
