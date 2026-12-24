import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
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
  sapling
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
  const RecapCard.shoe(
      {required this.lead, required this.total, required this.tail})
      : kind = RecapCardKind.shoe,
        hero = '',
        after = '',
        count = 0,
        places = const [];
  const RecapCard.yoyo(
      {required this.lead, required this.hero, required this.places})
      : kind = RecapCardKind.yoyo,
        tail = '',
        after = '',
        count = 0,
        total = 0;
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
        RecapCardKind.sapling => RecapItem.seed,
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
        RecapCardKind.rocket => 3.7,
        RecapCardKind.yoyo => 3.4,
        RecapCardKind.crown => 3.4,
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
  RecapCardKind.sapling: (
    Color(0xFFD3EBC0),
    Color(0xFF1E3A16),
    Color(0xFF8A3A10),
    Color(0xFF1E3A16),
    Color(0xFFF4FFE8)
  ),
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

enum _Role { lead, hero, punch }

/// The card that rises out of a picked-up item. Every card has the same width
/// and top, and is as tall as what is in it: the item over the top edge, the
/// top line, the hero, the closing line and, below them, any graphic.
class RecapItemCard {
  RecapItemCard(this.card, this.stage, {this.ink, bool? left})
      : left = left ??
            (card.kind == RecapCardKind.rocket ||
                card.kind == RecapCardKind.crown);

  /// Whether its words are set from the left; cards take turns.
  final bool left;

  /// Set for a card with no box, straight on the sky.
  final Color? ink;

  bool get _bare =>
      card.kind == RecapCardKind.whistle ||
      card.kind == RecapCardKind.bullseye ||
      card.kind == RecapCardKind.clock;

  static double settleOf(RecapCardKind kind) => switch (kind) {
        RecapCardKind.whistle => 4,
        RecapCardKind.gloves => 3.6,
        RecapCardKind.bullseye => 4,
        RecapCardKind.clock => 3.6,
        _ => 4.2,
      };

  final RecapCard card;
  final RecapStage stage;
  final Map<String, TextPainter> _text = {};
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

  /// Where the crown art's ink ends, as a share of its side.
  static const double _crownFoot = 0.944;

  RecapType get _type => RecapType.of(switch (card.kind) {
        RecapCardKind.trophy => 0,
        RecapCardKind.rocket ||
        RecapCardKind.yoyo ||
        RecapCardKind.crown =>
          1,
        RecapCardKind.shoe => 2,
        RecapCardKind.sapling => 4,
        _ => 3,
      });

  TextStyle _face(_Role role, double size) => switch (role) {
        _Role.lead => _type
            .bodyAt(RecapLayout.kicker)
            .copyWith(letterSpacing: RecapLayout.kicker * 0.1),
        _Role.hero => _type.displayAt(size),
        _Role.punch => _type.bodyAt(RecapLayout.support),
      };

  List<RecapInkLine> _lines(String value, _Role role, double size) =>
      _cache['$value|$role|$size'] ??= RecapInkLine.wrap(
          role == _Role.lead ? value.toUpperCase() : value, _face(role, size),
          maxWidth: role == _Role.punch ? _inner - 20 : _inner);

  TextPainter _painter(String value) => _text[value] ??= TextPainter(
      text: TextSpan(
          text: value,
          style: _type
              .bodyAt(RecapLayout.label)
              .copyWith(color: RecapColors.opaque)),
      textDirection: TextDirection.ltr)
    ..layout();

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
                _Role.lead => _look.$2,
                _Role.hero => _look.$3,
                _Role.punch => _look.$5,
              });
          y += line.ascent + line.descent + _gap;
        }
      });
    }
    return top + tall;
  }

  /// The big number at [shown] of [full], with a hard shadow under it.
  double _hero(
      Canvas? canvas, String shown, String full, double top, double t) {
    final line = _lines(full, _Role.hero, RecapLayout.number).first;
    final bottom = top + line.ascent + line.descent;
    if (canvas == null) return bottom;
    final x = left ? _pad : _mid - line.width / 2;
    _arrive(canvas, Rect.fromLTWH(x, top, line.width, bottom - top), t, () {
      for (final (offset, colour) in [
        (const Offset(3, 3), const Color(0x40000000)),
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

  /// The rest of the sentence, then the punchline well below it.
  double _tail(Canvas? canvas, String value, double y, double t) {
    final stop = value.indexOf('. ');
    if (stop >= 0) {
      y = _say(canvas, value.substring(0, stop + 1), y + _gap, t);
      value = value.substring(stop + 2);
      t -= 0.2;
    }
    return _say(canvas, value, y + RecapLayout.punch, t, role: _Role.punch);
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
        RecapCardKind.sapling => _sapling(canvas, s),
      };

  /// The number, and a tree climbing each side of the box and out past it.
  double _sapling(Canvas? canvas, double s) {
    final count = Curves.easeInOut.transform(recapSpan(s, 0.6, 1.8));
    final height =
        _counted(canvas, s, (card.total * count).round(), 1.4) + _pad;
    if (canvas == null) return height;
    for (final (x, way, from) in const [(8.0, 1.0, 1.6), (width - 8, -1.0, 2.3)]) {
      final grow = Curves.easeInOut.transform(recapSpan(s, from, from + 1.8));
      if (grow <= 0) continue;
      final top = height - (height + 24) * grow;
      canvas.drawLine(
          Offset(x, height),
          Offset(x, top),
          Paint()
            ..strokeWidth = 7
            ..color = const Color(0xFF7A5236));
      for (var i = 0; i < 6; i++) {
        final y = height - (height + 24) * (i + 1) / 6;
        if (y < top) break;
        canvas.drawOval(
            Rect.fromCenter(
                center: Offset(x + (i.isEven ? way : -way) * 12, y + 6),
                width: 22,
                height: 12),
            Paint()..color = const Color(0xFF5FA04E));
      }
      for (final (dx, dy, r) in const [(0.0, 0.0, 20.0), (14.0, 8.0, 14.0)]) {
        canvas.drawCircle(Offset(x + way * dx, top + dy), r * grow,
            Paint()..color = const Color(0xFF6FBF4A));
      }
      // A few leaves drifting down.
      for (var i = 0; i < 3; i++) {
        final p = (s * 0.3 + i / 3) % 1;
        canvas.drawRect(
            Rect.fromLTWH(x + way * (20 + 10 * sin(p * 9 + i)),
                top + p * height * 0.7, 6, 4),
            Paint()
              ..color = const Color(0xFF8ACB5C).withValues(alpha: 1 - p));
      }
    }
    _item(canvas, const Offset(_mid, 0), _art);
    return height;
  }

  /// The top line, a number at [value] and the closing lines from [at].
  double _counted(Canvas? canvas, double s, int value, double at) {
    var y = _lead(canvas, s);
    y = _hero(canvas, '$value', '${card.total}', y, s - 0.5);
    return _tail(canvas, card.tail, y, s - at);
  }

  /// Four rings of sound, the number up with each.
  double _whistle(Canvas? canvas, double s) {
    var rung = 0;
    for (var i = 0; i < 4; i++) {
      final p = recapSpan(s, 0.8 + i * 0.6, 2 + i * 0.6);
      if (p > 0) rung++;
      if (canvas == null || p <= 0 || p >= 1) continue;
      canvas.drawCircle(
          const Offset(_mid, 110),
          30 + 220 * p,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 5
            ..color = (ink ?? RecapColors.opaque)
                .withValues(alpha: 0.6 * (1 - p)));
    }
    final end = _counted(canvas, s, (card.total * rung / 4).ceil(), 3.4);
    return end + _pad;
  }

  /// The gloves punch in and bump, then a bar fills to the matches won.
  double _gloves(Canvas? canvas, double s) {
    final fill = Curves.easeInOut.transform(recapSpan(s, 1.2, 2.8));
    final end = _counted(canvas, s, (card.total * fill).round(), 2.4);
    final top = end + _below;
    final height = top + 16 + _pad;
    if (canvas == null) return height;
    final track = Rect.fromLTWH(_pad, top, _inner, 16);
    canvas.drawRect(
        track, Paint()..color = const Color(0x55000000));
    final share = card.count == 0 ? 0.0 : card.total / card.count;
    canvas.drawRect(Rect.fromLTWH(_pad, top, _inner * share * fill, 16),
        Paint()..color = const Color(0xFFFFD562));
    final punch = Curves.easeInCubic.transform(recapSpan(s, 0.2, 0.7));
    if (s < 0.9) {
      for (final way in const [-1.0, 1.0]) {
        canvas.save();
        canvas.translate(_mid + way * (30 + 170 * (1 - punch)), 0);
        canvas.scale(-way, 1);
        _item(canvas, Offset.zero, 72);
        canvas.restore();
      }
    } else {
      _item(canvas, const Offset(_mid, 0), _art);
    }
    return height;
  }

  /// A target below the words, a dart and a step of the number at a time.
  double _bullseye(Canvas? canvas, double s) {
    var landed = 0;
    for (var i = 0; i < 4; i++) {
      if (s >= 0.8 + i * 0.6) landed++;
    }
    final end = _counted(canvas, s, (card.total * landed / 4).ceil(), 3.2);
    const radius = 66.0;
    final centre = Offset(_mid, end + _below + radius);
    final height = centre.dy + radius + _pad;
    if (canvas == null) return height;
    final seen = recapSpan(s, 0.2, 0.6);
    for (var i = 0; i < 4; i++) {
      canvas.drawCircle(
          centre,
          radius * (1 - i * 0.27),
          Paint()
            ..color = (i.isEven
                    ? const Color(0xFFE5484D)
                    : const Color(0xFFFFF4DF))
                .withValues(alpha: seen));
    }
    const hits = [
      Offset(-26, 14),
      Offset(20, -22),
      Offset(14, 16),
      Offset(0, 0)
    ];
    for (var i = 0; i < 4; i++) {
      final p = recapSpan(s, 0.55 + i * 0.6, 0.8 + i * 0.6);
      if (p <= 0) continue;
      final tip = centre + hits[i] + const Offset(60, 70) * (1 - p);
      canvas.drawLine(
          tip,
          tip + const Offset(14, 17),
          Paint()
            ..strokeWidth = 4
            ..color = const Color(0xFF2B1A05));
      canvas.drawCircle(tip + const Offset(14, 17), 5,
          Paint()..color = const Color(0xFF1668E3));
      canvas.drawCircle(tip, 3, Paint()..color = const Color(0xFF2B1A05));
    }
    return height;
  }

  double _clock(Canvas? canvas, double s) {
    final count = Curves.easeInOut.transform(recapSpan(s, 0.6, 3));
    return _counted(canvas, s, (card.total * count).round(), 2.8) + _pad;
  }

  /// The pack opens and what he tried settles in rows.
  double _backpack(Canvas? canvas, double s) {
    var y = _lead(canvas, s);
    y = _say(canvas, card.hero, y, s - 0.8, role: _Role.hero);
    y = _say(canvas, card.tail, y + RecapLayout.punch, s - 1.6,
        role: _Role.punch);
    const tall = 24.0, space = 6.0;
    final labels = [
      for (final place in card.places) _painter(place),
    ];
    final rows = <List<int>>[[]];
    var across = 0.0;
    for (var i = 0; i < labels.length; i++) {
      final wide = labels[i].width + 16;
      if (rows.last.isNotEmpty && across + space + wide > _inner) {
        rows.add([]);
        across = 0;
      }
      across += (rows.last.isEmpty ? 0 : space) + wide;
      rows.last.add(i);
    }
    final top = y + _below;
    final height = top + rows.length * (tall + space) - space + _pad;
    if (canvas == null) return height;
    for (var r = 0; r < rows.length; r++) {
      final wide = rows[r].fold(-space, (w, i) => w + labels[i].width + 16 + space);
      var x = _mid - wide / 2;
      for (final i in rows[r]) {
        final chip = labels[i].width + 16;
        final p = Curves.easeOutBack
            .transform(recapSpan(s, 2 + i * 0.25, 2.5 + i * 0.25));
        if (p > 0) {
          // Out of the pack and down to its place.
          final home = Offset(x + chip / 2, top + r * (tall + space) + tall / 2);
          final at = Offset.lerp(const Offset(_mid, 0), home, p)!;
          canvas.drawRect(
              Rect.fromCenter(center: at, width: chip, height: tall),
              Paint()..color = const Color(0x40FFFFFF));
          labels[i].paint(
              canvas,
              at - Offset(labels[i].width / 2, labels[i].height / 2));
        }
        x += chip + space;
      }
    }
    _item(canvas, const Offset(_mid, 0), _art);
    return height;
  }

  /// Seconds until everything on the shoe's card is in.
  static const double shoeSettles = 3.7;

  /// A square a day, a shoe print stamped on each as the number counts.
  double _shoe(Canvas? canvas, double s) {
    var y = _lead(canvas, s);
    final count = recapSpan(s, 1, 3);
    final days = (card.total * count).round();
    y = _hero(canvas, '$days', '${card.total}', y, s - 0.8);
    y = _tail(canvas, card.tail, y, s - 3.1);
    const columns = 13, cell = _inner / columns;
    final rows = (card.total / columns).ceil();
    final top = y + _below;
    final height = top + rows * cell + _pad;
    if (canvas == null) return height;
    final seen = recapSpan(s, 0.7, 1);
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
    final fit =
        min(1.0, (RecapStage.headTop(height) - 12 - _top) / tall);
    final rest = Offset(centre, _top + tall * fit / 2);

    if (_bare) {
      // No box to rise: the words are simply there.
      final stay = 1 - recapSpan(fallen, 0, RecapCard.fall);
      canvas.saveLayer(Rect.fromLTWH(0, 0, RecapDimens.designWidth, height),
          Paint()..color = RecapColors.opaque.withValues(alpha: stay));
      canvas.translate(centre - width / 2, 72);
      _content(canvas, s);
      canvas.restore();
      return;
    }

    final up = Curves.easeOutCubic.transform(recapSpan(s, 0, 0.55));
    final away =
        Curves.easeInCubic.transform(recapSpan(fallen, 0, RecapCard.fall));
    final middle = Offset.lerp(Offset.lerp(from, rest, up)!, shell, away)!;
    final scale = fit * (0.12 + 0.88 * up) * (1 - 0.92 * away);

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
      _item(canvas, Offset.lerp(high, shell, away)!,
          _art * fit + (20 - _art * fit) * away);
    }
  }

  /// The number, then the dots it counts, 60% of the card across.
  double _rocket(Canvas? canvas, double s) {
    var y = _lead(canvas, s);
    final fly = Curves.easeInOut.transform(recapSpan(s, 1, 2.8));
    final lit = (card.count * fly).round();
    y = _hero(canvas, '$lit', '${card.count}', y, s - 1);
    y = _tail(canvas, card.tail, y, s - 2.9);
    const columns = 10, across = width * 0.6, gap = across / columns;
    final rows = (card.total / columns).ceil();
    final top = y + _below;
    final end = top + rows * gap;
    if (canvas != null) {
      final seen = recapSpan(s, 0.7, 1);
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
      // Up through the dots to its place over the edge.
      if (s <= 1) {
        _item(canvas, Offset(_mid, end), _art * recapSpan(s, 0, 1) * 0.7);
      } else {
        _item(canvas, Offset(_mid, end * (1 - fly)),
            _art * (0.7 + 0.3 * fly));
      }
    }
    return end + _pad;
  }

  /// Three stops on one line, which dips where the walk was missed. The end
  /// labels sit above their dots and the middle one below, clear of the line.
  double _yoyo(Canvas? canvas, double s) {
    var y = _lead(canvas, s);
    y = _say(canvas, card.hero, y, s - 2.7, role: _Role.hero);
    const dot = 7.0, apart = 10.0, edge = 20.0, tall = 13 * 1.3, dip = 26.0;
    final labels = [
      for (final place in card.places.take(3))
        _painter(place),
    ];
    final row = y + _below + tall + apart + dot;
    final foot = row + dip + dot + apart + tall;
    final height = foot + _pad;
    if (canvas == null) return height;

    // Far enough in that no label comes near an edge.
    final first = max(width * 0.19, edge + labels.first.width / 2);
    final last = min(width * 0.81, width - edge - labels.last.width / 2);
    Offset on(double p) =>
        Offset(first + (last - first) * p, row + dip * sin(pi * p));

    final seen = recapSpan(s, 0.4, 0.8);
    final line = Path()..moveTo(first, row);
    for (var p = 0.05; p <= 1.001; p += 0.05) {
      line.lineTo(on(p).dx, on(p).dy);
    }
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..color = RecapColors.opaque.withValues(alpha: 0.6 * seen);
    canvas.drawPath(line, stroke);
    for (var i = 0; i < labels.length; i++) {
      final at = on(i / 2);
      // The missed one is hollow.
      canvas.drawCircle(
          at,
          dot,
          Paint()
            ..color = (i == 1 ? _looks[card.kind]!.$1 : RecapColors.opaque)
                .withValues(alpha: seen));
      if (i == 1) {
        canvas.drawCircle(at, dot,
            stroke..color = RecapColors.opaque.withValues(alpha: seen));
      }
      if (seen > 0) {
        final top = i == 1
            ? at.dy + dot + apart
            : at.dy - dot - apart - labels[i].height;
        labels[i].paint(canvas, Offset(at.dx - labels[i].width / 2, top));
      }
    }
    // Along the line, then up to the top edge like the other items.
    final down = Curves.easeInOut.transform(recapSpan(s, 0.7, 1.2));
    final along = Curves.easeInOut.transform(recapSpan(s, 1.2, 2.4));
    final home = Curves.easeInOut.transform(recapSpan(s, 2.4, 3));
    var at = Offset.lerp(const Offset(_mid, 0), on(0), down)!;
    if (s >= 1.2) at = on(along) - const Offset(0, 8);
    at = Offset.lerp(at, const Offset(_mid, 0), home)!;
    final small = down * (1 - home);
    canvas.save();
    canvas.translate(at.dx, at.dy);
    canvas.rotate((along + home) * pi * 4);
    _item(canvas, Offset.zero, _art + (52 - _art) * small);
    canvas.restore();
    return height;
  }

  /// The crown comes to rest on the top of the number.
  double _crown(Canvas? canvas, double s) {
    const side = 80.0;
    final lead = _lead(canvas, s) - _gap;
    final top = lead + _gap + side * (_crownFoot - 0.04);
    final number = _lines(card.hero, _Role.hero, RecapLayout.number).first;
    final crown = Offset(
        left ? _pad + number.width / 2 : _mid,
        -40 +
            (top - side * (_crownFoot - 0.5) + 40) *
                Curves.bounceOut.transform(recapSpan(s, 1.3, 2.2)));
    final height = _say(
            null,
            card.after,
            top + number.ascent + number.descent + RecapLayout.punch,
            0,
            role: _Role.punch) +
        _pad;
    final rays = recapSpan(s, 2, 2.6);
    if (canvas != null && rays > 0) {
      canvas.save();
      canvas.clipRect(Rect.fromLTWH(9, 9, width - 18, height - 18));
      const reach = 180.0;
      final paint = Paint()
        ..shader = ui.Gradient.radial(crown, reach, [
          const Color(0xFFFFF4C2).withValues(alpha: 0.9 * rays),
          const Color(0x00FFF4C2),
        ]);
      for (var i = 0; i < 12; i++) {
        final a = s * 0.25 + i * pi / 6;
        canvas.drawPath(
            Path()
              ..moveTo(crown.dx, crown.dy)
              ..lineTo(crown.dx + cos(a) * reach, crown.dy + sin(a) * reach)
              ..lineTo(crown.dx + cos(a + pi / 12) * reach,
                  crown.dy + sin(a + pi / 12) * reach)
              ..close(),
            paint);
      }
      canvas.restore();
      // Drawn again over its own light.
      _lead(canvas, s);
    }
    final foot = _hero(canvas, card.hero, card.hero, top, s - 0.9);
    _say(canvas, card.after, foot + RecapLayout.punch, s - 2.9,
        role: _Role.punch);
    if (canvas != null && s > 1.3) _item(canvas, crown, side);
    return height;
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
    for (final painter in _text.values) {
      painter.dispose();
    }
    _text.clear();
    for (final lines in _cache.values) {
      for (final line in lines) {
        line.dispose();
      }
    }
    _cache.clear();
  }
}
