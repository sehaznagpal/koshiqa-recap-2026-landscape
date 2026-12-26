import 'dart:math';

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:intl/intl.dart' show DateFormat, NumberFormat;
import 'package:koshiqa/recap/constants/recap_strings.dart';
import 'package:koshiqa/recap/constants/recap_type.dart';
import 'package:koshiqa/recap/domain/entities/recap_data_entity.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/art/recap_stage.dart';
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_highlight.dart';

/// The card's own colours: panel, border, block, lip and silhouette.
class _Look {
  const _Look(this.panel, this.border, this.block, this.lip, this.shape);
  final Color panel, border, block, lip, shape;
}

const Map<RecapItem, _Look> _looks = {
  RecapItem.trophy: _Look(Color(0xFFE9E3FF), Color(0xFF322274),
      Color(0xFF5A3FC9), Color(0xFF8E85B3), Color(0xFFC4BCE3)),
  RecapItem.rocket: _Look(Color(0xFFDCEFFF), Color(0xFF620F34),
      Color(0xFFC4163B), Color(0xFFA97B8F), Color(0xFFC4C2D6)),
  RecapItem.yoyo: _Look(Color(0xFFFFEBCB), Color(0xFF18306B),
      Color(0xFF1F5FB5), Color(0xFF808DAE), Color(0xFFD6CBBE)),
  RecapItem.queencrown: _Look(Color(0xFFF2E0FB), Color(0xFF411961),
      Color(0xFF7A2BA0), Color(0xFF9781A8), Color(0xFFD0BCDD)),
  RecapItem.bolt: _Look(Color(0xFFDDE3FF), Color(0xFF242265),
      Color(0xFF3A3FA8), Color(0xFF8785AA), Color(0xFFBCC0E0)),
  RecapItem.shoe: _Look(Color(0xFFFFE3D8), Color(0xFF3A2272),
      Color(0xFF6A3FC4), Color(0xFF9385B1), Color(0xFFDCC3C8)),
  RecapItem.bandage: _Look(Color(0xFFFFE0E6), Color(0xFF5D1034),
      Color(0xFFB8173C), Color(0xFFA67C8F), Color(0xFFDDBCC6)),
  RecapItem.whistle: _Look(Color(0xFFFFF0D2), Color(0xFF263621),
      Color(0xFF3F6B12), Color(0xFF889085), Color(0xFFD5CFB6)),
  RecapItem.gloves: _Look(Color(0xFFDDF0FF), Color(0xFF5A142E),
      Color(0xFFB3202F), Color(0xFFA47E8C), Color(0xFFBFC4D5)),
  RecapItem.bingo: _Look(Color(0xFFE3F5E4), Color(0xFF611733),
      Color(0xFFC2263A), Color(0xFFA87F8F), Color(0xFFC3CDC2)),
  RecapItem.clock: _Look(Color(0xFFFFF1B8), Color(0xFF5A1727),
      Color(0xFFB3261E), Color(0xFFA47F88), Color(0xFFDCC795)),
  RecapItem.backpack: _Look(Color(0xFFFFE5D0), Color(0xFF163069),
      Color(0xFF1B5FB0), Color(0xFF7F8DAD), Color(0xFFD8C3BC)),
  RecapItem.torch: _Look(Color(0xFFDEDCF8), Color(0xFF531036),
      Color(0xFFC2331F), Color(0xFFA07C90), Color(0xFFBEB3D0)),
  RecapItem.wateringCan: _Look(Color(0xFFDDF5E6), Color(0xFF113745),
      Color(0xFF0F6E62), Color(0xFF7C9199), Color(0xFFB9D5CB)),
};

/// What one item's card says, all of it from the person's data.
class RecapCard {
  RecapCard._(this.item,
      {required this.lead,
      required this.tail,
      this.big,
      this.value = 0,
      this.of = 0,
      this.names = const [],
      this.together});

  factory RecapCard.of(RecapItem item, RecapDataEntity data) {
    final number = NumberFormat.decimalPattern('en_IN');
    String n(int v) => number.format(v);
    String day(DateTime? date) =>
        date == null ? '' : DateFormat('d MMMM').format(date);
    switch (item) {
      case RecapItem.trophy:
        return RecapCard._(item,
            lead: RecapStrings.cardTrophyLead,
            big: n(data.streakDays),
            value: data.streakRank,
            tail: RecapStrings.cardTrophyTail(data.streakRank));
      case RecapItem.rocket:
        return RecapCard._(item,
            lead: RecapStrings.cardRocketLead,
            big: n(data.firstContestDays),
            value: data.firstContestDays,
            of: data.firstContestLength,
            tail: RecapStrings.cardRocketTail(data.firstContestLength));
      case RecapItem.yoyo:
        // The one sat out, the one before it and the one come back to.
        final contests = data.contests;
        final at = contests.indexWhere((c) => !c.joined);
        final before = at > 0 ? contests[at - 1].name : '';
        final missed = at >= 0 ? contests[at].name : '';
        final back = at >= 0 && at + 1 < contests.length
            ? contests[at + 1].name
            : '';
        return RecapCard._(item,
            lead: RecapStrings.cardYoyoLead(missed),
            big: RecapStrings.cardYoyoBig,
            names: [before, missed, back],
            tail: RecapStrings.cardYoyoTail(back));
      case RecapItem.queencrown || RecapItem.crown:
        return RecapCard._(item,
            lead: RecapStrings.cardCrownLead,
            big: '${RecapStrings.rankMark}${data.stateRank}',
            value: data.stateRank,
            tail: RecapStrings.cardCrownTail(data.homeState));
      case RecapItem.bolt:
        return RecapCard._(item,
            lead: RecapStrings.cardBoltLead(n(data.bigHourSteps)),
            big: n(data.bigHourDays),
            value: data.peakHour,
            of: data.bigHourDays,
            tail: RecapStrings.cardBoltTail(data.bigHourDays));
      case RecapItem.shoe:
        return RecapCard._(item,
            lead: RecapStrings.cardShoeLead,
            big: n(data.tenKRunDays),
            value: data.tenKRunDays,
            tail: RecapStrings.cardShoeTail(
                day(data.tenKRunFrom), day(data.tenKRunTo)));
      case RecapItem.bandage:
        return RecapCard._(item,
            lead: RecapStrings.cardHeartLead,
            big: n(data.comebacks),
            tail: RecapStrings.cardTimes(data.comebacks));
      case RecapItem.whistle:
        return RecapCard._(item,
            lead: RecapStrings.cardWhistleLead,
            big: n(data.tortyHours),
            tail: RecapStrings.cardTimes(data.tortyHours));
      case RecapItem.gloves:
        return RecapCard._(item,
            lead: RecapStrings.cardGlovesLead,
            big: n(data.matchesWon),
            value: data.matchesWon,
            of: data.matchesPlayed,
            tail: RecapStrings.cardGlovesTail(data.matchesPlayed));
      case RecapItem.bingo:
        return RecapCard._(item,
            lead: RecapStrings.cardBingoLead,
            value: data.bingoCards,
            tail: RecapStrings.cardBingoTail(data.bingoCards));
      case RecapItem.clock:
        return RecapCard._(item,
            lead: RecapStrings.cardClockLead,
            value: data.sunMornings,
            tail: RecapStrings.cardClockTail(data.sunMornings));
      case RecapItem.backpack:
        return RecapCard._(item,
            lead: RecapStrings.cardBackpackLead,
            big: RecapStrings.cardBackpackBig,
            tail: RecapStrings.cardBackpackTail);
      case RecapItem.torch:
        return RecapCard._(item,
            lead: RecapStrings.cardTorchLead,
            big: n(data.referrals),
            tail: RecapStrings.cardTorchTail(data.referrals),
            together: data.communityReferrals > 0
                ? RecapStrings.peopleTogether(n(data.communityReferrals))
                : null);
      default:
        return RecapCard._(RecapItem.wateringCan,
            lead: RecapStrings.cardCanLead,
            big: n(data.treesPlanted),
            tail: RecapStrings.cardCanTail(data.treesPlanted),
            together: data.communityTrees > 0
                ? RecapStrings.treesTogether(n(data.communityTrees))
                : null);
    }
  }

  final RecapItem item;
  final String lead, tail;

  /// What stands on the block. The bullseye and the clock have none.
  final String? big;
  final int value, of;
  final List<String> names;
  final String? together;

  (String, String) get _found =>
      RecapStrings.cardFound[item.name] ?? const ('', '');

  String get label => [
        lead,
        big ?? '$value',
        tail,
        RecapStrings.found,
        _found.$1,
        _found.$2,
        together,
      ].whereType<String>().join(' ');

  /// Seconds after the card appears that he picks the item up, that it
  /// leaves his hands, that it lands and that the whole card has settled.
  static const double grab = 0.6, takes = 1.2, lands = 1.8, settles = 3;

  /// How long the card takes to leave after the tap.
  static const double fall = 0.5;
}

/// The one item card, drawn on the 390 wide design it was made on: a shorter
/// one while the item flies to its silhouette, growing as it lands.
class RecapItemCard {
  RecapItemCard(this.card, this.stage);

  final RecapCard card;
  final RecapStage stage;
  final Map<String, TextPainter> _cache = {};

  static const double _unit = RecapLayout.screen / 390;
  static const double _wide = 326, _before = 366, _after = 460;
  static const double _mid = _wide / 2;
  static const Offset _itemAt = Offset(_mid, 288);

  /// 24 below the progress bar's label, in design units.
  static const double top = 65 * _unit;

  static const Color _ink = Color(0xFF1E1548);
  static const Color _white = Color(0xFFFFFFFF);

  _Look get _look => _looks[card.item] ?? _looks[RecapItem.trophy]!;

  /// Shrunk evenly where it would reach him.
  double _fit(double height) =>
      min(1, (RecapStage.headTop(height) - 6 - top) / (_after * _unit));

  TextPainter _text(String text, TextStyle style, Color colour,
          [double width = 298]) =>
      _cache['$text|${style.fontSize}|$colour|$width'] ??= TextPainter(
          text: TextSpan(text: text, style: style.copyWith(color: colour)),
          textAlign: TextAlign.center,
          textDirection: TextDirection.ltr)
        ..layout(maxWidth: width);

  /// Centred on [x], from [top] down, faded in by [shown].
  void _put(Canvas canvas, TextPainter painter, double x, double top,
      [double shown = 1]) {
    if (shown <= 0) return;
    final at = Offset(x - painter.width / 2, top);
    if (shown >= 1) return painter.paint(canvas, at);
    canvas.saveLayer((at & painter.size).inflate(2),
        Paint()..color = _white.withValues(alpha: shown));
    painter.paint(canvas, at);
    canvas.restore();
  }

  void _middle(Canvas canvas, TextPainter painter, double x, double y,
          [double shown = 1]) =>
      _put(canvas, painter, x, y - painter.height / 2, shown);

  static void _rect(Canvas canvas, double x, double y, double w, double h,
          Color colour) =>
      canvas.drawRect(
          Rect.fromLTWH(x, y, w, h),
          Paint()
            ..color = colour
            ..isAntiAlias = false);

  /// [s] is seconds since the card appeared and [exit] since it was tapped
  /// away. [from] is where his hands hold the item, on the screen.
  void paint(Canvas canvas, double height,
      {required double s, double exit = -1, Offset? from}) {
    if (s < 0) return;
    final gone = Curves.easeInOutCubic
        .transform(recapSpan(exit, 0, RecapCard.fall));
    if (gone >= 1) return;
    final shown = recapSpan(s, 0, 0.25) * (1 - gone);
    if (shown <= 0) return;
    final fit = _fit(height);
    final scale = _unit * fit;
    final left = (RecapLayout.screen - _wide * scale) / 2 - 200 * gone;
    final grown = Curves.easeOutCubic.transform(
        recapSpan(s, RecapCard.lands - 0.15, RecapCard.lands + 0.25));
    final tall = _before + (_after - _before) * grown;

    canvas.save();
    canvas.translate(left, top);
    canvas.scale(scale);
    canvas.saveLayer(const Rect.fromLTWH(-12, -12, _wide + 24, _after + 24),
        Paint()..color = _white.withValues(alpha: shown));
    final look = _look;
    recapBlock(canvas, Rect.fromLTWH(0, 0, _wide, tall), look.lip, step: 4);
    recapBlock(
        canvas, Rect.fromLTWH(0, 0, _wide, tall - 6), look.border,
        step: 4);
    recapBlock(canvas, Rect.fromLTWH(4, 4, _wide - 8, tall - 14), look.panel,
        step: 3);
    _words(canvas, s);
    _visual(canvas, s - 0.2);
    final found = recapSpan(s, RecapCard.lands, RecapCard.lands + 0.3);
    _foundLines(canvas, found, recapSpan(s, RecapCard.lands + 0.3, RecapCard.lands + 0.6));
    // The silhouette gives way as the item lands on it.
    final shade = 1 - recapSpan(s, RecapCard.lands, RecapCard.lands + 0.15);
    if (shade > 0) {
      canvas.saveLayer(
          Rect.fromCircle(center: _itemAt, radius: 60),
          Paint()
            ..colorFilter = ColorFilter.mode(
                look.shape.withValues(alpha: shade), BlendMode.srcIn));
      stage.item(canvas, card.item, _itemAt, RecapStage.large);
      canvas.restore();
    }
    canvas.restore();
    canvas.restore();

    _flight(canvas, s, gone, left, scale, from);
  }

  /// From his hands to the silhouette in one curve, growing as it goes.
  void _flight(Canvas canvas, double s, double gone, double left, double scale,
      Offset? from) {
    if (s < RecapCard.takes) return;
    final to = Offset(left, top) + _itemAt * scale;
    final p = Curves.easeInOut
        .transform(recapSpan(s, RecapCard.takes, RecapCard.lands));
    final start = from ?? to;
    final bend = Offset((start.dx + to.dx) / 2 + 30, min(start.dy, to.dy) - 40);
    final at = start * ((1 - p) * (1 - p)) +
        bend * (2 * p * (1 - p)) +
        to * (p * p);
    final side = RecapStage.small + (RecapStage.large * scale - 60) * p;
    final swap = recapSpan(p, 0.35, 0.65);
    // A very small squash as it lands.
    final hit = sin(recapSpan(s, RecapCard.lands, RecapCard.lands + 0.18) * pi);
    canvas.save();
    canvas.translate(at.dx, at.dy + side / 2);
    canvas.scale(1 + 0.05 * hit, 1 - 0.05 * hit);
    final centre = Offset(0, -side / 2);
    void draw(bool big, double alpha) {
      if (alpha <= 0) return;
      final image = (big ? stage.art.large : stage.art.items)[card.item]!;
      final box = Rect.fromCenter(center: centre, width: side, height: side);
      p >= 1
          ? stage.sprite(canvas, image, box, alpha)
          : stage.image(canvas, image, box, alpha);
    }

    draw(false, (1 - swap) * (1 - gone));
    draw(true, swap * (1 - gone));
    canvas.restore();
  }

  void _words(Canvas canvas, double s) {
    final look = _look;
    _middle(canvas, _text(card.lead, RecapType.text(15), _ink), _mid, 28);
    if (card.big case final big?) {
      var words = _text(big, RecapType.key(36), _white, 600);
      if (words.width > 270) {
        words = _text(big, RecapType.key(36 * 270 / words.width), _white, 600);
      }
      final block = Rect.fromCenter(
          center: const Offset(_mid, 76), width: words.width + 26, height: 44);
      recapBlock(canvas, block, look.block,
          wipe: recapWipe(s - 0.15),
          draw: () => _middle(canvas, words, _mid, 76));
      _put(canvas, _text(card.tail, RecapType.text(15), _ink, 230), _mid, 106);
    } else {
      _put(canvas, _text(card.tail, RecapType.text(15), _ink, 230), _mid, 182);
    }
  }

  void _foundLines(Canvas canvas, double shown, double together) {
    if (shown <= 0) return;
    final (name, why) = card._found;
    final lead = _text(RecapStrings.found, RecapType.text(15), _ink);
    final named = _text(' $name', RecapType.key(20), _ink);
    final row = lead.width + named.width;
    final x = _mid - row / 2;
    _middle(canvas, lead, x + lead.width / 2, 352, shown);
    _middle(canvas, named, x + lead.width + named.width / 2, 351, shown);
    final reason = _text(why, RecapType.text(15), _ink, 240);
    _put(canvas, reason, _mid, 370, shown);
    if (card.together case final everyone?) {
      _put(canvas, _text(everyone, RecapType.text(14), _ink, 300), _mid,
          370 + reason.height + 8, together);
    }
  }

  /// The stat again as a picture, [s] seconds in.
  void _visual(Canvas canvas, double s) {
    final p = recapSpan(s, 0, 1);
    final look = _look;
    // How many of [count] are in by now.
    int in_(int count) => (count * p).ceil().clamp(0, count);
    Paint fill(Color colour) => Paint()
      ..color = colour
      ..isAntiAlias = false;
    Paint line(Color colour, double width) => Paint()
      ..color = colour
      ..style = PaintingStyle.stroke
      ..strokeWidth = width;
    void word(String text, double size, Color colour, double x, double y,
            {bool bold = false}) =>
        _middle(
            canvas,
            _text(text, bold ? RecapType.key(size) : RecapType.text(size),
                colour),
            x,
            y);
    switch (card.item) {
      case RecapItem.trophy:
        const soft = Color(0xFFC5BAF2);
        for (var i = 0; i < in_(5); i++) {
          final rank = card.value - 2 + i;
          if (rank < 1) continue;
          final mine = i == 2;
          final x = mine ? 136.0 : const [20.0, 76.0, 0.0, 200.0, 256.0][i];
          _rect(canvas, x, mine ? 160 : 170, mine ? 54 : 50, mine ? 54 : 34,
              mine ? look.block : soft);
          word('$rank', mine ? 20 : 14, mine ? _white : _ink,
              x + (mine ? 27 : 25), 187,
              bold: mine);
        }
      case RecapItem.rocket:
        final days = max(1, card.of);
        final across = max(1, (days / 3).ceil());
        final pitch = 276 / max(1, across - 1);
        for (var i = 0; i < in_(days); i++) {
          _rect(canvas, 24 + (i % across) * pitch,
              169 + (i ~/ across) * 14.0, min(10, pitch - 3), 10,
              i < card.value ? look.block : const Color(0xFFD6B9CE));
        }
      case RecapItem.yoyo:
        _rect(canvas, 74, 172, 164 * p, 4, const Color(0xFFC7C8C5));
        for (var i = 0; i < 3 && p >= i * 0.35; i++) {
          final c = Offset(60 + i * 96.0, 174);
          if (i == 1) {
            canvas.drawCircle(c, 14, fill(look.panel));
            canvas.drawCircle(c, 12, line(look.block, 3));
          } else {
            canvas.drawCircle(c, 14, fill(look.block));
          }
          if (i < card.names.length) {
            word(card.names[i], 14, look.border, c.dx, 204);
          }
        }
      case RecapItem.queencrown || RecapItem.crown:
        final rise = Curves.easeOutCubic.transform(p);
        for (final (place, x, h, colour) in [
          (2, 94.0, 40.0, const Color(0xFFD4B3E4)),
          (1, 142.0, 56.0, const Color(0xFFD4B3E4)),
          (3, 190.0, 28.0, const Color(0xFFD4B3E4)),
        ]) {
          final mine = place == card.value;
          _rect(canvas, x, 220 - h * rise, 46, h * rise,
              mine ? look.block : colour);
          if (p > 0.6) {
            word('$place', mine ? 20 : 16, mine ? _white : _ink, x + 23,
                220 - h / 2,
                bold: true);
          }
        }
      case RecapItem.bolt:
        const hours = [
          6, 4, 4, 6, 10, 16, 20, 14, 12, 10, 12, 14, //
          12, 10, 12, 16, 18, 24, 22, 18, 14, 10, 8, 6
        ];
        for (var i = 0; i < 24; i++) {
          final peak = i == card.value % 24;
          final h = (peak ? 64.0 : hours[i] + 0.0) *
              Curves.easeOut.transform(recapSpan(s, i * 0.02, i * 0.02 + 0.4));
          _rect(canvas, 22 + i * 12.0, 220 - h, 8, h,
              peak ? look.block : const Color(0xFF8C91D3));
        }
      case RecapItem.shoe:
        // A footprint a day, in three rows.
        final across = max(1, (card.value / 3).ceil());
        final pitch = min(14.0, 288 / across);
        final from = _mid - across * pitch / 2;
        for (var i = 0; i < in_(card.value); i++) {
          final x = from + (i % across) * pitch;
          final y = 154 + (i ~/ across) * 23.0 + (i.isEven ? 0 : 3);
          _rect(canvas, x + 2, y, 5, 2, look.block);
          _rect(canvas, x + 1, y + 2, 7, 8, look.block);
          _rect(canvas, x + 2, y + 12, 5, 5, look.block);
        }
      case RecapItem.bandage:
        const beat = [
          Offset(16, 188), Offset(56, 188), Offset(64, 172), Offset(76, 204),
          Offset(86, 188), Offset(108, 188), Offset(120, 214),
          Offset(168, 214), Offset(182, 188), Offset(206, 188),
          Offset(220, 164), Offset(232, 204), Offset(242, 188),
          Offset(310, 188), //
        ];
        final path = Path()..moveTo(beat.first.dx, beat.first.dy);
        for (final point in beat.skip(1)) {
          path.lineTo(point.dx, point.dy);
        }
        canvas.save();
        canvas.clipRect(Rect.fromLTRB(0, 150, 16 + 296 * p, 224));
        canvas.drawPath(path, line(look.block, 3));
        canvas.restore();
      case RecapItem.whistle:
        const c = Offset(163, 187);
        canvas.drawCircle(c, 9 * recapSpan(s, 0, 0.2), fill(look.block));
        for (var i = 0; i < 3; i++) {
          if (s < 0.2 + i * 0.25) continue;
          final paint = line(
              i == 0 ? look.block : const Color(0xFF9FAE72), 4)
            ..strokeCap = StrokeCap.square;
          final r = Rect.fromCircle(center: c, radius: 22 + i * 17.0);
          canvas.drawArc(r, -0.6, 1.2, false, paint);
          canvas.drawArc(r, pi - 0.6, 1.2, false, paint);
        }
      case RecapItem.gloves:
        final played = max(1, card.of);
        final pitch = 278 / played;
        for (var i = 0; i < in_(played); i++) {
          _rect(canvas, 24 + i * pitch, 174, max(2, pitch - 2), 26,
              i < card.value ? look.block : const Color(0xFFD3BCCB));
        }
      case RecapItem.bingo:
        const c = Offset(_mid, 112);
        final open = Curves.easeOutCubic.transform(recapSpan(s, 0, 0.5));
        for (final (r, colour) in [
          (59.0, look.border),
          (57.0, look.block),
          (47.0, _white),
          (36.0, look.block),
          (25.0, _white),
        ]) {
          canvas.drawCircle(c, r * open, fill(colour));
        }
        if (s > 0.4) {
          word('${card.value}', 36, look.block, c.dx, c.dy, bold: true);
        }
      case RecapItem.clock:
        _rect(canvas, 107, 56, 112, 110, look.border);
        _rect(canvas, 109, 58, 108, 100, look.block);
        _rect(canvas, 119, 68, 88, 80, look.border);
        _rect(canvas, 122, 166, 14, 8, look.border);
        _rect(canvas, 190, 166, 14, 8, look.border);
        // The flaps turn over up to the number.
        final shown = (card.value * p).round().toString().padLeft(2, '0');
        word(shown.substring(0, shown.length - 1), 36, _white, 141, 107,
            bold: true);
        word(shown.substring(shown.length - 1), 36, _white, 185, 107,
            bold: true);
        _rect(canvas, 119, 107, 88, 2, look.border);
      case RecapItem.backpack:
        for (var i = 0; i < in_(7); i++) {
          final x = 28 + i * 40.0;
          _rect(canvas, x, 172, 30, 30, look.block);
          canvas.drawPath(
              Path()
                ..moveTo(x + 7, 188)
                ..lineTo(x + 13, 194)
                ..lineTo(x + 24, 180),
              line(_white, 3.5));
        }
      case RecapItem.torch:
        final lit = recapSpan(s, 0.2, 0.7);
        _rect(canvas, 152, 172, 22, 48 * recapSpan(s, 0, 0.3), look.border);
        _rect(canvas, 138, 154, 50, 46 * lit, const Color(0x66FFE9A0));
        _rect(canvas, 148, 156, 30, 26 * lit, const Color(0xFFFFD35C));
        _rect(canvas, 154, 160, 18, 18 * lit, const Color(0xFFFFC22E));
        _rect(canvas, 159, 164, 8, 10 * lit, const Color(0xFFFFF7D6));
      default:
        final up = Curves.easeOutCubic.transform(p);
        _rect(canvas, 130, 204, 66, 10, const Color(0xFF6B4423));
        _rect(canvas, 160, 204 - 32 * up, 6, 32 * up, const Color(0xFF3F8F3A));
        final leaf = recapSpan(s, 0.5, 1);
        _rect(canvas, 163 - 27 * leaf, 158, 54 * leaf, 16,
            const Color(0xFF5DB84B));
        _rect(canvas, 163 - 17 * leaf, 148, 34 * leaf, 10,
            const Color(0xFF5DB84B));
        _rect(canvas, 163 - 17 * leaf, 160, 12 * leaf, 5,
            const Color(0xFFA5E27F));
    }
  }

  void dispose() {
    for (final painter in _cache.values) {
      painter.dispose();
    }
    _cache.clear();
  }
}
