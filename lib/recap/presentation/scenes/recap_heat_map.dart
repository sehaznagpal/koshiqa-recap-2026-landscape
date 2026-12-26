import 'dart:math';

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_strings.dart';
import 'package:koshiqa/recap/constants/recap_type.dart';
import 'package:koshiqa/recap/presentation/art/recap_stage.dart';
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_highlight.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_script.dart';

/// Sixty days without a contest and sixty with one, the second filling
/// faster and darker. Drawn on the 390 wide design and scaled to the screen.
class RecapHeatMap {
  RecapHeatMap(this.stat)
      : _without = _days(stat.from ?? 0, 0.25, 7),
        _with = _days(int.tryParse(stat.number ?? '') ?? 0, 0.5, 11) {
    final legend = RecapStrings.heatLegend;
    _title = _text(RecapStrings.heatTitle, RecapType.key(26), _ink);
    _block = _text(RecapStrings.heatBlock, RecapType.key(26), _white);
    _first = _text(RecapStrings.heatWithout, RecapType.text(15), _ink);
    _second = _text(RecapStrings.heatWith, RecapType.text(15), _ink);
    _firstRate = _text(
        RecapStrings.heatRate(stat.from ?? 0), RecapType.text(14), _ink);
    _secondRate = _text(
        RecapStrings.heatRate(int.tryParse(stat.number ?? '') ?? 0),
        RecapType.text(14),
        _ink);
    _legend = [
      for (final label in legend) _text(label, RecapType.text(14), _ink)
    ];
  }

  final RecapStat stat;

  /// Each day's shade, 0 to 3.
  final List<int> _without, _with;
  late final TextPainter _title, _block, _first, _second, _firstRate;
  late final TextPainter _secondRate;
  late final List<TextPainter> _legend;

  static const double _unit = RecapLayout.screen / 390;
  static const int _across = 15, _count = 60;
  static const double _cell = 16, _apart = 4;
  static const Color _ink = Color(0xFF1E1548);
  static const Color _white = Color(0xFFFFFFFF);
  static const Color _panel = Color(0xFFFFF6E3);
  static const Color _plum = Color(0xFF471B5E);
  static const List<Color> _shades = [
    Color(0xFFE4D9F7),
    Color(0xFFBB9DEA),
    Color(0xFF7A40C8),
    Color(0xFF330E5C),
  ];

  /// [rate] per cent of the days at 10K or more, [deep] of those at 15K.
  static List<int> _days(int rate, double deep, int seed) {
    final hit = (_count * rate / 100).round().clamp(0, _count);
    final over = (hit * deep).round();
    final under = ((_count - hit) * 0.45).round();
    return [
      ...List.filled(over, 3),
      ...List.filled(hit - over, 2),
      ...List.filled(under, 0),
      ...List.filled(_count - hit - under, 1),
    ]..shuffle(Random(seed));
  }

  static TextPainter _text(String text, TextStyle style, Color colour) =>
      TextPainter(
          text: TextSpan(text: text, style: style.copyWith(color: colour)),
          textDirection: TextDirection.ltr)
        ..layout();

  void _show(Canvas canvas, TextPainter painter, double x, double y,
      double since) {
    final p = recapSpan(since, 0, 0.3);
    if (p <= 0) return;
    final at = Offset(x, y);
    if (p >= 1) return painter.paint(canvas, at);
    canvas.saveLayer((at & painter.size).inflate(2),
        Paint()..color = _white.withValues(alpha: p));
    painter.paint(canvas, at);
    canvas.restore();
  }

  void _grid(Canvas canvas, List<int> days, double top, double since,
      double length) {
    for (var i = 0; i < days.length; i++) {
      final at = i / days.length * length;
      final p = Curves.easeOut.transform(recapSpan(since, at, at + 0.15));
      if (p <= 0) continue;
      canvas.drawRect(
          Rect.fromLTWH(47 + (i % _across) * (_cell + _apart),
              top + (i ~/ _across) * (_cell + _apart), _cell, _cell),
          Paint()
            ..isAntiAlias = false
            ..color = _shades[days[i]].withValues(alpha: p));
    }
  }

  void paint(Canvas canvas, double t, double height) {
    final open = Curves.easeOutCubic
        .transform(recapSpan(t, stat.leadAt, stat.leadAt + 0.35));
    if (open <= 0) return;
    final swap = stat.swapAt ?? stat.leadAt + 3;
    // Shrunk evenly on a short screen, clear of his head.
    final fit =
        min(1.0, (RecapStage.headTop(height) - 8) / (466 * _unit));
    canvas.save();
    canvas.translate(RecapLayout.screen * (1 - fit) / 2, 0);
    canvas.scale(_unit * fit);
    canvas.translate(0, 12 * (1 - open));
    canvas.saveLayer(const Rect.fromLTWH(24, 64, 342, 408),
        Paint()..color = _white.withValues(alpha: open));
    recapBlock(canvas, const Rect.fromLTWH(32, 72, 326, 392), _panel, step: 4);
    _show(canvas, _title, 195 - _title.width / 2, 92, t - stat.leadAt);
    const block = Rect.fromLTWH(95, 130, 200, 38);
    recapBlock(canvas, block, _plum,
        wipe: recapWipe(t - stat.numberAt),
        draw: () => _block.paint(canvas,
            block.center - Offset(_block.width / 2, _block.height / 2)));

    _show(canvas, _first, 47, 186, t - stat.numberAt);
    _grid(canvas, _without, 210, t - stat.numberAt - 0.2, 1.4);
    _show(canvas, _firstRate, 343 - _firstRate.width, 187,
        t - stat.numberAt - 1.4);

    _show(canvas, _second, 47, 308, t - swap);
    _grid(canvas, _with, 332, t - swap, 0.7);
    _show(canvas, _secondRate, 343 - _secondRate.width, 309, t - swap - 0.6);

    var wide = -16.0;
    for (final label in _legend) {
      wide += 12 + 5 + label.width + 16;
    }
    var x = 195 - wide / 2;
    for (var i = 0; i < _legend.length; i++) {
      canvas.drawRect(
          Rect.fromLTWH(x, 431, 12, 12), Paint()..color = _shades[i]);
      _legend[i].paint(canvas, Offset(x + 17, 437 - _legend[i].height / 2));
      x += 17 + _legend[i].width + 16;
    }
    canvas.restore();
    canvas.restore();
  }

  void dispose() {
    for (final painter in [
      _title,
      _block,
      _first,
      _second,
      _firstRate,
      _secondRate,
      ..._legend
    ]) {
      painter.dispose();
    }
  }
}
