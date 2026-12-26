import 'dart:math';

import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';

const double _cell = 2;
const int _rays = 16;

/// The collectible's starburst behind the next item to be picked up: a glowing
/// core and sixteen tapering rays, long and short, in 2px cells.
///
/// [foot] is where the item rests, [shown] how far the light has faded in and
/// [taken] seconds since it was picked up, when it flares once and goes.
void recapRays(Canvas canvas, Offset foot,
    {required double t,
    double side = 60,
    double shown = 1,
    double taken = -1}) {
  var alpha = shown.clamp(0.0, 1.0);
  var grow = 1.0;
  if (taken >= 0) {
    alpha *= 1 - recapSpan(taken, 0.1, 0.3);
    grow = 1 + 0.18 * recapSpan(taken, 0, 0.12);
  }
  if (alpha <= 0) return;

  double snap(double v) => (v / _cell).round() * _cell;
  final centre = Offset(snap(foot.dx), snap(foot.dy - side / 2));
  // Long and short swap places about every 0.8s.
  final swap = 0.5 + 0.5 * cos(t * pi / 0.8);
  final long = side * 1.3 * grow, short = side * 0.88 * grow;
  final lengths = [
    short + (long - short) * swap,
    long + (short - long) * swap,
  ];
  final pulse = (1 + 0.06 * sin(t * 2 * pi / 1.6)) * grow * side / 60;
  final reach = (long / _cell).ceil();
  const between = 2 * pi / _rays;

  Color? at(double x, double y) {
    final far = sqrt(x * x + y * y);
    // The lower part falls softly over the path.
    final soft = 1 - 0.55 * recapSpan(y, side * 0.5, side * 1.2);
    final core = far / pulse;
    if (core < 14) return const Color(0xFFFFFDEB).withValues(alpha: 0.98);
    if (core < 21) {
      return const Color(0xFFFFEF9C).withValues(alpha: 0.95 * soft);
    }
    final angle = atan2(y, x);
    final nearest = (angle / between).round();
    final length = lengths[nearest % 2];
    if (far < length) {
      final off = far * sin(angle - nearest * between).abs();
      final half = 6.5 * (1 - far / length) * side / 60 + 0.6;
      if (off <= half) {
        final tip = recapSpan(far, length * 0.62, length);
        final colour = off > half - 2 || far > length - 8
            ? const Color(0xFFF07A00)
            : const Color(0xFFFFC928);
        return colour.withValues(alpha: 0.88 * (1 - 0.85 * tip) * soft);
      }
    }
    if (core < 29) return const Color(0xFFFFD23F).withValues(alpha: 0.75 * soft);
    if (core < 37) return const Color(0xFFFFB81F).withValues(alpha: 0.38 * soft);
    return null;
  }

  final paint = Paint()..isAntiAlias = false;
  for (var row = -reach; row < reach; row++) {
    final y = (row + 0.5) * _cell;
    // Cells of one colour in a row are drawn as one bar.
    Color? running;
    var from = -reach;
    for (var column = -reach; column <= reach; column++) {
      Color? colour;
      if (column < reach) colour = at((column + 0.5) * _cell, y);
      if (colour == running) continue;
      if (running != null) {
        canvas.drawRect(
            Rect.fromLTRB(
                centre.dx + from * _cell,
                centre.dy + row * _cell,
                centre.dx + column * _cell,
                centre.dy + (row + 1) * _cell),
            paint..color = running.withValues(alpha: running.a * alpha));
      }
      running = colour;
      from = column;
    }
  }
}
