import 'dart:math';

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
    Color first(List<Color> from, Color but) => from.firstWhere(
        (c) => c != but && _contrast(c, sky) >= 4.5,
        orElse: () => lead);
    final hero = first(
        light
            ? const [Color(0xFFA3123A), Color(0xFF5B1E8C), Color(0xFF14235C)]
            : const [Color(0xFFFFD562), Color(0xFFFFC09A)],
        lead);
    final second = first(
        light
            ? const [Color(0xFF1E5B2A), Color(0xFF4E2A8C), Color(0xFFA3123A)]
            : const [Color(0xFFFFC09A), Color(0xFFBDF0C4), Color(0xFFFFD562)],
        hero);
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
      switch (stat.layout) {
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
  TextStyle _numberAt(double size) => type.displayAt(size * scale);

  List<RecapInkLine> _lines(String text, TextStyle style,
          [double maxWidth = _wide]) =>
      _cache['$text|${style.fontSize}|${style.fontFamily}|${style.fontWeight}|$maxWidth'] ??=
          RecapInkLine.wrap(text, style, maxWidth: maxWidth);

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

  /// [align] is -1 left, 0 centred, 1 right.
  static double _x(double width, int align) => switch (align) {
        -1 => _left,
        1 => _screen - _left - width,
        _ => (_screen - width) / 2,
      };

  /// Lines rising in at [at] and, if set, leaving at [until].
  void _draw(Canvas canvas, List<RecapInkLine> lines, double t, double top,
      Color colour, double exit,
      {required double at, double? until, int align = 0}) {
    var y = top;
    for (var i = 0; i < lines.length; i++) {
      final row = RecapRow([lines[i]],
          at: at + i * RecapLayout.stagger, until: until);
      row.paint(canvas, t, y, colour,
          left: _x(lines[i].width, align), exit: exit);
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

  static const double _pillTall = 30;

  /// A small detail in a tilted pill.
  void _pill(Canvas canvas, String text, double t, double top, Color fill,
      double exit,
      {required double at, int align = 0}) {
    final line = _lines(text, type.bodyAt(RecapLayout.kicker * scale)).first;
    final area = Rect.fromLTWH(
        _x(line.width + 28, align), top, line.width + 28, _pillTall);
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
    var y = _topFor(
        height, leadTall + gap + keyTall + medalsTall + punchTall);

    _draw(canvas, lead, t, y, ink.lead, exit, at: stat.leadAt, align: -1);
    y += leadTall + gap;

    // The phrase rises, then the block passes and turns its ink.
    final sweep = Curves.easeInOut.transform(
        recapSpan(t, stat.numberAt + 0.35, stat.numberAt + 0.85));
    for (final line in key) {
      final block = Rect.fromLTWH(
          left, y, line.width + 20, line.ascent + line.descent + 12);
      recapRise(canvas, block, t - stat.numberAt, exit, () {
        final edge = block.left + block.width * sweep;
        final base = block.top + 6 + line.ascent;
        canvas.save();
        canvas.clipRect(Rect.fromLTRB(edge, block.top - 8,
            RecapTextLayout._screen, block.bottom + 8));
        line.paint(canvas, left + 10, base, ink.lead);
        canvas.restore();
        if (sweep <= 0) return;
        final passed =
            Rect.fromLTRB(block.left, block.top, edge, block.bottom);
        canvas.drawRect(passed, Paint()..color = ink.hero);
        canvas.save();
        canvas.clipRect(passed);
        line.paint(canvas, left + 10, base, RecapInks.on(ink.hero));
        canvas.restore();
      });
      y = block.bottom + gap;
    }
    y -= gap;

    if (_labels.isNotEmpty) {
      _medals(canvas, t, y + 16, exit, ink.lead);
      y += medalsTall;
    }
    if (punch.isEmpty) return;
    y += RecapTextLayout._punch;

    // One slot, the words taking turns before the whole line.
    var closingAt = stat.closingAt;
    if (stat.swaps.isNotEmpty) {
      for (var i = 0; i < stat.swaps.length; i++) {
        final from = closingAt + i * 0.6;
        if (t < from || t >= from + 0.6 || exit > 0) continue;
        final word = _lines(stat.swaps[i], _punchline).first;
        word.paint(canvas, left + 18, y + word.ascent, ink.second,
            recapSpan(t, from, from + 0.12));
      }
      closingAt += stat.swaps.length * 0.6;
    }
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
    // As wide as the screen allows.
    final probe = TextPainter(
        text: TextSpan(text: stat.number, style: _numberAt(RecapLayout.number)),
        textDirection: TextDirection.ltr)
      ..layout();
    final size = min(
        150.0, RecapLayout.number * scale * RecapTextLayout._wide / probe.width);
    probe.dispose();
    _number = RecapInkLine(stat.number!, type.displayAt(size));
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

  void _paintNumber(
      Canvas canvas, double t, double top, double exit, Color colour) {
    final left = (RecapTextLayout._screen - _number.width) / 2;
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
      _lines(stat.number!, _numberAt(RecapLayout.number * 1.8)).first;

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
    final number =
        _lines('${stat.number}${stat.suffix}', _numberAt(RecapLayout.number * 1.5))
            .first;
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
