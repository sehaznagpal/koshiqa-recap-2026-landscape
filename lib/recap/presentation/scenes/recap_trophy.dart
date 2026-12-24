import 'dart:math';

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/art/recap_stage.dart';
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_item_card.dart';

/// The streak trophy: noticed, walked to, picked up, looked at, lifted, and at
/// [drop] put away in his shell. Times are seconds into its screen.
class RecapTrophy {
  const RecapTrophy({required this.drop, required this.card});

  final RecapCard card;

  /// When the tap sends it into the shell.
  final double drop;

  static const double notice = 0.2;
  static const double walk = 1;
  static const double arrive = 2.4;
  static const double grab = 2.7;
  static const double look = 3;
  static const double glad = 3.8;
  static const double rise = 4.2;
  static const double opens = 4.3;
  static const double fall = RecapCard.fall;

  static const double size = 64;

  /// Where it lies, at the right edge of the path.
  static const double lies = 312;

  /// From his usual place to the middle of the screen.
  static const double centred =
      RecapDimens.designWidth / 2 - (RecapDimens.tortyLeft + 48);

  /// How far the path moves under him as he walks over.
  static const double ground =
      lies - (RecapDimens.designWidth / 2 + 50);

  static double _walked(double t) =>
      Curves.easeInOut.transform(recapSpan(t, walk, arrive));

  double shift(double t) => centred * _walked(t);

  RecapPose pose(double t) {
    if (t < notice) return RecapPose.happy;
    if (t < walk) return RecapPose.thinking;
    if (t < arrive) {
      return RecapPose.values[RecapPose.walk0.index +
          (shift(t) ~/ RecapDimens.stride) % 8];
    }
    if (t < look) return RecapPose.happy;
    if (t < glad) return RecapPose.starstruck;
    if (t < rise) return RecapPose.laugh;
    if (t < drop + fall) return RecapPose.cheer;
    return RecapPose.happy;
  }

  /// 0 upright, 1 bent right over.
  double bend(double t) =>
      sin(pi * recapSpan(t, arrive, look)).clamp(0.0, 1.0);

  /// How soft the world behind is, 0 to 1.
  double blur(double t) =>
      Curves.easeInOut.transform(recapSpan(t, rise, rise + 0.7)) -
      Curves.easeInOut.transform(recapSpan(t, drop, drop + fall));

  static void _image(Canvas canvas, RecapStage stage, Offset centre,
          double side) =>
      stage.image(canvas, stage.art.items[RecapItem.trophy]!,
          Rect.fromCenter(center: centre, width: side, height: side));

  /// Lying on the path, [x] across the screen.
  static void paintLying(
      Canvas canvas, RecapStage stage, double height, double x) {
    if (x > RecapDimens.designWidth + size) return;
    final feet = RecapStage.feet(height);
    stage.depth.shadow(canvas, x, feet + 2, size);
    _image(canvas, stage, Offset(x, feet - size / 2 + 2), size);
  }

  /// The trophy until its card takes over, then the card.
  void paint(Canvas canvas, RecapStage stage, RecapItemCard view, double height,
      double t) {
    final feet = RecapStage.feet(height);
    final head = RecapStage.headTop(height);
    const middle = RecapDimens.designWidth / 2;
    final overhead = Offset(middle, head - 22);
    if (t < grab) {
      paintLying(canvas, stage, height, lies - ground * _walked(t));
      return;
    }
    if (t < opens) {
      double ease(double from, double to) =>
          Curves.easeInOutCubic.transform(recapSpan(t, from, to));
      var centre = Offset.lerp(Offset(middle + 50, feet - size / 2 + 2),
          Offset(middle + 28, feet - 58), ease(grab, look))!;
      centre = Offset.lerp(centre, overhead, ease(glad, rise))!;
      _image(canvas, stage, centre, size);
      return;
    }
    view.paint(canvas, height,
        s: t - opens,
        fallen: t - drop,
        from: overhead,
        shell: Offset(middle - 12, head + RecapDimens.shellDepth));
  }
}
