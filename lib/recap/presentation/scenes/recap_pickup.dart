import 'dart:math';

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_timings.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/art/recap_stage.dart';
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_reaction.dart';

/// Where things are while he holds an item.
class RecapHoldPoint {
  const RecapHoldPoint(this.x, this.head, this.feet);

  /// His middle, the top of his head and his feet, on screen.
  final double x, head, feet;

  /// Where a held item rests.
  Offset get overhead => Offset(x, head - 22);
}

/// What one item does once it is in his hands.
abstract class RecapCelebration {
  const RecapCelebration();

  /// Seconds the item needs to finish.
  double get length;

  /// Draws the item and its effects, [s] seconds after he holds it up. [away]
  /// is 0 until the screen leaves and 1 once it has.
  void paint(Canvas canvas, RecapStage stage, RecapItem item,
      RecapHoldPoint hold, double s, double away);

  RecapPose pose(double s) => RecapPose.cheer;
}

/// Found, taken and held up. How he takes it is each pickup's [reaction]. All
/// times are seconds from [start].
class RecapPickup {
  const RecapPickup(this.item, this.celebration,
      {required this.start,
      required this.x,
      this.reaction = RecapReaction.plain});

  final RecapItem item;
  final RecapCelebration celebration;
  final RecapReaction reaction;

  /// When the pickup begins, and where in the world the item first lies.
  final double start, x;

  /// The walk before he notices it.
  static const double approach = RecapTimings.moveBetween;

  /// How far in front of him the item is picked up.
  static const double reach = 50;
  static const double size = 64;

  double get spot => approach;
  double get grab => spot + reaction.leadSeconds;
  double get held => grab + reaction.liftSeconds;

  /// 0 upright, 1 bent right over.
  double bending(double s) => reaction.bend
      ? sin(pi * recapSpan(s, grab - 0.2, grab + 0.25)).clamp(0.0, 1.0)
      : 0;

  /// The item before it is celebrated: waiting on the ground, then lifted.
  void paintWaiting(Canvas canvas, RecapStage stage, RecapHoldPoint hold,
      double left, double s, double clock) {
    if (s >= held) return;
    final rising = Curves.easeInOutCubic.transform(recapSpan(s, grab, grab + 0.35));
    final rolled = Curves.easeOut.transform(
        recapSpan(s, spot + reaction.rollAt, spot + reaction.rollAt + 0.3));
    final bob = s < spot ? (sin(clock * 3) * 2).roundToDouble() : 0.0;
    final ground = Offset(
        left + reaction.roll * rolled, hold.feet - size / 2 + 2 - 3 + bob);
    final centre = Offset.lerp(ground, hold.overhead, rising)!;
    if (rising == 0) {
      stage.depth.shadow(canvas, centre.dx, hold.feet - 1, size);
    }
    canvas.save();
    canvas.translate(centre.dx, centre.dy);
    canvas.rotate(reaction.roll == 0 ? 0 : rolled * pi / 3 * (1 - rising));
    stage.image(canvas, stage.art.items[item]!,
        Rect.fromCenter(center: Offset.zero, width: size, height: size));
    canvas.restore();
    final glint = (clock % 1.2) / 0.35;
    if (s < grab && glint < 1) {
      final side = 12 + 12 * sin(glint * pi);
      stage.vector(
          canvas,
          'sparkle',
          Rect.fromCenter(
              center: centre + const Offset(size * 0.3, -size * 0.3),
              width: side,
              height: side),
          sin(glint * pi));
    }
  }
}
