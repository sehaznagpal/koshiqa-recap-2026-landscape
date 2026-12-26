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
