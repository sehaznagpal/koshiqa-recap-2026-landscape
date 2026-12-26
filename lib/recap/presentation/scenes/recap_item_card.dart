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
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_box.dart';

enum RecapCardKind {
  shoe,
  rocket,
  yoyo,
  crown,
  trophy,
  whistle,
  gloves,
  bullseye,
  clock,
  backpack,
}

/// What one picked-up item's card says.
class RecapCard {
  const RecapCard.rocket(
      {required this.lead,
      required this.tail,
      required this.count,
      required this.total})
      : kind = RecapCardKind.rocket,
        hero = '',
        after = '',
        places = const [];
  const RecapCard.side(this.kind,
      {required this.lead,
      required this.tail,
      this.hero = '',
      this.total = 0,
      this.count = 0,
      this.places = const []})
      : after = '';
  /// [places] are the first and last dates, set on the grid.
  const RecapCard.shoe(
      {required this.lead, required this.total, required this.places})
      : kind = RecapCardKind.shoe,
        hero = '',
        tail = '',
        after = '',
        count = 0;
  const RecapCard.yoyo(
      {required this.lead, required this.hero, required this.after})
      : kind = RecapCardKind.yoyo,
        tail = '',
        count = 0,
        total = 0,
        places = const [];
  const RecapCard.crown(
      {required this.lead, required this.hero, required this.after})
      : kind = RecapCardKind.crown,
        tail = '',
        count = 0,
        total = 0,
        places = const [];
  const RecapCard.trophy(
      {required this.lead,
      required this.hero,
      required this.tail,
      required this.after})
      : kind = RecapCardKind.trophy,
        count = 0,
        total = 0,
        places = const [];

  final RecapCardKind kind;
  final String lead, hero, tail, after;
  final int count, total;
  final List<String> places;

  RecapItem get item => switch (kind) {
        RecapCardKind.rocket => RecapItem.rocket,
        RecapCardKind.yoyo => RecapItem.yoyo,
        RecapCardKind.crown => RecapItem.queencrown,
        RecapCardKind.trophy => RecapItem.trophy,
        RecapCardKind.shoe => RecapItem.shoe,
        RecapCardKind.whistle => RecapItem.whistle,
        RecapCardKind.gloves => RecapItem.gloves,
        RecapCardKind.bullseye => RecapItem.bingo,
        RecapCardKind.clock => RecapItem.clock,
        RecapCardKind.backpack => RecapItem.backpack,
      };

  String get label => [
        lead,
        if (kind == RecapCardKind.rocket) '$count',
        if (kind != RecapCardKind.rocket && total > 0) '$total',
        hero,
        ...places,
        tail,
        after,
      ].where((part) => part.isNotEmpty).join(' ');

  /// Seconds from the card starting to rise to its last words settling.
  double get settles => switch (kind) {
        RecapCardKind.rocket => 3.9,
        RecapCardKind.yoyo => 3.6,
        RecapCardKind.crown => 3.8,
        RecapCardKind.trophy => 3.7,
        RecapCardKind.shoe => RecapItemCard.shoeSettles,
        _ => RecapItemCard.settleOf(kind),
      };

  /// How long the item takes to drop into his shell after the tap.
  static const double fall = 0.6;
}

/// The box, the lead's ink, the hero's ink, and the punchline's strip and ink.
typedef _Look = (Color, Color, Color, Color, Color);

const _Look _blue = (
  Color(0xFF1668E3),
  Color(0xFFFFF2C6),
  Color(0xFFFFFFFF),
  Color(0xFFFFF2C6),
  Color(0xFF0B1440)
);

const Map<RecapCardKind, _Look> _looks = {
  RecapCardKind.rocket: (
    Color(0xFF14214F),
    Color(0xFFCDD6FF),
    Color(0xFFFFD562),
    Color(0xFFFFD562),
    Color(0xFF14214F)
  ),
  RecapCardKind.gloves: (
    Color(0xFFD9363E),
    Color(0xFF1A0506),
    Color(0xFFFFFFFF),
    Color(0xFF1A0506),
    Color(0xFFFFD562)
  ),
  RecapCardKind.backpack: _blue,
  RecapCardKind.yoyo: _blue,
  RecapCardKind.shoe: (
    Color(0xFFF7923A),
    Color(0xFF2B1205),
    Color(0xFF14235C),
    Color(0xFF2B1205),
    Color(0xFFFFF4DF)
  ),
  RecapCardKind.crown: (
    Color(0xFFF7C63F),
    Color(0xFF4A2E05),
    Color(0xFFA3123A),
    Color(0xFF2B1A05),
    Color(0xFFFFE27A)
  ),
  RecapCardKind.trophy: (
    Color(0xFF14214F),
    Color(0xFFCDD6FF),
    Color(0xFFFFD562),
    Color(0xFFFFD562),
    Color(0xFF2B1A05)
  ),
};

/// Cards with no box take their inks from what reads on the sky.
const _Look _onNight = (
  Color(0x00000000),
  Color(0xFFFFFFFF),
  Color(0xFFFFE27A),
  Color(0xFFFFFFFF),
  Color(0xFF14235C)
);
const _Look _onDay = (
  Color(0x00000000),
  Color(0xFF14235C),
  Color(0xFFA3123A),
  Color(0xFF14235C),
  Color(0xFFFFFFFF)
);

/// [support] and [closing] are the contest cards' plain lines, with no strip.
enum _Role { lead, hero, punch, support, closing }

/// The card that rises out of a picked-up item. Every card has the same width
/// and top, and is as tall as what is in it: the item over the top edge, the
/// top line, the hero, the closing line and, below them, any graphic.
class RecapItemCard {
  RecapItemCard(this.card, this.stage, {this.ink, this.left = false});

  /// Whether its words are set from the left; cards take turns.
  final bool left;

  /// Set for a card with no box, straight on the sky.
  final Color? ink;

  bool get _bare =>
      card.kind == RecapCardKind.whistle ||
      card.kind == RecapCardKind.bullseye ||
      card.kind == RecapCardKind.clock;

  static double settleOf(RecapCardKind kind) => switch (kind) {
        RecapCardKind.whistle ||
        RecapCardKind.gloves ||
        RecapCardKind.bullseye ||
        RecapCardKind.clock =>
          2.2,
        RecapCardKind.backpack => 2.6,
        _ => 4.2,
      };

  final RecapCard card;
  final RecapStage stage;
  final Map<String, List<RecapInkLine>> _cache = {};

  _Look get _look =>
      _looks[card.kind] ??
      ((ink ?? RecapColors.opaque).computeLuminance() > 0.4
          ? _onNight
          : _onDay);

  static const double width = RecapDimens.designWidth * 0.84;
  static const double _art = 112;
  static const double _pad = 28;
  static const double _inner = width - _pad * 2;
  static const double _gap = RecapLayout.gap;
  static const double _below = 28;
  static const double _mid = width / 2;
  static const double _top = RecapDimens.skyTop + _art / 2;
  static const double _crownSide = 130;

  RecapType get _type => RecapType.of(switch (card.kind) {
        RecapCardKind.trophy => 0,
        RecapCardKind.rocket ||
        RecapCardKind.yoyo ||
        RecapCardKind.crown =>
          1,
        RecapCardKind.shoe => 2,
        _ => 3,
      });

  TextStyle _face(_Role role, double size) => switch (role) {
        _Role.lead => _type
            .bodyAt(RecapLayout.kicker)
            .copyWith(letterSpacing: RecapLayout.kicker * 0.1),
        _Role.hero => _type.displayAt(size),
        _Role.punch => _type.bodyAt(RecapLayout.support),
        _Role.support => _type.subAt(RecapLayout.support),
        _Role.closing => _type.aside,
      };

  List<RecapInkLine> _lines(String value, _Role role, double size) =>
      _cache['$value|$role|$size'] ??= role == _Role.closing
          ? _closing(value)
          : RecapInkLine.wrap(
              role == _Role.lead ? value.toUpperCase() : value,
              _face(role, size),
              maxWidth: role == _Role.punch ? _inner - 20 : _inner);

  /// On one line, unless that takes it under 14.
  List<RecapInkLine> _closing(String value) {
    final style = _face(_Role.closing, 0);
    final one = RecapInkLine(value, style, maxWidth: _inner);
    if (one.style.fontSize! >= 14) return [one];
    one.dispose();
    return RecapInkLine.wrap(value, style.copyWith(fontSize: 14),
        maxWidth: _inner);
  }

  /// Fades and rises what [draw] puts in [area], [t] seconds into arriving.
  void _arrive(Canvas canvas, Rect area, double t, VoidCallback draw) {
    final enter = Curves.easeOutCubic.transform(recapSpan(t, 0, 0.45));
    if (enter <= 0) return;
    canvas.saveLayer(area.inflate(16),
        Paint()..color = RecapColors.opaque.withValues(alpha: enter));
    canvas.translate(0, (1 - enter) * 12);
    draw();
    canvas.restore();
  }

  /// Sets [value] with its ink starting at [top] and returns where it ends.
  /// The punchline stands on a strip. Nothing is drawn without a canvas.
  double _say(Canvas? canvas, String value, double top, double t,
      {_Role role = _Role.lead, double size = RecapLayout.statement}) {
    final lines = _lines(value, role, size);
    final strip = role == _Role.punch;
    final tall =
        lines.fold(-_gap, (double h, l) => h + l.ascent + l.descent + _gap) +
            (strip ? 16 : 0);
    if (canvas != null) {
      final widest = lines.fold(0.0, (w, l) => max(w, l.width));
      final wide = widest + (strip ? 20 : 0);
      final x = left ? _pad : _mid - wide / 2;
      _arrive(canvas, Rect.fromLTWH(x, top, wide, tall), t, () {
        if (strip) {
          canvas.drawRect(
              Rect.fromLTWH(x, top, wide, tall), Paint()..color = _look.$4);
        }
        var y = top + (strip ? 8 : 0);
        for (final line in lines) {
          final at = strip
              ? x + 10 + (left ? 0 : (widest - line.width) / 2)
              : (left ? x : _mid - line.width / 2);
          line.paint(
              canvas,
              at,
              y + line.ascent,
              switch (role) {
                _Role.lead || _Role.support || _Role.closing => _look.$2,
                _Role.hero => _look.$3,
                _Role.punch => _look.$5,
              });
          y += line.ascent + line.descent + _gap;
        }
      });
    }
    return top + tall;
  }

  /// How far a growing card has opened, from [at].
  static double _grown(double s, double at) =>
      Curves.easeInOutCubic.transform(recapSpan(s, at, at + 0.4));

  /// The big number at [shown] of [full], with a hard shadow under it.
  double _hero(
      Canvas? canvas, String shown, String full, double top, double t,
      {bool shadow = true}) {
    final line = _lines(full, _Role.hero, RecapLayout.number).first;
    final bottom = top + line.ascent + line.descent;
    if (canvas == null) return bottom;
    final x = left ? _pad : _mid - line.width / 2;
    _arrive(canvas, Rect.fromLTWH(x, top, line.width, bottom - top), t, () {
      for (final (offset, colour) in [
        if (shadow) (const Offset(3, 3), const Color(0x40000000)),
        (Offset.zero, _look.$3),
      ]) {
        final painter = TextPainter(
            text: TextSpan(
                text: shown, style: line.style.copyWith(color: colour)),
            textDirection: TextDirection.ltr)
          ..layout();
        painter.paint(
            canvas,
            Offset(
                    left ? _pad : _mid - painter.width / 2,
                    top +
                        line.ascent -
                        painter.computeDistanceToActualBaseline(
                            TextBaseline.alphabetic)) +
                offset);
        painter.dispose();
      }
    });
    return bottom;
  }

  double _lead(Canvas? canvas, double s) =>
      _say(canvas, card.lead, _art / 2 + 12, s - 0.5) + _gap;

  void _item(Canvas canvas, Offset centre, double side) => stage.image(
      canvas,
      stage.art.items[card.item]!,
      Rect.fromCenter(center: centre, width: side, height: side));

  /// Lays the card out, drawing it if there is a canvas, and returns its
  /// height.
  double _content(Canvas? canvas, double s) => switch (card.kind) {
        RecapCardKind.rocket => _rocket(canvas, s),
        RecapCardKind.yoyo => _yoyo(canvas, s),
        RecapCardKind.crown => _crown(canvas, s),
        RecapCardKind.trophy => _trophy(canvas, s),
        RecapCardKind.shoe => _shoe(canvas, s),
        RecapCardKind.whistle => _whistle(canvas, s),
        RecapCardKind.gloves => _gloves(canvas, s),
        RecapCardKind.bullseye => _bullseye(canvas, s),
        RecapCardKind.clock => _clock(canvas, s),
        RecapCardKind.backpack => _backpack(canvas, s),
      };

  /// [text] on one line, shrunk if it must be.
  RecapInkLine _one(String text, TextStyle style) =>
      (_cache['one|$text|${style.fontSize}|${style.fontFamily}'] ??= [
        RecapInkLine(text, style, maxWidth: _inner)
      ])
          .first;

  RecapInkLine _small(String text) =>
      _one(text, _type.subAt(RecapLayout.support));
  RecapInkLine _big(String text) =>
      _one(text, _type.displayAt(RecapLayout.statement));

  /// Centred, its x-height or cap height at [top]. Returns its baseline.
  double _centred(Canvas? canvas, RecapInkLine line, double top, Color colour,
      [double opacity = 1]) {
    final base = top + line.optical;
    if (canvas != null) {
      line.paint(canvas, _mid - line.width / 2, base, colour, opacity);
    }
    return base;
  }

  /// Where the whistle is, in the card's own space.
  Offset _from = Offset.zero;

  /// Three rings out from the whistle, the letters lifting as each passes.
  double _whistle(Canvas? canvas, double s) {
    final lead = _small(card.lead);
    final number = _one('${card.total}', _type.displayAt(RecapLayout.number));
    final unit = _big(RecapStrings.times);
    final first = lead.optical + 18 + number.optical;
    final height = first;
    if (canvas == null) return height;
    final radii = [
      for (var i = 0; i < 3; i++)
        if (recapSpan(s, 0.1 + i * 0.35, 1.4 + i * 0.35) case final p
            when p > 0 && p < 1)
          (30 + 520 * p, 1 - p)
    ];
    for (final (radius, strength) in radii) {
      canvas.drawCircle(
          _from,
          radius,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4
            ..color = _look.$2.withValues(alpha: 0.45 * strength));
    }
    void ripple(RecapInkLine line, double x, double base, Color colour) {
      final whole = TextPainter(
          text: TextSpan(text: line.text, style: line.style),
          textDirection: TextDirection.ltr)
        ..layout();
      for (var i = 0; i < line.text.length; i++) {
        final letter = TextPainter(
            text: TextSpan(
                text: line.text[i], style: line.style.copyWith(color: colour)),
            textDirection: TextDirection.ltr)
          ..layout();
        final at = x +
            whole.getOffsetForCaret(TextPosition(offset: i), Rect.zero).dx;
        final far = (Offset(at, base) - _from).distance;
        var lift = 0.0;
        for (final (radius, _) in radii) {
          lift = max(lift, 3 * exp(-pow((radius - far) / 24, 2)));
        }
        letter.paint(
            canvas,
            Offset(
                at,
                base -
                    lift -
                    letter.computeDistanceToActualBaseline(
                        TextBaseline.alphabetic)));
        letter.dispose();
      }
      whole.dispose();
    }

    var base = lead.optical;
    ripple(lead, _mid - lead.width / 2, base, _look.$2);
    base += 18 + number.optical;
    final left = _mid - (number.width + 9 + unit.width) / 2;
    ripple(number, left, base, _look.$2);
    ripple(unit, left + number.width + 9,
        base - (number.optical - unit.optical) / 2, _look.$2);
    return height;
  }

  /// The one pair on the top edge bumps together twice, and the number and bar
  /// fill as one.
  double _gloves(Canvas? canvas, double s) {
    final fill = Curves.easeOutCubic.transform(recapSpan(s, 0.45, 1.15));
    final lead = _small(card.lead);
    final number = _one('${card.total}', _type.displayAt(RecapLayout.number));
    final stop = card.tail.indexOf('. ');
    final matches = _small(card.tail.substring(0, stop + 1));
    final next = _small(card.tail.substring(stop + 2));
    var y = _art / 2 + 12;
    y = _centred(canvas, lead, y, _look.$2) + 18;
    final base = y + number.optical;
    if (canvas != null) {
      final painter = TextPainter(
          text: TextSpan(
              text: '${(card.total * fill).round()}',
              style: number.style.copyWith(color: _look.$3)),
          textDirection: TextDirection.ltr)
        ..layout();
      painter.paint(
          canvas,
          Offset(
              _mid - painter.width / 2,
              base -
                  painter.computeDistanceToActualBaseline(
                      TextBaseline.alphabetic)));
      painter.dispose();
    }
    y = _centred(canvas, matches, base + 20, _look.$2) + 32;
    y = _centred(canvas, next, y, _look.$2);
    final top = y + _below;
    final height = top + 16 + _pad;
    if (canvas == null) return height;
    canvas.drawRect(Rect.fromLTWH(_pad, top, _inner, 16),
        Paint()..color = const Color(0x55000000));
    final share = card.count == 0 ? 0.0 : card.total / card.count;
    canvas.drawRect(Rect.fromLTWH(_pad, top, _inner * share * fill, 16),
        Paint()..color = const Color(0xFFFFD562));
    // Two bumps, a spark at each.
    final gap = 14 * sin(2 * pi * recapSpan(s, 0.3, 1.1)).abs();
    final image = stage.art.items[card.item]!;
    final left = Offset(_mid - gap / 2, 0), right = Offset(_mid + gap / 2, 0);
    recapCord(
        canvas,
        recapWrist(left, _art, true),
        Offset(_mid, -63 + gap * 0.9),
        recapWrist(right, _art, false),
        _art / 54);
    recapGlove(canvas, image, left, _art, true);
    recapGlove(canvas, image, right, _art, false);
    for (final hit in const [0.7, 1.1]) {
      if (s < hit || s > hit + 0.12) continue;
      final paint = Paint()..color = const Color(0xFFFFF4C2);
      for (final (dx, dy) in const [(0.0, -30.0), (0.0, 30.0), (0.0, -42.0)]) {
        canvas.drawRect(
            Rect.fromCenter(
                center: Offset(_mid + dx, dy), width: 5, height: 9),
            paint);
      }
      canvas.drawRect(
          Rect.fromCenter(
              center: const Offset(_mid, -34), width: 17, height: 5),
          paint);
    }
    return height;
  }

  /// The target is the hero, the count in its red centre, four darts round it.
  double _bullseye(Canvas? canvas, double s) {
    const radius = 80.0, red = Color(0xFFE5484D), cream = Color(0xFFFFF4DF);
    final lead = _small(card.lead);
    final number = _one('${card.total}', _type.displayAt(RecapLayout.number));
    final after = _big(card.tail);
    final top = lead.optical + 18;
    final centre = Offset(_mid, top + radius);
    final height = centre.dy + radius + 20 + after.optical;
    if (canvas == null) return height;
    _centred(canvas, lead, 0, _look.$2);
    _centred(canvas, after, centre.dy + radius + 20, _look.$2);
    // One small shake as they land.
    final since = s - 0.4;
    final shake = since > 0 && since < 0.3
        ? sin(since * 50) * 4 * (1 - since / 0.3)
        : 0.0;
    final at = centre + Offset(shake, 0);
    for (final (r, colour) in const [
      (radius, red),
      (68.0, cream),
      (56.0, red),
      (48.0, cream),
      (44.0, red),
    ]) {
      canvas.drawCircle(at, r, Paint()..color = colour);
    }
    number.paint(canvas, _mid - number.width / 2 + shake,
        at.dy + number.optical / 2, cream);
    final fly = Curves.easeIn.transform(recapSpan(s, 0.2, 0.4));
    if (fly <= 0) return height;
    for (var i = 0; i < 4; i++) {
      final out = Offset.fromDirection(pi / 4 + i * pi / 2);
      final tip = at + out * (62 + 90 * (1 - fly));
      canvas.drawLine(
          tip,
          tip + out * 22,
          Paint()
            ..strokeWidth = 4
            ..color = const Color(0xFF2B1A05));
      canvas.drawCircle(
          tip + out * 22, 5, Paint()..color = const Color(0xFF1668E3));
      canvas.drawCircle(tip, 3, Paint()..color = const Color(0xFF2B1A05));
    }
    return height;
  }

  /// A flip clock that turns once from nought to the count.
  double _clock(Canvas? canvas, double s) {
    const wide = 62.0, tall = 92.0, space = 8.0;
    const navy = Color(0xFF14235C), cream = Color(0xFFFFF4DF);
    final lead = _small(card.lead);
    final after = _big(card.tail);
    final name = _one(card.hero, _type.bodyAt(RecapLayout.support));
    final top = lead.optical + 18;
    final said = top + tall + 20 + after.optical;
    final strip = name.ascent + name.descent + 16;
    final height = said + 24 + strip;
    if (canvas == null) return height;
    _centred(canvas, lead, 0, _look.$2);
    _centred(canvas, after, top + tall + 20, _look.$2);
    // Stuck on once the sun is up.
    final stuck =
        Curves.easeOutCubic.transform(recapSpan(s, 1.5, 1.9));
    if (stuck > 0) {
      final area = Rect.fromLTWH(_mid - name.width / 2 - 12 - (1 - stuck) * 80,
          said + 24, name.width + 24, strip);
      canvas.save();
      canvas.translate(area.center.dx, area.center.dy);
      canvas.rotate(-2 * pi / 180);
      canvas.translate(-area.center.dx, -area.center.dy);
      canvas.drawRect(area, Paint()..color = navy.withValues(alpha: stuck));
      name.paint(canvas, area.left + 12, area.top + 8 + name.ascent, cream,
          stuck);
      canvas.restore();
    }
    final digits = '${card.total}'.padLeft(2, '0');
    final flip = Curves.easeInOut.transform(recapSpan(s, 0.3, 0.8));
    var x = _mid - (digits.length * (wide + space) - space) / 2;
    final style = _type.displayAt(RecapLayout.number).copyWith(color: navy);
    for (var i = 0; i < digits.length; i++) {
      final tile = Rect.fromLTWH(x, top, wide, tall);
      final middle = tile.center.dy;
      // One half of the tile showing [digit], folded to [open] of itself.
      void half(String digit, bool upper, double open) {
        if (open <= 0) return;
        canvas.save();
        canvas.translate(0, middle);
        canvas.scale(1, open);
        canvas.translate(0, -middle);
        canvas.clipRect(upper
            ? Rect.fromLTRB(x, top, x + wide, middle)
            : Rect.fromLTRB(x, middle, x + wide, top + tall));
        // Stepped pixel corners.
        final paint = Paint()
          ..color = cream
          ..isAntiAlias = false;
        canvas.drawRect(
            Rect.fromLTRB(x + 8, top, x + wide - 8, top + tall), paint);
        canvas.drawRect(
            Rect.fromLTRB(x + 4, top + 4, x + wide - 4, top + tall - 4), paint);
        canvas.drawRect(
            Rect.fromLTRB(x, top + 8, x + wide, top + tall - 8), paint);
        final painter = TextPainter(
            text: TextSpan(text: digit, style: style),
            textDirection: TextDirection.ltr)
          ..layout();
        painter.paint(canvas,
            tile.center - Offset(painter.width / 2, painter.height / 2));
        painter.dispose();
        canvas.restore();
      }

      half(digits[i], true, 1);
      half(flip < 1 ? '0' : digits[i], false, 1);
      if (flip < 0.5) half('0', true, 1 - flip * 2);
      if (flip >= 0.5 && flip < 1) half(digits[i], false, flip * 2 - 1);
      canvas.drawRect(Rect.fromLTWH(x, middle - 1, wide, 2),
          Paint()..color = const Color(0x5514235C));
      x += wide + space;
    }
    return height;
  }

  /// The first line, then the box grows as the pills tumble out of the pack,
  /// and again for the last line under them.
  double _backpack(Canvas? canvas, double s) {
    const tall = 28.0, space = 6.0, navy = Color(0xFF14235C);
    const fills = [
      (Color(0xFFFFF4DF), Color(0xFFD9C79C)),
      (Color(0xFFFFE58A), Color(0xFFD6B23C)),
      (Color(0xFFFFD6E0), Color(0xFFDB93A6)),
      (Color(0xFFE3D6FB), Color(0xFFA993D6)),
    ];
    final lead = _small(card.lead);
    final hero = _big(card.hero);
    final after = _small(card.tail);
    var y = _art / 2 + 12;
    y = _centred(canvas, lead, y, _look.$2) + 18;
    y = _centred(canvas, hero, y, _look.$3);
    final top = y + _below;
    final pills = top + 2 * tall + space;
    final last = pills + 24 + after.optical;
    final height = y +
        (pills - y) * _grown(s, 0.7) +
        (last - pills) * _grown(s, 1.75) +
        _pad;
    if (canvas != null) {
      _centred(canvas, after, pills + 24, _look.$2, recapSpan(s, 2, 2.3));
    }
    if (canvas == null) return height;
    final labels = [
      for (final place in card.places) _one(place, _type.bodyAt(13))
    ];
    for (var r = 0; r < 2; r++) {
      final row = r == 0
          ? [for (var i = 0; i < 4 && i < labels.length; i++) i]
          : [for (var i = 4; i < labels.length; i++) i];
      final wide =
          row.fold(-space, (w, i) => w + labels[i].width + 16 + space);
      // Fourteen at the sides, so four fit a row.
      final fit = min(1.0, (width - 28) / wide);
      var x = _mid - wide * fit / 2;
      for (final i in row) {
        final chip = (labels[i].width + 16) * fit;
        final p = Curves.easeOutCubic
            .transform(recapSpan(s, 1 + i * 0.06, 1.35 + i * 0.06));
        if (p > 0) {
          final home = Offset(x + chip / 2, top + r * (tall + space) + tall / 2);
          final at = Offset.lerp(const Offset(_mid, 0), home, p)!;
          final pill = RRect.fromRectAndRadius(
              Rect.fromCenter(
                  center: Offset.zero, width: chip, height: tall),
              const Radius.circular(tall / 2));
          final (fill, edge) = fills[i % fills.length];
          canvas.save();
          canvas.translate(at.dx, at.dy);
          canvas.rotate((i.isEven ? 0.5 : -0.5) * (1 - p));
          canvas.drawRRect(pill, Paint()..color = fill);
          canvas.drawRRect(
              pill,
              Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = 1.5
                ..color = edge);
          canvas.scale(fit);
          labels[i].paint(canvas, -labels[i].width / 2,
              labels[i].optical / 2, navy);
          canvas.restore();
        }
        x += chip + space * fit;
      }
    }
    _item(canvas, const Offset(_mid, 0), _art);
    return height;
  }

  /// Seconds until everything on the shoe's card is in.
  static const double shoeSettles = 2.2;

  /// A square a day, a shoe print stamped on each as the number counts.
  double _shoe(Canvas? canvas, double s) {
    final days = (card.total *
            Curves.easeOutCubic.transform(recapSpan(s, 0.45, 1.15)))
        .round();
    final number =
        _lines('${card.total}', _Role.hero, RecapLayout.number).first;
    final unit = (_cache['unit'] ??= [
      RecapInkLine(
          RecapStrings.daysUnit, _type.displayAt(RecapLayout.statement))
    ])
        .first;
    final dates = _cache['dates'] ??= [
      for (final date in card.places)
        RecapInkLine(date, _type.bodyAt(RecapLayout.label))
    ];
    const columns = 13, cell = _inner / columns, space = 9.0;
    final rows = (card.total / columns).ceil();
    // All in place from the start: lead, number, captions and squares.
    final lead = _say(canvas, card.lead, _art / 2 + 12, 9);
    final base = lead + 18 + number.ascent;
    final first = base + 28 + dates.first.ascent;
    final top = first + dates.first.descent + 8;
    final last = top + rows * cell + 8 + dates.last.ascent;
    final height = last + dates.last.descent + _pad;
    if (canvas == null) return height;
    final left = _mid - (number.width + space + unit.width) / 2;
    final painter = TextPainter(
        text: TextSpan(
            text: '$days', style: number.style.copyWith(color: _look.$3)),
        textDirection: TextDirection.ltr)
      ..layout();
    painter.paint(
        canvas,
        Offset(
            left + number.width - painter.width,
            base -
                painter.computeDistanceToActualBaseline(
                    TextBaseline.alphabetic)));
    painter.dispose();
    unit.paint(canvas, left + number.width + space, base, _look.$3);
    dates.first.paint(canvas, _pad, first, _look.$2);
    dates.last.paint(canvas, width - _pad - dates.last.width, last, _look.$2);
    const seen = 1.0;
    const ink = Color(0xFF2B1205);
    for (var i = 0; i < card.total; i++) {
      final at = Offset(_pad + (i % columns) * cell + cell / 2,
          top + (i ~/ columns) * cell + cell / 2);
      final stamped = i < days;
      canvas.drawRect(
          Rect.fromCenter(center: at, width: cell - 3, height: cell - 3),
          Paint()
            ..color = (stamped ? const Color(0xFFFFF4DF) : ink)
                .withValues(alpha: (stamped ? 1 : 0.18) * seen));
      if (!stamped) continue;
      // A sole and a heel.
      final paint = Paint()..color = ink.withValues(alpha: seen);
      canvas.save();
      canvas.translate(at.dx, at.dy);
      canvas.rotate(i.isEven ? 0.35 : -0.35);
      canvas.drawOval(
          const Rect.fromLTWH(-3.5, -6, 7, 8), paint);
      canvas.drawOval(
          const Rect.fromLTWH(-2.5, 3, 5, 4), paint);
      canvas.restore();
    }
    _item(canvas, const Offset(_mid, 0), _art);
    return height;
  }

  /// [s] is the time since the card began to rise out of [from], [fallen] the
  /// time since the tap, and [shell] where the item goes.
  void paint(Canvas canvas, double height,
      {required double s,
      required double fallen,
      required Offset from,
      required Offset shell}) {
    if (s < 0 || fallen >= RecapCard.fall) return;
    const centre = RecapDimens.designWidth / 2;
    final tall = _content(null, s);
    // Sized for its grown height, so only the bottom edge ever moves.
    final fit = min(1.0,
        (RecapStage.headTop(height) - 12 - _top) / _content(null, 99));
    final rest = Offset(centre, _top + tall * fit / 2);

    if (_bare) {
      // No box to rise: the words are simply there.
      final stay = recapSpan(s, 0, 0.3) *
          (1 - recapSpan(fallen, 0, RecapCard.fall));
      // The target sits a little higher.
      final down = card.kind == RecapCardKind.bullseye ? 48.0 : 72.0;
      _from = from - Offset(centre - width / 2, down);
      canvas.saveLayer(RecapDimens.screen(height),
          Paint()..color = RecapColors.opaque.withValues(alpha: stay));
      canvas.translate(centre - width / 2, down);
      _content(canvas, s);
      canvas.restore();
      return;
    }

    final up = Curves.easeOutCubic.transform(recapSpan(s, 0, 0.55));
    final away =
        Curves.easeInCubic.transform(recapSpan(fallen, 0, RecapCard.fall));
    final middle = Offset.lerp(Offset.lerp(from, rest, up)!, shell, away)!;
    final scale = fit * (0.12 + 0.88 * up) * (1 - 0.92 * away);
    final crowned = card.kind == RecapCardKind.crown;
    if (crowned) {
      _sunRays(canvas, height, middle - Offset(0, tall / 2 * scale), s,
          up * (1 - recapSpan(fallen, 0, RecapCard.fall)));
    }

    // The gloves' bump gives the box one small shake.
    final bump = card.kind == RecapCardKind.gloves
        ? sin(recapSpan(s, 0.7, 1.1) * pi * 4) * 5 * (1 - recapSpan(s, 0.7, 1.1))
        : 0.0;
    canvas.save();
    canvas.translate(middle.dx + bump, middle.dy);
    canvas.scale(scale);
    canvas.translate(-width / 2, -tall / 2);
    recapFrame(canvas, Size(width, tall),
        fill: _looks[card.kind]!.$1, alpha: 1 - away);
    if (away == 0) _content(canvas, s);
    canvas.restore();
    // The item itself is what goes into the shell.
    if (away > 0) {
      final high = Offset(centre, _top);
      final side = (crowned ? _crownSide : _art) * fit;
      _item(canvas, Offset.lerp(high, shell, away)!,
          side + (20 - side) * away);
    }
  }

  /// The number and the dots it counts, a rocket that flies up through them
  /// and out over the top, and then room for the last line under the dots.
  double _rocket(Canvas? canvas, double s) {
    const big = _art * 0.7;
    // Lift off after a rumble, past the top, then back to rest on the edge.
    const rumbles = 1.0, leaves = 1.4, peaks = 2.6, settled = 3.0;
    final stop = card.tail.indexOf('. ');
    final closing = card.tail.substring(stop + 2);
    // All but the closing line is there from the start.
    final there = s - 0.1;
    var y = _lead(canvas, there + 0.5) + 6;
    final fly = Curves.easeInCubic.transform(recapSpan(s, leaves, peaks));
    const columns = 10, across = width * 0.6, gap = across / columns;
    final rows = (card.total / columns).ceil();
    final lit = (card.count * recapSpan(fly, 0.1, 0.8)).round();
    y = _hero(canvas, '$lit', '${card.count}', y, there);
    y = _say(canvas, card.tail.substring(0, stop + 1), y + 18, there);
    final top = y + _below;
    final end = top + rows * gap;
    // Only once the rocket has settled at the top.
    final after = _say(canvas, closing, end + RecapLayout.punch, s - 3.35,
        role: _Role.hero, size: 26);
    final open = _grown(s, settled + 0.1);
    final height = end + (after - end) * open + _pad;
    if (canvas == null) return height;

    final seen = recapSpan(s, 0.1, 0.5);
    for (var i = 0; i < card.total; i++) {
      // Lit from the bottom row up, as it passes.
      final x = _mid + (i % columns - (columns - 1) / 2) * gap;
      final dot = top + (rows - 1 - i ~/ columns) * gap + gap / 2;
      canvas.drawCircle(
          Offset(x, dot),
          gap * 0.32,
          Paint()
            ..color = (i < lit
                    ? const Color(0xFFFFC93C)
                    : const Color(0xFF3A4880))
                .withValues(alpha: seen));
    }

    // It waits astride the bottom edge.
    final start = end + _pad + 4;
    const over = -26.0;
    double heightAt(double time) => time < peaks
        ? start +
            (over - start) *
                Curves.easeInCubic.transform(recapSpan(time, leaves, peaks))
        : over * (1 - Curves.easeInOut.transform(recapSpan(time, peaks, settled)));
    void pixel(double x, double y, double side, Color colour, double alpha) =>
        canvas.drawRect(
            Rect.fromCenter(center: Offset(x, y), width: side, height: side),
            Paint()
              ..isAntiAlias = false
              ..color = colour.withValues(alpha: alpha.clamp(0, 1)));
    const smoke = Color(0xFFCDD6FF);

    // Small puffs at the pad while it rumbles.
    for (var i = 0; i < 6; i++) {
      final age = recapSpan(s, rumbles + i * 0.07, rumbles + 0.5 + i * 0.07);
      if (age <= 0 || age >= 1) continue;
      final way = i.isEven ? -1.0 : 1.0;
      pixel(_mid + way * (8 + 34 * age), start + big * 0.45 - 10 * age,
          6 + 8 * age, smoke, 0.6 * (1 - age));
    }
    // A short trail that fades behind it.
    for (var i = 1; i <= 10; i++) {
      final then = s - i * 0.05;
      if (then < leaves || then > peaks) continue;
      pixel(_mid + (i.isEven ? 3 : -3), heightAt(then) + big * 0.5,
          6 + i * 0.8, smoke, 0.5 * (1 - i / 11));
    }

    final grown = recapSpan(s, 0.2, 0.7);
    if (grown <= 0) return height;
    final shake = s >= rumbles && s < leaves ? sin(s * 90) * 2.5 : 0.0;
    final at = Offset(_mid + shake, heightAt(s));
    // The art leans 45 degrees: stood upright to fly, tilted back to rest.
    final upright =
        Curves.easeInOutCubic.transform(recapSpan(s, 0.7, rumbles)) *
            (1 - Curves.easeInOutCubic.transform(recapSpan(s, peaks, settled)));
    // More flame in line under its own, going out as it settles.
    if (s >= rumbles && upright > 0.01) {
      final tick = (stage.world.clock * 14).floor().isEven;
      const flames = [Color(0xFFFFE27A), Color(0xFFFF9B3D), Color(0xFFE5484D)];
      for (var i = 0; i < 3; i++) {
        pixel(at.dx, at.dy + big * 0.5 + i * 7, 10.0 - i * 3 + (tick ? 2 : 0),
            flames[i], upright);
      }
    }
    canvas.save();
    canvas.translate(at.dx, at.dy);
    canvas.rotate(-pi / 4 * upright);
    _item(canvas, Offset.zero, big * grown);
    canvas.restore();

    // A few pixel stars as it bursts out.
    final burst = recapSpan(s, peaks - 0.2, settled + 0.3);
    if (burst > 0 && burst < 1) {
      for (var i = 0; i < 7; i++) {
        final angle = -pi * (i + 0.5) / 7;
        final far = 34 + 58 * Curves.easeOut.transform(burst);
        final star = Offset(cos(angle), sin(angle) * 0.7) * far;
        for (final (dx, dy) in const [(0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)]) {
          pixel(star.dx + _mid + dx * 4, star.dy + dy * 4, 4,
              const Color(0xFFFFE27A), 1 - burst);
        }
      }
    }
    return height;
  }

  /// A yo-yo on a string from the top edge, played in its own space above the
  /// words.
  double _yoyo(Canvas? canvas, double s) {
    const zone = 100.0, side = 40.0, low = zone - side / 2 - 2;
    final y = _say(canvas, card.lead, zone + 12, s - 0.1, role: _Role.support);
    // Snapped back up, the box grows once for both lines.
    final answer = y + RecapLayout.punch;
    final hero = _lines(card.hero, _Role.hero, RecapLayout.statement);
    final bottom =
        _say(canvas, card.hero, answer, s - 2.55, role: _Role.hero);
    // 24 under the answer's baseline, to the top of its letters.
    final ask = _lines(card.after, _Role.closing, RecapLayout.statement).first;
    final under = bottom - hero.last.descent + 24 - (ask.ascent - ask.optical);
    final after = _say(canvas, card.after, under, s - 3, role: _Role.closing);
    final height = y + (after - y) * _grown(s, 2.3) + _pad;
    if (canvas == null) return height;
    // Slowly down, spinning there, snapped up, then a gentle bob.
    final down = Curves.easeInOut.transform(recapSpan(s, 0.5, 1.5));
    final up = Curves.easeInCubic.transform(recapSpan(s, 2.1, 2.4));
    final bobbing = recapSpan(s, 2.4, 2.8);
    final at = 24 +
        (low - 24) * down * (1 - up) +
        bobbing * (12 - 12 * cos(stage.world.clock * 2.6));
    canvas.drawLine(
        const Offset(_mid, 6),
        Offset(_mid, at),
        Paint()
          ..strokeWidth = 2
          ..color = RecapColors.opaque);
    canvas.save();
    canvas.translate(_mid, at);
    canvas.rotate(s < 2.4 ? s * 14 : 2.4 * 14);
    _item(canvas, Offset.zero, side);
    canvas.restore();
    return height;
  }

  /// The crown floats down onto the top edge, worn by the card.
  double _crown(Canvas? canvas, double s) {
    // Header and number there from the start.
    final there = s - 0.1;
    final top = _lead(null, there + 0.5) - _gap + 18;
    final number = _lines(card.hero, _Role.hero, RecapLayout.number).first;
    final foot = top + number.ascent + number.descent;
    final after = _say(null, card.after, foot + RecapLayout.punch, 0,
        role: _Role.closing);
    final height = foot + (after - foot) * _grown(s, 2.9) + _pad;
    _lead(canvas, there + 0.5);
    _hero(canvas, card.hero, card.hero, top, there, shadow: false);
    _say(canvas, card.after, foot + RecapLayout.punch, s - 3.1,
        role: _Role.closing);
    if (canvas != null && s > 1.2) {
      final down = Curves.easeOutSine.transform(recapSpan(s, 1.2, 2.8));
      stage.image(
          canvas,
          stage.art.items[card.item]!,
          Rect.fromCenter(
              center: Offset(_mid, -60 * (1 - down)),
              width: _crownSide,
              height: _crownSide),
          recapSpan(s, 1.2, 1.7));
    }
    return height;
  }

  /// Sun rays from behind the crown, over the sky and behind the card.
  void _sunRays(
      Canvas canvas, double height, Offset centre, double s, double alpha) {
    final bloom =
        Curves.easeInOutCubic.transform(recapSpan(s, 2.4, 3.2)) * alpha;
    if (bloom <= 0) return;
    final reach = 270 * (0.6 + 0.4 * bloom);
    canvas.save();
    canvas.clipRect(Rect.fromLTRB(
        0,
        -RecapDimens.safeTop,
        RecapDimens.designWidth,
        RecapStage.headTop(height) - 4));
    final paint = Paint()
      ..shader = ui.Gradient.radial(centre, reach, [
        const Color(0xFFFFE9A0).withValues(alpha: 0.95 * bloom),
        const Color(0x00FFE9A0),
      ]);
    for (var i = 0; i < 12; i++) {
      final a = stage.world.clock * 0.12 + i * pi / 6;
      canvas.drawPath(
          Path()
            ..moveTo(centre.dx, centre.dy)
            ..lineTo(centre.dx + cos(a) * reach, centre.dy + sin(a) * reach)
            ..lineTo(centre.dx + cos(a + pi / 12) * reach,
                centre.dy + sin(a + pi / 12) * reach)
            ..close(),
          paint);
    }
    canvas.restore();
  }

  /// The number inside its ring.
  double _trophy(Canvas? canvas, double s) {
    final y = _lead(canvas, s);
    const radius = 66.0, thick = 9.0, outer = radius + thick / 2;
    final centre = Offset(_mid, y + outer);
    final ring = Curves.easeInOut.transform(recapSpan(s, 1, 2.3));
    if (canvas != null && ring > 0) {
      canvas.drawArc(
          Rect.fromCircle(center: centre, radius: radius),
          -pi / 2,
          2 * pi * ring,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = thick
            ..strokeCap = StrokeCap.round
            ..color = const Color(0xFFFFC93C));
    }
    final number = _lines(card.hero, _Role.hero, RecapLayout.number).first;
    _hero(canvas, card.hero, card.hero,
        centre.dy - (number.ascent + number.descent) / 2, s - 0.9);
    final tail = _say(canvas, card.tail, centre.dy + outer + _gap, s - 2.1);
    final after = _say(canvas, card.after, tail + RecapLayout.punch, s - 3.1,
        role: _Role.punch);
    if (canvas != null) _item(canvas, const Offset(_mid, 0), _art);
    return after + _pad;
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

/// Where the string is tied, in the gloves' 1296 pixel art.
Offset recapWrist(Offset middle, double side, bool left) =>
    middle +
    (left ? const Offset(372, 288) : const Offset(948, 384)) * (side / 1296) -
    Offset(side / 2, side / 2);

/// One glove of the pair without its string, the pair's art at [middle].
void recapGlove(
    Canvas canvas, ui.Image image, Offset middle, double side, bool left) {
  final from = left
      ? const Rect.fromLTRB(0, 288, 648, 1296)
      : const Rect.fromLTRB(648, 384, 1296, 1296);
  final k = image.width / 1296;
  canvas.drawImageRect(
      image,
      Rect.fromLTRB(
          from.left * k, from.top * k, from.right * k, from.bottom * k),
      Rect.fromLTRB(from.left, from.top, from.right, from.bottom)
          .topLeft
          .scale(side / 1296, side / 1296)
          .translate(middle.dx - side / 2, middle.dy - side / 2) &
          from.size * (side / 1296),
      Paint()
        ..filterQuality = FilterQuality.none
        ..isAntiAlias = false);
}

/// The gloves' string as one pixel line, a [cell] to a pixel.
void recapCord(
    Canvas canvas, Offset a, Offset control, Offset b, double cell) {
  for (final (cells, colour) in const [
    (4.0, Color(0xFF1C4E92)),
    (2.0, Color(0xFF4EA7FF)),
  ]) {
    final paint = Paint()
      ..color = colour
      ..isAntiAlias = false;
    for (var i = 0; i <= 80; i++) {
      final p = i / 80;
      final at = Offset.lerp(Offset.lerp(a, control, p),
          Offset.lerp(control, b, p), p)!;
      canvas.drawRect(
          Rect.fromCenter(
              center: Offset((at.dx / cell).round() * cell,
                  (at.dy / cell).round() * cell),
              width: cells * cell,
              height: cells * cell),
          paint);
    }
  }
}
