import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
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
                      RecapSpace.x16 * 2);
      final Size box;
      if (set == null) {
        box = part.artSize;
      } else if (part.fill == RecapFill.none) {
        box = Size(set.width, RecapSpace.snap(set.height));
      } else {
        final ink = set.height + (set.hangs ? part.role.drop : 0);
        box = Size(set.width + RecapSpace.x16 * 2,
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
      final gone = recapSpan(t - end - i * 0.04, 0, RecapMotion.leave);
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
      _part(canvas, placed, since, top + placed.top, tone);
      if (away > 0) canvas.restore();
      canvas.restore();
    }
    canvas.restore();
  }

  static double _risen(double since) =>
      RecapMotion.calm ? 1 : _land.transform(recapSpan(since, 0, _rise));

  void _part(Canvas canvas, _Placed placed, double since, double top,
      RecapTone tone) {
    final part = placed.part;
    final box = placed.box;
    final set = placed.set;
    if (set == null) {
      final p = _risen(since);
      canvas.save();
      canvas.translate(_centre, top + 16 * (1 - p));
      part.art!(canvas, since);
      canvas.restore();
      return;
    }
    final area =
        Rect.fromLTWH(_centre - box.width / 2, top, box.width, box.height);
    final boxed = part.fill != RecapFill.none;
    final ink = switch (part.fill) {
      RecapFill.colour => part.onBoxColour ?? tone.onBox,
      RecapFill.white => tone.onWhite,
      RecapFill.none => switch (part.ink) {
          RecapInkOf.main => tone.text,
          RecapInkOf.soft => tone.soft,
          RecapInkOf.glow => RecapTone.white,
          RecapInkOf.deep => RecapTone.deep,
        },
    };
    // Where the words' capitals start inside their place.
    final inside = boxed
        ? top + (box.height - set.height - (set.hangs ? part.role.drop : 0)) / 2
        : top + (box.height - set.height) / 2;
    if (boxed) {
      final fill = part.fill == RecapFill.white
          ? RecapTone.white
          : part.boxColour ?? tone.box;
      recapBlock(canvas, area, fill,
          wipe: recapWipe(since),
          draw: () => _words(canvas, placed, since, inside, ink, area));
      return;
    }
    if (part.ink == RecapInkOf.glow) _glow(canvas, area, since);
    _words(canvas, placed, since, inside, ink, null);
  }

  /// A soft lantern light behind the number.
  void _glow(Canvas canvas, Rect area, double since) {
    final shown = recapSpan(since, 0, 0.8);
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
    final tint = Paint()..colorFilter = ColorFilter.mode(ink, BlendMode.srcIn);
    if (placed.part.enter == RecapEnter.roll) {
      _roll(canvas, set, since, top, tint);
      return;
    }
    for (var i = 0; i < set.count; i++) {
      final p = _risen(since - i * _apart);
      if (p <= 0) continue;
      final painter = set.painter(i);
      final at = set.origin(i, _centre, top);
      final foot = top + role.cap + i * role.line + role.drop;
      final mask = box ??
          Rect.fromLTRB(at.dx - 8, foot - role.line - 8, at.dx + painter.width + 8,
              foot + 2);
      canvas.save();
      if (p < 1) canvas.clipRect(mask);
      final moved = at + Offset(0, (1 - p) * (role.cap + role.drop + 4));
      canvas.saveLayer((moved & painter.size).inflate(8), tint);
      painter.paint(canvas, moved);
      canvas.restore();
      canvas.restore();
    }
  }

  /// Digits turn over and settle one after another from the left.
  void _roll(Canvas canvas, RecapSet set, double since, double top,
      Paint tint) {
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
      final ends = 0.5 + 0.8 * nth / max(1, digits - 1);
      final still = RecapMotion.calm
          ? 0.0
          : (1 - _land.transform(recapSpan(since, 0, ends))) * (10 + nth);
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
      placed.set?.dispose();
    }
  }
}
