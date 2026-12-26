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
  double days,
  double card,
  double label,
  double rate,
  double map,
  double side,
  int across,
  double legend,
});

/// Sixty days without a contest beside sixty with one, in two shades: under
/// 10K and 10K or more, each on its own soft white card. "the best in you"
/// stands at the height every screen's highlight does.
class RecapHeatMap {
  RecapHeatMap(this.heat)
      : _without = _days(heat.without, 7),
        _with = _days(heat.during, 11);

  final RecapHeat heat;
  final List<bool> _without, _with;

  static const int _count = 60;
  static const double _between = RecapSpace.x12, _pad = RecapSpace.x12;
  static const double _column = (RecapSpace.boxWide - _between) / 2;
  static const double _inside = _column - _pad * 2;
  static const double _centre = RecapSpace.screen / 2;
  static const double _left = _centre - (_column + _between) / 2,
      _right = _centre + (_column + _between) / 2;

  /// The percentage and its box, about four fifths of a stat's number.
  static const double _share = 0.8;
  static const double _rateTall = 44, _key = 12, _space = 3;
  static const Color _card = Color(0xE6FFFFFF);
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

  /// Squares fill the card's width. On a short screen there are more across,
  /// so fewer and smaller rows.
  _Rows _rows(double height) {
    final middle = height / recapUnit * RecapSpace.highlightAt;
    final foot = RecapStage.headTop(height) / recapUnit - RecapSpace.x8;
    final best = middle - RecapRole.phrase.cap / 2;
    final days =
        best + RecapRole.phrase.cap + RecapRole.phrase.drop + RecapSpace.x20;
    final card = days + RecapRole.label.cap + RecapSpace.x12;
    final label = card + _pad;
    final rate = label + RecapRole.label.cap + RecapSpace.x8;
    final map = rate + _rateTall + RecapSpace.x12;
    var across = 10;
    var side = 0.0, deep = 0.0;
    for (final wide in const [10, 12, 15]) {
      across = wide;
      side = (_inside - (wide - 1) * _space) / wide;
      deep = (_count / wide).ceil() * (side + _space) - _space;
      if (map + deep + _pad + RecapSpace.x12 + _key <= foot) break;
    }
    return (
      title: best - RecapSpace.x8 - RecapRole.lead.cap,
      best: best,
      days: days,
      card: card,
      label: label,
      rate: rate,
      map: map,
      side: side,
      across: across,
      legend: map + deep + _pad + RecapSpace.x12,
    );
  }

  /// Where it stands, in design units.
  Rect area(double height) {
    final rows = _rows(height);
    return Rect.fromLTRB(
        (_centre - RecapSpace.boxWide / 2) * recapUnit,
        rows.title * recapUnit,
        (_centre + RecapSpace.boxWide / 2) * recapUnit,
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
        width: (set.width * _share + RecapSpace.x12 * 2) * p,
        height: _rateTall * (0.6 + 0.4 * p));
    recapBlock(canvas, box, tone.box);
    canvas.save();
    canvas.clipRect(box);
    canvas.translate(x, top + (_rateTall - set.height * _share) / 2);
    canvas.scale(_share);
    set.paint(canvas, 0, 0);
    canvas.restore();
  }

  /// Both fill together, so the difference is seen as it grows.
  void _cells(Canvas canvas, List<bool> days, double x, _Rows rows,
      double since) {
    final side = rows.side, pitch = side + _space;
    final left = x - _inside / 2;
    for (var i = 0; i < days.length; i++) {
      final at = i / days.length * 1.4;
      final p = RecapMotion.calm
          ? (since < 0 ? 0.0 : 1.0)
          : Curves.easeOut.transform(recapSpan(since, at, at + 0.15));
      if (p <= 0) continue;
      canvas.drawRect(
          Rect.fromLTWH(left + (i % rows.across) * pitch,
              rows.map + (i ~/ rows.across) * pitch, side, side),
          Paint()..color = (days[i] ? _over : _under).withValues(alpha: p));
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
    _show(canvas, _set(RecapStrings.heatDays, RecapRole.label, ink), _centre,
        rows.days, since - 0.3);
    final shade = recapSpan(since, 0.3, 0.6);
    for (final (x, name, rate, days) in [
      (_left, RecapStrings.heatWithout, heat.without, _without),
      (_right, RecapStrings.heatWith, heat.during, _with),
    ]) {
      if (shade > 0) {
        recapBlock(
            canvas,
            Rect.fromLTRB(x - _column / 2, rows.card, x + _column / 2,
                rows.legend - RecapSpace.x12),
            _card.withValues(alpha: _card.a * shade));
      }
      _show(canvas, _set(name, RecapRole.label, tone.onWhite), x, rows.label,
          since - 0.4);
      _rate(canvas, rate, x, rows.rate, since - 0.6, tone);
      _cells(canvas, days, x, rows, since - 0.9);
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
