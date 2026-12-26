import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/physics.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/constants/recap_type.dart';
import 'package:koshiqa/recap/presentation/art/recap_stage.dart';
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_highlight.dart';
import 'package:koshiqa/recap/presentation/type/recap_line.dart';
import 'package:koshiqa/recap/presentation/type/recap_part.dart';

class _Placed {
  _Placed(this.part, this.set, this.box, this.top);
  final RecapPart part;
  final RecapSet? set;

  /// The box's size, or the space a line or drawing takes.
  final Size box;

  /// From the top of the block.
  final double top;
}

/// The one layout of words: a centred column, its middle at the same height on
/// every screen, everything laid out once from the finished text.
class RecapBlock {
  RecapBlock(List<RecapPart> parts, {this.topAt}) {
    var y = 0.0;
    RecapPart? before;
    for (final part in parts) {
      // A phrase's box is padded in step with its smaller words.
      final side = part.fill == RecapFill.white
          ? RecapSpace.x12
          : RecapSpace.x16;
      final set = part.art != null
          ? null
          : RecapSet(part.text, part.role,
              max: part.fill == RecapFill.none
                  ? (part.role == RecapRole.number
                      ? RecapSpace.boxWide
                      : RecapSpace.textWide)
                  : (part.role == RecapRole.number
                          ? RecapSpace.boxWide
                          : RecapSpace.textWide) -
                      side * 2);
      final Size box;
      if (set == null) {
        box = part.artSize;
      } else if (part.fill == RecapFill.none) {
        box = Size(set.width, RecapSpace.snap(set.height));
      } else {
        final ink = set.height + (set.hangs ? part.role.drop : 0);
        box = Size(set.width + side * 2,
            RecapSpace.snap(ink) + RecapSpace.x8 * 2);
      }
      if (before != null) y += _gap(before, part);
      _parts.add(_Placed(part, set, box, y));
      y += box.height;
      before = part;
    }
    tall = y;
  }

  /// 32 between thoughts, 16 beside a box or a drawing, 12 within a sentence.
  static double _gap(RecapPart before, RecapPart next) {
    if (next.thought) return RecapSpace.x32;
    bool solid(RecapPart p) => p.fill != RecapFill.none || p.art != null;
    return solid(before) || solid(next) ? RecapSpace.x16 : RecapSpace.x12;
  }

  /// Set where a screen's words start higher than the rest, as a share.
  final double? topAt;
  final List<_Placed> _parts = [];
  late final double tall;

  static const double _centre = RecapSpace.screen / 2;

  /// Nothing comes nearer the top than the chapter's name.
  static const double _ceiling = 64;

  /// Where it starts on a screen [height] tall, both in 358 wide units.
  double _top(double height) {
    if (topAt case final share?) return max(_ceiling, height * share);
    final middle = height * RecapSpace.statAt - tall / 2;
    final head = RecapStage.headTop(height * recapUnit) / recapUnit;
    return max(_ceiling,
        RecapSpace.snap(min(middle, head - RecapSpace.x32 - tall)));
  }

  /// The space it takes on screen, in design units.
  Rect area(double height) {
    var wide = 0.0;
    for (final placed in _parts) {
      wide = max(wide, placed.box.width);
    }
    final top = _top(height / recapUnit);
    return Rect.fromLTWH((_centre - wide / 2) * recapUnit, top * recapUnit,
        wide * recapUnit, tall * recapUnit);
  }

  /// Where part [i] stands, in design units.
  Rect rect(int i, double height) {
    final placed = _parts[i];
    final top = _top(height / recapUnit) + placed.top;
    return Rect.fromLTWH(
        (_centre - placed.box.width / 2) * recapUnit,
        top * recapUnit,
        placed.box.width * recapUnit,
        placed.box.height * recapUnit);
  }

  static const Curve _land = Cubic(0.22, 1, 0.36, 1);
  static const double _rise = 0.5, _apart = 0.07;

  /// One soft spring, under 4% past its mark.
  static final SpringSimulation _spring = SpringSimulation(
      SpringDescription.withDampingRatio(mass: 1, stiffness: 230, ratio: 0.72),
      0,
      1,
      0);

  static double _sprung(double since) => RecapMotion.calm
      ? 1
      : (since <= 0 ? 0 : (since >= 0.7 ? 1 : _spring.x(since)));

  /// What softens a line that has glided up; still readable on the dusk.
  static const Color _softened = Color(0xFFE3DBFF);

  /// [t] is seconds since the block's screen began, [leaveAt] when it starts
  /// to go.
  void paint(Canvas canvas, double t, double height, RecapTone tone,
      {double leaveAt = double.infinity}) {
    final top = _top(height / recapUnit);
    canvas.save();
    canvas.scale(recapUnit);
    for (var i = 0; i < _parts.length; i++) {
      final placed = _parts[i];
      final part = placed.part;
      final since = t - part.at;
      if (since < 0) continue;
      // Lines go to the left one after another.
      final end = min(leaveAt, part.until);
      final each = RecapMotion.leave - 0.04 * (_parts.length - 1);
      final gone = recapSpan(t - end - i * 0.04, 0, max(0.16, each));
      if (gone >= 1) continue;
      final away = Curves.easeInCubic.transform(gone);
      canvas.save();
      if (away > 0) {
        canvas.translate(-120 * away, 0);
        canvas.saveLayer(
            null,
            Paint()
              ..color = RecapColors.opaque.withValues(alpha: 1 - away));
      }
      var y = top + placed.top;
      var soft = 0.0;
      if (part.enter == RecapEnter.glide && i + 1 < _parts.length) {
        // From the middle of the screen's block up to its own place.
        final next = _parts[i + 1].part.at;
        soft = _land.transform(recapSpan(t, next - 0.3, next + 0.4));
        y += (tall / 2 - placed.top - placed.box.height / 2) * (1 - soft);
      }
      _part(canvas, placed, since, y, tone, soft);
      if (away > 0) canvas.restore();
      canvas.restore();
    }
    canvas.restore();
  }

  static double _risen(double since, [double lasts = _rise]) =>
      RecapMotion.calm ? 1 : _land.transform(recapSpan(since, 0, lasts));

  void _part(Canvas canvas, _Placed placed, double since, double top,
      RecapTone tone, double soft) {
    final part = placed.part;
    final box = placed.box;
    final set = placed.set;
    if (set == null) {
      final p = _risen(since);
      canvas.save();
      // Out from behind its own foot.
      if (p < 1) {
        canvas.clipRect(Rect.fromLTRB(_centre - box.width / 2 - 8, top - 16,
            _centre + box.width / 2 + 8, top + box.height + 4));
      }
      canvas.translate(_centre, top + (box.height + 8) * (1 - p));
      part.art!(canvas, since);
      canvas.restore();
      return;
    }
    final area =
        Rect.fromLTWH(_centre - box.width / 2, top, box.width, box.height);
    final boxed = part.fill != RecapFill.none;
    var ink = switch (part.fill) {
      RecapFill.colour => part.onBoxColour ?? tone.onBox,
      RecapFill.white => tone.onWhite,
      RecapFill.none => switch (part.ink) {
          RecapInkOf.main => tone.text,
          RecapInkOf.soft => tone.soft,
          RecapInkOf.glow => RecapTone.white,
          RecapInkOf.deep => RecapTone.deep,
        },
    };
    if (soft > 0) ink = Color.lerp(ink, _softened, soft)!;
    // Where the words' capitals start inside their place.
    final inside = boxed
        ? top + (box.height - set.height - (set.hangs ? part.role.drop : 0)) / 2
        : top + (box.height - set.height) / 2;
    final fill = part.fill == RecapFill.white
        ? RecapTone.white
        : part.boxColour ?? tone.box;
    switch (part.enter) {
      case RecapEnter.countUp ||
                RecapEnter.rollIn ||
                RecapEnter.grow
            when RecapMotion.calm:
        _faded(canvas, area.inflate(8), recapSpan(since, 0, 0.3), () {
          recapBlock(canvas, area, fill);
          _words(canvas, placed, double.infinity, inside, ink, null);
        });
      case RecapEnter.countUp:
        _countUp(canvas, placed, since, area, inside, fill, ink);
      case RecapEnter.rollIn:
        _rollIn(canvas, placed, since, area, inside, fill, ink);
      case RecapEnter.grow:
        // Whole, from 60% to its own size.
        final p = _soft.transform(recapSpan(since, 0, 1.2));
        canvas.save();
        canvas.translate(area.center.dx, area.center.dy);
        canvas.scale(0.6 + 0.4 * p);
        canvas.translate(-area.center.dx, -area.center.dy);
        _faded(canvas, area.inflate(8), recapSpan(since, 0, 0.3), () {
          recapBlock(canvas, area, fill);
          _words(canvas, placed, double.infinity, inside, ink, null);
        });
        canvas.restore();
      case RecapEnter.fade:
        final p = RecapMotion.calm
            ? recapSpan(since, 0, 0.3)
            : _soft.transform(recapSpan(since, 0, 0.6));
        canvas.save();
        if (!RecapMotion.calm) canvas.translate(0, 8 * (1 - p));
        _faded(canvas, area.inflate(16), p, () {
          _words(canvas, placed, double.infinity, inside, ink, null);
        });
        canvas.restore();
      case RecapEnter.spring:
        // Box and words arrive whole.
        final p = _sprung(since);
        if (p <= 0) return;
        canvas.save();
        canvas.translate(area.center.dx, area.center.dy);
        canvas.scale(p);
        canvas.translate(-area.center.dx, -area.center.dy);
        if (boxed) recapBlock(canvas, area, fill);
        _words(canvas, placed, double.infinity, inside, ink, null);
        canvas.restore();
      case RecapEnter.sweep when boxed:
        recapBlock(canvas, area, fill,
            wipe: recapWipe(since),
            draw: () => _words(
                canvas, placed, double.infinity, inside, ink, null));
      case RecapEnter.settle:
        final p = RecapMotion.calm
            ? 1.0
            : Curves.easeOutSine.transform(recapSpan(since, 0, 0.9));
        canvas.save();
        canvas.translate(0, -12 * (1 - p));
        canvas.saveLayer(
            area.inflate(24),
            Paint()..color = RecapColors.opaque.withValues(alpha: p));
        if (boxed) recapBlock(canvas, area, fill);
        _words(canvas, placed, double.infinity, inside, ink, null);
        canvas.restore();
        canvas.restore();
      default:
        if (!boxed) {
          if (part.ink == RecapInkOf.glow) _glow(canvas, area, since);
          _words(canvas, placed, since, inside, ink, null);
          return;
        }
        // It opens from its centre and the words rise inside it.
        final p = _sprung(since);
        if (p <= 0) return;
        final open = Rect.fromCenter(
            center: area.center,
            width: area.width * p,
            height: area.height * (0.6 + 0.4 * p));
        recapBlock(canvas, open, fill);
        _words(canvas, placed, since - 0.08, inside, ink,
            p < 1 ? open.intersect(area) : area);
    }
  }

  /// Quick to start and long to land: the numbers' one easing.
  static const Curve _soft = Cubic(0.16, 1, 0.3, 1);

  void _faded(Canvas canvas, Rect area, double alpha, VoidCallback draw) {
    if (alpha <= 0) return;
    canvas.saveLayer(
        area, Paint()..color = RecapColors.opaque.withValues(alpha: alpha));
    draw();
    canvas.restore();
  }

  final Map<String, TextPainter> _chars = {};

  TextPainter _char(RecapSet set, String char) =>
      _chars['$char${set.style.fontSize}'] ??= TextPainter(
          text: TextSpan(text: char, style: set.style),
          textDirection: TextDirection.ltr)
        ..layout();

  /// Every digit as wide as the widest, so nothing jitters as it moves.
  double _cell(RecapSet set, String char) => int.tryParse(char) == null
      ? _char(set, char).width
      : [for (var d = 0; d < 10; d++) _char(set, '$d').width].reduce(max);

  double _spread(RecapSet set, String text) =>
      text.split('').fold(0.0, (sum, c) => sum + _cell(set, c));

  /// The middle of each character: equal widths, easing by [home] into the
  /// finished number's own spacing.
  List<double> _middles(RecapSet set, String text, double home) {
    final painter = set.painter(0);
    final left = set.origin(0, _centre, 0).dx;
    var x = _centre - _spread(set, text) / 2;
    final middles = <double>[];
    for (var i = 0; i < text.length; i++) {
      final wide = _cell(set, text[i]);
      var middle = x + wide / 2;
      x += wide;
      if (home > 0 && text.length == set.text.length) {
        final own = painter.getBoxesForSelection(
            TextSelection(baseOffset: i, extentOffset: i + 1));
        if (own.isNotEmpty) {
          final there = left + (own.first.left + own.first.right) / 2;
          middle += (there - middle) * home;
        }
      }
      middles.add(middle);
    }
    return middles;
  }

  void _glyph(Canvas canvas, RecapSet set, String char, double middle,
      double y) {
    final painter = _char(set, char);
    painter.paint(canvas, Offset(middle - painter.width / 2, y));
  }

  /// From 0 to the number, the block widening with it.
  void _countUp(Canvas canvas, _Placed placed, double since, Rect area,
      double top, Color fill, Color ink) {
    final set = placed.set!;
    final target = int.parse(set.text.replaceAll(',', ''));
    final format = NumberFormat.decimalPattern('en_IN');
    final digits = '$target'.length;
    final p = recapSpan(since, 0, 1.8);
    // Digits are added steadily at first, however fast the count runs.
    final room =
        1 + (digits - 1) * Curves.easeInOut.transform(recapSpan(p, 0, 0.45));
    final value = p >= 1
        ? target
        : min((target * _soft.transform(p)).round(),
            (pow(10, room) - 1).floor());
    final home = Curves.easeInOut.transform(recapSpan(p, 0.6, 1));
    final alpha = recapSpan(since, 0, 0.2);
    double widthOf(int count) =>
        _spread(set, format.format(pow(10, count - 1).toInt())) +
        RecapSpace.x16 * 2;
    final at = min(digits.toDouble(), log(value + 1) / ln10 + 1);
    final low = at.floor(), high = at.ceil();
    var wide = ui.lerpDouble(widthOf(low), widthOf(high), at - low)!;
    wide += (area.width - wide) * home;
    final box = Rect.fromCenter(
        center: area.center, width: wide, height: area.height);
    final text = format.format(value);
    final middles = _middles(set, text, value == target ? home : 0);
    final y = set.origin(0, _centre, top).dy;
    _faded(canvas, box.inflate(32), alpha, () {
      recapBlock(canvas, box, fill);
      canvas.saveLayer(box.inflate(16),
          Paint()..colorFilter = ColorFilter.mode(ink, BlendMode.srcIn));
      for (var i = 0; i < text.length; i++) {
        _glyph(canvas, set, text[i], middles[i], y);
      }
      canvas.restore();
    });
  }

  /// Each digit rolls up into place in the full block, left to right, its top
  /// and bottom edges softened.
  void _rollIn(Canvas canvas, _Placed placed, double since, Rect area,
      double top, Color fill, Color ink) {
    final set = placed.set!;
    final text = set.text;
    const apart = 0.12, passes = 4;
    final each = 1.2 - apart * (text.length - 1);
    final home = Curves.easeInOut.transform(recapSpan(since, 0.8, 1.2));
    final middles = _middles(set, text, home);
    final y = set.origin(0, _centre, top).dy;
    final step = area.height;
    _faded(canvas, area.inflate(8), recapSpan(since, 0, 0.25), () {
      recapBlock(canvas, area, fill);
      canvas.saveLayer(area,
          Paint()..colorFilter = ColorFilter.mode(ink, BlendMode.srcIn));
      canvas.clipRect(area);
      var nth = 0;
      for (var i = 0; i < text.length; i++) {
        final digit = int.tryParse(text[i]);
        if (digit == null) {
          _glyph(canvas, set, text[i], middles[i], y);
          continue;
        }
        final from = apart * nth++;
        final still =
            passes * (1 - _soft.transform(recapSpan(since, from, from + each)));
        final value = (digit - still) % 10;
        final turned = value - value.floor();
        _glyph(canvas, set, '${value.floor() % 10}', middles[i],
            y - turned * step);
        if (turned > 0) {
          _glyph(canvas, set, '${(value.floor() + 1) % 10}', middles[i],
              y + (1 - turned) * step);
        }
      }
      if (since < 1.2) {
        final edge = 12 / area.height;
        canvas.drawRect(
            area,
            Paint()
              ..blendMode = BlendMode.dstIn
              ..shader = ui.Gradient.linear(area.topCenter, area.bottomCenter, [
                RecapColors.clear,
                RecapColors.opaque,
                RecapColors.opaque,
                RecapColors.clear,
              ], [
                0,
                edge,
                1 - edge,
                1,
              ]));
      }
      canvas.restore();
    });
  }

  /// A soft lantern light behind the number.
  void _glow(Canvas canvas, Rect area, double since) {
    final shown = recapSpan(since, 0, 1.2);
    final reach = area.width * 0.7;
    canvas.save();
    canvas.translate(area.center.dx, area.center.dy);
    canvas.scale(1, 0.45);
    canvas.drawCircle(
        Offset.zero,
        reach,
        Paint()
          ..shader = ui.Gradient.radial(Offset.zero, reach, [
            const Color(0xFFFFB765).withValues(alpha: 0.4 * shown),
            const Color(0x00FFB765),
          ]));
    canvas.restore();
  }

  /// Each line rises from behind its own foot.
  void _words(Canvas canvas, _Placed placed, double since, double top,
      Color ink, Rect? box) {
    final set = placed.set!;
    final role = placed.part.role;
    final enter = placed.part.enter;
    final tint = Paint()..colorFilter = ColorFilter.mode(ink, BlendMode.srcIn);
    if (enter == RecapEnter.roll || enter == RecapEnter.quickRoll) {
      _roll(canvas, set, since, top, tint, enter == RecapEnter.quickRoll);
      return;
    }
    if (enter == RecapEnter.blur && since < 0.9 && !RecapMotion.calm) {
      final p = Curves.easeOutCubic.transform(recapSpan(since, 0, 0.9));
      final painter = set.painter(0);
      final at = set.origin(0, _centre, top);
      final area = (at & painter.size).inflate(32);
      canvas.saveLayer(
          area,
          Paint()
            ..color = RecapColors.opaque.withValues(alpha: p)
            ..imageFilter = ui.ImageFilter.blur(
                sigmaX: 10 * (1 - p), sigmaY: 10 * (1 - p)));
      canvas.saveLayer(area, tint);
      painter.paint(canvas, at);
      canvas.restore();
      canvas.restore();
      return;
    }
    final slow = enter == RecapEnter.slow;
    var word = 0;
    for (var i = 0; i < set.count; i++) {
      final painter = set.painter(i);
      final at = set.origin(i, _centre, top);
      final foot = top + role.cap + i * role.line + role.drop;
      final mask = box ??
          Rect.fromLTRB(at.dx - 8, foot - role.line - 8,
              at.dx + painter.width + 8, foot + 2);
      void line(double p, Rect? only) {
        if (p <= 0) return;
        canvas.save();
        if (only != null) canvas.clipRect(only);
        if (p < 1) canvas.clipRect(mask);
        final moved = at + Offset(0, (1 - p) * (role.cap + role.drop + 4));
        canvas.saveLayer((moved & painter.size).inflate(8), tint);
        painter.paint(canvas, moved);
        canvas.restore();
        canvas.restore();
      }

      if (enter != RecapEnter.words) {
        line(
            _risen(since - i * (slow ? 0.45 : _apart), slow ? 0.8 : _rise),
            null);
        continue;
      }
      // One word after another, each from its own place in the line.
      for (final found in RegExp(r'\S+').allMatches(set.lines[i])) {
        final boxes = painter.getBoxesForSelection(TextSelection(
            baseOffset: found.start, extentOffset: found.end));
        final left = at.dx + boxes.first.left, right = at.dx + boxes.last.right;
        line(_risen(since - 0.12 * word++, 0.4),
            Rect.fromLTRB(left - 2, foot - role.line - 8, right + 2, foot + 2));
      }
    }
  }

  /// Digits turn over and settle one after another from the left.
  void _roll(Canvas canvas, RecapSet set, double since, double top,
      Paint tint, bool quick) {
    final painter = set.painter(0);
    final origin = set.origin(0, _centre, top);
    final text = set.text;
    final digits = RegExp(r'\d').allMatches(text).length;
    final window = Rect.fromLTRB(origin.dx - 8, top - 4,
        origin.dx + painter.width + 8, top + set.role.cap + 8);
    canvas.saveLayer(window.inflate(4), tint);
    canvas.clipRect(window);
    final glyphs = <String, TextPainter>{};
    TextPainter glyph(String char) => glyphs[char] ??= TextPainter(
        text: TextSpan(text: char, style: set.style),
        textDirection: TextDirection.ltr)
      ..layout();
    var nth = 0;
    final step = set.role.cap + 16;
    for (var i = 0; i < text.length; i++) {
      final found = painter.getBoxesForSelection(
          TextSelection(baseOffset: i, extentOffset: i + 1));
      if (found.isEmpty) continue;
      final centre = origin.dx + (found.first.left + found.first.right) / 2;
      void draw(String char, double dy) {
        final image = glyph(char);
        image.paint(
            canvas, Offset(centre - image.width / 2, origin.dy + dy));
      }

      final digit = int.tryParse(text[i]);
      if (digit == null) {
        draw(text[i], 0);
        continue;
      }
      final ends = (quick ? 0.35 : 0.6) +
          (quick ? 0.45 : 0.9) * nth / max(1, digits - 1);
      final still = RecapMotion.calm
          ? 0.0
          : (1 - _land.transform(recapSpan(since, 0, ends))) *
              (quick ? 6 + nth : 10 + nth);
      nth++;
      final value = (digit - still) % 10;
      final turned = value - value.floor();
      draw('${value.floor() % 10}', -turned * step);
      if (turned > 0) draw('${(value.floor() + 1) % 10}', (1 - turned) * step);
    }
    for (final image in glyphs.values) {
      image.dispose();
    }
    canvas.restore();
  }

  void dispose() {
    for (final painter in _chars.values) {
      painter.dispose();
    }
    for (final placed in _parts) {
      placed.set?.dispose();
    }
  }
}
