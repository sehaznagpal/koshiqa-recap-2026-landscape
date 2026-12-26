import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:koshiqa/recap/data/mock/mock_recap_repository.dart';
import 'package:koshiqa/recap/domain/entities/recap_story_entity.dart';
import 'package:koshiqa/recap/presentation/audio/recap_audio_engine.dart';
import 'package:koshiqa/recap/presentation/audio/recap_sound.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_keys.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_playback_controller.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_scene.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_scene_registry.dart';
import 'package:koshiqa/sandbox/sandbox_art.dart';

/// Records what would have been heard.
class _Ears implements RecapAudioEngine {
  final List<(String, double)> heard = [];

  @override
  Future<void> init() async {}
  @override
  Future<void> load(String asset) async {}
  @override
  Object? play(String asset,
      {required double volume, double rate = 1, bool loop = false}) {
    heard.add((asset.split('/').last.split('.').first, rate));
    return Object();
  }

  @override
  void volume(Object voice, double volume) {}
  @override
  void stop(Object voice, Duration fade) {}
  @override
  void pause(Object voice, bool paused) {}
  @override
  void master(double volume, Duration fade) {}
}

/// Plays the whole story and listens to it.
void main() {
  testWidgets('every sound is heard from the animation that makes it',
      (tester) async {
    final art = (await tester.runAsync(() => sandboxLoadArt(null)))!;
    final ears = _Ears();
    final sound = RecapSound(ears);
    await tester.runAsync(sound.load);
    sound.start();
    RecapSound.current = sound;
    addTearDown(() => RecapSound.current = null);

    final data = (await tester.runAsync(
            () => MockRecapRepository(delay: Duration.zero).fetchRecap()))!
        .getOrElse(() => throw StateError('no data'));
    final scenes = RecapSceneRegistry.build(
        RecapStoryEntity(
            data: data,
            scenes: const [],
            collection: const [],
            shareStickers: const []),
        art);
    final playback = RecapPlaybackController()
      ..attach([for (final scene in scenes) scene.timeline]);
    final keys = RecapKeys(playback: playback, haptic: () {});
    const dt = 1 / 60;
    var ending = 0.0;
    for (var tick = 0; tick < 60 * 600 && ending < 8; tick++) {
      if (playback.ready) playback.next();
      playback.tick(dt);
      sound.tick(dt);
      final scene = scenes[playback.index];
      if (scene.spec.ending != null) ending += dt;
      scene.advance(playback.time, playback.leaveAt, dt, keys,
          resting: playback.ready, leaving: playback.leaving);
      final recorder = ui.PictureRecorder();
      scene.paint(
          ui.Canvas(recorder),
          RecapFrame(
              height: 700,
              textScale: 1,
              time: playback.time,
              leaveAt: playback.leaveAt,
              resting: playback.ready));
      recorder.endRecording().dispose();
    }

    // The weather follows what is on screen, and mute silences the rest.
    sound.surroundings({'amb_rain': 1});
    for (var i = 0; i < 120; i++) {
      sound.tick(dt);
    }
    expect(ears.heard.last.$1, 'amb_rain');
    final before = ears.heard.length;
    sound.toggle();
    sound.play('chime');
    expect(ears.heard.length, before);
    ears.heard.removeLast();

    final count = <String, int>{};
    for (final (name, _) in ears.heard) {
      final id = name.replaceFirst(RegExp(r'_[1-4]$'), '');
      count[id] = (count[id] ?? 0) + 1;
    }
    expect(
        count.keys,
        containsAll([
          'step_soil', 'step_stone', 'step_wood', 'step_wet', 'step_echo', //
          'item_pop', 'chime', 'number', 'hop', 'puff', 'chime_ending',
          'rocket', 'yoyo', 'flame', 'water', 'sprout',
        ]));
  });
}
