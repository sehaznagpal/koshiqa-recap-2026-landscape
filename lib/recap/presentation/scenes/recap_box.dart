import 'package:flutter/painting.dart';

/// Figma's pixel box: a stepped border, a panel and a lip below.
void recapBox(Canvas canvas, Size box,
    {required Color lip,
    required Color border,
    required Color fill,
    double alpha = 1}) {
  final paint = Paint()..isAntiAlias = false;
  void rect(Color colour, double l, double t, double r, double b) {
    paint.color = colour.withValues(alpha: alpha);
    canvas.drawRect(
        Rect.fromLTRB(l, t, box.width - r, box.height - b), paint);
  }

  rect(lip, 0, 12, 0, 0);
  rect(lip, 3, 9, 3, -3);
  rect(lip, 6, 6, 6, -6);
  rect(border, 0, 6, 0, 6);
  rect(border, 3, 3, 3, 3);
  rect(border, 6, 0, 6, 0);
  rect(fill, 3, 9, 3, 9);
  rect(fill, 6, 6, 6, 6);
  rect(fill, 9, 3, 9, 3);
}

/// The same stepped corners for a card: a dark outer line, a light inner
/// border and the card's own [fill].
void recapFrame(Canvas canvas, Size box,
    {required Color fill, double alpha = 1}) {
  final paint = Paint()..isAntiAlias = false;
  for (final (inset, colour) in [
    (0.0, const Color(0xFF1C140E)),
    (3.0, const Color(0xFFFFF4DF)),
    (6.0, fill),
  ]) {
    paint.color = colour.withValues(alpha: alpha);
    for (final (x, y) in const [(0.0, 6.0), (3.0, 3.0), (6.0, 0.0)]) {
      canvas.drawRect(
          Rect.fromLTRB(inset + x, inset + y, box.width - inset - x,
              box.height - inset - y),
          paint);
    }
  }
}
