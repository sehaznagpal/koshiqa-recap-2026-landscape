import 'dart:math';

import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_find.dart';

/// 0 to 1 over [whole] seconds at one pace, eased in and out over [ramp].
double recapSteady(double t, double whole, [double ramp = 0.4]) {
  final s = t.clamp(0.0, whole);
  final pace = 1 / (whole - ramp);
  if (s < ramp) return pace * s * s / (2 * ramp);
  if (s > whole - ramp) {
    return 1 - pace * (whole - s) * (whole - s) / (2 * ramp);
  }
  return pace * (s - ramp / 2);
}

/// The walk frame for [world], the ground he has covered, so that his feet
/// match it and carry on unbroken from screen to screen.
RecapPose recapStride(double world, [double stride = RecapDimens.stride]) =>
    RecapPose.values[RecapPose.walk0.index + (world / stride).floor() % 8];

/// The one way anything is picked up off the ground. The camera has stopped
/// with him at [from] and the item at [lies]: he notices it, walks to it,
/// stops short and reaches down. Times are seconds from when he notices it,
/// and places are across the screen.
abstract final class RecapPickup {
  static const double from = RecapDimens.tortyX;

  /// Three quarters across.
  static const double lies = 262;

  /// Far enough in front of him that they never overlap.
  static const double reach = 72;
  static const double stop = lies - reach;
  static const double distance = stop - from;

  static const double notice = 0.4;
  static const double walk = distance / 48 + 0.4;
  static const double arrive = notice + walk;

  /// When he takes hold of it, and only then does it leave the ground.
  static const double grab = arrive + 0.2;

  /// When its card appears, the play being over.
  static double opens(RecapItem item) => grab + RecapPlay.card(item);

  /// Where he is.
  static double x(double s) =>
      from + distance * recapSteady(s - notice, walk);

  /// The walk back to the middle once a card has closed, [away] seconds after
  /// the tap: 0 to 1.
  static double back(double away) => recapSteady(away - 0.3, 1.5);

  static bool walking(double s) => s >= notice && s < arrive;

  /// His face, or null while he walks over.
  static RecapPose? pose(RecapItem item, double s,
      {required RecapPose noticed, required RecapPose reacts}) {
    if (s < notice) return noticed;
    if (s < arrive) return null;
    if (s < grab) return RecapPose.happy;
    return RecapPlay.pose(item, s - grab) ?? reacts;
  }

  /// 0 upright, 1 bent right over, [g] seconds after taking it.
  static double bend(double g) =>
      sin(pi * recapSpan(g, -0.2, 0.25)).clamp(0.0, 1.0);
}
