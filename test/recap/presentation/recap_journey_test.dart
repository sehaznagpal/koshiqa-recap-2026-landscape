import 'package:flutter_test/flutter_test.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_journey.dart';

void main() {
  test('walk eases in, never runs backwards and comes to rest', () {
    var last = 0.0;
    for (var tau = 0.0; tau < 12; tau += 0.05) {
      final now = RecapJourney.distance(tau);
      expect(now, greaterThanOrEqualTo(last));
      // Never faster than the pace that matches his stride.
      expect(now - last, lessThanOrEqualTo(24 * 0.05 + 1e-9));
      last = now;
    }
    expect(last, RecapJourney.distance(RecapJourney.restAt));
  });

  test('comes to rest with his feet together', () {
    // A whole number of half cycles, so the stop lands on a passing pose.
    expect(RecapJourney.distance(RecapJourney.restAt), closeTo(156, 1e-6));
    expect(RecapJourney.frame(RecapJourney.restAt + 0.001), RecapPose.walk6);
  });

  test('ends on the left third', () {
    expect(RecapJourney.x(RecapJourney.beforeSteps), 130);
    expect(RecapJourney.x(0), greaterThan(195));
  });
}
