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

/// Where each row of the screen starts, in the 358 wide units.
typedef _Rows = ({
  double title,
  double best,
  double label,
  double rate,
  double days,
  double map,
  double pitch,
  double legend,
});

/// Sixty days without a contest beside sixty with one, in two shades: under
/// 10K and 10K or more. Set on the sky itself, "the best in you" at the height
/// every screen's highlight stands.
class RecapHeatMap {
  RecapHeatMap(this.heat)
      : _without = _days(heat.without, 7),
        _with = _days(heat.during, 11);

  final RecapHeat heat;
  final List<bool> _without, _with;

  static const int _across = 8, _count = 60, _deep = 8;
  static const double _gap = RecapSpace.x24;
  static const double _column = (RecapSpace.textWide - _gap) / 2;
  static const double _centre = RecapSpace.screen / 2;
  static const double _left = _centre - (_column + _gap) / 2,
      _right = _centre + (_column + _gap) / 2;
  static const double _rateTall = 56, _key = 12;
  static const Color _under = Color(0xFFD9CBF4);
  static const Color _over = RecapTone.deep;

  static List<bool> _days(int rate, int seed) {
    final hit = (_count * rate / 100).round().clamp(0, _count);
    return [...List.filled(hit, true), ...List.filled(_count - hit, false)]
      ..shuffle(Random(seed));
  }

  final Map<String, RecapSet> _cache = {};

  RecapSet _set(String text, RecapRole role, Color colour) =>
      _cache['$text|${role.name}|$colour'] ??=
          RecapSet(text, role, max: RecapSpace.textWide, colour: colour);

  /// The gaps give way first on a short screen, and then the squares.
  _Rows _rows(double height) {
    final middle = height / recapUnit * RecapSpace.highlightAt;
    final foot = RecapStage.headTop(height) / recapUnit - RecapSpace.x8;
    final cap = RecapSpace.snap(RecapRole.phrase.cap);
    final small = RecapSpace.snap(RecapRole.label.cap);
    _Rows laid(double wide, double near) {
      final best = middle - RecapRole.phrase.cap / 2;
      final label = best + cap + wide;
      final rate = label + small + near;
      final days = rate + _rateTall + near;
      final map = days + small + near * 2;
      final room = foot - map - wide / 2 - _key;
      final pitch = min(15.0, room / _deep);
      return (
        title: best - near * 2 - RecapSpace.snap(RecapRole.lead.cap),
        best: best,
        label: label,
        rate: rate,
        days: days,
        map: map,
        pitch: pitch,
        legend: map + pitch * _deep + wide / 2,
      );
    }

    final roomy = laid(RecapSpace.x32, RecapSpace.x8);
    return roomy.pitch >= 13 ? roomy : laid(RecapSpace.x16, RecapSpace.x4);
  }

  /// Where it stands, in design units.
  Rect area(double height) {
    final rows = _rows(height);
    return Rect.fromLTRB(
        (_centre - RecapSpace.textWide / 2) * recapUnit,
        rows.title * recapUnit,
        (_centre + RecapSpace.textWide / 2) * recapUnit,
        (rows.legend + _key) * recapUnit);
  }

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

  void _rate(Canvas canvas, int rate, double x, double top, double since,
      RecapTone tone) {
    final p = RecapMotion.calm
        ? (since < 0 ? 0.0 : 1.0)
        : const Cubic(0.22, 1, 0.36, 1).transform(recapSpan(since, 0, 0.5));
    if (p <= 0) return;
    final set = _set('$rate%', RecapRole.number, tone.onBox);
    final box = Rect.fromCenter(
        center: Offset(x, top + _rateTall / 2),
        width: (set.width + RecapSpace.x16 * 2) * p,
        height: _rateTall * (0.6 + 0.4 * p));
    recapBlock(canvas, box, tone.box);
    canvas.save();
    canvas.clipRect(box);
    set.paint(canvas, x, top + (_rateTall - set.height) / 2);
    canvas.restore();
  }

  /// Both fill together, so the difference is seen as it grows.
  void _cells(Canvas canvas, List<bool> days, double x, _Rows rows,
      double since, RecapTone tone) {
    final pitch = rows.pitch;
    final side = pitch - max(1.5, pitch * 0.2);
    final left = x - (_across * pitch - (pitch - side)) / 2;
    for (var i = 0; i < days.length; i++) {
      final at = i / days.length * 1.4;
      final p = RecapMotion.calm
          ? (since < 0 ? 0.0 : 1.0)
          : Curves.easeOut.transform(recapSpan(since, at, at + 0.15));
      if (p <= 0) continue;
      final square = Rect.fromLTWH(left + (i % _across) * pitch,
          rows.map + (i ~/ _across) * pitch, side, side);
      canvas.drawRect(
          square,
          Paint()
            ..isAntiAlias = false
            ..color = (days[i] ? _over : _under).withValues(alpha: p));
      // An edge, so neither shade is lost in the sky.
      canvas.drawRect(
          square,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.75
            ..color = tone.text.withValues(alpha: 0.4 * p));
    }
  }

  void paint(Canvas canvas, double t, double height, RecapTone tone) {
    final since = t - heat.at;
    if (since < 0) return;
    final rows = _rows(height);
    final ink = tone.text;
    final deep = tone == RecapTone.night ? RecapTone.white : RecapTone.deep;
    canvas.save();
    canvas.scale(recapUnit);
    _show(canvas, _set(RecapStrings.heatTitle, RecapRole.lead, ink), _centre,
        rows.title, since);
    _show(canvas, _set(RecapStrings.heatBlock, RecapRole.phrase, deep),
        _centre, rows.best, since - 0.2);
    for (final (x, name, rate, days) in [
      (_left, RecapStrings.heatWithout, heat.without, _without),
      (_right, RecapStrings.heatWith, heat.during, _with),
    ]) {
      _show(canvas, _set(name, RecapRole.label, ink), x, rows.label,
          since - 0.4);
      _rate(canvas, rate, x, rows.rate, since - 0.6, tone);
      _show(canvas, _set(RecapStrings.heatDays, RecapRole.label, ink), x,
          rows.days, since - 0.7);
      _cells(canvas, days, x, rows, since - 0.9, tone);
    }

    final legend = [
      for (final label in RecapStrings.heatLegend)
        _set(label, RecapRole.label, ink)
    ];
    var wide = -RecapSpace.x24;
    for (final label in legend) {
      wide += _key + RecapSpace.x8 + label.width + RecapSpace.x24;
    }
    var x = _centre - wide / 2;
    final shown = recapSpan(since, 0.9, 1.2);
    for (var i = 0; i < legend.length; i++) {
      canvas.drawRect(
          Rect.fromLTWH(x, rows.legend, _key, _key),
          Paint()
            ..color = (i == 0 ? _under : _over).withValues(alpha: shown));
      x += _key + RecapSpace.x8;
      if (shown > 0) {
        legend[i].paint(canvas, x + legend[i].width / 2,
            rows.legend + (_key - legend[i].height) / 2);
      }
      x += legend[i].width + RecapSpace.x24;
    }
    canvas.restore();
  }

  void dispose() {
    for (final set in _cache.values) {
      set.dispose();
    }
    _cache.clear();
  }
}
