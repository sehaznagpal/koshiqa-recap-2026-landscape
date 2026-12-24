import 'dart:math';

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/constants/recap_timings.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/art/recap_stage.dart';
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_pickup.dart';

void _item(Canvas canvas, RecapStage stage, RecapItem item, Offset centre,
        double size) =>
    stage.image(canvas, stage.art.items[item]!,
        Rect.fromCenter(center: centre, width: size, height: size));

/// Lifts off from his hands up the left edge, clear of the number.
class RecapLiftOff extends RecapCelebration {
  const RecapLiftOff();

  static const double _from = 0.5, _flight = 1.3;

  @override
  double get length => _from + _flight;

  Offset _at(RecapHoldPoint hold, double p) => Offset(
        hold.x - 38 * Curves.easeOut.transform(p),
        // Slow off the mark, then away.
        hold.overhead.dy - (hold.overhead.dy + 80) * p * p * p,
      );

  @override
  void paint(Canvas canvas, RecapStage stage, RecapItem item,
      RecapHoldPoint hold, double s, double away) {
    final p = recapSpan(s, _from, length);
    final smoke = Paint()..isAntiAlias = false;
    for (var i = 1; i <= 18; i++) {
      final born = p - i * 0.045;
      if (born <= 0) break;
      final age = i / 18;
      final side = 6 + 10 * age;
      smoke.color = RecapColors.opaque.withValues(
          alpha: 0.8 * (1 - age) * (1 - recapSpan(s, length, length + 0.6)));
      canvas.drawRect(
          Rect.fromCenter(
              center: _at(hold, born) + Offset((i.isEven ? 4 : -4) * age, 30),
              width: side,
              height: side),
          smoke);
    }
    if (p < 1) _item(canvas, stage, item, _at(hold, p), RecapPickup.size);
  }
}

/// Drops on its string, waits, then snaps back to his hand.
class RecapYoYo extends RecapCelebration {
  const RecapYoYo();

  /// When it leaves his hand and when it is back.
  static const double drop = 0.2, back = 1.6;

  @override
  double get length => RecapTimings.celebrate;

  @override
  RecapPose pose(double s) => s < back ? RecapPose.happy : RecapPose.laugh;

  @override
  void paint(Canvas canvas, RecapStage stage, RecapItem item,
      RecapHoldPoint hold, double s, double away) {
    final hand = Offset(hold.x + 44, hold.head + 36);
    // Down it goes, hangs swaying at the end of its string, and climbs back.
    final down = Curves.easeInOut.transform(recapSpan(s, drop, drop + 0.5)) -
        Curves.easeInOut.transform(recapSpan(s, back - 0.45, back));
    final moved = Curves.easeOut.transform(recapSpan(s, 0, drop));
    final held = Offset.lerp(hold.overhead, hand, moved)!;
    final centre = held +
        Offset(sin(s * 7) * 5 * down, (hold.feet - 12 - hand.dy) * down);
    if (down > 0) {
      canvas.drawLine(
          hand,
          centre,
          Paint()
            ..strokeWidth = 2
            ..color = stage.world.theme.ink);
    }
    // It goes into his shell as the screen leaves.
    final into = Offset(hold.x - 12, hold.head + RecapDimens.shellDepth);
    final size = 48 * (1 - away);
    if (size > 0) {
      _item(canvas, stage, item, Offset.lerp(centre, into, away)!, size);
    }
  }
}

/// Settles on his head while gold falls softly, and he waves.
class RecapCrowning extends RecapCelebration {
  const RecapCrowning();

  static const double settled = 0.8, _proud = RecapTimings.celebrate;

  @override
  double get length => _proud;

  @override
  RecapPose pose(double s) {
    if (s < settled) return RecapPose.blink;
    if (s < _proud) return RecapPose.proud;
    return (s / RecapTimings.waveFrame).floor().isEven
        ? RecapPose.wave
        : RecapPose.happy;
  }

  @override
  void paint(Canvas canvas, RecapStage stage, RecapItem item,
      RecapHoldPoint hold, double s, double away) {
    final gold = Paint()..isAntiAlias = false;
    final seen = recapSpan(s, settled - 0.2, settled + 0.6);
    for (var i = 0; i < 36 && seen > 0; i++) {
      final fall = (s * (26 + i % 5 * 7) + i * 97) % hold.feet;
      gold.color = RecapColors.trophyGold
          .withValues(alpha: 0.6 * seen * (1 - fall / hold.feet));
      final side = i % 3 == 0 ? 6.0 : 4.0;
      canvas.drawRect(
          Rect.fromLTWH((i * 61 % 336).toDouble() + 4, fall, side, side), gold);
    }
    final p = Curves.easeInOut.transform(recapSpan(s, 0, settled));
    _item(
        canvas,
        stage,
        item,
        Offset.lerp(hold.overhead, Offset(hold.x, hold.head - 6), p)! +
            Offset(sin(p * pi * 2) * 6, 0),
        RecapPickup.size - 8 * p);
  }
}
