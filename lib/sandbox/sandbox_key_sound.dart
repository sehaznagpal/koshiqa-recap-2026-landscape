import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_key_sound.dart';

/// SANDBOX ONLY: plays the key click from the WAV. It follows the silent
/// switch and mixes with whatever is already playing.
class SandboxKeySound {
  static const Map<RecapButtonSound, String> _files = {
    RecapButtonSound.press: 'recap/recap_press.wav',
    RecapButtonSound.release: 'recap/recap_release.wav',
    RecapButtonSound.pressO: 'recap/recap_press_o.wav',
    RecapButtonSound.releaseO: 'recap/recap_release_o.wav',
    RecapButtonSound.tick: 'recap/recap_tick.wav',
  };

  /// A few players for each, so quick repeated taps are not cut off.
  final Map<RecapButtonSound, List<AudioPlayer>> _players = {};
  int _next = 0;

  Future<void> load() async {
    try {
      final context = AudioContext(
        iOS: AudioContextIOS(category: AVAudioSessionCategory.ambient),
        android: const AudioContextAndroid(
          contentType: AndroidContentType.sonification,
          usageType: AndroidUsageType.assistanceSonification,
          audioFocus: AndroidAudioFocus.none,
        ),
      );
      for (final MapEntry(key: sound, value: file) in _files.entries) {
        for (var i = 0; i < 3; i++) {
          final player = AudioPlayer();
          await player.setAudioContext(context);
          await player.setPlayerMode(PlayerMode.lowLatency);
          await player.setReleaseMode(ReleaseMode.stop);
          await player.setSource(AssetSource(file));
          (_players[sound] ??= []).add(player);
        }
      }
    } catch (error) {
      debugPrint('key sound unavailable: $error');
    }
  }

  void play(RecapButtonSound sound) {
    final players = _players[sound];
    if (players == null) return;
    final player = players[_next++ % players.length];
    player
        .stop()
        .then((_) => player.resume())
        .catchError((Object error) => debugPrint('key sound: $error'));
  }
}
