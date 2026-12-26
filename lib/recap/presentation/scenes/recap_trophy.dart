import 'dart:math';

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/art/recap_stage.dart';
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_item_card.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_find.dart';

/// The streak trophy: noticed, walked to, picked up, looked at, lifted, and at
/// [drop] put away in his shell. Times are seconds into its screen.
class RecapTrophy {
  const RecapTrophy({required this.drop, required this.card});

  final RecapCard card;

  /// When the tap sends it into the shell.
  final double drop;

  static const double notice = 0.2;
  static const double walk = 0.7;
  static const double arrive = 1.6;

  static const double grab = arrive + 0.2;

  /// When the card appears, the play being over.
  static final double opens = grab + RecapPlay.card(RecapItem.trophy);
  static const double fall = RecapCard.fall;

  /// After the tap: the card is gone, then a breath before he sets off.
  static const double setsOff = fall + 0.2;

  static const double size = 60;

  /// Where it lies, at the right edge of the path.
  static const double lies = 312;

  /// How far the path moves under him as he walks over.
  static const double ground = lies - (RecapDimens.tortyX + 50);

  static double _walked(double t) =>
      Curves.easeInOut.transform(recapSpan(t, walk, arrive));

  RecapPose pose(double t) {
    if (t < notice) return RecapPose.happy;
    if (t < walk) return RecapPose.thinking;
    if (t < arrive) {
      return RecapPose.values[RecapPose.walk0.index +
          (ground * _walked(t) ~/ RecapDimens.stride) % 8];
    }
    if (t < grab) return RecapPose.happy;
    if (RecapPlay.pose(RecapItem.trophy, t - grab) case final pose?) {
      return pose;
    }
    if (t < drop + fall) return RecapPose.cheer;
    return RecapPose.happy;
  }

  /// 0 upright, 1 bent right over.
  double bend(double t) =>
      sin(pi * recapSpan(t, grab - 0.2, grab + 0.25)).clamp(0.0, 1.0);

  /// How soft the world behind is, 0 to 1.
  double blur(double t) =>
      Curves.easeInOut.transform(recapSpan(t, opens, opens + 0.6)) -
      Curves.easeInOut.transform(recapSpan(t, drop, drop + fall));

  Offset _lies(double height, double t) =>
      recapResting(lies - ground * _walked(t), RecapStage.feet(height) + 2);

  /// The light behind it, painted before him.
  void paintRays(
          Canvas canvas, RecapStage stage, double height, double t) =>
      recapFindRays(canvas, stage, RecapItem.trophy,
          g: t - grab, lies: _lies(height, t));

  /// Lying on the path, [x] across the screen.
  static void paintLying(
      Canvas canvas, RecapStage stage, double height, double x) {
    if (x > RecapDimens.designWidth + size) return;
    final feet = RecapStage.feet(height);
    recapFindRays(canvas, stage, RecapItem.trophy,
        lies: recapResting(x, feet + 2));
    stage.depth.shadow(canvas, x, feet + 2, size);
    stage.item(canvas, RecapItem.trophy, recapResting(x, feet + 2), size);
  }

  /// The trophy until its card takes over, and the card.
  void paint(Canvas canvas, RecapStage stage, RecapItemCard view,
      double height, double t) {
    final at = Offset(RecapDimens.tortyX, RecapStage.feet(height));
    RecapPlay.paint(canvas, stage, RecapItem.trophy,
        g: t - grab, lies: _lies(height, t), at: at);
    view.paint(canvas, height,
        s: t - opens,
        exit: t - drop,
        from: RecapPlay.end(RecapItem.trophy, at));
  }
}
