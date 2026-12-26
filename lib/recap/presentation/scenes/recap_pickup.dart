import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_find.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_item_show.dart';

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

/// The one way anything is found. The camera has stopped with him at [from]
/// and the item at [lies]: he notices it, walks on and stops beside it, and it
/// floats up to him. Times are seconds from when he notices it, and places are
/// across the screen.
abstract final class RecapPickup {
  static const double from = RecapDimens.tortyX;

  /// Three quarters across.
  static const double lies = 262;

  /// Right beside him, and never over him.
  static const double reach = 72;
  static const double stop = lies - reach;
  static const double distance = stop - from;

  static const double notice = 0.4;
  static const double walk = distance / 48 + 0.4;
  static const double arrive = notice + walk;

  /// When it leaves the ground.
  static const double grab = arrive + RecapItemShow.lifts;

  /// Where he is.
  static double x(double s) =>
      from + distance * recapSteady(s - notice, walk);

  /// The walk back to the middle after a tap, [away] seconds after it: 0 to 1.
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
}
