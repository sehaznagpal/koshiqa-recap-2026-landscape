import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_timings.dart';
import 'package:koshiqa/recap/presentation/motion/recap_motion.dart';
import 'package:koshiqa/recap/presentation/motion/recap_text_image.dart';

/// A number whose digits roll in fixed columns and settle left to right.
/// It keeps its size and position from the first frame. Commas stay put.
class RecapOdometer {
  /// [formatted] is the final number with its separators, such as 24,80,312.
  RecapOdometer(this.formatted, TextStyle style, {required double maxWidth}) {
    var sized = style;
    _build(sized);
    if (width > maxWidth) {
      _disposeGlyphs();
      sized = style.copyWith(fontSize: style.fontSize! * maxWidth / width);
      _build(sized);
    }
  }

  final String formatted;
  late List<RecapTextImage> _digits;
  late RecapTextImage _comma;
  late double _column;
  double width = 0;

  double get height => _digits.first.height;

  void _build(TextStyle style) {
    _digits = [for (var i = 0; i < 10; i++) RecapTextImage('$i', style)];
    _comma = RecapTextImage(',', style);
    _column = _digits.map((d) => d.width).reduce((a, b) => a > b ? a : b);
    width = 0;
    for (final char in formatted.split('')) {
      width += char == ',' ? _comma.width : _column;
    }
  }

  void paint(
    Canvas canvas,
    double time, {
    required double centre,
    required double top,
    required double enterAt,
    double? exitAt,
  }) {
    final appear =
        recapSpan(time, enterAt, enterAt + RecapTimings.odometerFade);
    final leave = recapExit(time, exitAt);
    final opacity = appear * (1 - leave);
    if (opacity <= 0) return;

    final digits = formatted.replaceAll(',', '').length;
    var x = centre - width / 2;
    var column = 0;
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(x - 8, top, width + 16, height));
    final y = top - leave * height;
    for (var i = 0; i < formatted.length; i++) {
      if (formatted[i] == ',') {
        _comma.paint(canvas, Offset(x, y), opacity: opacity);
        x += _comma.width;
        continue;
      }
      final duration = digits == 1
          ? RecapTimings.odometerLast
          : RecapTimings.odometerFirst +
              (RecapTimings.odometerLast - RecapTimings.odometerFirst) *
                  column /
                  (digits - 1);
      final progress = RecapTimings.odometerCurve
          .transform(recapSpan(time, enterAt, enterAt + duration));
      final target = formatted.codeUnitAt(i) - 48 + 10 * (1 + column ~/ 2);
      final position = target * progress;
      final current = position.floor();
      final roll = position - current;
      _digit(canvas, current % 10, x, y - roll * height, opacity);
      if (roll > 0) {
        _digit(canvas, (current + 1) % 10, x, y + (1 - roll) * height, opacity);
      }
      x += _column;
      column++;
    }
    canvas.restore();
  }

  void _digit(Canvas canvas, int digit, double x, double y, double opacity) {
    final glyph = _digits[digit];
    glyph.paint(canvas, Offset(x + (_column - glyph.width) / 2, y),
        opacity: opacity);
  }

  void _disposeGlyphs() {
    for (final glyph in _digits) {
      glyph.dispose();
    }
    _comma.dispose();
  }

  void dispose() => _disposeGlyphs();
}
