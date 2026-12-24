import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/constants/recap_strings.dart';
import 'package:koshiqa/recap/constants/recap_type.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/art/recap_stage.dart';
import 'package:koshiqa/recap/presentation/motion/recap_ink_line.dart';
import 'package:koshiqa/recap/presentation/motion/recap_text_image.dart';
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_box.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_layouts.dart';

List<RecapRow> _wrapped(String text, TextStyle style,
    {double gap = RecapLayout.gap,
    double at = 0,
    double? until,
    double maxWidth = RecapLayout.wide,
    bool optical = false}) {
  final lines = RecapInkLine.wrap(text, style, maxWidth: maxWidth);
  return [
    for (var i = 0; i < lines.length; i++)
      RecapRow([lines[i]],
          gap: i == 0 || optical ? gap : RecapLayout.gap,
          optical: optical,
          at: at + i * RecapLayout.stagger,
          until: until),
  ];
}

double _horizon(double height) =>
    RecapStage.feet(height) - RecapDimens.pathAboveFeet;

void _disposeAll(List<RecapRow> rows) {
  for (final row in rows) {
    row.dispose();
  }
}

/// Steps: one thought, then the number as the middle of a second one.
class RecapStepsText {
  RecapStepsText(this.number) {
    final type = RecapType.of(0);
    final statement = type.subAt(RecapLayout.statement);
    _first = _wrapped(RecapStrings.stepsLead, statement,
        until: _turn, gap: _between, optical: true);
    final style = type
        .displayAt(number.length > 4
            ? RecapLayout.longNumber
            : RecapLayout.number)
        .copyWith(fontFeatures: const [ui.FontFeature.tabularFigures()]);
    _number = RecapInkLine(number, style);
    _then = [
      ..._wrapped(RecapStrings.stepsThen, statement,
          at: thenAt, gap: _between, optical: true),
      RecapRow([_number], at: rollAt, gap: _between, optical: true),
      ..._wrapped(RecapStrings.stepsMore, statement,
          at: rollAt + 1.45, gap: _between, optical: true),
    ];
    final painter = TextPainter(
        text: TextSpan(text: number, style: _number.style),
        textDirection: TextDirection.ltr)
      ..layout();
    for (var i = 0; i < number.length; i++) {
      final box = painter
          .getBoxesForSelection(
              TextSelection(baseOffset: i, extentOffset: i + 1))
          .first;
      _at.add((box.left, box.right - box.left));
    }
    painter.dispose();
    for (final char in '0123456789,.'.split('')) {
      _glyphs[char] = RecapTextImage(char, _number.style, pad: true);
    }
  }

  // The first line is all in by 0.62 and is held 1.5 before it leaves.
  static const double _turn = 2.15, thenAt = 2.5, rollAt = 3;
  static const double rest = 6;
  static const double _between = 18;

  final String number;
  late final List<RecapRow> _first, _then;
  late final RecapInkLine _number;
  final List<(double, double)> _at = [];
  final Map<String, RecapTextImage> _glyphs = {};

  String get label =>
      '${RecapStrings.stepsLead} ${RecapStrings.stepsThen} $number '
      '${RecapStrings.stepsMore}';

  void paint(Canvas canvas, double t, double height, double leaveAt, Color sky) {
    final colour = RecapType.of(0).on(sky);
    // Leaving, it all slides off to the left.
    final gone = Curves.easeInOutCubic
        .transform(recapSpan(t - leaveAt, 0, RecapLayout.leave));
    if (gone >= 1) return;
    const exit = -1.0;
    canvas.saveLayer(null,
        Paint()..color = RecapColors.opaque.withValues(alpha: 1 - gone));
    canvas.translate(-160 * gone, 0);
    final horizon = _horizon(height);
    recapStack(canvas, _first, t, (horizon - recapStackHeight(_first)) / 2,
        colour,
        exit: exit);
    var y = (horizon - recapStackHeight(_then)) / 2;
    for (final row in _then) {
      if (!identical(row, _then.first)) y += row.gap;
      if (identical(row.lines.first, _number)) {
        _roll(canvas, t - rollAt, y, RecapInks(sky, RecapType.of(0)).hero,
            exit);
      } else {
        row.paint(canvas, t, y, colour, exit: exit);
      }
      y += row.height;
    }
    canvas.restore();
  }

  /// Each digit spins and settles in turn, from the left.
  void _roll(
      Canvas canvas, double t, double top, Color colour, double leaving) {
    final left = (RecapLayout.screen - _number.width) / 2;
    final base = top + _number.optical;
    top = base - _number.ascent;
    final tall = _number.ascent + _number.descent;
    final digits = RegExp(r'\d').allMatches(number).length;
    recapRise(
        canvas, Rect.fromLTWH(left, top, _number.width, tall), t, leaving, () {
      var nth = 0;
      for (var i = 0; i < number.length; i++) {
        final (x, wide) = _at[i];
        final digit = int.tryParse(number[i]);
        void draw(String char, double dy) {
          final image = _glyphs[char]!;
          image.paint(
              canvas,
              Offset(left + x + (wide - image.width) / 2,
                  base - _number.baseline + dy),
              colour);
        }

        if (digit == null) {
          draw(number[i], 0);
          continue;
        }
        final ends = 0.5 + 0.9 * nth / max(1, digits - 1);
        final left0 =
            (1 - Curves.easeOutCubic.transform(recapSpan(t, 0, ends))) *
                (10 + nth);
        nth++;
        final value = (digit - left0) % 10;
        final step = tall + 14;
        final part = value - value.floor();
        canvas.save();
        canvas.clipRect(
            Rect.fromLTWH(left + x - 3, top - 6, wide + 6, tall + 12));
        draw('${value.floor() % 10}', -part * step);
        if (part > 0) draw('${(value.floor() + 1) % 10}', (1 - part) * step);
        canvas.restore();
      }
    });
  }

  void dispose() {
    _disposeAll(_first);
    _disposeAll(_then);
    for (final image in _glyphs.values) {
      image.dispose();
    }
  }
}

/// 6 PM: the hour sinks like the sun, rests on the skyline and sets. Only
/// 6 PM: the hour is the sun, between two small lines.
class RecapEveningText {
  RecapEveningText(this.hour) {
    final type = RecapType.of(2);
    _lead = RecapInkLine(RecapStrings.movedMost, type.bodyAt(18));
    _hour = RecapInkLine(hour, type.displayAt(RecapLayout.number),
        maxWidth: _radius * 2 - 16);
    _aside = RecapInkLine(RecapStrings.afternoonsAnswer, type.bodyAt(15));
  }

  static const double _comes = 0.6, _settles = 2.6;
  static const double _radius = 75, _cell = 8, _space = 16;
  static const Color _gold = Color(0xFFFFD562);
  static const Color _rim = Color(0xFFFFC93C);
  static const Color _navy = Color(0xFF14235C);

  /// The tallest far building left of the screen, above its foot.
  static const double _skyline = (386 - 30) * RecapDimens.designWidth / 358;

  final String hour;
  late final RecapInkLine _lead, _hour, _aside;

  String get label =>
      '${RecapStrings.movedMost} $hour. ${RecapStrings.afternoonsAnswer}';

  /// Where the sun comes to rest: the last line under it ends 16 above the
  /// buildings, unless a short screen leaves no room.
  double _rest(double height) => max(
      16 + _lead.optical + _space + _radius,
      height - _skyline - 16 - _aside.optical - _space - _radius);

  Offset _sun(double t, double height) {
    final down =
        Curves.easeInOutCubic.transform(recapSpan(t, _comes, _settles));
    final rest = _rest(height);
    return Offset(RecapDimens.designWidth / 2,
        -_radius - 20 + (rest + _radius + 20) * down);
  }

  /// All of it leaves to the left together.
  double _away(double t, double leaveAt) => Curves.easeInOutCubic
      .transform(recapSpan(t - leaveAt, 0, RecapLayout.leave));

  /// Behind the land: the dusk that carries the cream, and the sun.
  void paintSky(
      Canvas canvas, double t, double height, double leaveAt, double clock) {
    final gone = _away(t, leaveAt);
    final dusk = recapSpan(t, 0, 2) * (1 - gone);
    const deep = Color(0xFF2B1B5A);
    final reach = _horizon(height) - 40;
    canvas.drawRect(
        Rect.fromLTWH(0, 0, RecapDimens.designWidth, reach),
        Paint()
          ..shader = ui.Gradient.linear(Offset.zero, Offset(0, reach), [
            deep.withValues(alpha: 0.6 * dusk),
            deep.withValues(alpha: 0.66 * dusk),
            deep.withValues(alpha: 0),
          ], const [
            0,
            0.72,
            1
          ]));
    if (gone >= 1) return;
    final centre =
        _sun(t, height) - Offset(RecapDimens.designWidth * gone, 0);
    final warm = Curves.easeInOutCubic.transform(recapSpan(t, 1.6, 3.2));
    void glow(double radius, Color colour, double alpha) => canvas.drawCircle(
        centre,
        radius,
        Paint()
          ..shader = ui.Gradient.radial(centre, radius, [
            colour.withValues(alpha: alpha),
            colour.withValues(alpha: 0),
          ]));
    // The sky warms around it, then its own soft glow.
    glow(280, const Color(0xFFFF9B3D), 0.35 * warm * (1 - gone));
    glow(130, _gold, 0.6);
    // Wide faint rays, turning very slowly.
    final rays = Paint()
      ..shader = ui.Gradient.radial(centre, 170, [
        _gold.withValues(alpha: 0.22),
        _gold.withValues(alpha: 0),
      ]);
    for (var i = 0; i < 10; i++) {
      final a = clock * 0.08 + i * pi / 5;
      canvas.drawPath(
          Path()
            ..moveTo(centre.dx, centre.dy)
            ..lineTo(centre.dx + cos(a) * 170, centre.dy + sin(a) * 170)
            ..lineTo(centre.dx + cos(a + pi / 11) * 170,
                centre.dy + sin(a + pi / 11) * 170)
            ..close(),
          rays);
    }
    // A disc of chunky pixels.
    final pixel = Paint()..isAntiAlias = false;
    for (var x = -_radius; x < _radius; x += _cell) {
      for (var y = -_radius; y < _radius; y += _cell) {
        final far = Offset(x + _cell / 2, y + _cell / 2).distance;
        if (far > _radius) continue;
        canvas.drawRect(
            Rect.fromLTWH(centre.dx + x, centre.dy + y, _cell, _cell),
            pixel..color = far > _radius - 11 ? _rim : _gold);
      }
    }
  }

  /// The words, over the weather.
  void paint(Canvas canvas, double t, double height, double leaveAt) {
    final gone = _away(t, leaveAt);
    if (gone >= 1) return;
    double seen(double from) =>
        Curves.easeInOutCubic.transform(recapSpan(t, from, from + 0.5)) *
        (1 - gone);
    const mid = RecapDimens.designWidth / 2;
    final shift = -RecapDimens.designWidth * gone;
    final sun = _sun(t, height);
    _hour.paint(canvas, mid - _hour.width / 2 + shift,
        sun.dy + _hour.optical / 2, _navy, 1 - gone);
    final rest = _rest(height);
    _lead.paint(canvas, mid - _lead.width / 2 + shift,
        rest - _radius - _space, RecapType.light, seen(_settles - 0.3));
    _aside.paint(
        canvas,
        mid - _aside.width / 2 + shift,
        rest + _radius + _space + _aside.optical,
        RecapType.light,
        0.8 * seen(_settles + 0.8));
  }

  void dispose() {
    _lead.dispose();
    _hour.dispose();
    _aside.dispose();
  }
}

/// What he did about the broken streaks: one small centred group.
class RecapPatchText {
  RecapPatchText(int times, this.at) {
    final type = RecapType.of(2);
    _lead = RecapInkLine(RecapStrings.patchedIt, type.bodyAt(18));
    _number = RecapInkLine('$times', type.displayAt(RecapLayout.number));
    _times =
        RecapInkLine(RecapStrings.times, type.displayAt(RecapLayout.statement));
    _good = RecapInkLine(RecapStrings.goodAsNew, type.bodyAt(18));
  }

  static const Color _navy = Color(0xFF14235C);
  static const Color _crimson = Color(0xFFA3123A);

  /// When the first line comes in.
  final double at;
  late final RecapInkLine _lead, _number, _times, _good;

  String get label =>
      '${_lead.text} ${_number.text} ${_times.text} ${_good.text}';

  void paint(Canvas canvas, double t, double height, double leaveAt) {
    final gone = Curves.easeInOutCubic
        .transform(recapSpan(t - leaveAt, 0, RecapLayout.leave));
    if (t < at || gone >= 1) return;
    const mid = RecapDimens.designWidth / 2;
    const space = 9.0;
    final tall =
        _lead.optical + 18 + _number.optical + 20 + _good.optical;
    final top = max(
        16.0,
        min((_horizon(height) - tall) / 2,
            RecapStage.feet(height) - 260 - tall));
    final shift = -RecapDimens.designWidth * gone;
    void line(RecapInkLine words, double x, double base, Color colour,
        double from) {
      final p =
          Curves.easeInOutCubic.transform(recapSpan(t, from, from + 0.4));
      words.paint(canvas, x + shift, base + 12 * (1 - p), colour,
          p * (1 - gone));
    }

    var base = top + _lead.optical;
    line(_lead, mid - _lead.width / 2, base, _navy, at);
    base += 18 + _number.optical;
    final left = mid - (_number.width + space + _times.width) / 2;
    line(_number, left, base, _crimson, at + 0.15);
    line(_times, left + _number.width + space, base, _crimson, at + 0.15);
    base += 20 + _good.optical;
    line(_good, mid - _good.width / 2, base, _navy, at + 0.65);
  }

  void dispose() {
    for (final line in [_lead, _number, _times, _good]) {
      line.dispose();
    }
  }
}

/// The lightning bolt: a stack down the left, the bolt at its top right.
class RecapBoltText {
  RecapBoltText(this.days, String steps, this.at) {
    final type = RecapType.of(2);
    final statement = type.bodyAt(RecapLayout.statement);
    _number = RecapInkLine(days, type.displayAt(RecapLayout.number));
    _outline = RecapTextImage(
        days,
        _number.style.copyWith(
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.6
              ..color = RecapColors.opaque),
        pad: true);
    _rows = [
      RecapRow(
          [RecapInkLine(RecapStrings.boltLabel, type.subAt(RecapLayout.label))],
          at: at),
      RecapRow([RecapInkLine(RecapStrings.boltOn, statement)],
          at: at + RecapLayout.stagger),
      RecapRow([_number, RecapInkLine(RecapStrings.boltDays, statement)],
          at: at + 2 * RecapLayout.stagger),
      // "into one hour." sits close under the words before it.
      for (final (i, row) in _wrapped(RecapStrings.boltFit(steps), statement,
              at: at + 3 * RecapLayout.stagger)
          .indexed)
        i == 0 ? row : RecapRow(row.lines, gap: 8, at: row.at),
    ];
    _blink = _wrapped(
        RecapStrings.boltBlink, type.bodyAt(RecapLayout.support),
        maxWidth: RecapLayout.wide - 24);
  }

  static const Color _navy = Color(0xFF14235C);
  static const Color _crimson = Color(0xFFA3123A);

  /// The gap above the label.
  static const double _above = 20;

  final String days;

  /// When the label comes in.
  final double at;
  late final List<RecapRow> _rows, _blink;
  late final RecapInkLine _number;
  late final RecapTextImage _outline;

  String get label => [
        for (final row in [..._rows, ..._blink])
          for (final line in row.lines) line.text
      ].join(' ');

  double _top(double height) =>
      (_horizon(height) -
              recapStackHeight(_rows) -
              _above -
              recapStackHeight(_blink) -
              20) /
          2;

  /// Where the bolt hangs, clear of the short lines beside it.
  Offset bolt(double height) =>
      Offset(RecapDimens.designWidth - 76, _top(height) + 44);

  void paint(Canvas canvas, double t, double height, double leaveAt) {
    // Leaving, it all slides off to the left.
    final gone = Curves.easeInOutCubic
        .transform(recapSpan(t - leaveAt, 0, RecapLayout.leave));
    if (gone >= 1) return;
    const exit = -1.0;
    canvas.saveLayer(null,
        Paint()..color = RecapColors.opaque.withValues(alpha: 1 - gone));
    canvas.translate(-RecapDimens.designWidth * gone, 0);
    var y = _top(height);
    for (final row in _rows) {
      if (!identical(row, _rows.first)) y += row.gap;
      if (identical(row.lines.first, _number)) {
        _days(canvas, row, t, y, exit);
      } else {
        row.paint(
            canvas,
            t,
            y,
            identical(row, _rows.first) ? _navy.withValues(alpha: 0.75) : _navy,
            left: RecapLayout.side,
            exit: exit);
      }
      y += row.height;
    }
    _label(canvas, t, y + _above, exit);
    canvas.restore();
  }

  /// The punchline, stuck on last like a label.
  void _label(Canvas canvas, double t, double top, double leaving) {
    final p = Curves.easeOutCubic.transform(recapSpan(t, at + 2, at + 2.4));
    final alpha = p * (1 - recapSpan(leaving, 0, RecapLayout.leave));
    if (alpha <= 0) return;
    final wide = _blink.fold(0.0, (w, row) => max(w, row.width)) + 24;
    final tall = recapStackHeight(_blink) + 20;
    final area = Rect.fromLTWH(RecapLayout.side - (1 - p) * 80, top, wide, tall);
    canvas.saveLayer(area.inflate(24),
        Paint()..color = RecapColors.opaque.withValues(alpha: alpha));
    canvas.translate(area.center.dx, area.center.dy);
    canvas.rotate(-3 * pi / 180);
    canvas.translate(-area.center.dx, -area.center.dy);
    canvas.drawRect(area, Paint()..color = _navy);
    var y = top + 10;
    for (final row in _blink) {
      if (!identical(row, _blink.first)) y += row.gap;
      row.paint(canvas, row.at + RecapLayout.rise, y, RecapType.light,
          left: area.left + 12);
      y += row.height;
    }
    canvas.restore();
  }

  /// The number arrives as an outline and one sweep of light fills it.
  void _days(
      Canvas canvas, RecapRow row, double t, double top, double leaving) {
    const left = RecapLayout.side;
    final base = top + row.ascent;
    final other = row.lines.last;
    final sweep =
        Curves.easeInOut.transform(recapSpan(t, at + 0.9, at + 1.7));
    recapRise(canvas, Rect.fromLTWH(left, top, row.width, row.height),
        t - row.at, leaving, () {
      final to = Offset(left, base - _number.baseline);
      final edge = left - 20 + (_number.width + 40) * sweep;
      if (sweep < 1) _outline.paint(canvas, to, _crimson);
      if (sweep > 0) {
        canvas.save();
        canvas.clipRect(
            Rect.fromLTRB(left - 10, top - 10, edge, top + row.height + 10));
        _number.image.paint(canvas, to, _crimson);
        canvas.restore();
      }
      if (sweep > 0 && sweep < 1) {
        canvas.drawRect(
            Rect.fromLTRB(edge - 10, top - 4, edge + 10, base + 4),
            Paint()
              ..shader = ui.Gradient.linear(
                  Offset(edge - 10, 0), Offset(edge + 10, 0), const [
                Color(0x00FFFFFF),
                Color(0xCCFFFFFF),
                Color(0x00FFFFFF)
              ], const [
                0,
                0.5,
                1
              ]));
      }
      other.paint(canvas, left + _number.width + 8, base, _crimson);
    });
  }

  void dispose() {
    _disposeAll([..._rows, ..._blink]);
    _outline.dispose();
  }
}

/// The streak trophy over a brass plate, then a smaller plate under it.
class RecapTrophyPlate {
  RecapTrophyPlate(
      {required String lead,
      required String days,
      required String after,
      required this.board}) {
    final type = RecapType.of(0);
    final support = type.bodyAt(RecapLayout.support);
    _number = RecapInkLine(
        days,
        type.displayAt(days.length > 4
            ? RecapLayout.longNumber
            : RecapLayout.number),
        // Room for a laurel each side.
        maxWidth: _inner - 88);
    _total = int.tryParse(days.replaceAll(',', '')) ?? 0;
    _days = days;
    _rows = [
      ..._wrapped(lead, support, at: _engraved, maxWidth: _inner),
      RecapRow([_number], at: _engraved),
      ..._wrapped(after, support, at: _engraved, maxWidth: _inner),
    ];
    _rank = RecapRow(
        [
          RecapInkLine(board, type.bodyAt(RecapLayout.statement),
              maxWidth: _inner)
        ],
        at: 3.6);
  }

  /// Seconds from the trophy coming forward to the next cue.
  static const double settles = 4.8;

  static const double _engraved = 1.2, _counts = 1.5;

  /// When the count lands and is pressed into the metal.
  static const double press = 2.4;

  late final int _total;
  late final String _days;

  static const double _width = RecapDimens.designWidth * 0.84;
  static const double _pad = 24;
  static const double _inner = _width - _pad * 2;
  static const double _trophy = 130, _smallest = 96, _tightPad = 18;
  static const Color _brown = Color(0xFF3A2208);
  static const Color _brass = Color(0xFFD9AE55);

  final String board;
  late final RecapInkLine _number;
  late final List<RecapRow> _rows;
  late final RecapRow _rank;

  void paint(Canvas canvas, RecapStage stage, double height,
      {required double s,
      required double fallen,
      required Offset from,
      required Offset shell}) {
    if (s < 0) return;
    const centre = RecapDimens.designWidth / 2;
    // The #41 plate ends 24 above his raised hands, which reach the top of
    // his sprite. If short of room the trophy shrinks, then the padding.
    final limit = RecapStage.headTop(height) - 24;
    final words = recapStackHeight(_rows) + _rank.height + RecapLayout.gap;
    final over = _trophy + words + _pad * 4 - (limit - 8);
    final trophy = _trophy - over.clamp(0.0, _trophy - _smallest);
    final pad = over > _trophy - _smallest ? _tightPad : _pad;
    final plateTall = recapStackHeight(_rows) + pad * 2;
    final rankTall = _rank.height + pad * 2;
    final total = trophy + plateTall + RecapLayout.gap + rankTall;
    // Shorter still, the whole group is drawn smaller.
    final fit = min(1.0, (limit - 8) / total);
    final top = fit < 1
        ? 8.0
        : max(8.0, min((_horizon(height) - total) / 2, limit - total));
    final home = Offset(centre, top + trophy * fit / 2);
    final alone = Offset(centre, _horizon(height) / 2);

    final come = Curves.easeOutCubic.transform(recapSpan(s, 0, 0.5));
    final up = Curves.easeInOutCubic.transform(recapSpan(s, 0.8, 1.3));
    final away = Curves.easeInCubic
        .transform(recapSpan(fallen, 0, 0.6));
    final gone = recapSpan(fallen, 0, RecapLayout.leave);

    var at = Offset.lerp(Offset.lerp(from, alone, come)!, home, up)!;
    var side = 64 + (trophy * fit - 64) * come;
    at = Offset.lerp(at, shell, away)!;
    side += (20 - side) * away;
    // Behind everything: full while it is alone, 40% once on the plate.
    _rays(canvas, stage, height, at, side, come * (1 - 0.6 * up) * (1 - gone));

    // The plates, the first sliding out from under the trophy.
    if (up > 0 && gone < 1) {
      canvas.save();
      canvas.translate(
          -RecapDimens.designWidth * Curves.easeInOutCubic.transform(gone), 0);
      canvas.saveLayer(null,
          Paint()..color = RecapColors.opaque.withValues(alpha: 1 - gone));
      canvas.translate(centre, top);
      canvas.scale(fit);
      canvas.translate(-centre, -top);
      final y = top + trophy - (1 - up) * plateTall * 0.6;
      final plate = Rect.fromLTWH(
          (RecapDimens.designWidth - _width) / 2, y, _width, plateTall);
      _sparks(canvas, plate, s);
      _plate(canvas, y, plateTall, up);
      if (s >= 1.2) _engrave(canvas, y + pad, s);
      _glint(canvas, plate.deflate(9), s);
      final drop = Curves.easeOutCubic.transform(recapSpan(s, 3.4, 3.8));
      if (drop > 0) {
        final under =
            top + trophy + plateTall + RecapLayout.gap - (1 - drop) * 24;
        _plate(canvas, under, rankTall, drop);
        _rank.paint(canvas, s, under + pad, _brown);
      }
      canvas.restore();
      canvas.restore();
    }

    if (fallen >= 0.6) return;
    final art = stage.art.items[RecapItem.trophy]!;
    final box = Rect.fromCenter(center: at, width: side, height: side);
    // One bright band across the trophy, kept to its shape, every 2.5s.
    final p = s < 0.5 ? 1.0 : ((s - 0.5) % 2.5) / 0.6;
    if (p >= 1 || fallen > 0) {
      stage.image(canvas, art, box);
    } else {
      canvas.saveLayer(box.inflate(2), Paint());
      stage.image(canvas, art, box);
      final x = box.left - side * 0.5 + side * 2 * p;
      canvas.drawRect(
          box,
          Paint()
            ..blendMode = BlendMode.srcATop
            ..shader = ui.Gradient.linear(
                Offset(x - side * 0.18, box.top),
                Offset(x + side * 0.18, box.top + side * 0.2), const [
              Color(0x00FFFFFF),
              Color(0xDDFFFFFF),
              Color(0x00FFFFFF),
            ], const [
              0,
              0.5,
              1
            ]));
      canvas.restore();
    }
    _twinkles(canvas, at, side, s, come * (1 - gone));
  }

  /// Soft gold rays fanning out, turning very slowly, never over him.
  void _rays(Canvas canvas, RecapStage stage, double height, Offset centre,
      double side, double strength) {
    if (strength <= 0) return;
    final reach = side * 1.15 * min(1.0, strength + 0.6);
    canvas.save();
    canvas.clipRect(Rect.fromLTRB(
        0, 0, RecapDimens.designWidth, RecapStage.headTop(height) - 4));
    final paint = Paint()
      ..shader = ui.Gradient.radial(centre, reach, [
        const Color(0xFFFFE08A).withValues(alpha: 0.7 * strength),
        const Color(0x00FFE08A),
      ]);
    final turn = stage.world.clock * 0.12;
    for (var i = 0; i < 12; i++) {
      final a = turn + i * pi / 6;
      canvas.drawPath(
          Path()
            ..moveTo(centre.dx, centre.dy)
            ..lineTo(centre.dx + cos(a) * reach, centre.dy + sin(a) * reach)
            ..lineTo(centre.dx + cos(a + pi / 13) * reach,
                centre.dy + sin(a + pi / 13) * reach)
            ..close(),
          paint);
    }
    canvas.restore();
  }

  /// Small pixel plus signs, each in its own moment.
  void _twinkles(
      Canvas canvas, Offset centre, double side, double s, double strength) {
    if (strength <= 0 || s < 0.5) return;
    const spots = [
      (-0.62, -0.30, 0.0),
      (0.60, -0.42, 0.45),
      (0.68, 0.08, 0.95),
      (-0.56, 0.18, 1.35),
    ];
    for (final (x, y, offset) in spots) {
      final p = ((s + offset) % 1.8) / 0.7;
      if (p >= 1) continue;
      final paint = Paint()
        ..color =
            const Color(0xFFFFF4C2).withValues(alpha: sin(pi * p) * strength);
      final at = centre + Offset(x * side, y * side);
      canvas.drawRect(Rect.fromCenter(center: at, width: 9, height: 3), paint);
      canvas.drawRect(Rect.fromCenter(center: at, width: 3, height: 9), paint);
    }
  }

  void _plate(Canvas canvas, double top, double tall, double alpha) {
    canvas.save();
    canvas.translate((RecapDimens.designWidth - _width) / 2, top);
    recapFrame(canvas, Size(_width, tall), fill: _brass, alpha: alpha);
    final face = Rect.fromLTWH(9, 9, _width - 18, tall - 18);
    canvas.drawRect(
        face,
        Paint()
          ..shader = ui.Gradient.linear(face.topLeft, face.bottomRight, [
            const Color(0xFFF2D27E).withValues(alpha: alpha),
            _brass.withValues(alpha: alpha),
            const Color(0xFFC6973F).withValues(alpha: alpha),
          ], const [
            0,
            0.5,
            1
          ]));
    canvas.restore();
  }

  /// Gold pixels out from behind the plate's edges.
  void _sparks(Canvas canvas, Rect plate, double s) {
    final p = recapSpan(s, press, press + 0.7);
    if (p <= 0 || p >= 1) return;
    final out = 44 * Curves.easeOutCubic.transform(p);
    final paint = Paint()
      ..color = const Color(0xFFFFD562).withValues(alpha: 1 - p);
    for (var i = 0; i < 28; i++) {
      final a = i * 2 * pi / 28;
      // On the plate's edge, then straight out.
      final dx = cos(a), dy = sin(a);
      final reach = min(plate.width / 2 / max(dx.abs(), 0.001),
          plate.height / 2 / max(dy.abs(), 0.001));
      final at = plate.center +
          Offset(dx, dy) * (reach + out * (0.6 + 0.4 * (i % 3) / 2));
      canvas.drawRect(Rect.fromCenter(center: at, width: 5, height: 5), paint);
    }
  }

  /// One band of light across the metal.
  void _glint(Canvas canvas, Rect face, double s) {
    final p = recapSpan(s, press, press + 0.6);
    if (p <= 0 || p >= 1) return;
    final x = face.left - 80 + (face.width + 160) * p;
    canvas.save();
    canvas.clipRect(face);
    canvas.drawRect(
        face,
        Paint()
          ..blendMode = BlendMode.plus
          ..shader = ui.Gradient.linear(
              Offset(x - 30, face.top), Offset(x + 30, face.top + 30), const [
            Color(0x00FFE9A8),
            Color(0x99FFE9A8),
            Color(0x00FFE9A8),
          ], const [
            0,
            0.5,
            1
          ]));
    canvas.restore();
  }

  /// Fast at first, slowing over the last ten.
  int _counted(double s) {
    final p = recapSpan(s, _counts, press);
    final most = max(0, _total - 10);
    if (p < 0.5) {
      return (most * Curves.easeOutQuad.transform(p / 0.5)).floor();
    }
    return most +
        ((_total - most) * Curves.easeOutCubic.transform((p - 0.5) / 0.5))
            .floor();
  }

  /// The lines, with the number counting up and then pressed in.
  void _engrave(Canvas canvas, double top, double s) {
    var y = top;
    for (final row in _rows) {
      if (!identical(row, _rows.first)) y += row.gap;
      if (identical(row.lines.first, _number)) {
        _stamp(canvas, y, s);
      } else {
        row.paint(canvas, s, y, _brown);
      }
      y += row.height;
    }
  }

  void _stamp(Canvas canvas, double top, double s) {
    if (s < _engraved) return;
    const centre = RecapDimens.designWidth / 2;
    final base = top + _number.ascent;
    final left = centre - _number.width / 2;
    if (s < press) {
      final shown = _counted(s);
      final painter = TextPainter(
          text: TextSpan(
              text: shown >= _total ? _days : '$shown',
              style: _number.style.copyWith(
                  color: _brown.withValues(
                      alpha: recapSpan(s, _engraved, _counts)))),
          textDirection: TextDirection.ltr)
        ..layout();
      painter.paint(
          canvas,
          Offset(
              centre - painter.width / 2,
              base -
                  painter.computeDistanceToActualBaseline(
                      TextBaseline.alphabetic)));
      painter.dispose();
      return;
    }
    final scale = 1.12 -
        0.12 * Curves.easeOutCubic.transform(recapSpan(s, press, press + 0.25));
    final middle = Offset(centre, base - _number.ascent / 2);
    canvas.save();
    canvas.translate(middle.dx, middle.dy);
    canvas.scale(scale);
    canvas.translate(-middle.dx, -middle.dy);
    // The lit lower edge of the cut, then the dark of it.
    _number.paint(canvas, left, base + 1.5, const Color(0xFFFFEFC0));
    _number.paint(canvas, left, base, _brown);
    canvas.restore();
    _laurels(canvas, base, s);
  }

  /// A small laurel each side of the number, grown leaf by leaf.
  void _laurels(Canvas canvas, double base, double s) {
    final paint = Paint()..color = const Color(0xFF6B5210);
    for (final way in const [-1.0, 1.0]) {
      final edge = RecapDimens.designWidth / 2 + way * (_number.width / 2 + 16);
      for (var i = 0; i < 6; i++) {
        final grown = Curves.easeOutCubic.transform(
            recapSpan(s, press + 0.3 + i * 0.12, press + 0.5 + i * 0.12));
        if (grown <= 0) continue;
        final at = Offset(edge + way * 12 * sin(pi * (i + 0.5) / 7),
            base - i * _number.ascent / 6);
        canvas.drawRect(
            Rect.fromCenter(
                center: at + Offset(way * 5, -2),
                width: 9 * grown,
                height: 5 * grown),
            paint);
        canvas.drawRect(
            Rect.fromCenter(
                center: at + const Offset(0, -7),
                width: 5 * grown,
                height: 8 * grown),
            paint);
        canvas.drawRect(Rect.fromCenter(center: at, width: 4, height: 4), paint);
      }
    }
  }

  void dispose() {
    _disposeAll(_rows);
    _rank.dispose();
  }
}
