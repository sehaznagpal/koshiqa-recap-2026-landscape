import 'dart:math';

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/art/recap_stage.dart';
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';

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

/// Found, run to, bent for and held up: the same for every item. All times are
/// seconds from [start].
class RecapPickup {
  const RecapPickup(this.item, this.celebration,
      {required this.start, required this.x});

  final RecapItem item;
  final RecapCelebration celebration;

  /// When the pickup begins, and where in the world the item lies.
  final double start, x;

  static const double approach = 0.9, curious = 0.7, run = 1.4;
  static const double bend = 0.45, lift = 0.35;

  /// How far he runs, and how far in front of him the item is picked up.
  static const double runFor = 190, reach = 50;
  static const double size = 64;

  static const double spot = approach;
  static const double arrive = approach + curious + run;
  static const double grab = arrive + bend / 2;
  static const double held = arrive + bend + lift;

  /// 0 upright, 1 bent right over.
  double bending(double s) =>
      sin(pi * recapSpan(s, arrive, arrive + bend)).clamp(0.0, 1.0);

  /// The item before it is celebrated: waiting on the ground, then lifted.
  void paintWaiting(Canvas canvas, RecapStage stage, RecapHoldPoint hold,
      double left, double s, double clock) {
    if (s >= held) return;
    final rising = Curves.easeInOutCubic.transform(recapSpan(s, grab, held));
    final bob = s < grab ? (sin(clock * 3) * 2).roundToDouble() : 0.0;
    final ground = Offset(left, hold.feet - size / 2 + 2 - 3 + bob);
    final centre = Offset.lerp(ground, hold.overhead, rising)!;
    stage.image(canvas, stage.art.items[item]!,
        Rect.fromCenter(center: centre, width: size, height: size));
    final glint = (clock % 1.2) / 0.35;
    if (s < spot + curious && glint < 1) {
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
