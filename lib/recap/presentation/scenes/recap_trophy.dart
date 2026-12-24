import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/art/recap_stage.dart';
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';

/// The streak trophy: noticed, walked to, picked up, looked at, lifted, and at
/// [drop] put away in his shell. Times are seconds into its screen.
class RecapTrophy {
  const RecapTrophy({required this.drop});

  /// When the tap sends it into the shell.
  final double drop;

  static const double notice = 0.2;
  static const double walk = 1;
  static const double arrive = 2.4;
  static const double grab = 2.7;
  static const double look = 3;
  static const double glad = 3.8;
  static const double rise = 4.2;
  static const double risen = 5.2;
  static const double fall = 0.6;

  static const double size = 64;
  static const double _big = 130;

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
      Curves.easeInOut.transform(recapSpan(t, rise, risen)) -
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

  void paint(Canvas canvas, RecapStage stage, double height, double t) {
    final feet = RecapStage.feet(height);
    final head = RecapStage.headTop(height);
    const middle = RecapDimens.designWidth / 2;
    if (t < grab) {
      paintLying(canvas, stage, height, lies - ground * _walked(t));
      return;
    }
    if (t >= drop + fall) return;
    double ease(double from, double to) =>
        Curves.easeInOutCubic.transform(recapSpan(t, from, to));
    final hands = Offset(middle + 28, feet - 58);
    var centre = Offset.lerp(
        Offset(middle + 50, feet - size / 2 + 2), hands, ease(grab, look))!;
    centre = Offset.lerp(centre, Offset(middle, head - 22), ease(glad, rise))!;
    final up = ease(rise, risen);
    final high = Offset(middle, height * 0.19 + sin(t * 2.5) * 4 * up);
    centre = Offset.lerp(centre, high, up)!;
    var side = size + (_big - size) * up;

    final away = Curves.easeInCubic.transform(recapSpan(t, drop, drop + fall));
    if (away > 0) {
      final shell = Offset(middle - 12, head + RecapDimens.shellDepth);
      centre = Offset.lerp(centre, shell, away)!;
      side += (20 - side) * away;
    }

    final glow = up * (1 - away);
    if (glow > 0) {
      final reach = 120.0 + 8 * sin(t * 2);
      final gold = RecapColors.trophyGold;
      canvas.drawCircle(
          centre,
          reach,
          Paint()
            ..shader = ui.Gradient.radial(centre, reach, [
              gold.withValues(alpha: 0.6 * glow),
              gold.withValues(alpha: 0.25 * glow),
              gold.withValues(alpha: 0),
            ], const [0, 0.5, 1]));
    }
    _image(canvas, stage, centre, side);
  }
}
