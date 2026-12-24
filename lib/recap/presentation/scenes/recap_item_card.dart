import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/constants/recap_text_styles.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/art/recap_stage.dart';
import 'package:koshiqa/recap/presentation/motion/recap_ink.dart';
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';

enum RecapCardKind { rocket, yoyo, crown, trophy }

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
  const RecapCard.yoyo({required this.hero, required this.places})
      : kind = RecapCardKind.yoyo,
        lead = '',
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
      };

  String get label => [
        lead,
        if (count > 0) '$count',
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
      };

  /// How long the item takes to drop into his shell after the tap.
  static const double fall = 0.6;
}

typedef _Look = (Color, Color);

const Map<RecapCardKind, _Look> _looks = {
  RecapCardKind.rocket: (Color(0xFF14214F), Color(0xFFFFFFFF)),
  RecapCardKind.yoyo: (Color(0xFF1668E3), Color(0xFFFFFFFF)),
  RecapCardKind.crown: (Color(0xFFF7C63F), Color(0xFF2B1A05)),
  RecapCardKind.trophy: (Color(0xFF4E2A8C), Color(0xFFFFFFFF)),
};

/// The card that rises out of a picked-up item: one frame, four insides.
class RecapItemCard {
  RecapItemCard(this.card, this.stage);

  final RecapCard card;
  final RecapStage stage;
  final Map<String, TextPainter> _text = {};

  static const double width = RecapDimens.designWidth * 0.84;
  static const double _art = 112;

  double get _height => switch (card.kind) {
        RecapCardKind.rocket => 350,
        RecapCardKind.yoyo => 330,
        RecapCardKind.crown => 296,
        RecapCardKind.trophy => 340,
      };

  /// How far the art stands above the top edge.
  double get _over => card.kind == RecapCardKind.crown ? 24 : _art / 2;

  static const double _gap = 14;
  static const double _hero = 64;

  /// The hero's line box, and the height of its digits.
  static const double _heroLine = _hero * 1.05;
  static double get _digits =>
      (RecapInk.hero.$2 - RecapInk.hero.$1) * _heroLine;

  /// The top of a line box whose capitals begin at [y].
  static double _capsAt(double y, double size) =>
      y - RecapInk.card.$1 * size * 1.3;

  /// Draws [value] centred at [x] with its top at [top]; [t] is how long it
  /// has been arriving.
  TextPainter _say(
      Canvas canvas, String value, double x, double top, double t,
      {double size = 17,
      FontWeight weight = FontWeight.w500,
      double within = width - 32}) {
    final enter = Curves.easeOutCubic.transform(recapSpan(t, 0, 0.45));
    final ink = _looks[card.kind]!.$2;
    final painter = _text['$value|$size|$within'] ??= TextPainter(
      text: TextSpan(
          text: value,
          style: RecapTextStyles.card(size, weight).copyWith(color: ink)),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: within);
    if (enter <= 0) return painter;
    final at = Offset(x - painter.width / 2, top + (1 - enter) * 12);
    if (enter < 1) {
      canvas.saveLayer((at & painter.size).inflate(12),
          Paint()..color = RecapColors.opaque.withValues(alpha: enter));
      painter.paint(canvas, at);
      canvas.restore();
    } else {
      painter.paint(canvas, at);
    }
    return painter;
  }

  void _item(Canvas canvas, Offset centre, double side) => stage.image(
      canvas,
      stage.art.items[card.item]!,
      Rect.fromCenter(center: centre, width: side, height: side));

  /// [s] is the time since the card began to rise out of [from], [fallen] the
  /// time since the tap, and [shell] where the item goes.
  void paint(Canvas canvas, double height,
      {required double s,
      required double fallen,
      required Offset from,
      required Offset shell}) {
    if (s < 0 || fallen >= RecapCard.fall) return;
    const centre = RecapDimens.designWidth / 2;
    final head = RecapStage.headTop(height);
    // The item and its card are one block, centred above him.
    final room = head - 12 - RecapDimens.skyTop;
    final whole = _over + _height;
    final fit = min(1.0, room / whole);
    final rest = Offset(
        centre,
        RecapDimens.skyTop +
            (room - whole * fit) / 2 +
            (_over + _height / 2) * fit);

    final up = Curves.easeOutCubic.transform(recapSpan(s, 0, 0.55));
    final away = Curves.easeInCubic
        .transform(recapSpan(fallen, 0, RecapCard.fall));
    final middle = Offset.lerp(Offset.lerp(from, rest, up)!, shell, away)!;
    final scale = fit * (0.12 + 0.88 * up) * (1 - 0.92 * away);

    canvas.save();
    canvas.translate(middle.dx, middle.dy);
    canvas.scale(scale);
    canvas.translate(-width / 2, -_height / 2);
    final (fill, _) = _looks[card.kind]!;
    canvas.drawRRect(
        RRect.fromRectAndRadius(Offset.zero & Size(width, _height),
            const Radius.circular(24)),
        Paint()..color = fill.withValues(alpha: 1 - away));
    if (away == 0) {
      switch (card.kind) {
        case RecapCardKind.rocket:
          _rocket(canvas, s);
        case RecapCardKind.yoyo:
          _yoyo(canvas, s);
        case RecapCardKind.crown:
          _crown(canvas, s);
        case RecapCardKind.trophy:
          _trophy(canvas, s);
      }
    }
    canvas.restore();
    // The item itself is what goes into the shell.
    if (away > 0) {
      final high = Offset(centre, rest.dy - _height * fit / 2);
      _item(canvas, Offset.lerp(high, shell, away)!,
          _art * fit + (20 - _art * fit) * away);
    }
  }

  void _rocket(Canvas canvas, double s) {
    const mid = width / 2;
    _say(canvas, card.lead, mid, 70, s - 0.5);
    const columns = 10, gridTop = 106.0;
    final rows = (card.total / columns).ceil();
    // Longer contests sit closer, in the same room.
    final gap = min(19.0, 114 / rows);
    final fly = Curves.easeInOut.transform(recapSpan(s, 1, 2.8));
    final lit = (card.count * fly).round();
    final seen = recapSpan(s, 0.7, 1);
    for (var i = 0; i < card.total; i++) {
      // Lit from the bottom row up, as it passes.
      final x = mid + (i % columns - (columns - 1) / 2) * gap;
      final y = gridTop + (rows - 1 - i ~/ columns) * gap + gap / 2;
      canvas.drawCircle(
          Offset(x, y),
          gap * 0.32,
          Paint()
            ..color = (i < lit
                    ? const Color(0xFFFFC93C)
                    : const Color(0xFF3A4880))
                .withValues(alpha: seen));
    }
    final digitsAt = gridTop + (rows - 0.5) * gap + gap * 0.32 + _gap;
    _say(canvas, '$lit', mid, digitsAt - RecapInk.hero.$1 * _heroLine, s - 1,
        size: _hero, weight: FontWeight.w700);
    _say(canvas, card.tail, mid, _capsAt(digitsAt + _digits + _gap, 16),
        s - 2.9, size: 16, within: width - 48);
    // Up through the dots to its place over the edge.
    const low = gridTop + 130;
    if (s > 1) _item(canvas, Offset(mid, low - low * fly), _art);
    if (s <= 1) _item(canvas, const Offset(mid, low), _art * recapSpan(s, 0, 1));
  }

  void _yoyo(Canvas canvas, double s) {
    const mid = width / 2;
    const stops = [width * 0.18, width * 0.5, width * 0.82];
    const row = 140.0;
    final white = Paint()..color = const Color(0xFFFFFFFF);
    final seen = recapSpan(s, 0.4, 0.8);
    canvas.drawRect(
        Rect.fromLTRB(stops.first, row - 1.5, stops.last, row + 1.5),
        Paint()..color = const Color(0x66FFFFFF).withValues(alpha: 0.4 * seen));
    for (var i = 0; i < card.places.length && i < 3; i++) {
      canvas.drawCircle(Offset(stops[i], row), 7 * seen, white);
      _say(canvas, card.places[i], stops[i], row + 16, s - 0.5 - i * 0.15,
          size: 16, within: 92);
    }
    // Down at the middle stop, then swung back up at the last.
    final down = Curves.easeInOut.transform(recapSpan(s, 0.9, 1.7));
    final back = Curves.easeInOutBack.transform(recapSpan(s, 1.8, 2.7));
    var at = Offset.lerp(
        Offset(stops[0], 0), const Offset(mid, row - 26), down)!;
    at = Offset.lerp(at, Offset(stops[2], 0), back)!;
    canvas.drawLine(
        Offset(mid, -_art / 2),
        at,
        Paint()
          ..strokeWidth = 2
          ..color = const Color(0xCCFFFFFF));
    canvas.save();
    canvas.translate(at.dx, at.dy);
    canvas.rotate((down + back) * pi * 4);
    _item(canvas, Offset.zero, _art * 0.86);
    canvas.restore();
    _say(canvas, card.hero, mid, 214, s - 2.7,
        size: 34, weight: FontWeight.w700, within: width - 32);
  }

  void _crown(Canvas canvas, double s) {
    const mid = width / 2;
    _say(canvas, card.lead, mid, 30, s - 0.5, size: 18, within: width - 48);
    const digitsAt = 192.0;
    const side = 92.0;
    final drop = Curves.bounceOut.transform(recapSpan(s, 1.3, 2.2));
    // It settles just over the number.
    final crown = Offset(
        mid, -40 + (digitsAt - _gap - side / 2 + 40) * drop);
    final rays = recapSpan(s, 2, 2.6);
    if (rays > 0) {
      canvas.save();
      canvas.clipRRect(RRect.fromRectAndRadius(
          Offset.zero & Size(width, _height), const Radius.circular(24)));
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
    }
    _say(canvas, card.hero, mid, digitsAt - RecapInk.hero.$1 * _heroLine,
        s - 0.9, size: _hero, weight: FontWeight.w700);
    _say(canvas, card.after, mid, _capsAt(digitsAt + _digits + _gap, 17),
        s - 2.9, size: 17);
    if (s > 1.3) _item(canvas, crown, side);
  }

  void _trophy(Canvas canvas, double s) {
    const mid = width / 2;
    // 24 between the trophy and the words.
    final lead = _say(
        canvas, card.lead, mid, _capsAt(_art / 2 + 24, 17), s - 0.5);
    final line = lead.preferredLineHeight;
    final baseline = _capsAt(_art / 2 + 24, 17) +
        lead.height -
        line * (1 - RecapInk.card.$2);
    const radius = 66.0, thick = 9.0, outer = radius + thick / 2;
    final centre = Offset(mid, baseline + _gap + outer);
    final ring = Curves.easeInOut.transform(recapSpan(s, 1, 2.3));
    if (ring > 0) {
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
    _say(
        canvas,
        card.hero,
        mid,
        centre.dy - (RecapInk.hero.$1 + RecapInk.hero.$2) / 2 * _heroLine,
        s - 0.9,
        size: _hero,
        weight: FontWeight.w700);
    final tail = _capsAt(centre.dy + outer + _gap, 18);
    _say(canvas, card.tail, mid, tail, s - 2.1, size: 18);
    _say(canvas, card.after, mid, tail + 34, s - 3.1, size: 16);
    _item(canvas, const Offset(mid, 0), _art);
  }

  void dispose() {
    for (final painter in _text.values) {
      painter.dispose();
    }
    _text.clear();
  }
}
