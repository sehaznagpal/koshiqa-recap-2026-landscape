import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/constants/recap_strings.dart';
import 'package:koshiqa/recap/constants/recap_timings.dart';
import 'package:koshiqa/recap/constants/recap_type.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/art/recap_stage.dart';
import 'package:koshiqa/recap/presentation/motion/recap_ink_line.dart';
import 'package:koshiqa/recap/presentation/motion/recap_text_image.dart';
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_script.dart';

double _contrast(Color a, Color b) {
  final x = a.computeLuminance(), y = b.computeLuminance();
  return (max(x, y) + 0.05) / (min(x, y) + 0.05);
}

/// Three inks that read on [sky] and differ from each other.
class RecapInks {
  factory RecapInks(Color sky, RecapType type) {
    final light =
        _contrast(type.dark, sky) >= _contrast(RecapType.light, sky);
    final lead = light ? type.dark : RecapType.light;
    // Heroes are always large, so 3:1 is enough for them.
    Color first(List<Color> from, Color but, double least) => from.firstWhere(
        (c) => c != but && _contrast(c, sky) >= least,
        orElse: () => lead);
    // Chapter 1 is navy, crimson and cream only.
    final opening = identical(type, RecapType.of(0));
    final hero = first(
        opening
            ? const [Color(0xFFA3123A)]
            : light
                ? const [Color(0xFFA3123A), Color(0xFF14235C)]
                : const [Color(0xFFFFD562), Color(0xFFFFC09A)],
        lead,
        3);
    final second = first(
        opening
            ? const []
            : light
                ? const [Color(0xFF1E5B2A), Color(0xFFA3123A)]
                : const [
                    Color(0xFFFFC09A),
                    Color(0xFFBDF0C4),
                    Color(0xFFFFD562)
                  ],
        hero,
        4.5);
    return RecapInks._(lead, hero, second);
  }

  const RecapInks._(this.lead, this.hero, this.second);
  final Color lead, hero, second;

  /// What reads on a solid block of [fill].
  static Color on(Color fill) {
    const navy = Color(0xFF14235C);
    return _contrast(RecapType.light, fill) >= _contrast(navy, fill)
        ? RecapType.light
        : navy;
  }
}

/// One way of setting a stat. Every screen has a lead, a hero and a
/// punchline, told apart by size, colour and treatment.
abstract class RecapTextLayout {
  RecapTextLayout._(this.stat, this.stage, int chapter, double textScale)
      : type = RecapType.of(chapter),
        scale = textScale.clamp(0.9, 1.15);

  factory RecapTextLayout(
          RecapStat stat, RecapStage stage, int chapter, double textScale) =>
      // Contests has one centred, block-free setting of its own.
      chapter == 1
          ? _Contest(stat, stage, chapter, textScale)
          : switch (stat.layout) {
        RecapStatLayout.thought => _Thought(stat, stage, chapter, textScale),
        RecapStatLayout.highlight =>
          _Highlight(stat, stage, chapter, textScale),
        RecapStatLayout.lockup => _Lockup(stat, stage, chapter, textScale),
        RecapStatLayout.scene => _InScene(stat, stage, chapter, textScale),
        RecapStatLayout.count => _Count(stat, stage, chapter, textScale),
      };

  final RecapStat stat;
  final RecapStage stage;
  final RecapType type;
  final double scale;

  static const double _left = RecapLayout.side;
  static const double _wide = RecapLayout.wide;
  static const double _screen = RecapLayout.screen;
  static const double _gap = RecapLayout.gap;
  static const double _punch = RecapLayout.punch;

  final Map<String, List<RecapInkLine>> _cache = {};

  /// Draws [t] seconds into the block, [exit] seconds after it began to
  /// leave.
  void paint(Canvas canvas, double t, double height, double exit, RecapInks ink);

  /// Whatever stands behind the land.
  void paintBehind(
      Canvas canvas, double t, double height, double exit, RecapInks ink) {}

  // Faces.

  TextStyle get _kicker => type
      .bodyAt(RecapLayout.kicker * scale)
      .copyWith(letterSpacing: RecapLayout.kicker * 0.1);
  TextStyle get _statement => type.subAt(RecapLayout.statement * scale);
  TextStyle get _punchline => type.bodyAt(RecapLayout.punchline * scale);
  /// Never above 70, or 56 past four characters.
  TextStyle _numberStyle(String shown) => type.displayAt(
      shown.length > 4 ? RecapLayout.longNumber : RecapLayout.number);

  List<RecapInkLine> _lines(String text, TextStyle style,
          [double maxWidth = _wide]) =>
      _cache['$text|${style.fontSize}|${style.fontFamily}|${style.fontWeight}|$maxWidth'] ??=
          RecapInkLine.wrap(text, style, maxWidth: maxWidth);

  /// [text] on one line, shrunk if it must be.
  RecapInkLine _line(String text, TextStyle style, [double? maxWidth]) =>
      (_cache['one|$text|${style.fontSize}|${style.fontFamily}|'
          '${style.fontWeight}|$maxWidth'] ??= [
        RecapInkLine(text, style,
            maxWidth: maxWidth ?? RecapTextLayout._wide)
      ])
          .first;

  /// How long it takes to go once tapped.
  double get leaves => stat.tight ? RecapLayout.exit : RecapLayout.leave;

  List<RecapInkLine> _upper(String text) =>
      _lines(text.toUpperCase(), _kicker);

  static double _tall(List<RecapInkLine> lines) => lines.isEmpty
      ? 0
      : lines.fold(-_gap, (h, l) => h + l.ascent + l.descent + _gap);

  static double _across(List<RecapInkLine> lines) =>
      lines.fold(0, (w, l) => max(w, l.width));

  /// Where a block [tall] starts: centred between the top of the screen and
  /// the horizon, and clear of him and any board beside him.
  double _topFor(double height, double tall) {
    final horizon = RecapStage.feet(height) - RecapDimens.pathAboveFeet;
    return max(
        8, min((horizon - tall) / 2, RecapStage.headTop(height) - 12 - tall));
  }

  /// [_topFor], lifted so the last line clears the skyline behind it.
  double _openSky(double height, double tall) => max(
      8, min(_topFor(height, tall), RecapStage.feet(height) - _skyline - tall));

  /// How far above his feet the tallest tree or minaret reaches, and 16 more.
  static const double _skyline = 260;

  /// [align] is -1 left, 0 centred, 1 right.
  static double _x(double width, int align) => switch (align) {
        -1 => _left,
        1 => _screen - _left - width,
        _ => (_screen - width) / 2,
      };

  /// Lines rising in at [at] and, if set, leaving at [until].
  void _draw(Canvas canvas, List<RecapInkLine> lines, double t, double top,
      Color colour, double exit,
      {required double at, double? until, int align = 0, double? left}) {
    var y = top;
    for (var i = 0; i < lines.length; i++) {
      final row = RecapRow([lines[i]],
          at: at + i * RecapLayout.stagger, until: until);
      row.paint(canvas, t, y, colour,
          left: left ?? _x(lines[i].width, align), exit: exit);
      y += lines[i].ascent + lines[i].descent + _gap;
    }
  }

  static double _stripTall(List<RecapInkLine> lines) => _tall(lines) + 16;

  /// Lines on a solid block, the two arriving as one.
  void _strip(Canvas canvas, List<RecapInkLine> lines, double t, double top,
      Color fill, double exit,
      {required double at, int align = 0, double tilt = 0}) {
    final width = _across(lines) + 24, tall = _stripTall(lines);
    final area =
        Rect.fromLTWH(_x(width, align), top, width, tall);
    recapRise(canvas, area, t - at, exit, () {
      canvas.save();
      canvas.translate(area.center.dx, area.center.dy);
      canvas.rotate(tilt);
      canvas.translate(-area.center.dx, -area.center.dy);
      canvas.drawRect(area, Paint()..color = fill);
      var y = top + 8;
      for (final line in lines) {
        line.paint(canvas, area.left + (width - line.width) / 2,
            y + line.ascent, RecapInks.on(fill));
        y += line.ascent + line.descent + _gap;
      }
      canvas.restore();
    });
  }

  /// A phrase on a block: it rises, then the block passes and turns its ink.
  void _block(Canvas canvas, RecapInkLine line, Rect block, double t,
      double at, double exit, Color before, Color fill,
      {double pad = 6}) {
    final sweep =
        Curves.easeInOut.transform(recapSpan(t, at + 0.35, at + 0.85));
    recapRise(canvas, block, t - at, exit, () {
      final edge = block.left + block.width * sweep;
      final base = block.top + pad + line.ascent;
      canvas.save();
      canvas.clipRect(
          Rect.fromLTRB(edge, block.top - 8, _screen, block.bottom + 8));
      line.paint(canvas, block.left + 10, base, before);
      canvas.restore();
      if (sweep <= 0) return;
      final passed = Rect.fromLTRB(block.left, block.top, edge, block.bottom);
      canvas.drawRect(passed, Paint()..color = fill);
      canvas.save();
      canvas.clipRect(passed);
      line.paint(canvas, block.left + 10, base, RecapInks.on(fill));
      canvas.restore();
    });
  }

  static const double _pillTall = 30;

  /// A small detail in a tilted pill.
  void _pill(Canvas canvas, String text, double t, double top, Color fill,
      double exit,
      {required double at, int align = 0, double? left}) {
    final line = _lines(text, type.bodyAt(RecapLayout.kicker * scale)).first;
    final area = Rect.fromLTWH(left ?? _x(line.width + 28, align), top,
        line.width + 28, _pillTall);
    recapRise(canvas, area, t - at, exit, () {
      canvas.save();
      canvas.translate(area.center.dx, area.center.dy);
      canvas.rotate(-0.07);
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromCenter(
                  center: Offset.zero, width: area.width, height: _pillTall),
              const Radius.circular(_pillTall / 2)),
          Paint()..color = fill);
      line.paint(canvas, -line.width / 2,
          (line.ascent - line.descent) / 2, RecapInks.on(fill));
      canvas.restore();
    });
  }

  /// A changing number, centred on [cx] with its baseline at [base].
  void _digits(Canvas canvas, String text, TextStyle style, double cx,
      double base, Color colour) {
    final painter = TextPainter(
        text: TextSpan(text: text, style: style.copyWith(color: colour)),
        textDirection: TextDirection.ltr)
      ..layout();
    painter.paint(
        canvas,
        Offset(
            cx - painter.width / 2,
            base -
                painter.computeDistanceToActualBaseline(
                    TextBaseline.alphabetic)));
    painter.dispose();
  }

  /// How far the number has got, 0 to 1, and what it shows.
  (double, String) _value(double t) {
    final target = double.tryParse(stat.number!.replaceAll(',', ''));
    if (target == null) return (1, stat.number!);
    final from = (stat.from ?? 0).toDouble();
    double p;
    if (stat.ticks.isNotEmpty) {
      p = stat.ticks.where((at) => t >= at).length / stat.ticks.length;
    } else if (stat.swapAt case final swap?) {
      p = Curves.easeInOut.transform(recapSpan(t, swap, swap + 1.2));
    } else if (stat.countFor case final length?) {
      p = Curves.easeOutCubic
          .transform(recapSpan(t, stat.numberAt, stat.numberAt + length));
    } else {
      p = 1;
    }
    if (p >= 1) return (1, stat.number!);
    final value = from + (target - from) * p;
    final places = stat.number!.contains('.')
        ? stat.number!.length - stat.number!.indexOf('.') - 1
        : 0;
    return (p, value.toStringAsFixed(places));
  }

  void dispose() {
    for (final lines in _cache.values) {
      for (final line in lines) {
        line.dispose();
      }
    }
    _cache.clear();
  }
}

/// A. One phrase at a time, each leaving before the next.
class _Thought extends RecapTextLayout {
  _Thought(super.stat, super.stage, super.chapter, super.textScale)
      : super._();

  @override
  void paint(
      Canvas canvas, double t, double height, double exit, RecapInks ink) {
    final hero = type
        .displayAt((stat.small
                ? RecapLayout.punchline
                : RecapLayout.statement) *
            scale)
        .copyWith(
            fontWeight: FontWeight.w200,
            fontVariations: const [FontVariation('wght', 200)],
            letterSpacing: stat.small ? 3 : 0);
    final phrases = [
      if (stat.lead.isNotEmpty) (0, _upper(stat.lead), stat.leadAt),
      if (stat.big case final big?) (1, _lines(big, hero), stat.numberAt),
      if (stat.closing case final closing?)
        (2, _lines(closing, _punchline), stat.closingAt),
    ];
    for (var i = 0; i < phrases.length; i++) {
      final (role, lines, at) = phrases[i];
      final until = i + 1 < phrases.length
          ? phrases[i + 1].$3 - RecapLayout.leave
          : null;
      final tall = RecapTextLayout._tall(lines);
      final top = _topFor(height, tall);
      final colour = [ink.lead, ink.hero, ink.second][role];
      _draw(canvas, lines, t, top, colour, exit, at: at, until: until);
      if (role == 2) {
        // The punchline is underlined.
        final grown = Curves.easeOutCubic
            .transform(recapSpan(t, at + 0.3, at + 0.7));
        final gone = recapSpan(exit, 0, RecapLayout.leave);
        canvas.drawRect(
            Rect.fromCenter(
                center: Offset(RecapTextLayout._screen / 2, top + tall + 14),
                width: 56 * grown,
                height: 4),
            Paint()..color = colour.withValues(alpha: 1 - gone));
      }
    }
  }
}

/// B. A sentence down the left, a block sweeping in behind its key phrase.
class _Highlight extends RecapTextLayout {
  _Highlight(super.stat, super.stage, super.chapter, super.textScale)
      : super._() {
    _labels = [
      for (final place in stat.medals)
        RecapTextImage(place, type.bodyAt(RecapLayout.kicker)),
    ];
  }

  late final List<RecapTextImage> _labels;

  static const double _medalWide = 56;
  static const double _medalTall = _medalWide * 54 / 40;

  String _key(double t) {
    if (stat.big case final big?) return big;
    // The team grows with each window.
    final passed = stat.ticks.where((at) => t >= at).length;
    return RecapStrings.team((stat.from ?? 1) + passed);
  }

  @override
  void paint(
      Canvas canvas, double t, double height, double exit, RecapInks ink) {
    if (stat.tight) return _group(canvas, t, height, exit, ink);
    const left = RecapTextLayout._left;
    const gap = RecapTextLayout._gap;
    final lead = _upper(stat.lead);
    final key = _lines(_key(t), _statement, RecapTextLayout._wide - 20);
    final punch = stat.closing == null
        ? const <RecapInkLine>[]
        : _lines(stat.closing!, _punchline, RecapTextLayout._wide - 18);
    final leadTall = RecapTextLayout._tall(lead);
    final keyTall = key.fold(
        -gap, (double h, l) => h + l.ascent + l.descent + 12 + gap);
    final medalsTall = _labels.isEmpty ? 0.0 : _medalTall + 40;
    final punchTall = punch.isEmpty
        ? 0.0
        : RecapTextLayout._punch +
            RecapTextLayout._tall(punch) +
            (stat.pill == null ? 0 : gap + RecapTextLayout._pillTall);
    var y = _topFor(height, leadTall + gap + keyTall + medalsTall + punchTall);

    _draw(canvas, lead, t, y, ink.lead, exit, at: stat.leadAt, align: -1);
    y += leadTall + gap;

    // The phrase rises, then the block passes and turns its ink.
    for (final line in key) {
      final block = Rect.fromLTWH(
          left, y, line.width + 20, line.ascent + line.descent + 12);
      _block(canvas, line, block, t, stat.numberAt, exit, ink.lead, ink.hero);
      y = block.bottom + gap;
    }
    y -= gap;

    if (_labels.isNotEmpty) {
      _medals(canvas, t, y + 16, exit, ink.lead);
      y += medalsTall;
    }
    if (punch.isEmpty) return;
    y += RecapTextLayout._punch;

    final closingAt = stat.closingAt;
    var line = y;
    for (final row in punch) {
      RecapRow([row], at: closingAt)
          .paint(canvas, t, line, ink.second, left: left + 18, exit: exit);
      line += row.ascent + row.descent + gap;
    }
    // A bar down the side of the punchline.
    final grown = recapSpan(t, stat.closingAt, stat.closingAt + 0.4);
    canvas.drawRect(
        Rect.fromLTWH(left, y, 5, RecapTextLayout._tall(punch) * grown),
        Paint()
          ..color = ink.second.withValues(
              alpha: 1 - recapSpan(exit, 0, RecapLayout.leave)));
    if (stat.pill case final pill?) {
      _pill(canvas, pill, t, line, ink.hero, exit,
          at: closingAt + 0.25, align: -1);
    }
  }

  /// A small tight group: a line, its number on a block, three excuses
  /// slamming down and the answer to them.
  void _group(
      Canvas canvas, double t, double height, double exit, RecapInks ink) {
    const screen = RecapTextLayout._screen;
    const between = 14.0, side = 10.0, edge = 8.0, space = 6.0;
    const navy = Color(0xFF14235C), crimson = Color(0xFFA3123A);
    final lead = _line(stat.lead, _statement);
    final key = _line(stat.big!, _statement, RecapTextLayout._wide - side * 2);
    final words = [
      for (final word in stat.closing!.split(' ')) _line(word, type.bodyAt(16))
    ];
    final answer = _line(stat.unit!, type.bodyAt(20));
    final row = words.fold(-space, (w, l) => w + l.width + space);
    final blockWide = key.width + side * 2;
    final blockTall = key.ascent + key.descent + edge * 2;
    final left =
        (screen - [blockWide, lead.width, row, answer.width].reduce(max)) / 2;
    final top = _openSky(
        height,
        lead.optical +
            between +
            blockTall +
            between +
            words.first.optical +
            between +
            answer.optical);
    final block = Rect.fromLTWH(
        left, top + lead.optical + between, blockWide, blockTall);
    final rowBase = block.bottom + between + words.first.optical;
    final base = rowBase + between + answer.optical;
    final out = max(0.0, exit);
    // One after another, off to the left.
    double gone(int i) => Curves.easeInOutCubic
        .transform(recapSpan(out, i * 0.05, i * 0.05 + 0.35));
    void leaving(RecapInkLine line, double x, double y, Color colour, int i,
            [double alpha = 1]) =>
        line.paint(canvas, x - screen * gone(i), y, colour,
            alpha * (1 - gone(i)));

    if (out <= 0) {
      RecapRow([lead], at: stat.leadAt, optical: true)
          .paint(canvas, t, top, ink.lead, left: left);
      _block(canvas, key, block, t, stat.numberAt, -1, ink.lead, ink.hero,
          pad: edge);
    } else {
      leaving(lead, left, top + lead.optical, ink.lead, 0);
      // Squeezed to a thin line, which then shoots off to the left.
      final squeeze = Curves.easeInOutCubic.transform(recapSpan(out, 0, 0.25));
      final shoot = Curves.easeInOutCubic
          .transform(recapSpan(out, 0.25, RecapLayout.exit));
      final tall = 1 - (1 - 3 / blockTall) * squeeze;
      canvas.save();
      canvas.translate(
          -(left + blockWide) * shoot, block.center.dy * (1 - tall));
      canvas.scale(1, tall);
      canvas.drawRect(block, Paint()..color = ink.hero);
      key.paint(canvas, left + side, block.top + edge + key.ascent,
          RecapInks.on(ink.hero), 1 - squeeze);
      canvas.restore();
    }

    var x = left;
    for (var i = 0; i < words.length; i++) {
      final word = words[i];
      final since = t - stat.closingAt - i * 0.35;
      final in_ = Curves.easeInOutCubic.transform(recapSpan(since, 0, 0.18));
      if (in_ > 0) {
        final centre = Offset(x + word.width / 2, rowBase - word.optical / 2);
        canvas.save();
        canvas.translate(centre.dx - screen * gone(i + 1), centre.dy);
        canvas.scale(1.35 - 0.35 * in_);
        word.paint(canvas, -word.width / 2, word.optical / 2, navy,
            in_ * (1 - gone(i + 1)));
        canvas.restore();
      }
      x += word.width + space;
    }

    // Half a second after the last has landed.
    final since = t - stat.closingAt - (words.length - 1) * 0.35 - 0.68;
    final up = Curves.easeInOutCubic.transform(recapSpan(since, 0, 0.4));
    if (up <= 0) return;
    final sky = stage.world.theme.sky[1];
    leaving(answer, left, base + 10 * (1 - up),
        _contrast(crimson, sky) >= 4.5 ? crimson : navy, 4, up);
  }

  /// The medals, swinging in from their ribbons.
  void _medals(
      Canvas canvas, double t, double top, double exit, Color colour) {
    for (var i = 0; i < _labels.length; i++) {
      final s = t - stat.medalsAt - i * 0.35;
      if (s < 0) continue;
      final x = RecapTextLayout._left + 50 + i * 120.0;
      final alpha =
          recapSpan(s, 0, 0.25) * (1 - recapSpan(exit, 0, RecapLayout.leave));
      canvas.save();
      canvas.translate(x, top);
      canvas.rotate((i.isEven ? 1 : -1) * 0.9 * exp(-s * 2.2) * cos(s * 7));
      stage.image(
          canvas,
          stage.art.items[RecapItem.medal]!,
          const Rect.fromLTWH(-_medalWide / 2, 0, _medalWide, _medalTall),
          alpha);
      canvas.restore();
      final label = _labels[i];
      label.paint(canvas,
          Offset(x - label.width / 2, top + _medalTall + 6), colour, alpha);
    }
  }

  @override
  void dispose() {
    for (final label in _labels) {
      label.dispose();
    }
    super.dispose();
  }
}

/// C. A big tight stack, lines taking sides, the number outlined then filled.
class _Lockup extends RecapTextLayout {
  _Lockup(super.stat, super.stage, super.chapter, super.textScale) : super._() {
    _number = RecapInkLine(stat.number!, _numberStyle(stat.number!));
    _outline = RecapTextImage(
        stat.number!,
        _number.style.copyWith(
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.8
              ..color = RecapColors.opaque),
        pad: true);
  }

  late final RecapInkLine _number;
  late final RecapTextImage _outline;

  @override
  void paint(
      Canvas canvas, double t, double height, double exit, RecapInks ink) {
    if (stat.tight) return _tight(canvas, t, height, exit, ink);
    const gap = RecapTextLayout._gap;
    final lead = _lines(stat.lead, _statement);
    final unit = stat.unit == null
        ? const <RecapInkLine>[]
        : _lines(stat.unit!, stat.closing == null ? _punchline : _statement);
    final punch = stat.closing == null
        ? const <RecapInkLine>[]
        : _lines(stat.closing!, _punchline, RecapTextLayout._wide - 24);
    // Without a punchline of its own, the unit stands on the block.
    final blockUnit = punch.isEmpty;
    final numberTall = _number.ascent + _number.descent;
    final total = RecapTextLayout._tall(lead) +
        (stat.pill == null ? 0 : gap + RecapTextLayout._pillTall) +
        gap +
        numberTall +
        (unit.isEmpty
            ? 0
            : gap +
                (blockUnit
                    ? RecapTextLayout._stripTall(unit)
                    : RecapTextLayout._tall(unit))) +
        (punch.isEmpty
            ? 0
            : RecapTextLayout._punch + RecapTextLayout._stripTall(punch));
    var y = _topFor(height, total);
    var side = stat.mirror ? 1 : -1;

    for (var i = 0; i < lead.length; i++) {
      _draw(canvas, [lead[i]], t, y, ink.lead, exit,
          at: stat.leadAt + i * 0.15, align: side);
      y += lead[i].ascent + lead[i].descent + gap;
      side = -side;
    }
    if (stat.pill case final pill?) {
      _pill(canvas, pill, t, y, ink.second, exit,
          at: stat.leadAt + 0.4, align: side);
      y += RecapTextLayout._pillTall + gap;
    }

    _paintNumber(canvas, t, y, exit, ink.hero);
    y += numberTall;

    if (unit.isNotEmpty) {
      y += gap;
      if (blockUnit) {
        _strip(canvas, unit, t, y, ink.second, exit,
            at: stat.numberAt + 0.5, align: side);
        y += RecapTextLayout._stripTall(unit);
      } else {
        _draw(canvas, unit, t, y, ink.lead, exit,
            at: stat.numberAt + 0.5, align: side);
        y += RecapTextLayout._tall(unit);
      }
    }
    if (punch.isNotEmpty) {
      _strip(canvas, punch, t, y + RecapTextLayout._punch, ink.lead, exit,
          at: stat.closingAt);
    }
  }

  /// One close group on a shared left edge, centred on screen, with a sticker
  /// on the question's corner and the last line opening out of its brackets.
  void _tight(
      Canvas canvas, double t, double height, double exit, RecapInks ink) {
    const beside = 10.0, pillTall = 30.0, tilt = 0.1;
    const screen = RecapTextLayout._screen;
    const crimson = Color(0xFFA3123A);
    final lead = _lines(stat.lead, _statement).first;
    final unit = _lines(stat.unit!, _statement).first;
    final pill =
        _lines(stat.pill!, type.bodyAt(RecapLayout.kicker * scale)).first;
    final pillWide = pill.width + 28;
    final row = _number.width + beside + unit.width;
    final left = (screen - max(lead.width, row)) / 2;
    final bracket = type.aside.copyWith(
        fontSize: 20,
        fontWeight: FontWeight.w500,
        fontVariations: const [FontVariation('wght', 500)]);
    final open = _line('(', bracket);
    final shut = _line(')', bracket);
    final wide = max(lead.width, row);
    final words = _line(
        stat.closing!, type.aside, wide - open.width - shut.width - 8);
    // How far the sticker stands above the question.
    final over = pillTall + pillWide * tilt - 1;
    var y = _openSky(
            height,
            over +
                lead.optical +
                18 +
                _number.optical +
                16 +
                words.optical) +
        over;

    // On the way out the brackets close, then everything leaves to the left.
    final out = max(0.0, exit);
    final away = Curves.easeInOutCubic
        .transform(recapSpan(out, 0.25, RecapLayout.exit));
    final gone = 1 - away;
    canvas.save();
    canvas.translate(-screen * away, 0);

    RecapRow([lead], at: stat.leadAt, optical: true)
        .paint(canvas, t, y, ink.lead, left: left);
    // Slapped on last, its low corner just over the top of the question mark.
    final since = t - stat.leadAt - 0.6;
    if (since > 0) {
      final alpha = recapSpan(since, 0, 0.08) * gone;
      final slap = 1 +
          0.35 *
              (1 - Curves.easeOutCubic.transform(recapSpan(since, 0, 0.18)));
      final x = min(left + lead.width - 8,
          screen - RecapTextLayout._left - pillWide + 8);
      final area = Rect.fromLTWH(-8, -pillTall, pillWide, pillTall);
      canvas.save();
      canvas.translate(x, y + 1);
      canvas.rotate(-tilt);
      canvas.translate(area.center.dx, area.center.dy);
      canvas.scale(slap);
      canvas.translate(-area.center.dx, -area.center.dy);
      canvas.drawRRect(
          RRect.fromRectAndRadius(area, const Radius.circular(pillTall / 2)),
          Paint()..color = ink.lead.withValues(alpha: alpha));
      pill.paint(canvas, area.center.dx - pill.width / 2,
          area.center.dy + pill.optical / 2, RecapInks.on(ink.lead), alpha);
      canvas.restore();
    }
    y += lead.optical + 18;

    final base = y + _number.optical;
    final unitLeft = left + _number.width + beside;
    _paintNumber(canvas, t, base - _number.ascent, -1, ink.hero, left);
    RecapRow([unit], at: stat.numberAt + 0.5, optical: true)
        .paint(canvas, t, base - unit.optical, ink.lead, left: unitLeft);

    // "()" at the centre, opening both ways over the words.
    final shown = recapSpan(t, stat.closingAt, stat.closingAt + 0.2) * gone;
    if (shown > 0) {
      final apart = Curves.easeInOutCubic.transform(
              recapSpan(t, stat.closingAt + 0.1, stat.closingAt + 0.8)) *
          (1 - Curves.easeInOutCubic.transform(recapSpan(out, 0, 0.25)));
      const mid = screen / 2;
      final half = (wide / 2 - open.width) * apart;
      final line = base + 16 + words.optical;
      open.paint(canvas, mid - half - open.width, line, crimson, shown);
      shut.paint(canvas, mid + half, line, crimson, shown);
      canvas.save();
      canvas.clipRect(
          Rect.fromLTRB(mid - half, line - 40, mid + half, line + 16));
      words.paint(canvas, mid - words.width / 2, line, ink.lead, shown);
      canvas.restore();
    }
    canvas.restore();
  }

  void _paintNumber(Canvas canvas, double t, double top, double exit,
      Color colour, [double? at]) {
    final left = at ?? (RecapTextLayout._screen - _number.width) / 2;
    final base = top + _number.ascent;
    final tall = _number.ascent + _number.descent;
    final area = Rect.fromLTWH(left, top, _number.width, tall);
    final to = Offset(left, base - _number.baseline);
    if (stat.grows) {
      final grown = Curves.easeOutCubic
          .transform(recapSpan(t, stat.numberAt, stat.numberAt + 1.4));
      final alpha = 1 - recapSpan(exit, 0, RecapLayout.leave);
      if (grown <= 0) return;
      canvas.save();
      canvas.translate(0, base);
      canvas.scale(1, grown);
      canvas.translate(0, -base);
      _number.image.paint(canvas, to, colour, alpha);
      canvas.restore();
      return;
    }
    final fill = Curves.easeInOut
        .transform(recapSpan(t, stat.numberAt + 0.5, stat.numberAt + 1.2));
    recapRise(canvas, area, t - stat.numberAt, exit, () {
      if (fill < 1) _outline.paint(canvas, to, colour);
      if (fill <= 0) return;
      canvas.save();
      canvas.clipRect(Rect.fromLTRB(area.left - 10, area.top - 10,
          area.left + area.width * fill + 10 * fill, area.bottom + 10));
      _number.image.paint(canvas, to, colour);
      canvas.restore();
    });
  }

  @override
  void dispose() {
    _number.dispose();
    _outline.dispose();
    super.dispose();
  }
}

/// D. The number is part of the world, rising from behind the land, with its
/// words clear of it.
class _InScene extends RecapTextLayout {
  _InScene(super.stat, super.stage, super.chapter, super.textScale) : super._();

  RecapInkLine get _number =>
      _lines(stat.number!, _numberStyle(stat.number!)).first;

  /// The tops of the lead, the number and the unit, all above his head.
  (double, double, double) _tops(double height) {
    const gap = RecapTextLayout._gap;
    final lead = RecapTextLayout._tall(_upper(stat.lead));
    final number = _number.ascent + _number.descent;
    final unit =
        RecapTextLayout._stripTall(_lines(stat.unit ?? stat.closing!, _punchline));
    // He stands small on the hilltop, 200 above the foot of the screen.
    final head = height - 200 - RecapDimens.torty.height * 0.65;
    final total = lead + gap + number + gap + unit;
    final top = max(8.0, min((head - total) / 2, head - 12 - total));
    return (top, top + lead + gap, top + lead + gap + number + gap);
  }

  @override
  void paintBehind(
      Canvas canvas, double t, double height, double exit, RecapInks ink) {
    if (t < stat.numberAt) return;
    final (_, top, _) = _tops(height);
    final up = Curves.easeOutCubic
        .transform(recapSpan(t, stat.numberAt, stat.numberAt + 2.4));
    final y = top + (1 - up) * (height - top);
    final (_, shown) = _value(t);
    final alpha = 1 - recapSpan(exit, 0, RecapLayout.leave);
    _digits(canvas, shown, _number.style, RecapTextLayout._screen / 2,
        y + _number.ascent, ink.hero.withValues(alpha: alpha));
  }

  @override
  void paint(
      Canvas canvas, double t, double height, double exit, RecapInks ink) {
    final (top, _, foot) = _tops(height);
    _draw(canvas, _upper(stat.lead), t, top, ink.lead, exit, at: stat.leadAt);
    _strip(canvas, _lines(stat.unit ?? stat.closing!, _punchline), t, foot,
        ink.second, exit,
        at: stat.closingAt);
  }
}

/// E. One big number changing on its own, short words swapping around it.
class _Count extends RecapTextLayout {
  _Count(super.stat, super.stage, super.chapter, super.textScale) : super._();

  @override
  void paint(
      Canvas canvas, double t, double height, double exit, RecapInks ink) {
    const gap = RecapTextLayout._gap;
    const mid = RecapTextLayout._screen / 2;
    final whole = '${stat.number}${stat.suffix}';
    final number = _lines(whole, _numberStyle(whole)).first;
    final swap = stat.swapAt;
    final swapped = swap != null && t >= swap;
    final lead = _upper(stat.lead);
    final later = stat.laterLead == null
        ? const <RecapInkLine>[]
        : _lines(stat.laterLead!, _punchline, RecapTextLayout._wide - 24);
    final under = stat.unit ?? stat.closing!;
    final words = _lines(under, _statement);
    final laterWords = stat.laterClosing == null
        ? words
        : _lines(stat.laterClosing!, _statement);
    final punch = stat.unit == null || stat.closing == null
        ? const <RecapInkLine>[]
        : _lines(stat.closing!, _punchline, RecapTextLayout._wide - 24);
    final head = max(RecapTextLayout._tall(lead),
        later.isEmpty ? 0.0 : RecapTextLayout._stripTall(later));
    final numberTall = number.ascent + number.descent;
    final total = head +
        gap +
        numberTall +
        gap +
        max(RecapTextLayout._tall(words), RecapTextLayout._tall(laterWords)) +
        (punch.isEmpty
            ? 0
            : RecapTextLayout._punch + RecapTextLayout._stripTall(punch));
    var y = _topFor(height, total);

    _draw(canvas, lead, t, y + head - RecapTextLayout._tall(lead), ink.lead,
        exit,
        at: stat.leadAt,
        until: swap == null ? null : swap - RecapLayout.leave);
    if (later.isNotEmpty && swap != null) {
      _strip(canvas, later, t, y, ink.second, exit, at: swap);
    }
    y += head + gap;

    // Muted at first, bright as it climbs.
    final (p, value) = _value(t);
    final muted = Color.lerp(ink.lead, ink.second, 0.5)!;
    final colour = Color.lerp(muted, ink.hero, p)!;
    final base = y + number.ascent;
    recapRise(
        canvas,
        Rect.fromLTWH(RecapTextLayout._left, y, RecapTextLayout._wide,
            numberTall),
        t - stat.numberAt,
        exit,
        () => _digits(canvas, '$value${stat.suffix}', number.style, mid, base,
            colour));
    y += numberTall + gap;

    _draw(canvas, swapped ? laterWords : words, t, y, ink.lead, exit,
        at: swapped
            ? swap
            : (stat.unit == null ? stat.closingAt : stat.numberAt + 0.3));
    y += RecapTextLayout._tall(words);
    if (punch.isNotEmpty) {
      _strip(canvas, punch, t, y + RecapTextLayout._punch, ink.second, exit,
          at: stat.closingAt);
    }
  }
}

/// Chapter 2: one centred column in navy, levels told apart by size, face and
/// colour alone.
class _Contest extends RecapTextLayout {
  _Contest(super.stat, super.stage, super.chapter, super.textScale)
      : super._() {
    _labels = [
      for (final place in stat.medals)
        RecapTextImage(place, type.bodyAt(RecapLayout.kicker)),
    ];
  }

  static const Color _navy = Color(0xFF14235C);
  static const Color _crimson = Color(0xFFA3123A);
  static const double _mid = RecapLayout.screen / 2;
  static const double _near = 18, _far = RecapLayout.punch;
  static const double _hero = RecapLayout.statement, _medal = 56, _medalHigh = _medal * 54 / 40;

  late final List<RecapTextImage> _labels;

  Color get _accent => stat.accent ? _crimson : _navy;

  RecapInkLine get _support =>
      _line(stat.lead, type.subAt(RecapLayout.support * scale));

  /// The closing line, on one line unless that takes it under 14.
  List<RecapInkLine> get _aside {
    final style = type.aside;
    final one = _line(stat.closing!, style);
    return one.style.fontSize! >= 14
        ? [one]
        : _lines(stat.closing!, style.copyWith(fontSize: 14));
  }

  double _start(double height, double tall) {
    final feet = RecapStage.feet(height);
    final horizon = feet - RecapDimens.pathAboveFeet;
    // In open sky: under the clouds, and clear of trees and minarets.
    return max(
        56,
        min((horizon - tall) / 2,
            feet - RecapTextLayout._skyline - tall));
  }

  double _gone(double exit) => 1 - recapSpan(exit, 0, RecapLayout.leave);

  /// A line rising into place with its x-height or cap height at [top].
  void _row(Canvas canvas, RecapInkLine line, double t, double top,
          Color colour, double exit, double at,
          {double? left, double? until}) =>
      RecapRow([line], at: at, until: until, optical: true).paint(
          canvas, t, top, colour,
          left: left ?? _mid - line.width / 2, exit: exit);

  @override
  void paint(
      Canvas canvas, double t, double height, double exit, RecapInks ink) {
    switch (stat.layout) {
      case RecapStatLayout.count:
        _rates(canvas, t, height, exit);
      case RecapStatLayout.thought:
        _absent(canvas, t, height, exit);
      case RecapStatLayout.highlight:
        stat.medals.isEmpty
            ? _first(canvas, t, height, exit)
            : _medals(canvas, t, height, exit);
      case RecapStatLayout.lockup || RecapStatLayout.scene:
        _plain(canvas, t, height, exit);
    }
  }

  void _first(Canvas canvas, double t, double height, double exit) {
    const pillTall = 30.0, tilt = 0.1;
    final lead = _support;
    final hero = _line(stat.big!, type.displayAt(_hero));
    final aside = _aside;
    final pill =
        _line(stat.pill!, type.bodyAt(RecapLayout.kicker * scale));
    final pillWide = pill.width + 28;
    final tall = lead.optical +
        _near +
        hero.optical +
        _far +
        aside.first.optical;
    var y = _start(height, tall);
    _row(canvas, lead, t, y, _navy, exit, stat.leadAt);
    y += lead.optical + _near;

    final words = [
      for (final word in stat.big!.split(' ')) _line(word, hero.style)
    ];
    final left = _mid - hero.width / 2;
    _row(canvas, words.first, t, y, _navy, exit, stat.numberAt, left: left);
    _row(canvas, words.last, t, y, _navy, exit, stat.numberAt + 0.35,
        left: left + hero.width - words.last.width);

    // Slapped on last, beside the lead on its own height.
    final since = t - stat.closingAt - 0.7;
    if (since > 0) {
      final alpha = recapSpan(since, 0, 0.08) * _gone(exit);
      final slap = 1 +
          0.35 *
              (1 - Curves.easeOutCubic.transform(recapSpan(since, 0, 0.18)));
      final x = min(_mid + lead.width / 2 + 8 + pillWide / 2,
          RecapLayout.screen - 8 - pillWide / 2);
      canvas.save();
      canvas.translate(x, y - _near - lead.optical / 2 - 5);
      canvas.rotate(-tilt);
      canvas.scale(slap);
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromCenter(
                  center: Offset.zero, width: pillWide, height: pillTall),
              const Radius.circular(pillTall / 2)),
          Paint()..color = _crimson.withValues(alpha: alpha));
      pill.paint(canvas, -pill.width / 2, pill.optical / 2, RecapType.light,
          alpha);
      canvas.restore();
    }
    y += hero.optical + _far;
    for (final line in aside) {
      _row(canvas, line, t, y, _navy, exit, stat.closingAt);
      y += line.optical + _near;
    }
  }

  void _absent(Canvas canvas, double t, double height, double exit) {
    final lead = _support;
    final hero = _line(stat.big!, type.displayAt(_hero));
    final aside = _aside;
    final tall = lead.optical +
        _near +
        hero.optical +
        _far +
        aside.first.optical;
    var y = _start(height, tall);
    _row(canvas, lead, t, y, _navy, exit, stat.leadAt);
    y += lead.optical + _near;
    final sky = stage.world.theme.sky[1];
    _row(canvas, hero, t, y,
        _contrast(_accent, sky) >= 3 ? _accent : _navy, exit, stat.numberAt);
    y += hero.optical + _far;
    for (final line in aside) {
      _row(canvas, line, t, y, _navy, exit, stat.closingAt);
      y += line.optical + _near;
    }
  }

  void _medals(Canvas canvas, double t, double height, double exit) {
    final lead = _support;
    final hero = _line(stat.big!, type.displayAt(_hero));
    final after =
        _line(stat.closing!, type.subAt(RecapLayout.support * scale));
    // "12K" stands bare and large, "Club." beside it on its baseline.
    final parts = stat.pill!.split('\u00A0');
    final big = type.displayAt(RecapLayout.longNumber);
    final number = _line(parts.first, big);
    final club = _line(parts.last, type.displayAt(RecapLayout.statement));
    final medals = _medalHigh + 6 + _labels.first.height;
    final tall = lead.optical +
        _near +
        hero.optical +
        _near +
        medals +
        _far +
        after.optical +
        _near +
        number.optical;
    var y = _start(height, tall);
    _row(canvas, lead, t, y, _navy, exit, stat.leadAt);
    y += lead.optical + _near;
    _row(canvas, hero, t, y, _navy, exit, stat.numberAt);
    y += hero.optical + _near;

    for (var i = 0; i < _labels.length; i++) {
      final s = t - stat.medalsAt - i * 0.35;
      if (s < 0) continue;
      final x = _mid + (i - (_labels.length - 1) / 2) * 132;
      final alpha = recapSpan(s, 0, 0.25) * _gone(exit);
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate((i.isEven ? 1 : -1) * 0.9 * exp(-s * 2.2) * cos(s * 7));
      stage.image(canvas, stage.art.items[RecapItem.medal]!,
          const Rect.fromLTWH(-_medal / 2, 0, _medal, _medalHigh), alpha);
      canvas.restore();
      final label = _labels[i];
      label.paint(canvas, Offset(x - label.width / 2, y + _medalHigh + 6),
          _navy, alpha);
    }
    y += medals + _far;
    _row(canvas, after, t, y, _navy, exit, stat.closingAt);
    y += after.optical + _near;

    final from = stat.closingAt + 0.4;
    final seen =
        Curves.easeInOutCubic.transform(recapSpan(t, from, from + 0.4));
    if (seen <= 0) return;
    // 10 rolls up to 12 as it turns to the full colour.
    final roll =
        Curves.easeInOutCubic.transform(recapSpan(t, from + 0.6, from + 1.3));
    final colour =
        Color.lerp(_navy.withValues(alpha: 0.6), _accent, roll)!;
    const gap = 9.0;
    final left = _mid - (number.width + gap + club.width) / 2;
    final base = y + number.optical;
    final area = Rect.fromLTWH(
        left - 4, base - number.ascent - 6, number.width + 8, number.ascent + 12);
    final alpha = seen * _gone(exit);
    TextPainter glyph(String text) => TextPainter(
        text: TextSpan(
            text: text,
            style: number.style
                .copyWith(color: colour.withValues(alpha: colour.a * alpha))),
        textDirection: TextDirection.ltr)
      ..layout();
    void put(String text, double x, double dy) {
      final painter = glyph(text);
      painter.paint(canvas, Offset(x, base - _rise(painter) + dy));
      painter.dispose();
    }

    final one = glyph('1'), two = glyph('2'), kay = glyph('K');
    final slot = two.width, unit = one.width;
    final tens = left + (number.width - unit - slot - kay.width) / 2;
    one.dispose();
    two.dispose();
    kay.dispose();

    canvas.saveLayer(area.inflate(4), Paint());
    put('1', tens, 0);
    put('K', tens + unit + slot, 0);
    canvas.save();
    canvas.clipRect(area);
    final value = roll * 2;
    final step = number.ascent + 14;
    final whole = value.floor();
    final part = value - whole;
    put('$whole', tens + unit, -part * step);
    if (part > 0) put('${whole + 1}', tens + unit, (1 - part) * step);
    canvas.restore();
    // One soft shine across it.
    final shine = recapSpan(t, from + 1.35, from + 1.95);
    if (shine > 0 && shine < 1) {
      final x = area.left - 30 + (area.width + 60) * shine;
      canvas.drawRect(
          area,
          Paint()
            ..blendMode = BlendMode.srcATop
            ..shader = ui.Gradient.linear(
                Offset(x - 18, area.top), Offset(x + 18, area.top + 12), const [
              Color(0x00FFFFFF),
              Color(0xAAFFFFFF),
              Color(0x00FFFFFF),
            ], const [
              0,
              0.5,
              1
            ]));
    }
    canvas.restore();
    club.paint(canvas, left + number.width + gap, base, _navy, alpha);
  }

  static double _rise(TextPainter painter) =>
      painter.computeDistanceToActualBaseline(TextBaseline.alphabetic);

  /// One sentence in which only the changing words move.
  void _rates(Canvas canvas, double t, double height, double exit) {
    const big = RecapLayout.number, small = RecapLayout.longNumber;
    final style = type.subAt(RecapLayout.support * scale);
    final swap = stat.swapAt!;
    final change = swap - 0.8;
    final lead = _support;
    final later = _line(stat.laterLead!, style);
    final of = _line(stat.closing!.split(' ').first, style);
    final old = _line(stat.closing!.substring(of.text.length + 1), style);
    final next =
        _line(stat.laterClosing!.substring(of.text.length + 1), style);
    final full =
        _line('${stat.number}${stat.suffix}', type.displayAt(big));
    final tall =
        lead.optical + _near + full.optical + _near + old.optical;
    var y = _start(height, tall);
    _row(canvas, lead, t, y, _navy, exit, stat.leadAt,
        until: change - RecapLayout.leave);
    _row(canvas, later, t, y, _navy, exit, change);
    y += lead.optical + _near;

    final landed = swap + RecapTimings.statCount;
    final p = Curves.easeInOut.transform(recapSpan(t, swap, landed));
    final target = double.tryParse(stat.number!) ?? 0;
    final from = (stat.from ?? 0).toDouble();
    final shown =
        p >= 1 ? stat.number! : '${(from + (target - from) * p).round()}';
    final base = y + full.optical;
    recapRise(
        canvas,
        Rect.fromLTWH(RecapTextLayout._left, y - 12, RecapTextLayout._wide,
            full.optical + 16),
        t - stat.numberAt,
        exit,
        () => _digits(
            canvas,
            '$shown${stat.suffix}',
            type.displayAt(small + (big - small) * p),
            _mid,
            base,
            Color.lerp(_navy.withValues(alpha: 0.6), _accent, p)!));
    y = base + _near;

    // "of" stays. What follows is struck out by hand, slips away, and the
    // new words write themselves in as "of" glides over.
    final struck = _line(
        old.text.substring(0, old.text.length - 1), style);
    final strike =
        Curves.easeInOutCubic.transform(recapSpan(t, landed, landed + 0.25));
    final slip = Curves.easeInOutCubic
        .transform(recapSpan(t, landed + 0.55, landed + 0.9));
    final write = recapSpan(t, landed + 0.75, landed + 1.35);
    final glide = Curves.easeInOutCubic.transform(write);
    const space = 6.0;
    final before = _mid - (of.width + space + old.width) / 2;
    final after = _mid - (of.width + space + next.width) / 2;
    final left = before + (after - before) * glide;
    final alpha = recapSpan(t, stat.closingAt, stat.closingAt + 0.4) *
        _gone(exit);
    final line = y + old.optical;
    of.paint(canvas, left, line, _navy, alpha);
    final x = before + of.width + space - 30 * slip;
    final fading = alpha * (1 - slip);
    old.paint(canvas, x, line, _navy, fading);
    if (strike > 0 && fading > 0) {
      final mid = line - old.optical / 2;
      final path = Path()
        ..moveTo(x - 3, mid + 1.5)
        ..lineTo(x + struck.width * 0.3, mid - 1)
        ..lineTo(x + struck.width * 0.65, mid + 0.8)
        ..lineTo(x + struck.width + 4, mid - 2);
      final stroke = path.computeMetrics().first;
      canvas.drawPath(
          stroke.extractPath(0, stroke.length * strike),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5
            ..strokeCap = StrokeCap.round
            ..color = _accent.withValues(alpha: fading));
    }
    if (write > 0) {
      final start = left + of.width + space;
      canvas.save();
      canvas.clipRect(Rect.fromLTRB(
          start - 4, y - 16, start + (next.width + 4) * write, line + 14));
      next.paint(canvas, start, line, _accent, alpha);
      canvas.restore();
    }
  }

  /// A lead, a number and the words that finish it.
  void _plain(Canvas canvas, double t, double height, double exit) {
    final lead = _support;
    final number = _line(stat.number!, _numberStyle(stat.number!));
    final unit =
        _line(stat.unit!, type.subAt(RecapLayout.support * scale));
    var y = _start(
        height, lead.optical + _near + number.optical + _near + unit.optical);
    _row(canvas, lead, t, y, _navy, exit, stat.leadAt);
    y += lead.optical + _near;
    _row(canvas, number, t, y, _accent, exit, stat.numberAt);
    y += number.optical + _near;
    _row(canvas, unit, t, y, _navy, exit, stat.numberAt + 0.5);
  }

  @override
  void dispose() {
    for (final label in _labels) {
      label.dispose();
    }
    super.dispose();
  }
}
