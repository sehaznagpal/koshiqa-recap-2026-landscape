import 'package:flutter_test/flutter_test.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_playback_controller.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_scene.dart';

void main() {
  RecapPlaybackController controller() => RecapPlaybackController()
    ..attach(const [
      RecapTimeline(intro: 2, hold: 3, outro: 1),
      RecapTimeline(intro: 2),
    ]);

  test('tap jumps to hold, then exit, then next, and back returns', () {
    final c = controller()..tick(0.5);
    c.forward();
    expect(c.time, 2);
    c.forward();
    expect(c.time, 5);
    c.forward();
    expect([c.index, c.time], [1, 0]);
    c.back();
    expect(c.index, 0);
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
