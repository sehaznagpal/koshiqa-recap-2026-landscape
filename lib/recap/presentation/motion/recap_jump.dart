import 'dart:math';

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';

/// Where a jumper is and how it is squashed, scaled about its feet. All by
/// transforms, so any sprite can be swapped in.
class RecapJump {
  const RecapJump(this.at, this.sx, this.sy, this.turned,
      [this.pose = RecapPose.side]);

  /// Its drawing while side on: crouched, in the air or landing.
  final RecapPose pose;

  /// Where its feet are.
  final Offset at;
  final double sx, sy;

  /// Side on, facing the way it goes. Front on again only once landed.
  final bool turned;

  static const double crouch = 0.15, _squash = 0.1, settle = 0.35;

  /// [t] seconds since the crouch began, [air] of them off the ground,
  /// rising [high] over the straight line from [from] to [to].
  factory RecapJump.at(double t,
      {required double air,
      required Offset from,
      required Offset to,
      double high = 60}) {
    if (t < 0) return RecapJump(from, 1, 1, false);
    if (t < crouch) {
      final k = Curves.easeOut.transform(t / crouch);
      return RecapJump(
          from, 1 + 0.03 * k, 1 - 0.04 * k, true, RecapPose.sideCrouch);
    }
    final a = t - crouch;
    if (a < air) {
      final p = a / air;
      // A parabola: fast off the ground, slow at the top, faster coming down.
      final at = Offset.lerp(from, to, p)! - Offset(0, 4 * high * p * (1 - p));
      final k = recapSpan(a, 0, 0.08) * (1 - recapSpan(p, 0.6, 1));
      return RecapJump(
          at, 1 - 0.02 * k, 1 + 0.03 * k, true, RecapPose.sideAir);
    }
    final s = a - air;
    if (s < _squash) {
      return RecapJump(to, 1.04, 0.95, true, RecapPose.sideLand);
    }
    final q = recapSpan(s, _squash, settle);
    // One small bounce as it straightens.
    return RecapJump(to - Offset(0, 5 * sin(pi * q)), 1.04 - 0.04 * q,
        0.95 + 0.05 * q, s < settle, RecapPose.sideLand);
  }

  /// How far what is landed on gives, [s] seconds after touching down.
  static double dip(double s) => 4 * sin(pi * recapSpan(s, 0, 0.3));

  /// A tiny puff either side of the feet.
  static void puff(Canvas canvas, Offset feet, double s) {
    if (s < 0 || s >= 0.35) return;
    final p = s / 0.35;
    final paint = Paint()
      ..isAntiAlias = false
      ..color = const Color(0xFFFFFFFF).withValues(alpha: 1 - p);
    for (final way in const [-1.0, 1.0]) {
      for (final (out, up, side) in const [(30.0, 2.0, 6.0), (38.0, 8.0, 4.0)]) {
        canvas.drawRect(
            Rect.fromCenter(
                center: feet + Offset(way * (out + 14 * p), -up - 4 * p),
                width: side,
                height: side),
            paint);
      }
    }
  }
}
