import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';

/// The one highlight on the recap: a solid block with stepped pixel corners.
/// [wipe] is how far it has come in from the left, and [draw] paints what
/// stands on it, clipped to the same edge.
void recapBlock(Canvas canvas, Rect area, Color fill,
    {double wipe = 1, void Function()? draw, double step = 3}) {
  if (wipe <= 0) return;
  final r = area, s = step;
  final path = Path()
    ..moveTo(r.left + s * 2, r.top)
    ..lineTo(r.right - s * 2, r.top)
    ..lineTo(r.right - s * 2, r.top + s)
    ..lineTo(r.right - s, r.top + s)
    ..lineTo(r.right - s, r.top + s * 2)
    ..lineTo(r.right, r.top + s * 2)
    ..lineTo(r.right, r.bottom - s * 2)
    ..lineTo(r.right - s, r.bottom - s * 2)
    ..lineTo(r.right - s, r.bottom - s)
    ..lineTo(r.right - s * 2, r.bottom - s)
    ..lineTo(r.right - s * 2, r.bottom)
    ..lineTo(r.left + s * 2, r.bottom)
    ..lineTo(r.left + s * 2, r.bottom - s)
    ..lineTo(r.left + s, r.bottom - s)
    ..lineTo(r.left + s, r.bottom - s * 2)
    ..lineTo(r.left, r.bottom - s * 2)
    ..lineTo(r.left, r.top + s * 2)
    ..lineTo(r.left + s, r.top + s * 2)
    ..lineTo(r.left + s, r.top + s)
    ..lineTo(r.left + s * 2, r.top + s)
    ..close();
  canvas.save();
  if (wipe < 1) {
    canvas.clipRect(Rect.fromLTRB(
        r.left, r.top, r.left + r.width * wipe, r.bottom));
  }
  canvas.drawPath(
      path,
      Paint()
        ..color = fill
        ..isAntiAlias = false);
  draw?.call();
  canvas.restore();
}

/// How far a block has wiped in, [since] the moment its words land.
double recapWipe(double since) =>
    Curves.easeOutCubic.transform((since / 0.4).clamp(0.0, 1.0));

/// The colours of words and blocks on a light sky and a dark one.
class RecapPlainInk {
  const RecapPlainInk._(this.text, this.block, this.onBlock);

  factory RecapPlainInk.on(Color sky) =>
      sky.computeLuminance() > 0.22 ? light : dark;

  final Color text, block, onBlock;

  static const RecapPlainInk light = RecapPlainInk._(
      Color(0xFF0E2A4A), Color(0xFFC4163B), Color(0xFFFFFFFF));
  static const RecapPlainInk dark = RecapPlainInk._(
      Color(0xFFFFFFFF), Color(0xFFFFD23F), Color(0xFF2B1B57));
}
