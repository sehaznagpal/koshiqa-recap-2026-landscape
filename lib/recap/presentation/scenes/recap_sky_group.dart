import 'dart:math';

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_type.dart';
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_highlight.dart';

/// One line of a sky group. Its spans share a baseline.
class RecapSkyRow {
  const RecapSkyRow(this.spans,
      {required this.at,
      this.gap = RecapLayout.gap,
      this.block,
      this.middle = false});

  final List<(String, TextStyle)> spans;
  final double at;

  /// From the baseline above to this line's capitals.
  final double gap;

  /// A solid highlight behind it.
  final Color? block;

  /// The words after the first sit at the middle of its height, not on its
  /// baseline.
  final bool middle;
}

/// A painter, how far along its line it starts and how far it is raised.
typedef _Piece = (TextPainter, double, double);

/// A centred column of short lines high in open sky, each kept whole on one
/// line. Gaps are optical.
class RecapSkyGroup {
  RecapSkyGroup(List<RecapSkyRow> rows, double textScale) {
    final scale = textScale.clamp(0.9, 1.15);
    var base = 0.0;
    for (final row in rows) {
      // One piece for the line, or one a span where they sit apart.
      final parts = row.middle
          ? [
              for (final span in row.spans) [span]
            ]
          : [row.spans];
      final pieces = <_Piece>[];
      var size = 0.0, width = 0.0;
      for (final spans in parts) {
        final painter = TextPainter(
            text: TextSpan(children: [
              for (final (text, style) in spans)
                TextSpan(
                    text: text,
                    style: style.copyWith(fontSize: style.fontSize! * scale)),
            ]),
            textDirection: TextDirection.ltr)
          ..layout();
        var tall = 0.0;
        for (final (_, style) in spans) {
          tall = max(tall, style.fontSize! * scale);
        }
        size = max(size, tall);
        // Raised to the middle of the first one's capitals.
        final lift = pieces.isEmpty ? 0.0 : (size - tall) * 0.72 / 2;
        pieces.add((painter, width, lift));
        width += painter.width;
      }
      final pad = row.block == null ? 0.0 : _side;
      final fit = min(1.0, RecapLayout.wide / (width + pad * 2));
      base += (base == 0 ? 0 : row.gap) + size * 0.72 * fit;
      _rows.add((row, pieces, base, fit, width, size));
      _tall = base + size * 0.26 * fit + (row.block == null ? 0 : _foot);
    }
  }

  static const double _side = 10, _foot = 3;

  final List<(RecapSkyRow, List<_Piece>, double, double, double, double)>
      _rows = [];
  double _tall = 0;

  String get label => [
        for (final (row, _, _, _, _, _) in _rows)
          row.spans.map((span) => span.$1).join()
      ].join(' ');

  /// Where it starts: high, and ending at least 24 above [floor].
  double top(double height, double floor) =>
      max(8, min(height * 0.12, floor - 24 - _tall));

  double bottom(double height, double floor) => top(height, floor) + _tall;

  /// Where each line's letters fall with the group at [top].
  List<Rect> boxes(double top) => [
        for (final (row, _, base, fit, width, size) in _rows)
          Rect.fromLTRB(
              (RecapLayout.screen - width * fit) / 2 -
                  (row.block == null ? 0 : _side),
              top + base - size * 0.8 * fit,
              (RecapLayout.screen + width * fit) / 2 +
                  (row.block == null ? 0 : _side),
              top + base + size * 0.28 * fit),
      ];

  /// [exit] is seconds since it began to leave.
  void paint(Canvas canvas, double t, double top, double exit, {Color? ink}) {
    final gone = recapSpan(exit, 0, RecapLayout.leave);
    if (gone >= 1) return;
    for (final (row, pieces, base, fit, width, _) in _rows) {
      final shown = Curves.easeOutCubic
          .transform(recapSpan(t, row.at, row.at + 0.35));
      if (shown <= 0) continue;
      canvas.saveLayer(
          null,
          Paint()
            ..color = const Color(0xFFFFFFFF)
                .withValues(alpha: shown * (1 - gone))
            ..colorFilter = ink == null || row.block != null
                ? null
                : ColorFilter.mode(ink, BlendMode.srcIn));
      canvas.translate(
          RecapLayout.screen / 2, top + base + 8 * (1 - shown) - 8 * gone);
      canvas.scale(fit);
      for (final (painter, dx, lift) in pieces) {
        final ascent =
            painter.computeDistanceToActualBaseline(TextBaseline.alphabetic);
        final at = Offset(-width / 2 + dx, -ascent - lift);
        if (row.block case final fill?) {
          // It wipes in from the left as the words land.
          recapBlock(
              canvas,
              Rect.fromLTRB(at.dx - _side, at.dy - _foot,
                  at.dx + painter.width + _side,
                  at.dy + painter.height + _foot),
              fill,
              wipe: recapWipe(t - row.at),
              draw: () => painter.paint(canvas, at));
        } else {
          painter.paint(canvas, at);
        }
      }
      canvas.restore();
    }
  }

  void dispose() {
    for (final (_, pieces, _, _, _, _) in _rows) {
      for (final (painter, _, _) in pieces) {
        painter.dispose();
      }
    }
  }
}
