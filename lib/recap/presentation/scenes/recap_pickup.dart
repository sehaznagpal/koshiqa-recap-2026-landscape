import 'dart:math';

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/art/recap_stage.dart';
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_item_card.dart';

/// An item lying on the path: noticed, walked over to, picked up, reacted to
/// and lifted, all at one slow pace. Times are seconds from [start].
class RecapPickup {
  const RecapPickup(this.card,
      {required this.start,
      required this.x,
      required this.drop,
      required this.noticed,
      required this.reacts,
      required this.lifts});

  final RecapCard card;

  /// When he notices it, and where in the world it lies.
  final double start, x;

  /// When the tap sends it into his shell.
  final double drop;

  /// His face as he notices it, as he looks at it and as he lifts it.
  final RecapPose noticed, reacts, lifts;

  RecapItem get item => card.item;

  static const double walk = 0.8;
  static const double arrive = 2.2;
  static const double grab = 2.5;
  static const double react = 2.8;
  static const double lift = 3.6;
  static const double held = 4;
  static const double opens = 4.1;

  /// How long he plays with the yo-yo before its card opens.
  static const double play = 1.8;

  static double opensFor(RecapCard card) =>
      opens + (card.kind == RecapCardKind.yoyo ? play : 0);

  static const double size = 64;

  /// How far in front of him it lies when he takes it.
  static const double reach = 50;

  /// How far he walks to it, so that it is noticed at the right edge.
  static const double distance = 312 - (RecapDimens.tortyX + reach);

  /// His face, or null while he walks over.
  RecapPose? pose(double s) {
    if (s < walk) return noticed;
    if (s < arrive) return null;
    if (s < react) return RecapPose.happy;
    if (s < lift) return reacts;
    // A hand up, to play with it.
    if (card.kind == RecapCardKind.yoyo && s >= held) return RecapPose.wave;
    return lifts;
  }

  /// 0 upright, 1 bent right over.
  double bending(double s) =>
      sin(pi * recapSpan(s, arrive, react)).clamp(0.0, 1.0);

  /// The item itself, until its card takes over. [left] is where it lies on
  /// screen; [x], [head] and [feet] are where he is.
  void paint(Canvas canvas, RecapStage stage, double s, double left,
      {required double x, required double head, required double feet}) {
    if (s >= opensFor(card)) return;
    final yoyo = card.kind == RecapCardKind.yoyo;
    // His raised hand in the waving pose.
    final hand = Offset(x - 39, head + (feet - head) * 0.3);
    if (yoyo && s >= held) {
      // Twice down to the ground, spinning, and snapped back up.
      final p = ((s - held) % (play / 2)) / (play / 2);
      final down = s >= held + play
          ? 0.0
          : p < 0.65
              ? Curves.easeIn.transform(p / 0.65)
              : 1 - Curves.easeOut.transform((p - 0.65) / 0.35);
      final at = Offset(hand.dx, hand.dy + 16 + (feet - 18 - hand.dy - 16) * down);
      canvas.drawLine(
          hand,
          at,
          Paint()
            ..strokeWidth = 1.5
            ..color = const Color(0xFF14235C));
      canvas.save();
      canvas.translate(at.dx, at.dy);
      canvas.rotate((s - held) * 16);
      stage.image(canvas, stage.art.items[item]!,
          Rect.fromCenter(center: Offset.zero, width: 36, height: 36));
      canvas.restore();
      return;
    }
    double ease(double from, double to) =>
        Curves.easeInOutCubic.transform(recapSpan(s, from, to));
    if (s < grab) stage.depth.shadow(canvas, left, feet + 2, size);
    var centre = Offset.lerp(Offset(left, feet - size / 2 + 2),
        Offset(x + 28, feet - 58), ease(grab, react))!;
    centre = Offset.lerp(
        centre, yoyo ? hand : Offset(x, head - 22), ease(lift, held))!;
    stage.image(canvas, stage.art.items[item]!,
        Rect.fromCenter(center: centre, width: size, height: size));
  }
}
