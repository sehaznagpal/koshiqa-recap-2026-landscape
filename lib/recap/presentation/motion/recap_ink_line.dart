import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/constants/recap_type.dart';
import 'package:koshiqa/recap/presentation/motion/recap_balance.dart';
import 'package:koshiqa/recap/presentation/motion/recap_text_image.dart';
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';

/// One line of text placed by its glyphs, not its line box.
class RecapInkLine {
  RecapInkLine(this.text, TextStyle style,
      {double maxWidth = RecapLayout.wide}) {
    var painter = _measure(style);
    var sized = style;
    if (painter.width > maxWidth) {
      final fit = maxWidth / painter.width;
      sized = style.copyWith(
          fontSize: style.fontSize! * fit,
          letterSpacing: (style.letterSpacing ?? 0) * fit);
      painter.dispose();
      painter = _measure(sized);
    }
    this.style = sized;
    width = painter.width;
    height = painter.height;
    baseline =
        painter.computeDistanceToActualBaseline(TextBaseline.alphabetic);
    painter.dispose();
    // What the eye takes as its top: a capital or digit if it starts with
    // one, else an x.
    final first = RegExp(r'[A-Za-z0-9]').firstMatch(text)?.group(0) ?? 'x';
    final like = RegExp(r'\d').hasMatch(first)
        ? '0'
        : (first == first.toUpperCase() ? 'H' : 'x');
    _optical = sized.fontSize! * (like == 'x' ? 0.5 : 0.7);
    final gauge = RecapTextImage(like, sized);
    gauge
        .inkRows()
        .then((rows) => _optical = baseline - rows.$1 * height)
        .whenComplete(gauge.dispose);
    image = RecapTextImage(text, sized, pad: true);
    final probe = RecapTextImage(text, sized);
    probe.inkRows().then((rows) => _rows = rows).whenComplete(probe.dispose);
  }

  /// [text] in as few, even lines as fit [maxWidth].
  static List<RecapInkLine> wrap(String text, TextStyle style,
          {double maxWidth = RecapLayout.wide}) =>
      [
        for (final line in split(text, style, maxWidth))
          RecapInkLine(line, style, maxWidth: maxWidth)
      ];

  /// Splits on normal spaces only, so a no-break space keeps its words
  /// together, and every word of [text] is in one of the lines.
  static List<String> split(String text, TextStyle style, double maxWidth) {
    final balanced = recapBalanced(text, style, maxWidth);
    final target = min(balanced.width, maxWidth) + 0.5;
    balanced.dispose();
    final painter = TextPainter(textDirection: TextDirection.ltr);
    bool fits(String line) {
      painter
        ..text = TextSpan(text: line, style: style)
        ..layout();
      return painter.width <= target;
    }

    final lines = <List<String>>[[]];
    for (final word in text.split(' ').where((w) => w.isNotEmpty)) {
      if (lines.last.isNotEmpty && !fits('${lines.last.join(' ')} $word')) {
        lines.add([]);
      }
      lines.last.add(word);
    }
    painter.dispose();
    // Never one word alone on the last line.
    if (lines.length > 1 &&
        lines.last.length == 1 &&
        lines[lines.length - 2].length > 2) {
      lines.last.insert(0, lines[lines.length - 2].removeLast());
    }
    return [for (final line in lines) line.join(' ')];
  }

  TextPainter _measure(TextStyle style) => TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr)
    ..layout();

  final String text;
  late final TextStyle style;
  late final RecapTextImage image;
  late final double width, height, baseline;

  late double _optical;

  /// From the baseline up to its x-height or cap height.
  double get optical => _optical;

  /// The inked rows, as shares of the line box; near enough until measured.
  (double, double) _rows = (0.2, 0.8);

  double get inkTop => _rows.$1 * height;
  double get ascent => baseline - inkTop;
  double get descent => max(0, _rows.$2 * height - baseline);

  void paint(Canvas canvas, double left, double baselineAt, Color colour,
          [double opacity = 1]) =>
      image.paint(
          canvas, Offset(left, baselineAt - baseline), colour, opacity);

  void dispose() => image.dispose();
}

/// Draws what stands in [area], rising 16 with a fade from behind a soft mask
/// [since] its moment, and fading upwards [leaving] after it.
void recapRise(Canvas canvas, Rect area, double since, double leaving,
    VoidCallback draw) {
  final p = Curves.easeOutCubic
      .transform(recapSpan(since, 0, RecapLayout.rise));
  final q = recapSpan(leaving, 0, RecapLayout.leave);
  if (p <= 0 || q >= 1) return;
  final layer = area.inflate(16);
  canvas.saveLayer(layer,
      Paint()..color = RecapColors.opaque.withValues(alpha: p * (1 - q)));
  canvas.save();
  if (!RecapType.calm) canvas.translate(0, (1 - p) * 16 - q * 16);
  draw();
  canvas.restore();
  if (p < 1) {
    canvas.drawRect(
        layer,
        Paint()
          ..blendMode = BlendMode.dstIn
          ..shader = ui.Gradient.linear(
              Offset(0, area.bottom - 4),
              Offset(0, area.bottom + 14),
              [RecapColors.opaque, const Color(0x00FFFFFF)]));
  }
  canvas.restore();
}

/// A visible line: one piece of text, or several on one baseline.
class RecapRow {
  RecapRow(this.lines,
      {this.gap = RecapLayout.gap,
      this.at = 0,
      this.until,
      this.optical = false});

  /// Measured as the eye does: from x-height or cap height down to the
  /// baseline, leaving out commas and descenders.
  final bool optical;

  final List<RecapInkLine> lines;

  /// The visible space above, when [at] and when it leaves.
  final double gap, at;
  final double? until;

  static const double _space = 8;

  double get width =>
      lines.fold(-_space, (w, line) => w + line.width + _space);
  double get ascent => lines.fold(
      0, (a, line) => max(a, optical ? line.optical : line.ascent));
  double get _descent => lines.fold(0.0, (d, line) => max(d, line.descent));
  double get height => ascent + (optical ? 0 : _descent);

  /// [left] is where it starts, or left out to centre it.
  void paint(Canvas canvas, double t, double top, Color colour,
      {double? left, double exit = -1}) {
    final x = left ?? (RecapLayout.screen - width) / 2;
    final base = top + ascent;
    final leaving = max(exit, until == null ? -1.0 : t - until!);
    recapRise(canvas, Rect.fromLTWH(x, top, width, ascent + _descent), t - at,
        leaving, () {
      var across = x;
      for (final line in lines) {
        line.paint(canvas, across, base, colour);
        across += line.width + _space;
      }
    });
  }

  void dispose() {
    for (final line in lines) {
      line.dispose();
    }
  }
}

/// Rows one under another, as tall as what is seen of them.
double recapStackHeight(List<RecapRow> rows) => rows.fold(
    0, (h, row) => h + row.height + (identical(row, rows.first) ? 0 : row.gap));

/// Paints [rows] downwards from [top].
void recapStack(
    Canvas canvas, List<RecapRow> rows, double t, double top, Color colour,
    {double? left, double exit = -1}) {
  var y = top;
  for (final row in rows) {
    if (!identical(row, rows.first)) y += row.gap;
    row.paint(canvas, t, y, colour, left: left, exit: exit);
    y += row.height;
  }
}
