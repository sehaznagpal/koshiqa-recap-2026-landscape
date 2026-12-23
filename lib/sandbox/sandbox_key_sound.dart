import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_key_sound.dart';

/// SANDBOX ONLY: plays the key click from the WAV. It follows the silent
/// switch and mixes with whatever is already playing.
class SandboxKeySound implements RecapKeySound {
  final List<AudioPlayer> _players = [];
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
      // A few players, so a quick second press is not cut off.
      for (var i = 0; i < 3; i++) {
        final player = AudioPlayer();
        await player.setAudioContext(context);
        await player.setPlayerMode(PlayerMode.lowLatency);
        await player.setReleaseMode(ReleaseMode.stop);
        await player.setSource(AssetSource('recap/recap_key_click.wav'));
        _players.add(player);
      }
    } catch (error) {
      debugPrint('key sound unavailable: $error');
    }
  }

  @override
  void play(double volume) {
    if (_players.isEmpty) return;
    final player = _players[_next++ % _players.length];
    player
        .stop()
        .then((_) => player.setVolume(volume))
        .then((_) => player.resume())
        .catchError((Object error) => debugPrint('key sound: $error'));
  }
}
