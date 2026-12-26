import 'dart:math';

import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';

/// Soft light behind the next item to be picked up: seven short, wide rays
/// fanning up from it and a faint pool on the ground, in 2px steps.
///
/// [foot] is where the item rests, [shown] how far the light has faded in and
/// [taken] seconds since it was picked up, when it flares once and goes.
void recapRays(Canvas canvas, Offset foot,
    {required double t,
    required Color sky,
    double side = 60,
    double shown = 1,
    double taken = -1}) {
  final night = sky.computeLuminance() < 0.22;
  var alpha = (night ? 0.5 : 0.35) * shown.clamp(0.0, 1.0);
  if (taken >= 0) {
    alpha *= (1 + 0.8 * recapSpan(taken, 0, 0.1)) *
        (1 - recapSpan(taken, 0.1, 0.3));
  }
  if (alpha <= 0) return;
  final tint = night ? const Color(0xFFFFD98A) : const Color(0xFFFFE48C);
  const step = 2.0;
  double snap(double v) => (v / step).round() * step;
  final paint = Paint()..isAntiAlias = false;
  final from = Offset(snap(foot.dx), snap(foot.dy - side * 0.3));
  final length = side * 1.6 * 0.72;
  for (var i = 0; i < 7; i++) {
    final angle = (i - 3) * 0.44;
    // Every other ray grows as its neighbours shrink.
    final breathe =
        1 + 0.12 * sin(t * 2 * pi / 2.5) * (i.isEven ? 1 : -1);
    final reach = length * breathe * (i.isEven ? 1 : 0.86);
    for (var d = side * 0.2; d < reach; d += step) {
      final up = d * cos(angle), across = d * sin(angle);
      final half = max(step, snap(2 + d * 0.085));
      paint.color = tint.withValues(
          alpha: (alpha * (1 - d / reach)).clamp(0.0, 1.0));
      canvas.drawRect(
          Rect.fromLTWH(snap(from.dx + across) - half, snap(from.dy - up),
              half * 2, step),
          paint);
    }
  }
  final ground = snap(foot.dy);
  for (final (wide, y) in [(0.9, -2.0), (1.3, 0.0), (0.9, 2.0)]) {
    paint.color = tint.withValues(alpha: (alpha * 0.55).clamp(0.0, 1.0));
    canvas.drawRect(
        Rect.fromLTWH(snap(foot.dx - side * wide / 2), ground + y,
            snap(side * wide), step),
        paint);
  }
}
