import 'dart:math';

import 'package:flutter/animation.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';

/// "Let's walk" becomes the way in: a black circle grows from the button over
/// the whole phone, holds, then opens from Torty onto what is behind.
class RecapDoors extends CustomPainter {
  RecapDoors({required this.button, required this.since})
      : super(repaint: since);

  /// Where the button stood, on the phone.
  final Rect button;

  /// Seconds since it was touched.
  final ValueListenable<double> since;

  /// Grown over the whole phone: the screen behind can be changed.
  static const double covered = 0.9;
  static const double _opens = covered + 0.2;

  /// The circle has opened: the story starts.
  static const double clear = lasts;
  static const double lasts = 2.2;

  /// Both ease gently in and land slowly.
  static const Curve _grow = Cubic(0.45, 0, 0.15, 1);

  /// Far enough from [centre] to reach every corner.
  static double _reach(Offset centre, Size size) => Offset(
          max(centre.dx, size.width - centre.dx),
          max(centre.dy, size.height - centre.dy))
      .distance;

  @override
  void paint(Canvas canvas, Size size) {
    final t = since.value;
    final paint = Paint()..color = RecapColors.consoleOuter;
    if (t < _opens) {
      final from = button.center;
      canvas.drawCircle(from,
          _reach(from, size) * _grow.transform(recapSpan(t, 0, covered)), paint);
      return;
    }
    // His middle on the full screen, which spans the phone's width.
    final scale = size.width / RecapDimens.designWidth;
    final torty = Offset(
        RecapDimens.tortyX * scale,
        size.height -
            (RecapDimens.feetLine + RecapDimens.torty.height / 2) * scale);
    final open = _reach(torty, size) *
        _grow.transform(recapSpan(t, _opens, lasts));
    canvas.drawPath(
        Path()
          ..fillType = PathFillType.evenOdd
          ..addRect(Offset.zero & size)
          ..addOval(Rect.fromCircle(center: torty, radius: open)),
        paint);
  }

  @override
  bool shouldRepaint(RecapDoors old) => old.button != button;
}
