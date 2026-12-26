import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/physics.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/constants/recap_type.dart';
import 'package:koshiqa/recap/presentation/art/recap_stage.dart';
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_highlight.dart';
import 'package:koshiqa/recap/presentation/type/recap_digits.dart';
import 'package:koshiqa/recap/presentation/type/recap_line.dart';
import 'package:koshiqa/recap/presentation/type/recap_part.dart';

class _Placed {
  _Placed(this.part, this.set, this.box, [this.digits, this.old, this.unit]);
  final RecapSet? unit;
  final RecapPart part;

  /// What a flipping number turns over from.
  final RecapSet? old;
  final RecapSet? set;

  /// One of the opening chapter's numbers, in place of [set].
  final RecapDigits? digits;

  /// The box's size, or the space a line or drawing takes.
  final Size box;
}

/// Where each part stands on a screen of one height, in the 358 wide units.
typedef _Layout = ({List<double> tops, List<double> scales});

/// The one layout of words: a centred column with its main highlight at the
/// same height on every screen. What is above it grows upward and what is
/// below grows downward, so the highlight never moves to make room.
class RecapBlock {
  /// [floor] is how low, in design units, it may reach on a screen of the given
  /// height. The ending's words are [centred] as a whole instead.
  RecapBlock(List<RecapPart> parts, {this.floor, this.centred = false}) {
    RecapPart? before;
    RecapSet? last;
    for (final part in parts) {
      // A phrase's box is padded in step with its smaller words.
      final side = part.fill == RecapFill.white
          ? RecapSpace.x12
          : RecapSpace.x16;
      final unit = part.unit == null
          ? null
          : RecapSet(part.unit!, part.role,
              style: RecapFonts.work(part.role.size * _unitShare)
                  .copyWith(height: 1));
      final extra = unit == null ? 0.0 : unit.width + _unitGap;
      final digits = switch (part.enter) {
        RecapEnter.countUp ||
        RecapEnter.rollIn ||
        RecapEnter.grow =>
          RecapDigits(part.text, part.role,
              max: RecapSpace.boxWide - RecapDigits.side * 2 - extra),
        _ => null,
      };
      final set = part.art != null || digits != null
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
      if (digits != null) {
        box = Size(digits.width + extra + RecapDigits.side * 2,
            RecapSpace.snap(part.role.cap) + RecapSpace.x8 * 2);
      } else if (set == null) {
        box = part.artSize;
      } else if (part.fill == RecapFill.none) {
        box = Size(set.width, set.height);
      } else {
        final ink = set.height + (set.hangs ? part.role.drop : 0);
        box = Size(set.width + side * 2,
            RecapSpace.snap(ink) + RecapSpace.x8 * 2);
      }
      _gaps.add(before == null ? 0 : part.gap ?? _gap(before, part, last));
      _parts.add(_Placed(part, set, box, digits,
          part.before == null ? null : RecapSet(part.before!, part.role),
          unit));
      before = part;
      last = set;
    }
    // The main number takes the fixed place; failing that the boxed phrase,
    // and failing that the big number with no box.
    int find(bool Function(RecapPart) test) =>
        _parts.indexWhere((placed) => test(placed.part));
    var hero = find((p) => p.fill == RecapFill.colour);
    if (hero < 0) hero = find((p) => p.fill == RecapFill.white);
    if (hero < 0) hero = find((p) => p.role == RecapRole.number);
    _hero = max(0, hero);
  }

  /// 8 between a highlight and the words beside it, as the eye sees them; else
  /// 32 between thoughts, 16 beside a box or a drawing, 12 within a sentence.
  static double _gap(RecapPart before, RecapPart next, RecapSet? above) {
    bool high(RecapPart p) =>
        p.boxed ||
        p.art == null &&
            (p.fill != RecapFill.none || p.role == RecapRole.number);
    bool words(RecapPart p) => p.art == null && !high(p);
    if (high(before) && words(next)) return RecapSpace.x8;
    if (words(before) && high(next)) {
      // Letters that hang are part of what is seen.
      return RecapSpace.x8 +
          ((above?.hangs ?? false) ? before.role.drop : 0);
    }
    if (next.thought) return RecapSpace.x32;
    bool solid(RecapPart p) => p.fill != RecapFill.none || p.art != null;
    return solid(before) || solid(next) ? RecapSpace.x16 : RecapSpace.x12;
  }

  /// The word beside a number: its size as a share of the number's, and the
  /// space between them.
  static const double _unitShare = 0.45, _unitGap = 6;

  final double Function(double height)? floor;
  final bool centred;
  final List<_Placed> _parts = [];
  final List<double> _gaps = [];
  late final int _hero;

  /// Nothing comes nearer the top than the chapter's name.
  static const double _ceiling = 64;

  /// Where a drawing has to give way first, the words above it may come just
  /// under the name, and it may shrink this far on the shortest screens.
  static const double _underName = 48, _least = 0.6;

  /// A drawing is never made smaller than this share of itself.
  static const double _smallest = 0.3;

  double? _height;
  _Layout? _layout;

  /// Lays it out on a screen [height] design units tall. Where it does not fit,
  /// the gaps give way first and then the drawings, never the words.
  _Layout _at(double height) {
    if (_height == height && _layout != null) return _layout!;
    _height = height;
    final count = _parts.length;
    final tops = List<double>.filled(count, 0);
    final scales = List<double>.filled(count, 1);
    final gaps = [..._gaps];
    final units = height / recapUnit;
    final head = RecapStage.headTop(height) / recapUnit;
    final foot = floor == null
        ? head - RecapSpace.x8
        : floor!(height) / recapUnit;

    void squeeze(List<int> parts, List<int> between, double room) {
      var over = -room;
      for (final i in parts) {
        over += _parts[i].box.height;
      }
      for (final i in between) {
        over += gaps[i];
      }
      if (over <= 0) return;
      // A drawing with its own limit gives way before any gap.
      for (final i in parts) {
        final limit = _parts[i].part.smallest;
        if (limit == null) continue;
        final high = _parts[i].box.height;
        var k = max(limit, 1 - over / high);
        // Past its limit only where nothing else would keep the words clear.
        var spare = 0.0;
        for (final g in between) {
          spare += max(0, gaps[g] - RecapSpace.x8);
        }
        if (over - high * (1 - k) > spare) {
          k = max(_least, 1 - (over - spare) / high);
        }
        scales[i] = k;
        over -= high * (1 - k);
        if (over > 0) {
          final given = spare <= 0 ? 0.0 : min(1.0, over / spare);
          for (final g in between) {
            gaps[g] -= max(0, gaps[g] - RecapSpace.x8) * given;
          }
        }
        return;
      }
      var spare = 0.0;
      for (final i in between) {
        spare += max(0, gaps[i] - RecapSpace.x4);
      }
      if (spare > 0) {
        final given = min(1.0, over / spare);
        for (final i in between) {
          gaps[i] -= max(0, gaps[i] - RecapSpace.x4) * given;
        }
        over -= spare * given;
      }
      var drawn = 0.0;
      for (final i in parts) {
        if (_parts[i].part.shrinks) drawn += _parts[i].box.height;
      }
      if (over <= 0 || drawn <= 0) return;
      final k = max(_smallest, 1 - over / drawn);
      for (final i in parts) {
        if (_parts[i].part.shrinks) scales[i] = k;
      }
    }

    double tall(int i) => _parts[i].box.height * scales[i];
    if (centred) {
      var whole = 0.0;
      for (var i = 0; i < count; i++) {
        whole += tall(i) + gaps[i];
      }
      var y = max(
          _ceiling,
          RecapSpace.snap(min(units * RecapSpace.highlightAt - whole / 2,
              head - RecapSpace.x32 - whole)));
      for (var i = 0; i < count; i++) {
        y += gaps[i];
        tops[i] = y;
        y += tall(i);
      }
    } else {
      final middle = units * RecapSpace.highlightAt;
      final half = _parts[_hero].box.height / 2;
      squeeze([for (var i = 0; i < _hero; i++) i],
          [for (var i = 1; i <= _hero; i++) i],
          middle -
              half -
              (_parts.any((p) => p.part.smallest != null)
                  ? _underName
                  : _ceiling));
      squeeze([for (var i = _hero + 1; i < count; i++) i],
          [for (var i = _hero + 1; i < count; i++) i], foot - middle - half);
      tops[_hero] = middle - half;
      for (var i = _hero - 1; i >= 0; i--) {
        tops[i] = tops[i + 1] - gaps[i + 1] - tall(i);
      }
      for (var i = _hero + 1; i < count; i++) {
        tops[i] = tops[i - 1] + tall(i - 1) + gaps[i];
      }
    }
    return _layout = (tops: tops, scales: scales);
  }

  static const double _centre = RecapSpace.screen / 2;

  /// The space it takes on screen, in design units.
  Rect area(double height) {
    var wide = 0.0;
    for (final placed in _parts) {
      wide = max(wide, placed.box.width);
    }
    final at = _at(height);
    final last = _parts.length - 1;
    return Rect.fromLTRB(
        (_centre - wide / 2) * recapUnit,
        at.tops.first * recapUnit,
        (_centre + wide / 2) * recapUnit,
        (at.tops[last] + _parts[last].box.height * at.scales[last]) *
            recapUnit);
  }

  /// Which part is the highlight.
  int get hero => _hero;

  /// Where part [i] stands, in design units.
  Rect rect(int i, double height) {
    final placed = _parts[i];
    final at = _at(height);
    final k = at.scales[i];
    return Rect.fromLTWH(
        (_centre - placed.box.width * k / 2) * recapUnit,
        at.tops[i] * recapUnit,
        placed.box.width * k * recapUnit,
        placed.box.height * k * recapUnit);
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
    final layout = _at(height);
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
      var y = layout.tops[i];
      var soft = 0.0;
      if (part.enter == RecapEnter.glide && i + 1 < _parts.length) {
        // From the highlight's place up to its own.
        final next = _parts[i + 1].part.at;
        soft = _land.transform(recapSpan(t, next - 0.3, next + 0.4));
        y += (RecapSpace.highlightAt * height / recapUnit -
                y -
                placed.box.height / 2) *
            (1 - soft);
      }
      final k = layout.scales[i];
      if (k < 1) {
        canvas.translate(_centre * (1 - k), y * (1 - k));
        canvas.scale(k);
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
    if (set == null && placed.digits == null) {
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
    // A number places its own digits.
    final drop = (set?.hangs ?? false) ? part.role.drop : 0.0;
    final inside = top +
        (box.height - (set?.height ?? 0) - (boxed ? drop : 0)) / 2;
    final fill = part.fill == RecapFill.white
        ? RecapTone.white
        : part.boxColour ?? tone.box;
    if (placed.digits case final digits?) {
      _number(canvas, digits, placed.unit, part.enter, since, area, fill, ink);
      return;
    }
    switch (part.enter) {
      case RecapEnter.flip:
        _flip(canvas, placed, since, area, fill, ink, inside);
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

  /// The box as it always is, its number turning over like a page: the top
  /// half falls over the bottom one.
  void _flip(Canvas canvas, _Placed placed, double since, Rect area,
      Color fill, Color ink, double top) {
    final turn = RecapMotion.calm
        ? 1.0
        : Curves.easeInOut.transform(recapSpan(since, 0.5, 1.1));
    final tint = Paint()..colorFilter = ColorFilter.mode(ink, BlendMode.srcIn);
    _faded(canvas, area.inflate(8), recapSpan(since, 0, 0.3), () {
      recapBlock(canvas, area, fill);
      void half(RecapSet set, bool upper, [double squeeze = 1]) {
        canvas.save();
        canvas.translate(0, area.center.dy);
        canvas.scale(1, squeeze);
        canvas.translate(0, -area.center.dy);
        canvas.clipRect(upper
            ? Rect.fromLTRB(area.left, area.top, area.right, area.center.dy)
            : Rect.fromLTRB(
                area.left, area.center.dy, area.right, area.bottom));
        canvas.drawRect(
            Rect.fromLTRB(area.left + 6, area.top, area.right - 6, area.bottom),
            Paint()..color = fill);
        canvas.saveLayer(area, tint);
        set.paint(canvas, _centre, top);
        canvas.restore();
        canvas.restore();
      }

      final now = placed.set!, old = placed.old!;
      if (turn >= 1) {
        half(now, true);
        half(now, false);
      } else {
        half(now, true);
        half(old, false);
        turn < 0.5
            ? half(old, true, 1 - turn * 2)
            : half(now, false, turn * 2 - 1);
      }
    });
  }

  /// Quick to start and long to land.
  static const Curve _soft = recapNumberEase;

  /// A number and its box as one finished object, moved and faded whole.
  void _number(Canvas canvas, RecapDigits digits, RecapSet? unit,
      RecapEnter enter, double since, Rect area, Color fill, Color ink) {
    final frame = digits.frame(enter, since,
        travel: area.height, calm: RecapMotion.calm);
    final extra = unit == null ? 0.0 : unit.width + _unitGap;
    // The digits' own middle, with their word after them.
    final place = area.shift(Offset(-extra / 2, 0));
    final top = area.top + (area.height - digits.cap) / 2;
    canvas.save();
    // With a word in the box, the box and the word stay still.
    if (unit == null) {
      canvas.translate(area.center.dx, area.center.dy + frame.rise);
      canvas.scale(frame.scale);
      canvas.translate(-area.center.dx, -area.center.dy);
    }
    _faded(canvas, area.inflate(8), frame.alpha, () {
      recapBlock(canvas, area, fill);
      canvas.saveLayer(area.inflate(8),
          Paint()..colorFilter = ColorFilter.mode(ink, BlendMode.srcIn));
      if (unit != null) {
        // On the number's baseline.
        unit.paint(canvas, place.center.dx + digits.width / 2 + _unitGap +
            unit.width / 2, top + digits.cap - unit.role.cap);
        // Growing toward the word, from the baseline they share.
        final foot = Offset(
            place.center.dx + digits.width / 2, top + digits.cap);
        canvas.translate(foot.dx, foot.dy);
        canvas.scale(frame.scale);
        canvas.translate(-foot.dx, -foot.dy);
      }
      digits.paint(canvas, place, top, frame.glyphs);
      canvas.restore();
    });
    canvas.restore();
  }

  void _faded(Canvas canvas, Rect area, double alpha, VoidCallback draw) {
    if (alpha <= 0) return;
    canvas.saveLayer(
        area, Paint()..color = RecapColors.opaque.withValues(alpha: alpha));
    draw();
    canvas.restore();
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
    for (final placed in _parts) {
      placed.digits?.dispose();
      placed.set?.dispose();
      placed.old?.dispose();
      placed.unit?.dispose();
    }
  }
}
