import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/presentation/motion/recap_text_image.dart';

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
      {required double maxWidth,
      String suffix = '',
      this.prefix = '',
      this.depth = _depth,
      this.skew = _skew}) {
    var sized = style;
    _build(sized, suffix);
    if (_fullWidth > maxWidth) {
      final factor = maxWidth / _fullWidth;
      dispose();
      sized = style.copyWith(fontSize: style.fontSize! * factor);
      _build(sized, suffix);
    }
  }

  final String formatted, prefix;
  final List<Offset> depth;
  final double skew;
  final Map<String, _Glyph> _glyphs = {};
  _Glyph? _suffix, _prefix;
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

  static bool _isMark(String c) => c == ',' || c == '.';

  bool get _isNumber =>
      formatted.split('').every((c) => _isMark(c) || _isDigit(c));

  void _build(TextStyle style, String suffix) {
    for (final char in [...'0123456789,.'.split('')]) {
      _glyphs[char] = _Glyph(char, style);
    }
    if (!_isNumber) _glyphs[formatted] = _Glyph(formatted, style);
    _suffix = suffix.isEmpty ? null : _Glyph(suffix, style);
    _prefix = prefix.isEmpty ? null : _Glyph(prefix, style);
    _column = [for (var i = 0; i < 10; i++) _glyphs['$i']!.fill.width]
        .reduce((a, b) => a > b ? a : b);
    height = _glyphs['0']!.fill.height;
  }

  double get _fullWidth {
    var width = (_suffix?.fill.width ?? 0) + (_prefix?.fill.width ?? 0);
    if (!_isNumber) return width + _glyphs[formatted]!.fill.width;
    for (final char in formatted.split('')) {
      width += _isMark(char) ? _glyphs[char]!.fill.width : _column;
    }
    return width;
  }

  /// [value] is the count to show; leave it out for the final text. [top] is
  /// the top of the line box. Entry and exit motion belong to the caller.
  void paint(Canvas canvas,
      {required double centre,
      required double top,
      required RecapTheme theme,
      double? value,
      double opacity = 1}) {
    if (opacity <= 0) return;
    final cells = _cells(value);
    var width = (_suffix?.fill.width ?? 0) + (_prefix?.fill.width ?? 0);
    for (final cell in cells) {
      width += cell.$2;
    }
    final x0 = centre - width / 2;

    canvas.save();
    canvas.translate(centre, top + height);
    canvas.skew(skew, 0);
    canvas.translate(-centre, -(top + height));
    // All the depth first, so no column's face sits under its neighbour's.
    for (final step in depth) {
      _run(canvas, cells, x0 + step.dx, top + step.dy, theme.headerDepth,
          opacity, (g) => g.fill);
    }
    _run(canvas, cells, x0, top, theme.header, opacity, (g) => g.fill);
    _run(canvas, cells, x0, top, theme.headerShine, opacity, (g) => g.shine);
    canvas.restore();
  }

  double get width => _fullWidth;

  /// Each cell is (glyphs rolling through it, width, roll 0 to 1).
  List<(List<String>, double, double)> _cells(double? value) {
    if (!_isNumber) {
      return [
        ([formatted], _glyphs[formatted]!.fill.width, 0.0)
      ];
    }
    final target = int.parse(formatted.replaceAll(RegExp('[,.]'), ''));
    final dot = formatted.indexOf('.');
    var scale = 1;
    for (var i = dot; dot >= 0 && i < formatted.length - 1; i++) {
      scale *= 10;
    }
    final v = (value == null ? target.toDouble() : value * scale)
        .clamp(0.0, target.toDouble());
    final whole = (v + 1e-6).floor();
    final cells = <(List<String>, double, double)>[];
    var place = 1;
    String? mark;
    for (var i = formatted.length - 1; i >= 0; i--) {
      if (_isMark(formatted[i])) {
        mark = formatted[i];
        continue;
      }
      if (place > scale && v < place) break;
      if (mark != null) {
        cells.add(([mark], _glyphs[mark]!.fill.width, 0.0));
        mark = null;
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
    if (_prefix != null) {
      layer(_prefix!).paint(canvas, Offset(left, y), color, opacity);
      left += _prefix!.fill.width;
    }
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
    _prefix?.dispose();
  }
}
