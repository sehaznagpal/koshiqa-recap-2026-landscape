import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/animation.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/constants/recap_strings.dart';
import 'package:koshiqa/recap/constants/recap_type.dart';
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';

/// "Let's walk" becomes the way in: the button dips, stretches until its
/// purple covers the phone, holds, then opens like doors onto what is behind.
class RecapDoors extends CustomPainter {
  RecapDoors({required this.button, required this.since})
      : super(repaint: since);

  /// Where the button stood, on the phone.
  final Rect button;

  /// Seconds since it was touched.
  final ValueListenable<double> since;

  /// Grown over the whole phone: the screen behind can be changed.
  static const double covered = 1.05;
  static const double _press = 0.15, _opens = 1.25;

  /// The doors have left: the story starts.
  static const double clear = lasts;
  static const double lasts = 2.4;

  static const Color _purple = Color(0xFF55204F);
  static const Color _lip = Color(0xFF32102F);
  static const Color _black = RecapColors.consoleOuter;
  static const Curve _grow = Cubic(0.5, 0, 0.2, 1);
  static const Curve _part = Cubic(0.5, 0, 0.1, 1);

  /// The button's size on the 358 wide screen.
  static const double _wide = 188;

  late final TextPainter _label = TextPainter(
      text: TextSpan(
          text: RecapStrings.start,
          style: RecapFonts.pixel(36 * button.width / _wide)
              .copyWith(color: RecapTone.white, height: 1)),
      textDirection: TextDirection.ltr)
    ..layout();

  @override
  void paint(Canvas canvas, Size size) {
    final t = since.value;
    // One unit of the screen the button was drawn on.
    final u = button.width / _wide;
    if (t < _opens) {
      _growing(canvas, size, t, u);
    } else {
      _doors(canvas, size, t, u);
    }
  }

  void _growing(Canvas canvas, Size size, double t, double u) {
    final dip =
        1 - 0.04 * Curves.easeInOut.transform(recapSpan(t, 0, _press));
    final whole = Rect.fromCenter(
        center: button.center,
        width: button.width * dip,
        height: button.height * dip);
    final from = Rect.fromLTRB(
        whole.left, whole.top, whole.right, whole.bottom - 8 * u * dip);
    // Far enough that the stepped corners and the lip are off the phone.
    final to = (Offset.zero & size).inflate(12 * u);
    final x = recapSpan(t, _press, covered);
    final across = _grow.transform(min(1, x * 1.12));
    final down = _grow.transform(max(0, (x - 0.1) / 0.9));
    final face = Rect.fromLTRB(
        ui.lerpDouble(from.left, to.left, across)!,
        ui.lerpDouble(from.top, to.top, down)!,
        ui.lerpDouble(from.right, to.right, across)!,
        ui.lerpDouble(from.bottom, to.bottom, down)!);
    // Black well before it has half the phone: bright purple never fills it.
    final on = face.intersect(Offset.zero & size);
    final share = on.width * on.height / (size.width * size.height);
    final dark = Curves.easeInOut
        .transform(max(recapSpan(share, 0, 0.4), recapSpan(x, 0.05, 0.55)));
    _block(canvas,
        Rect.fromLTRB(face.left, face.top, face.right, face.bottom + 8 * u),
        Color.lerp(_lip, _black, dark)!, 3 * u);
    _block(canvas, face, Color.lerp(_purple, _black, dark)!, 3 * u);

    final leaving = recapSpan(t, _press, _press + 0.15);
    if (leaving >= 1) return;
    canvas.saveLayer(null,
        Paint()..color = RecapTone.white.withValues(alpha: 1 - leaving));
    _label.paint(
        canvas,
        from.center -
            Offset(_label.width / 2, _label.height / 2 + 12 * u * leaving));
    canvas.restore();
  }

  /// The button's stepped pixel corners.
  static void _block(Canvas canvas, Rect r, Color colour, double s) {
    final paint = Paint()
      ..color = colour
      ..isAntiAlias = false;
    canvas.drawPath(
        Path()
          ..addPolygon([
            Offset(r.left + s * 2, r.top),
            Offset(r.right - s * 2, r.top),
            Offset(r.right - s * 2, r.top + s),
            Offset(r.right - s, r.top + s),
            Offset(r.right - s, r.top + s * 2),
            Offset(r.right, r.top + s * 2),
            Offset(r.right, r.bottom - s * 2),
            Offset(r.right - s, r.bottom - s * 2),
            Offset(r.right - s, r.bottom - s),
            Offset(r.right - s * 2, r.bottom - s),
            Offset(r.right - s * 2, r.bottom),
            Offset(r.left + s * 2, r.bottom),
            Offset(r.left + s * 2, r.bottom - s),
            Offset(r.left + s, r.bottom - s),
            Offset(r.left + s, r.bottom - s * 2),
            Offset(r.left, r.bottom - s * 2),
            Offset(r.left, r.top + s * 2),
            Offset(r.left + s, r.top + s * 2),
            Offset(r.left + s, r.top + s),
            Offset(r.left + s * 2, r.top + s),
          ], true),
        paint);
  }

  /// Two halves with matching stepped edges, sliding off at one speed.
  void _doors(Canvas canvas, Size size, double t, double u) {
    final step = 3 * u, run = 6 * u, middle = size.height / 2;
    final slid = (middle + step * 3) *
        _part.transform(recapSpan(t, _opens, lasts));
    final edge = <Offset>[];
    for (var x = 0.0, i = 0; x < size.width; x += run, i++) {
      final y = middle + step * const [0, 1, 2, 1][i % 4];
      edge
        ..add(Offset(x, y))
        ..add(Offset(min(x + run, size.width), y));
    }
    final paint = Paint()
      ..color = _black
      ..isAntiAlias = false;
    for (final top in const [true, false]) {
      final outer = top ? -1.0 : size.height + 1;
      final half = Path()
        ..addPolygon([
          Offset(0, outer),
          ...edge,
          Offset(size.width, outer),
        ], true);
      canvas.drawPath(half.shift(Offset(0, top ? -slid : slid)), paint);
    }
  }

  @override
  bool shouldRepaint(RecapDoors old) => old.button != button;
}
