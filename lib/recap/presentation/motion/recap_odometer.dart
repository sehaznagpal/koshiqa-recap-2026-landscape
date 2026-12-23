import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/constants/recap_timings.dart';
import 'package:koshiqa/recap/presentation/motion/recap_text_image.dart';
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';

class _Glyph {
  _Glyph(String text, TextStyle style)
      : fill = RecapTextImage(text, style),
        shine = RecapTextImage.shine(text, style, 3);

  final RecapTextImage fill, shine;

  void dispose() {
    fill.dispose();
    shine.dispose();
  }
}

/// A slanted header with stepped depth. A number header can count, its digits
/// rolling in fixed columns.
class RecapOdometer {
  /// [formatted] is the final text, such as 43,12,480, and [suffix] follows it.
  RecapOdometer(this.formatted, TextStyle style,
      {required double maxWidth, String suffix = ''}) {
    var sized = style;
    _build(sized, suffix);
    if (_fullWidth > maxWidth) {
      final factor = maxWidth / _fullWidth;
      dispose();
      sized = style.copyWith(fontSize: style.fontSize! * factor);
      _build(sized, suffix);
    }
  }

  final String formatted;
  final Map<String, _Glyph> _glyphs = {};
  _Glyph? _suffix;
  double _column = 0;
  double height = 0;

  static const List<Offset> _depth = [
    Offset(2, 12),
    Offset(2, 10),
    Offset(2, 8),
    Offset(0, 6),
    Offset(0, 4),
    Offset(0, 2),
  ];
  static const double _skew = -0.18;

  static bool _isDigit(String c) => c.codeUnitAt(0) ^ 0x30 < 10;

  bool get _isNumber => formatted.split('').every((c) => c == ',' || _isDigit(c));

  void _build(TextStyle style, String suffix) {
    for (final char in [...'0123456789,'.split('')]) {
      _glyphs[char] = _Glyph(char, style);
    }
    if (!_isNumber) _glyphs[formatted] = _Glyph(formatted, style);
    _suffix = suffix.isEmpty ? null : _Glyph(suffix, style);
    _column = [for (var i = 0; i < 10; i++) _glyphs['$i']!.fill.width]
        .reduce((a, b) => a > b ? a : b);
    height = _glyphs['0']!.fill.height;
  }

  double get _fullWidth {
    var width = _suffix?.fill.width ?? 0;
    if (!_isNumber) return width + _glyphs[formatted]!.fill.width;
    for (final char in formatted.split('')) {
      width += char == ',' ? _glyphs[',']!.fill.width : _column;
    }
    return width;
  }

  /// [value] is the count to show; leave it out for the final text.
  void paint(Canvas canvas, double time,
      {required double centre,
      required double top,
      required double at,
      required RecapTheme theme,
      double? value,
      double? exitAt}) {
    final enter = recapEnter(time, at);
    final leave = recapLeave(time, exitAt);
    final opacity = enter * (1 - leave);
    if (opacity <= 0) return;

    final cells = _cells(value);
    var width = _suffix?.fill.width ?? 0;
    for (final cell in cells) {
      width += cell.$2;
    }
    final y = top +
        (1 - enter) * RecapTimings.wordRise;
    final x0 = centre - width / 2 - leave * RecapTimings.textDrift;

    canvas.save();
    canvas.translate(centre, y + height);
    canvas.skew(_skew, 0);
    canvas.translate(-centre, -(y + height));
    // All the depth first, so no column's face sits under its neighbour's.
    for (final step in _depth) {
      _run(canvas, cells, x0 + step.dx, y + step.dy, theme.headerDepth,
          opacity, (g) => g.fill);
    }
    _run(canvas, cells, x0, y, theme.header, opacity, (g) => g.fill);
    _run(canvas, cells, x0, y, theme.headerShine, opacity, (g) => g.shine);
    canvas.restore();
  }

  /// Each cell is (glyphs rolling through it, width, roll 0 to 1).
  List<(List<String>, double, double)> _cells(double? value) {
    if (!_isNumber) {
      return [
        ([formatted], _glyphs[formatted]!.fill.width, 0.0)
      ];
    }
    final target = int.parse(formatted.replaceAll(',', ''));
    final v = (value ?? target.toDouble()).clamp(0.0, target.toDouble());
    final whole = v.floor();
    final cells = <(List<String>, double, double)>[];
    var place = 1;
    var comma = false;
    for (var i = formatted.length - 1; i >= 0; i--) {
      if (formatted[i] == ',') {
        comma = true;
        continue;
      }
      if (place > 1 && v < place) break;
      if (comma) {
        cells.add((const [','], _glyphs[',']!.fill.width, 0.0));
        comma = false;
      }
      final digit = (whole ~/ place) % 10;
      // A higher column only turns while every column below it reads 9.
      final below = v - (whole ~/ place) * place;
      final roll = (below - (place - 1)).clamp(0.0, 1.0);
      cells.add((['$digit', '${(digit + 1) % 10}'], _column, roll));
      place *= 10;
    }
    return cells.reversed.toList();
  }

  void _run(
      Canvas canvas,
      List<(List<String>, double, double)> cells,
      double x,
      double y,
      Color color,
      double opacity,
      RecapTextImage Function(_Glyph) layer) {
    var left = x;
    for (final (chars, width, roll) in cells) {
      canvas.save();
      canvas.clipRect(Rect.fromLTWH(left - 4, y, width + 8, height));
      for (var i = 0; i < chars.length; i++) {
        if (i > 0 && roll <= 0) break;
        final image = layer(_glyphs[chars[i]]!);
        image.paint(
            canvas,
            Offset(left + (width - image.width) / 2, y + (i - roll) * height),
            color,
            opacity);
      }
      canvas.restore();
      left += width;
    }
    if (_suffix != null) {
      layer(_suffix!).paint(canvas, Offset(left, y), color, opacity);
    }
  }

  void dispose() {
    for (final glyph in _glyphs.values) {
      glyph.dispose();
    }
    _glyphs.clear();
    _suffix?.dispose();
  }
}
