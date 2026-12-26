import 'dart:math';

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/presentation/art/recap_stage.dart';

/// The stone doorway Torty walks into: it stands still, he passes behind its
/// front edge, and the camera follows him into its dark.
abstract final class RecapTunnel {
  static const Color dark = Color(0xFF1A1733);

  /// How far right of the art's middle the opening's middle is.
  static const double offset = 4;

  static Rect _rect(double centre, double feet) =>
      Rect.fromLTWH(centre - 166, feet + 8 - 248, 331, 248);

  /// The whole doorway, its art centred on [centre].
  static void back(
          Canvas canvas, RecapStage stage, double centre, double feet) =>
      stage.vector(canvas, 'tunnel_entrance', _rect(centre, feet));

  /// The right side of the arch again, to go over him.
  static void front(
      Canvas canvas, RecapStage stage, double centre, double feet) {
    final rect = _rect(centre, feet);
    Offset at(double x, double y) => Offset(rect.left + x * rect.width / 288,
        rect.top + y * rect.height / 216);
    // The opening, stepped as it is drawn.
    const steps = [
      (96.0, 220.0), (96.0, 132.0), (104.0, 132.0), (104.0, 120.0), //
      (116.0, 120.0), (116.0, 112.0), (132.0, 112.0), (132.0, 104.0),
      (164.0, 104.0), (164.0, 112.0), (180.0, 112.0), (180.0, 120.0),
      (192.0, 120.0), (192.0, 132.0), (200.0, 132.0), (200.0, 220.0),
    ];
    final opening = Path()
      ..addPolygon([for (final (x, y) in steps) at(x, y)], true);
    final side = Path()
      ..addRect(Rect.fromLTRB(
          centre + offset, rect.top, rect.right, rect.bottom));
    canvas.save();
    canvas.clipPath(Path.combine(PathOperation.difference, side, opening),
        doAntiAlias: false);
    back(canvas, stage, centre, feet);
    canvas.restore();
  }

  /// What [draw] draws, [amount] of the way into the dark.
  static void shaded(Canvas canvas, double amount, VoidCallback draw) {
    if (amount <= 0) {
      draw();
      return;
    }
    canvas.saveLayer(null, Paint());
    draw();
    canvas.drawPaint(Paint()
      ..blendMode = BlendMode.srcATop
      ..color = dark.withValues(alpha: amount.clamp(0, 1)));
    canvas.restore();
  }

  /// Scales the scene about the opening until its dark fills the screen,
  /// [p] of the way. Restore the canvas afterwards.
  static void push(
      Canvas canvas, double p, double centre, double feet, double height) {
    canvas.save();
    if (p <= 0) return;
    final middle = Offset(centre + offset, feet + 8 - 55);
    final full = max(
            max(middle.dx, RecapDimens.designWidth - middle.dx) / 46,
            max(middle.dy + RecapDimens.safeTop, height - middle.dy) / 50) *
        1.05;
    final scale =
        1 + (full - 1) * Curves.easeInOutCubic.transform(p.clamp(0, 1));
    canvas.translate(middle.dx, middle.dy);
    canvas.scale(scale);
    canvas.translate(-middle.dx, -middle.dy);
  }
}
