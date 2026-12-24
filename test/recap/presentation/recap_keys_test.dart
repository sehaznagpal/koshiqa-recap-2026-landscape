import 'package:flutter_test/flutter_test.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_key_sound.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_keys.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_playback_controller.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_scene.dart';

void main() {
  late List<RecapButtonSound> sounds;
  late int haptics;
  late RecapPlaybackController playback;
  late RecapKeys keys;

  setUp(() {
    sounds = [];
    haptics = 0;
    playback = RecapPlaybackController()
      ..attach(const [
        RecapTimeline(intro: 2, hold: 3, outro: 1),
        RecapTimeline(intro: 2),
      ]);
    keys = RecapKeys(
        playback: playback,
        onButtonSound: sounds.add,
        haptic: () => haptics++);
  });

  void run(double seconds) {
    for (var i = 0; i < (seconds * 100).round(); i++) {
      keys.tick(0.01);
    }
  }

  test('a held key stays down, then springs back', () {
    keys.press(RecapKey.o, held: true);
    run(1);
    expect(keys.pose(RecapKey.o), (4, true));
    keys.lift(RecapKey.o);
    run(0.2);
    expect(keys.pose(RecapKey.o), null);
    expect(sounds, [RecapButtonSound.pressO, RecapButtonSound.releaseO]);
    expect(haptics, 1);
  });

  test('the story presses keys silently', () {
    keys.cue(RecapKey.up);
    expect(keys.isDown(RecapKey.up), true);
    expect(sounds, isEmpty);
    expect(haptics, 0);
  });

  test('down pauses and up resumes', () {
    keys.press(RecapKey.down);
    expect(playback.paused, true);
    keys.press(RecapKey.up);
    expect(playback.paused, false);
  });
}
