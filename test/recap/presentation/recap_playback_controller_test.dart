import 'package:flutter_test/flutter_test.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_playback_controller.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_scene.dart';

void main() {
  RecapPlaybackController controller() => RecapPlaybackController()
    ..attach(const [
      RecapTimeline(intro: 2, hold: 3, outro: 1),
      RecapTimeline(intro: 2),
    ]);

  test('next runs the transition and previous restarts the one before', () {
    final c = controller()..tick(0.5);
    c.next();
    expect([c.index, c.time], [0, 5]);
    c.next();
    expect(c.time, 5);
    c.tick(1);
    c.previous(sky: 1);
    expect([c.index, c.time, c.carriedSky], [0, 0, 1]);
    c.tick(0.6);
    expect(c.carriedSky, 0);
  });

  test('auto-advances and pauses', () {
    final c = controller()..tick(6.5);
    expect([c.index, c.time], [1, 0.5]);
    c
      ..pause()
      ..tick(1);
    expect(c.time, 0.5);
  });

  test('scrubs to any point', () {
    final c = controller()..scrub(0.5);
    expect([c.time, c.paused], [3, true]);
  });
}
