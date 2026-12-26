import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:koshiqa/recap/data/mock/mock_recap_repository.dart';

import 'package:koshiqa/recap/domain/entities/recap_story_entity.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_keys.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_playback_controller.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_scene.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_scene_registry.dart';
import 'package:koshiqa/sandbox/sandbox_art.dart';

/// Plays all of it, tapping at every rest, and follows where he is drawn.
void main() {
  // One test for every user: the art is loaded once. The error user has no
  // story to play.
  testWidgets('he never goes back', (tester) async {
    final art = (await tester.runAsync(() => sandboxLoadArt(null)))!;
    for (final user in RecapMockScenario.values) {
      if (user != RecapMockScenario.error) await _play(tester, art, user);
    }
  });
}

Future<void> _play(
    WidgetTester tester, RecapArt art, RecapMockScenario user) async {
  final data = (await tester.runAsync(() =>
          MockRecapRepository(scenario: user, delay: Duration.zero)
              .fetchRecap()))!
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
  const height = 700.0;
  final back = <String>[], jumps = <String>[];
  var last = -1;
  var at = 0.0, world = 0.0, furthest = 0.0, still = 0.0;
  var seen = false;
  for (var tick = 0; tick < 60 * 600; tick++) {
    if (playback.ready) playback.next();
    playback.tick(dt);
    final scene = scenes[playback.index];
    final spec = scene.spec;
    if (spec.ending != null) break;
    scene.advance(playback.time, playback.leaveAt, dt, keys,
        resting: playback.ready, leaving: playback.leaving);
    final recorder = ui.PictureRecorder();
    scene.stage.tortyAt = double.nan;
    scene.paint(
        ui.Canvas(recorder),
        RecapFrame(
            height: height,
            textScale: 1,
            time: playback.time,
            leaveAt: playback.leaveAt,
            resting: playback.ready));
    recorder.endRecording().dispose();
    // The clouds are climbed by jumping, to and fro.
    if (spec.side != null || scene.stage.tortyAt.isNaN) {
      seen = false;
      continue;
    }
    final x = scene.stage.tortyAt, w = scene.stage.tortyWorld;
    final where =
        '${user.name}, screen ${playback.index} (chapter ${spec.chapter + 1}) '
        't ${playback.time.toStringAsFixed(2)}';
    if (seen) {
      if (playback.index == last) {
        // An item's own shake moves him a few units on the spot.
        if (w < furthest - 6) back.add('$where: world ${w - furthest}');
        if ((x - at).abs() > 6) jumps.add('$where: screen ${x - at}');
        // Across the screen only as the ground moves under him.
        still =
            (x - at).abs() > 0.2 && (w - world).abs() < 0.01 ? still + 1 : 0;
      } else if ((x - at).abs() > 6) {
        jumps.add('$where (new screen): $at -> $x');
      }
    }
    furthest = seen && playback.index == last ? max(furthest, w) : w;
    last = playback.index;
    at = x;
    world = w;
    seen = true;
    expect(still, lessThan(3), reason: '$where slides');
  }
  expect(last, greaterThan(user == RecapMockScenario.empty ? 5 : 20),
      reason: '${user.name} played through');
  expect(back, isEmpty, reason: back.take(30).join('\n'));
  expect(jumps, isEmpty, reason: jumps.take(30).join('\n'));
}
