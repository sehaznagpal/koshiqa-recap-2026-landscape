import 'dart:math';

import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/art/recap_stage.dart';
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_find.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_item_card.dart';

/// An item lying on the path: noticed, walked up to, and then, as its card
/// stands over it, picked up and sent to the card. Times are seconds from
/// [start].
class RecapPickup {
  const RecapPickup(this.card,
      {required this.start,
      required this.x,
      required this.drop,
      required this.noticed,
      required this.reacts});

  final RecapCard card;

  /// When he notices it, and where in the world it lies.
  final double start, x;

  /// When the tap sends the card away.
  final double drop;

  /// His face as he notices it, and once it has gone to the card.
  final RecapPose noticed, reacts;

  RecapItem get item => card.item;

  static const double walk = 0.8;
  static const double arrive = 2.2;

  /// When the card appears.
  static const double opens = 2.3;

  static const double size = 60;

  /// How far in front of him it lies when he takes it.
  static const double reach = 50;

  /// How far he walks to it, so that it is noticed at the right edge.
  static const double distance = 312 - (RecapDimens.tortyX + reach);

  /// His face, or null while he walks over.
  RecapPose? pose(double s) {
    if (s < walk) return noticed;
    if (s < arrive) return null;
    final g = s - opens;
    if (g < RecapCard.grab) return RecapPose.happy;
    if (g < RecapCard.takes + 0.15) return RecapPose.hold;
    return reacts;
  }

  /// 0 upright, 1 bent right over.
  double bending(double s) => sin(pi *
          recapSpan(s, opens + RecapCard.grab - 0.2,
              opens + RecapCard.grab + 0.25))
      .clamp(0.0, 1.0);

  /// The light behind it, painted before him. [left] is where it lies on
  /// screen.
  void paintRays(Canvas canvas, RecapStage stage, double s, double left,
          double feet) =>
      recapFindRays(canvas, stage,
          s: s - opens, lies: recapResting(left, feet + 2), since: s);

  /// The item itself, until its card takes over; [x] is where he is.
  void paint(Canvas canvas, RecapStage stage, double s, double left,
          {required double x, required double feet}) =>
      recapFindItem(canvas, stage, item,
          s: s - opens,
          lies: recapResting(left, feet + 2),
          hands: hands(x, feet));

  static Offset hands(double x, double feet) => Offset(x + 30, feet - 44);
}
