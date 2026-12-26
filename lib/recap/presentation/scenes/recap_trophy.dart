import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/art/recap_stage.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_find.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_item_show.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_pickup.dart';

/// The streak trophy, found like anything else. At [drop] the tap sends it
/// all away. Times are seconds into its screen.
class RecapTrophy {
  const RecapTrophy({required this.drop});

  /// When the screen has all happened.
  final double drop;

  /// After the tap: it is gone, then a breath before he sets off.
  static const double setsOff = 0.7;

  static const double size = 60;

  /// Null while he walks over to it.
  RecapPose? pose(double t) => RecapPickup.pose(RecapItem.trophy, t,
      noticed: RecapPose.thinking,
      reacts: t < drop + 0.5 ? RecapPose.cheer : RecapPose.happy);

  static Offset _lies(double height) =>
      recapResting(RecapPickup.lies, RecapStage.feet(height) + 2);

  /// The light behind it, painted before him.
  void paintRays(
          Canvas canvas, RecapStage stage, double height, double t) =>
      recapFindRays(canvas, stage, RecapItem.trophy,
          g: t - RecapPickup.grab, lies: _lies(height));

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

  /// The trophy on the path, floating up and in his play.
  void paint(Canvas canvas, RecapItemShow show, double height, double t) =>
      show.paintItem(canvas, t - RecapPickup.arrive,
          lies: _lies(height),
          at: Offset(RecapPickup.x(t), RecapStage.feet(height)));
}
