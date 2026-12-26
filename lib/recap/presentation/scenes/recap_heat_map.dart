import 'dart:math';

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_strings.dart';
import 'package:koshiqa/recap/constants/recap_type.dart';
import 'package:koshiqa/recap/presentation/art/recap_stage.dart';
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_highlight.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_script.dart';
import 'package:koshiqa/recap/presentation/type/recap_line.dart';

/// Sixty days without a contest and sixty with one, in two colours: under 10K
/// and 10K or more. Drawn in the 358 wide units, centred.
class RecapHeatMap {
  RecapHeatMap(this.heat)
      : _without = _days(heat.without, 7),
        _with = _days(heat.during, 11);

  final RecapHeat heat;
  final List<bool> _without, _with;

  static const int _across = 15, _count = 60;
  static const double _cell = 14, _apart = 4;
  static const double _wide = 326, _centre = RecapSpace.screen / 2;
  static const double _grid = _across * (_cell + _apart) - _apart;
  static const double _rows = 4 * (_cell + _apart) - _apart;
  static const Color _under = Color(0xFFD9CBF4);
  static const Color _over = RecapTone.deep;
  static const Color _panel = Color(0xFFFFF6E3);
  static const Color _ink = RecapTone.plum;

  /// Under the chapter's name.
  static const double _top = 64;

  static List<bool> _days(int rate, int seed) {
    final hit = (_count * rate / 100).round().clamp(0, _count);
    return [...List.filled(hit, true), ...List.filled(_count - hit, false)]
      ..shuffle(Random(seed));
  }

  static RecapSet _set(String text, RecapRole role, Color colour) =>
      RecapSet(text, role, colour: colour);

  late final RecapSet _title =
      _set(RecapStrings.heatTitle, RecapRole.lead, _ink);
  late final RecapSet _best =
      _set(RecapStrings.heatBlock, RecapRole.phrase, RecapTone.deep);
  late final RecapSet _first =
      _set(RecapStrings.heatWithout, RecapRole.label, _ink);
  late final RecapSet _second =
      _set(RecapStrings.heatWith, RecapRole.label, _ink);
  static RecapSet _bold(String text) => RecapSet(text, RecapRole.lead,
      style: RecapFonts.workBold(22).copyWith(color: _ink));

  static RecapSet _share(int rate, Color colour) => RecapSet(
      '$rate%', RecapRole.lead,
      style: RecapFonts.sora(22).copyWith(color: colour));

  late final RecapSet _reached = _bold(RecapStrings.heatReached.trim()),
      _ofDays = _bold(RecapStrings.heatOfDays.trim()),
      _firstRate = _share(heat.without, RecapTone.deep),
      _secondRate = _share(heat.during, RecapTone.white);

  /// "10K on 56% of days", the share alone in a block.
  static const double _line = 32;

  void _result(Canvas canvas, RecapSet share, Color block, double top,
      double since) {
    final p = RecapMotion.calm
        ? (since < 0 ? 0.0 : 1.0)
        : const Cubic(0.22, 1, 0.36, 1).transform(recapSpan(since, 0, 0.5));
    if (p <= 0) return;
    final box = share.width + RecapSpace.x8 * 2;
    var x = _centre -
        (_reached.width + box + _ofDays.width + RecapSpace.x8 * 2) / 2;
    final words = top + (_line - _reached.height) / 2;
    canvas.saveLayer(Rect.fromLTWH(0, top - 8, RecapSpace.screen, _line + 16),
        Paint()..color = RecapTone.white.withValues(alpha: p));
    canvas.translate(0, RecapSpace.x8 * (1 - p));
    _reached.paint(canvas, x + _reached.width / 2, words);
    x += _reached.width + RecapSpace.x8;
    recapBlock(canvas, Rect.fromLTWH(x, top, box, _line), block);
    share.paint(canvas, x + box / 2, words);
    x += box + RecapSpace.x8;
    _ofDays.paint(canvas, x + _ofDays.width / 2, words);
    canvas.restore();
  }

  late final List<RecapSet> _legend = [
    for (final label in RecapStrings.heatLegend)
      _set(label, RecapRole.label, _ink)
  ];

  void _show(Canvas canvas, RecapSet set, double x, double top, double since) {
    final p = RecapMotion.calm
        ? (since < 0 ? 0.0 : 1.0)
        : const Cubic(0.22, 1, 0.36, 1).transform(recapSpan(since, 0, 0.5));
    if (p <= 0) return;
    // Up from behind its own foot.
    final drop = set.role.cap + set.role.drop + 4;
    canvas.save();
    canvas.clipRect(Rect.fromLTRB(x - set.width / 2 - 8, top - 8,
        x + set.width / 2 + 8, top + set.height + set.role.drop + 2));
    set.paint(canvas, x, top + drop * (1 - p));
    canvas.restore();
  }

  void _cells(Canvas canvas, List<bool> days, double top, double since,
      double length) {
    for (var i = 0; i < days.length; i++) {
      final at = i / days.length * length;
      final p = Curves.easeOut.transform(recapSpan(since, at, at + 0.15));
      if (p <= 0) continue;
      canvas.drawRect(
          Rect.fromLTWH(
              _centre - _grid / 2 + (i % _across) * (_cell + _apart),
              top + (i ~/ _across) * (_cell + _apart),
              _cell,
              _cell),
          Paint()
            ..isAntiAlias = false
            ..color = (days[i] ? _over : _under).withValues(alpha: p));
    }
  }

  /// The tops of each thing in the panel, from the panel's own top, and its
  /// height.
  static (List<double>, double) get _layout {
    var y = RecapSpace.x24;
    final tops = <double>[];
    void add(double tall, double gap) {
      tops.add(y);
      y += tall + gap;
    }

    add(RecapSpace.snap(RecapRole.lead.cap), RecapSpace.x12);
    add(RecapSpace.snap(RecapRole.phrase.cap), RecapSpace.x32);
    add(RecapSpace.snap(RecapRole.label.cap), RecapSpace.x8);
    add(_line, RecapSpace.x8);
    add(_rows, RecapSpace.x32);
    add(RecapSpace.snap(RecapRole.label.cap), RecapSpace.x8);
    add(_line, RecapSpace.x8);
    add(_rows, RecapSpace.x24);
    add(_cell, RecapSpace.x24);
    return (tops, y);
  }

  /// Where the panel stands, in design units.
  Rect area(double height) {
    final (_, tall) = _layout;
    final fit = _fit(height);
    return Rect.fromLTWH(
        (_centre - _wide * fit / 2) * recapUnit,
        _top * recapUnit,
        _wide * fit * recapUnit,
        tall * fit * recapUnit);
  }

  /// Shrunk evenly on a short screen, clear of his head.
  double _fit(double height) => min(
      1,
      (RecapStage.headTop(height) / recapUnit - RecapSpace.x16 - _top) /
          _layout.$2);

  void paint(Canvas canvas, double t, double height) {
    final open = Curves.easeOutCubic
        .transform(recapSpan(t, heat.at, heat.at + 0.35));
    if (open <= 0) return;
    final (tops, tall) = _layout;
    final fit = _fit(height);
    canvas.save();
    canvas.scale(recapUnit);
    canvas.translate(_centre, _top + 12 * (1 - open));
    canvas.scale(fit);
    canvas.translate(-_centre, 0);
    canvas.saveLayer(Rect.fromLTWH(0, -8, RecapSpace.screen, tall + 16),
        Paint()..color = RecapTone.white.withValues(alpha: open));
    recapBlock(canvas,
        Rect.fromLTWH(_centre - _wide / 2, 0, _wide, tall), _panel,
        step: 4);
    final second = heat.at + 0.4;
    final swap = heat.swapAt;
    _show(canvas, _title, _centre, tops[0], t - heat.at);
    _show(canvas, _best, _centre, tops[1], t - second);
    _show(canvas, _first, _centre, tops[2], t - second);
    _cells(canvas, _without, tops[4], t - second - 0.2, 1.4);
    // Each result once its map has filled.
    _result(canvas, _firstRate, _under, tops[3], t - second - 1.75);
    _show(canvas, _second, _centre, tops[5], t - swap);
    _cells(canvas, _with, tops[7], t - swap, 0.7);
    _result(canvas, _secondRate, _over, tops[6], t - swap - 0.85);

    var wide = -RecapSpace.x24;
    for (final label in _legend) {
      wide += _cell + RecapSpace.x8 + label.width + RecapSpace.x24;
    }
    var x = _centre - wide / 2;
    for (var i = 0; i < _legend.length; i++) {
      canvas.drawRect(Rect.fromLTWH(x, tops[8], _cell, _cell),
          Paint()..color = i == 0 ? _under : _over);
      x += _cell + RecapSpace.x8;
      _legend[i].paint(canvas, x + _legend[i].width / 2,
          tops[8] + (_cell - _legend[i].height) / 2);
      x += _legend[i].width + RecapSpace.x24;
    }
    canvas.restore();
    canvas.restore();
  }

  void dispose() {
    for (final set in [
      _title,
      _best,
      _first,
      _second,
      _reached,
      _ofDays,
      _firstRate,
      _secondRate,
      ..._legend
    ]) {
      set.dispose();
    }
  }
}
