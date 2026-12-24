import 'dart:math';

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_type.dart';
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';

/// One line of a sky group. Its spans share a baseline.
class RecapSkyRow {
  const RecapSkyRow(this.spans,
      {required this.at, this.gap = RecapLayout.gap, this.block});

  final List<(String, TextStyle)> spans;
  final double at;

  /// From the baseline above to this line's capitals.
  final double gap;

  /// A solid highlight behind it.
  final Color? block;
}

/// A centred column of short lines high in open sky, each kept whole on one
/// line. Gaps are optical.
class RecapSkyGroup {
  RecapSkyGroup(List<RecapSkyRow> rows, double textScale) {
    final scale = textScale.clamp(0.9, 1.15);
    var base = 0.0;
    for (final row in rows) {
      var size = 0.0;
      final painter = TextPainter(
          text: TextSpan(children: [
            for (final (text, style) in row.spans)
              TextSpan(
                  text: text,
                  style: style.copyWith(fontSize: style.fontSize! * scale)),
          ]),
          textDirection: TextDirection.ltr)
        ..layout();
      for (final (_, style) in row.spans) {
        size = max(size, style.fontSize! * scale);
      }
      final pad = row.block == null ? 0.0 : 8.0;
      final fit = min(1.0, RecapLayout.wide / (painter.width + pad * 2));
      base += (base == 0 ? 0 : row.gap) + size * 0.72 * fit;
      _rows.add((row, painter, base, fit));
      _tall = base + size * 0.26 * fit + (row.block == null ? 0 : 5);
    }
  }

  final List<(RecapSkyRow, TextPainter, double, double)> _rows = [];
  double _tall = 0;

  String get label => [
        for (final (row, _, _, _) in _rows)
          row.spans.map((span) => span.$1).join()
      ].join(' ');

  /// Where it starts: high, and ending at least 24 above [floor].
  double top(double height, double floor) =>
      max(8, min(height * 0.12, floor - 24 - _tall));

  double bottom(double height, double floor) => top(height, floor) + _tall;

  /// [exit] is seconds since it began to leave.
  void paint(Canvas canvas, double t, double top, double exit, {Color? ink}) {
    final gone = recapSpan(exit, 0, RecapLayout.leave);
    if (gone >= 1) return;
    for (final (row, painter, base, fit) in _rows) {
      final shown = Curves.easeOutCubic
          .transform(recapSpan(t, row.at, row.at + 0.35));
      if (shown <= 0) continue;
      canvas.saveLayer(
          null,
          Paint()
            ..color = const Color(0xFFFFFFFF)
                .withValues(alpha: shown * (1 - gone))
            ..colorFilter =
                ink == null ? null : ColorFilter.mode(ink, BlendMode.srcIn));
      final ascent =
          painter.computeDistanceToActualBaseline(TextBaseline.alphabetic);
      canvas.translate(
          RecapLayout.screen / 2, top + base + 8 * (1 - shown) - 8 * gone);
      canvas.scale(fit);
      final at = Offset(-painter.width / 2, -ascent);
      if (row.block case final fill?) {
        canvas.drawRect(
            Rect.fromLTRB(at.dx - 8, at.dy - 5, -at.dx + 8,
                at.dy + painter.height + 5),
            Paint()..color = fill);
      }
      painter.paint(canvas, at);
      canvas.restore();
    }
  }

  void dispose() {
    for (final (_, painter, _, _) in _rows) {
      painter.dispose();
    }
  }
}
