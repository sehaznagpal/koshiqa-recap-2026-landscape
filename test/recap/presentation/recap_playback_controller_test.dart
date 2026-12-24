import 'package:flutter_test/flutter_test.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_playback_controller.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_scene.dart';

void main() {
  RecapPlaybackController controller() => RecapPlaybackController()
    ..attach(const [
      RecapTimeline(intro: 2, hold: 3, outro: 1),
      RecapTimeline(intro: 2),
    ]);

  test('rests at a beat until tapped, and goes back to it finished', () {
    final c = RecapPlaybackController()
      ..attach(const [
        RecapTimeline(
            intro: 4,
            hold: 0,
            stops: [RecapStop(1, 2), RecapStop(3, 4)]),
      ]);
    c.next();
    c.tick(5);
    expect([c.time, c.ready], [1, true]);
    c.next();
    expect([c.time, c.ready], [2, false]);
    c.tick(5);
    expect([c.time, c.ready], [3, true]);
    c.previous();
    expect([c.time, c.ready], [1, true]);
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
