import 'package:flutter_test/flutter_test.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_key_sound.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_keys.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_playback_controller.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_scene.dart';
import 'package:koshiqa/recap/presentation/widgets/recap_console_layout.dart';
import 'package:flutter/painting.dart';

class _Sound implements RecapKeySound {
  final List<double> volumes = [];

  @override
  void play(double volume) => volumes.add(volume);
}

void main() {
  late _Sound sound;
  late int haptics;
  late RecapPlaybackController playback;
  late RecapKeys keys;

  setUp(() {
    sound = _Sound();
    haptics = 0;
    playback = RecapPlaybackController()
      ..attach(const [
        RecapTimeline(intro: 2, hold: 3, outro: 1),
        RecapTimeline(intro: 2),
        RecapTimeline(intro: 2),
      ]);
    keys = RecapKeys(playback: playback, sound: sound, haptic: () => haptics++);
  });

  void run(double seconds) {
    for (var i = 0; i < (seconds * 100).round(); i++) {
      keys.tick(0.01);
    }
  }

  test('right presses, navigates after 100 ms and releases at 180 ms', () {
    keys.press(RecapKey.right);
    expect(keys.isDown(RecapKey.right), true);
    expect([
      sound.volumes,
      haptics
    ], [
      [1.0],
      1
    ]);
    run(0.09);
    expect(playback.time, lessThan(5));
    run(0.01);
    expect(playback.time, 5);
    run(0.07);
    expect(keys.isDown(RecapKey.right), true);
    run(0.01);
    expect(keys.isDown(RecapKey.right), false);
  });

  test('left goes to the previous scene from its start', () {
    playback.jumpTo(1);
    run(1);
    keys.press(RecapKey.left);
    run(0.1);
    expect([playback.index, playback.time], [0, 0]);
  });

  test('left on the first scene restarts it', () {
    run(1.5);
    keys.press(RecapKey.left);
    run(0.1);
    expect([playback.index, playback.time], [0, 0]);
  });

  test('right on the last scene presses but does nothing', () {
    playback.jumpTo(2);
    run(1);
    keys.press(RecapKey.right);
    expect(keys.isDown(RecapKey.right), true);
    run(0.2);
    expect(playback.index, 2);
    expect(playback.time, closeTo(1.2, 1e-6));
  });

  test('rapid presses move one scene at a time', () {
    playback.jumpTo(1);
    for (var i = 0; i < 6; i++) {
      keys.press(RecapKey.right);
      run(0.01);
    }
    run(0.3);
    expect(playback.index, 2);

    // Presses during a transition do not restart or skip it.
    playback.jumpTo(0);
    keys.press(RecapKey.right);
    run(0.3);
    final during = playback.time;
    keys.press(RecapKey.right);
    run(0.2);
    expect([playback.index, playback.time > during], [0, true]);
    run(1);
    expect(playback.index, 1);
  });

  test('autoplay presses the right key just before the transition', () {
    run(4.89);
    expect(sound.volumes, isEmpty);
    run(0.02);
    expect(keys.isDown(RecapKey.right), true);
    expect([
      sound.volumes,
      haptics
    ], [
      [0.5],
      0
    ]);
    expect(playback.time, lessThan(5));
    run(0.3);
    expect(sound.volumes.length, 1);
    run(1);
    expect(playback.index, 1);
    // A scene without a transition still moves on exactly once.
    run(5);
    expect([playback.index, sound.volumes.length], [2, 2]);
  });

  test('a paused story does not press by itself', () {
    run(4);
    playback.pause();
    run(3);
    expect(sound.volumes, isEmpty);
  });

  test('console only grows its straight sections', () {
    for (final size in const [Size(360, 640), Size(430, 932)]) {
      final layout =
          RecapConsoleLayout(size, const EdgeInsets.only(top: 47, bottom: 34));
      final total = layout.slices.fold(0.0, (sum, s) => sum + s.$3);
      expect(total * layout.scale, closeTo(size.height, 1e-6));
      expect(layout.slices.every((s) => s.$3 > 0), true);
    }
  });
}
