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

List<RecapRow> _wrapped(String text, TextStyle style,
    {double gap = RecapLayout.gap,
    double at = 0,
    double? until,
    double maxWidth = RecapLayout.wide}) {
  final lines = RecapInkLine.wrap(text, style, maxWidth: maxWidth);
  return [
    for (var i = 0; i < lines.length; i++)
      RecapRow([lines[i]],
          gap: i == 0 ? gap : RecapLayout.gap,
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
    _first = _wrapped(RecapStrings.stepsLead, statement, until: _turn);
    final style = type
        .displayAt(number.length > 4
            ? RecapLayout.longNumber
            : RecapLayout.number)
        .copyWith(fontFeatures: const [ui.FontFeature.tabularFigures()]);
    _number = RecapInkLine(number, style);
    _then = [
      ..._wrapped(RecapStrings.stepsThen, statement, at: thenAt),
      RecapRow([_number], at: rollAt),
      ..._wrapped(RecapStrings.stepsMore, statement, at: rollAt + 1.45),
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

  static const double _turn = 1.7, thenAt = 2.1, rollAt = 2.6;
  static const double rest = 5.6;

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
    final exit = t - leaveAt;
    final horizon = _horizon(height);
    recapStack(canvas, _first, t, (horizon - recapStackHeight(_first)) / 2,
        colour,
        exit: exit);
    var y = (horizon - recapStackHeight(_then)) / 2;
    for (final row in _then) {
      if (!identical(row, _then.first)) y += row.gap;
      if (identical(row.lines.first, _number)) {
        _roll(canvas, t - rollAt, y, colour, exit);
      } else {
        row.paint(canvas, t, y, colour, exit: exit);
      }
      y += row.height;
    }
  }

  /// Each digit spins and settles in turn, from the left.
  void _roll(
      Canvas canvas, double t, double top, Color colour, double leaving) {
    final left = (RecapLayout.screen - _number.width) / 2;
    final base = top + _number.ascent;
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

/// 6 PM: the hour sinks like the sun and rests on the skyline.
class RecapEveningText {
  RecapEveningText(this.hour) {
    final type = RecapType.of(2);
    final statement = type.bodyAt(RecapLayout.statement);
    _lead = RecapRow(
        [RecapInkLine(RecapStrings.movedMost, type.subAt(RecapLayout.support))],
        at: 0.4, until: _ask);
    _hour = RecapInkLine(hour, type.displayAt(RecapLayout.number));
    _ask1 = _wrapped(RecapStrings.afternoonsAsk, statement,
        at: _ask + 0.3, until: _answer);
    _answer1 = _wrapped(RecapStrings.afternoonsAnswer, statement,
        at: _answer + 0.3);
  }

  static const double _ask = 4, _answer = 5.8;

  /// The tallest far building left of the screen, above its foot.
  static const double _skyline = (386 - 30) * RecapDimens.designWidth / 358;

  final String hour;
  late final RecapRow _lead;
  late final RecapInkLine _hour;
  late final List<RecapRow> _ask1, _answer1;

  String get label => '${RecapStrings.movedMost} $hour. '
      '${RecapStrings.afternoonsAsk} ${RecapStrings.afternoonsAnswer}';

  double _rest(double height) =>
      height - _skyline + (_hour.ascent + _hour.descent) * 0.1;

  /// Behind the land: the dusk that carries the cream, and the hour.
  void paintSky(Canvas canvas, double t, double height, double leaveAt) {
    final gone = recapSpan(t - leaveAt, 0, RecapLayout.leave);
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
    final tall = _hour.ascent + _hour.descent;
    final down = Curves.easeInOut.transform(recapSpan(t, 0.8, 3));
    final bottom = 90 + (_rest(height) - 90) * down;
    final seen = recapSpan(t, 0.8, 1.3) * (1 - gone);
    _hour.paint(canvas, RecapLayout.side, bottom - tall + _hour.ascent,
        RecapType.light, seen);
  }

  /// The lines above the hour, each taking the last one's place.
  void paint(Canvas canvas, double t, double height, double leaveAt) {
    final foot =
        _rest(height) - _hour.ascent - _hour.descent - RecapLayout.gap;
    for (final rows in [
      [_lead],
      _ask1,
      _answer1
    ]) {
      recapStack(canvas, rows, t, foot - recapStackHeight(rows),
          RecapType.light,
          left: RecapLayout.side, exit: t - leaveAt);
    }
  }

  void dispose() {
    _disposeAll([_lead, ..._ask1, ..._answer1]);
    _hour.dispose();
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
      ..._wrapped(RecapStrings.boltFit(steps), statement,
          at: at + 3 * RecapLayout.stagger),
      ..._wrapped(RecapStrings.boltBlink, type.bodyAt(RecapLayout.support),
          gap: RecapLayout.punch, at: at + 2),
    ];
  }

  static const Color _navy = Color(0xFF14235C);

  final String days;

  /// When the label comes in.
  final double at;
  late final List<RecapRow> _rows;
  late final RecapInkLine _number;
  late final RecapTextImage _outline;

  String get label => [
        for (final row in _rows)
          for (final line in row.lines) line.text
      ].join(' ');

  double _top(double height) =>
      (_horizon(height) - recapStackHeight(_rows)) / 2;

  /// Where the bolt hangs, clear of the short lines beside it.
  Offset bolt(double height) =>
      Offset(RecapDimens.designWidth - 76, _top(height) + 44);

  void paint(Canvas canvas, double t, double height, double leaveAt) {
    final exit = t - leaveAt;
    var y = _top(height);
    for (final row in _rows) {
      if (!identical(row, _rows.first)) y += row.gap;
      if (identical(row.lines.first, _number)) {
        _days(canvas, row, t, y, exit);
      } else {
        row.paint(canvas, t, y, _navy, left: RecapLayout.side, exit: exit);
      }
      y += row.height;
    }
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
      if (sweep < 1) _outline.paint(canvas, to, _navy);
      if (sweep > 0) {
        canvas.save();
        canvas.clipRect(
            Rect.fromLTRB(left - 10, top - 10, edge, top + row.height + 10));
        _number.image.paint(canvas, to, _navy);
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
      other.paint(canvas, left + _number.width + 8, base, _navy);
    });
  }

  void dispose() {
    _disposeAll(_rows);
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
        maxWidth: _inner);
    _rows = [
      ..._wrapped(lead, support, at: 1.3, maxWidth: _inner),
      RecapRow([_number], at: 1.8),
      ..._wrapped(after, support, at: 2.9, maxWidth: _inner),
    ];
    _rank = RecapRow(
        [
          RecapInkLine(board, type.bodyAt(RecapLayout.statement),
              maxWidth: _inner)
        ],
        at: 4.6);
  }

  /// Seconds from the trophy coming forward to the next cue.
  static const double settles = 5.9;

  static const double _width = RecapDimens.designWidth * 0.84;
  static const double _pad = 24;
  static const double _inner = _width - _pad * 2;
  static const double _trophy = 130;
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
    final plateTall = recapStackHeight(_rows) + _pad * 2;
    final rankTall = _rank.height + _pad * 2;
    final total = _trophy + plateTall + RecapLayout.gap + rankTall;
    final top = max(8.0, (_horizon(height) - total) / 2);
    final home = Offset(centre, top + _trophy / 2);
    final alone = Offset(centre, _horizon(height) / 2);

    final come = Curves.easeOutCubic.transform(recapSpan(s, 0, 0.5));
    final up = Curves.easeInOutCubic.transform(recapSpan(s, 0.8, 1.3));
    final away = Curves.easeInCubic
        .transform(recapSpan(fallen, 0, 0.6));
    final gone = recapSpan(fallen, 0, RecapLayout.leave);

    // The plates, the first sliding out from under the trophy.
    if (up > 0 && gone < 1) {
      canvas.save();
      canvas.translate(0, -16 * gone);
      canvas.saveLayer(null,
          Paint()..color = RecapColors.opaque.withValues(alpha: 1 - gone));
      final y = top + _trophy - (1 - up) * plateTall * 0.6;
      _plate(canvas, y, plateTall, up);
      if (s >= 1.2) _engrave(canvas, y + _pad, s);
      final drop = Curves.easeOutCubic.transform(recapSpan(s, 4.4, 4.9));
      if (drop > 0) {
        final under =
            top + _trophy + plateTall + RecapLayout.gap - (1 - drop) * 24;
        _plate(canvas, under, rankTall, drop);
        _rank.paint(canvas, s, under + _pad, _brown);
      }
      canvas.restore();
      canvas.restore();
    }

    var at = Offset.lerp(Offset.lerp(from, alone, come)!, home, up)!;
    var side = 64 + (_trophy - 64) * come;
    at = Offset.lerp(at, shell, away)!;
    side += (20 - side) * away;
    if (fallen >= 0.6) return;
    stage.image(canvas, stage.art.items[RecapItem.trophy]!,
        Rect.fromCenter(center: at, width: side, height: side));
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

  /// The lines, with the number cut in from left to right.
  void _engrave(Canvas canvas, double top, double s) {
    var y = top;
    for (final row in _rows) {
      if (!identical(row, _rows.first)) y += row.gap;
      if (identical(row.lines.first, _number)) {
        final cut = recapSpan(s, row.at, row.at + 1);
        final left = (RecapDimens.designWidth - _number.width) / 2;
        final base = y + _number.ascent;
        if (cut > 0) {
          canvas.save();
          canvas.clipRect(Rect.fromLTWH(
              left - 8, y - 8, (_number.width + 16) * cut, row.height + 16));
          // The lit lower edge of the cut, then the dark of it.
          _number.paint(canvas, left, base + 1.5, const Color(0xFFFFEFC0));
          _number.paint(canvas, left, base, _brown);
          canvas.restore();
        }
      } else {
        row.paint(canvas, s, y, _brown);
      }
      y += row.height;
    }
  }

  void dispose() {
    _disposeAll(_rows);
    _rank.dispose();
  }
}
