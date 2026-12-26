import 'dart:math';

import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';

/// How many bars, and how wide each is as a share of the item's width.
const int _bars = 12;
const double _wide = 0.1;
const double _opacity = 0.3;

/// Where a bar starts, hidden behind the item, and how far past the item's
/// edge it reaches at its shortest and longest, as shares of the item's width.
const double _inner = 0.2, _shortest = 0.15, _longest = 0.45;

/// Seconds for one turn of the ring, for one bar to grow and shrink, and for
/// the bars to shrink away once the item is taken.
const double _turn = 14, _beat = 2, _away = 0.25;

Color _tint(RecapItem item) => switch (item) {
      // Soft cream yellow.
      RecapItem.trophy ||
      RecapItem.crown ||
      RecapItem.queencrown ||
      RecapItem.bolt =>
        const Color(0xFFFFF4BF),
      // Soft coral pink.
      RecapItem.rocket ||
      RecapItem.gloves ||
      RecapItem.bingo ||
      RecapItem.clock =>
        const Color(0xFFFFB7AE),
      // Soft pink.
      RecapItem.bandage => const Color(0xFFFFC4DA),
      // Light sky blue.
      RecapItem.yoyo || RecapItem.backpack => const Color(0xFFBFE6FF),
      // Light lilac.
      RecapItem.shoe => const Color(0xFFDCCBFF),
      // Light lime.
      RecapItem.whistle => const Color(0xFFDDF7A8),
      // Soft apricot.
      RecapItem.torch => const Color(0xFFFFD5AE),
      // Light aqua.
      RecapItem.wateringCan => const Color(0xFFB9F4EC),
      _ => const Color(0xFFFFF4BF),
    };

/// The slow turning bars of light behind an item still to be picked up, drawn
/// before the item. [centre] is the item's middle, [side] its width, [t] a
/// clock that never stops and [taken] seconds since he took it, negative while
/// it waits.
void recapRays(Canvas canvas, Offset centre, RecapItem item,
    {required double t,
    double side = 60,
    double taken = -1,
    double alpha = 1}) {
  final left = taken < 0 ? 1.0 : 1 - recapSpan(taken, 0, _away);
  if (left <= 0 || alpha <= 0) return;
  final paint = Paint()
    ..color = _tint(item).withValues(alpha: _opacity * alpha);
  canvas.save();
  canvas.translate(centre.dx, centre.dy);
  canvas.rotate(2 * pi * (t % _turn) / _turn);
  for (var i = 0; i < _bars; i++) {
    // Each a little behind the one before, so the growth goes round.
    final grown = 0.5 - 0.5 * cos(2 * pi * (t / _beat - i / _bars));
    final reach = side *
        (0.5 + _shortest + (_longest - _shortest) * grown) *
        left;
    final from = side * _inner * left;
    canvas.drawRect(
        Rect.fromLTRB(from, -side * _wide / 2, reach, side * _wide / 2), paint);
    canvas.rotate(2 * pi / _bars);
  }
  canvas.restore();
}
