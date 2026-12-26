import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/art/recap_stage.dart';
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_item_card.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_pickup.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_find.dart';

/// The streak trophy: picked up like anything else, and at [drop] put away in
/// his shell. Times are seconds into its screen.
class RecapTrophy {
  const RecapTrophy({required this.drop, required this.card});

  final RecapCard card;

  /// When the tap sends it into the shell.
  final double drop;

  static const double grab = RecapPickup.grab;

  /// When the card appears, the play being over.
  static final double opens = RecapPickup.opens(RecapItem.trophy);
  static const double fall = RecapCard.fall;

  /// After the tap: the card is gone, then a breath before he sets off.
  static const double setsOff = fall + 0.2;

  static const double size = 60;

  /// Null while he walks over to it.
  RecapPose? pose(double t) => RecapPickup.pose(RecapItem.trophy, t,
      noticed: RecapPose.thinking,
      reacts: t < drop + fall ? RecapPose.cheer : RecapPose.happy);

  /// 0 upright, 1 bent right over.
  double bend(double t) => RecapPickup.bend(t - grab);

  /// How soft the world behind is, 0 to 1.
  double blur(double t) =>
      Curves.easeInOut.transform(recapSpan(t, opens, opens + 0.6)) -
      Curves.easeInOut.transform(recapSpan(t, drop, drop + fall));

  static Offset _lies(double height) =>
      recapResting(RecapPickup.lies, RecapStage.feet(height) + 2);

  /// The light behind it, painted before him.
  void paintRays(
          Canvas canvas, RecapStage stage, double height, double t) =>
      recapFindRays(canvas, stage, RecapItem.trophy,
          g: t - grab, lies: _lies(height));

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
    final at = Offset(RecapPickup.x(t), RecapStage.feet(height));
    RecapPlay.paint(canvas, stage, RecapItem.trophy,
        g: t - grab, lies: _lies(height), at: at);
    view.paint(canvas, height,
        s: t - opens,
        exit: t - drop,
        from: RecapPlay.end(RecapItem.trophy, at));
  }
}
