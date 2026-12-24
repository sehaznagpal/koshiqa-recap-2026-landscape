import 'package:flutter/painting.dart';

/// Centred text laid out as narrow as it can be without taking another line,
/// so its lines come out even and no word is left alone at the end.
TextPainter recapBalanced(String text, TextStyle style, double maxWidth,
    {double textScale = 1}) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textAlign: TextAlign.center,
    textDirection: TextDirection.ltr,
    textScaler: TextScaler.linear(textScale),
  )..layout(maxWidth: maxWidth);
  final lines = painter.computeLineMetrics().length;
  if (lines < 2) return painter;
  var low = painter.minIntrinsicWidth, high = maxWidth;
  while (high - low > 1) {
    final middle = (low + high) / 2;
    painter.layout(maxWidth: middle);
    if (painter.computeLineMetrics().length > lines) {
      low = middle;
    } else {
      high = middle;
    }
  }
  return painter..layout(maxWidth: high);
}
