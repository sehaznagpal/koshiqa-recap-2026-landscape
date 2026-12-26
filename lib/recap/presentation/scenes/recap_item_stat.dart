import 'dart:math';

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:intl/intl.dart' show DateFormat, NumberFormat;
import 'package:koshiqa/recap/constants/recap_strings.dart';
import 'package:koshiqa/recap/constants/recap_type.dart';
import 'package:koshiqa/recap/domain/entities/recap_data_entity.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';
import 'package:koshiqa/recap/presentation/type/recap_line.dart';
import 'package:koshiqa/recap/presentation/type/recap_part.dart';

/// What an item's stat says, laid out like any other stat: a short line, the
/// number or phrase in its box, a short line and the graphic.
class RecapItemStat {
  RecapItemStat(this.item, RecapDataEntity data,
      {required this.tone, required this.clock}) {
    final number = NumberFormat.decimalPattern('en_IN');
    String n(int v) => number.format(v);
    String day(DateTime? date) =>
        date == null ? '' : DateFormat('d MMMM').format(date);
    switch (item) {
      case RecapItem.trophy:
        _lead = RecapStrings.cardTrophyLead;
        _big = n(data.streakDays);
        _value = data.streakRank;
        _tail = RecapStrings.cardTrophyTail(data.streakRank);
      case RecapItem.rocket:
        _lead = RecapStrings.cardRocketLead;
        _big = n(data.firstContestDays);
        _value = data.firstContestDays;
        _of = data.firstContestLength;
        _tail = RecapStrings.cardRocketTail(data.firstContestLength);
      case RecapItem.yoyo:
        // The one sat out, the one before it and the one come back to.
        final contests = data.contests;
        final at = contests.indexWhere((c) => !c.joined);
        final before = at > 0 ? contests[at - 1].name : '';
        final missed = at >= 0 ? contests[at].name : '';
        final back = at >= 0 && at + 1 < contests.length
            ? contests[at + 1].name
            : '';
        _lead = RecapStrings.cardYoyoLead(missed);
        _big = RecapStrings.cardYoyoBig;
        _names = [before, missed, back];
        _tail = RecapStrings.cardYoyoTail(back);
      case RecapItem.queencrown || RecapItem.crown:
        _lead = RecapStrings.cardCrownLead;
        _big = '${RecapStrings.rankMark}${data.stateRank}';
        _value = data.stateRank;
        _tail = RecapStrings.cardCrownTail(data.homeState);
      case RecapItem.bolt:
        _lead = RecapStrings.cardBoltLead(n(data.bigHourSteps));
        _big = n(data.bigHourDays);
        _value = data.peakHour;
        _tail = RecapStrings.cardBoltTail(data.bigHourDays);
      case RecapItem.shoe:
        _lead = RecapStrings.cardShoeLead;
        _big = n(data.tenKRunDays);
        _value = data.tenKRunDays;
        _tail = RecapStrings.cardShoeTail(
            day(data.tenKRunFrom), day(data.tenKRunTo));
      case RecapItem.bandage:
        _lead = RecapStrings.cardHeartLead;
        _big = n(data.comebacks);
        _tail = RecapStrings.cardTimes(data.comebacks);
      case RecapItem.whistle:
        _lead = RecapStrings.cardWhistleLead;
        _big = n(data.tortyHours);
        _tail = RecapStrings.cardTimes(data.tortyHours);
      case RecapItem.gloves:
        _lead = RecapStrings.cardGlovesLead;
        _big = n(data.matchesWon);
        _value = data.matchesWon;
        _of = data.matchesPlayed;
        _tail = RecapStrings.cardGlovesTail(data.matchesPlayed);
      case RecapItem.bingo:
        _lead = RecapStrings.cardBingoLead;
        _big = n(data.bingoCards);
        _value = data.bingoCards;
        _tail = RecapStrings.cardBingoTail(data.bingoCards);
      case RecapItem.clock:
        _lead = RecapStrings.cardClockLead;
        _big = n(data.sunMornings).padLeft(2, '0');
        _before = n(max(0, data.sunMornings - 1)).padLeft(2, '0');
        _tail = RecapStrings.cardClockTail(data.sunMornings);
      case RecapItem.backpack:
        _lead = RecapStrings.cardBackpackLead;
        _big = RecapStrings.cardBackpackBig;
        _tail = RecapStrings.cardBackpackTail;
      case RecapItem.torch:
        _lead = RecapStrings.cardTorchLead;
        _big = n(data.referrals);
        _value = data.referrals;
        _tail = RecapStrings.cardTorchTail(data.referrals);
        if (data.communityReferrals > 0) {
          _together =
              RecapStrings.peopleTogether(n(data.communityReferrals));
        }
      default:
        _lead = RecapStrings.cardCanLead;
        _big = n(data.treesPlanted);
        _value = data.treesPlanted;
        _tail = RecapStrings.cardCanTail(data.treesPlanted);
        if (data.communityTrees > 0) {
          _together = RecapStrings.treesTogether(n(data.communityTrees));
        }
    }
  }

  final RecapItem item;

  /// The colours of the sky it stands on now, and a clock that never stops.
  final RecapTone Function() tone;
  final double Function() clock;

  late final String _lead, _big, _tail;
  String? _before, _together;
  int _value = 0, _of = 0;
  List<String> _names = const [];
  final Map<String, RecapSet> _cache = {};

  String get label =>
      [_lead, _big, _tail, _together].whereType<String>().join(' ');

  List<RecapPart> get parts {
    final phrase = !RegExp(r'^[#\d]').hasMatch(_big);
    final rank = _big.startsWith(RecapStrings.rankMark);
    final graphic = _graphic;
    return [
      RecapPart(_lead, RecapRole.lead, at: 0.05),
      RecapPart(_big, phrase ? RecapRole.phrase : RecapRole.number,
          at: 0.15,
          fill: phrase ? RecapFill.white : RecapFill.colour,
          before: _before,
          enter: _before != null
              ? RecapEnter.flip
              : (phrase || rank ? RecapEnter.spring : RecapEnter.rollIn)),
      RecapPart(_tail, RecapRole.lead, at: 0.35),
      if (graphic case (final size, final top))
        RecapPart.art((canvas, since) {
          canvas.save();
          // Each is drawn from the middle of a 326 wide strip.
          canvas.translate(-_mid, -top);
          _draw(canvas, since);
          canvas.restore();
        }, size, at: 0.5),
      if (_together case final together?)
        RecapPart(together, RecapRole.cardSmall,
            at: 1.6, enter: RecapEnter.fade),
    ];
  }

  static const double _mid = 163;

  /// The graphic's room, and where its drawing begins.
  (Size, double)? get _graphic => switch (item) {
        RecapItem.trophy => (const Size(294, 56), 160),
        RecapItem.rocket => (const Size(286, 40), 168),
        RecapItem.yoyo => (const Size(300, 56), 160),
        RecapItem.queencrown || RecapItem.crown => (const Size(140, 56), 164),
        RecapItem.bolt => (const Size(288, 64), 156),
        RecapItem.shoe => (const Size(288, 68), 154),
        RecapItem.bandage => (const Size(296, 52), 164),
        RecapItem.whistle => (const Size(130, 68), 153),
        RecapItem.gloves => (const Size(278, 28), 174),
        RecapItem.bingo => (const Size(120, 118), 53),
        RecapItem.backpack => (const Size(272, 32), 172),
        RecapItem.torch || RecapItem.wateringCan => (const Size(264, 56), 164),
        _ => null,
      };

  RecapSet _set(String text, RecapRole role, Color colour) =>
      _cache['$text|${role.name}|$colour'] ??=
          RecapSet(text, role, colour: colour);

  static void _rect(Canvas canvas, double x, double y, double w, double h,
          Color colour) =>
      canvas.drawRect(
          Rect.fromLTWH(x, y, w, h),
          Paint()
            ..color = colour
            ..isAntiAlias = false);

  static const Curve _soft = Cubic(0.16, 1, 0.3, 1);
  static const Color _wood = Color(0xFF6B4423);

  /// The stat again as a picture, [s] seconds in.
  void _draw(Canvas canvas, double s) {
    final p = RecapMotion.calm ? 1.0 : recapSpan(s, 0, 1);
    final look = tone();
    final block = look.box;
    final ink = look.text;
    // What has not happened still shows on every sky.
    final empty = ink.withValues(alpha: 0.3);
    // How many of [count] are in by now.
    int in_(int count) => (count * p).ceil().clamp(0, count);
    Paint fill(Color colour) => Paint()
      ..color = colour
      ..isAntiAlias = false;
    Paint line(Color colour, double width) => Paint()
      ..color = colour
      ..style = PaintingStyle.stroke
      ..strokeWidth = width;
    void word(String text, RecapRole role, Color colour, double x, double y) {
      final set = _set(text, role, colour);
      set.paint(canvas, x, y - set.height / 2);
    }

    switch (item) {
      case RecapItem.trophy:
        // The board slides along and stops on theirs, which then fills.
        final slid =
            RecapMotion.calm ? 1.0 : _soft.transform(recapSpan(s, 0.4, 1.3));
        final filled = RecapMotion.calm
            ? 1.0
            : Curves.easeInOut.transform(recapSpan(s, 1.1, 1.5));
        final along = 120 * (1 - slid);
        canvas.save();
        canvas.clipRect(const Rect.fromLTWH(16, 150, 294, 90));
        for (var k = -4; k <= 2; k++) {
          final rank = _value + k;
          if (rank < 1) continue;
          final mine = k == 0;
          final middle = _mid + along + k * 60 + (k.sign * 2);
          _rect(
              canvas,
              middle - (mine ? 27 : 25),
              mine ? 160 : 170,
              mine ? 54 : 50,
              mine ? 54 : 34,
              mine ? Color.lerp(empty, block, filled)! : empty);
          word('$rank', mine ? RecapRole.itemName : RecapRole.cardSmall,
              mine && filled > 0.5 ? look.onBox : ink, middle, 187);
        }
        canvas.restore();
      case RecapItem.rocket:
        final days = max(1, _of);
        final across = max(1, (days / 3).ceil());
        final pitch = 276 / max(1, across - 1);
        final side = min(10.0, pitch - 3);
        final from = _mid - (side + (across - 1) * pitch) / 2;
        for (var i = 0; i < in_(days); i++) {
          _rect(canvas, from + (i % across) * pitch,
              169 + (i ~/ across) * 14.0, side, 10, i < _value ? block : empty);
        }
      case RecapItem.yoyo:
        // Edge to edge between the dots, through their middles.
        for (final (from, to) in const [(81.0, 149.5), (176.5, 245.0)]) {
          final end = min(to, 81 + 164 * p);
          if (end <= from) continue;
          canvas.drawRect(
              Rect.fromLTRB(from, 172, end, 176), Paint()..color = empty);
        }
        for (var i = 0; i < 3 && p >= i * 0.35; i++) {
          final c = Offset(67 + i * 96.0, 174);
          if (i == 1) {
            canvas.drawCircle(c, 12, line(block, 3));
          } else {
            canvas.drawCircle(c, 14, fill(block));
          }
          if (i < _names.length) {
            word(_names[i], RecapRole.cardSmall, ink, c.dx, 208);
          }
        }
      case RecapItem.queencrown || RecapItem.crown:
        final rise = Curves.easeOutCubic.transform(p);
        for (final (place, x, h) in const [
          (2, 94.0, 40.0),
          (1, 142.0, 56.0),
          (3, 190.0, 28.0),
        ]) {
          final mine = place == _value;
          _rect(canvas, x, 220 - h * rise, 46, h * rise, mine ? block : empty);
          if (p > 0.6) {
            word('$place', mine ? RecapRole.itemName : RecapRole.cardSmall,
                mine ? look.onBox : ink, x + 23, 220 - h / 2);
          }
        }
      case RecapItem.bolt:
        const hours = [
          6, 4, 4, 6, 10, 16, 20, 14, 12, 10, 12, 14, //
          12, 10, 12, 16, 18, 24, 22, 18, 14, 10, 8, 6
        ];
        for (var i = 0; i < 24; i++) {
          final peak = i == _value % 24;
          final h = (peak ? 64.0 : hours[i] + 0.0) *
              Curves.easeOut.transform(recapSpan(s, i * 0.02, i * 0.02 + 0.4));
          _rect(canvas, 22 + i * 12.0, 220 - h, 8, h, peak ? block : empty);
        }
      case RecapItem.shoe:
        // A footprint a day, in three rows.
        final across = max(1, (_value / 3).ceil());
        final pitch = min(14.0, 288 / across);
        final from = _mid - across * pitch / 2;
        // Dark on a light sky, to stand out from it.
        final dark =
            look == RecapTone.night ? RecapTone.white : RecapTone.plum;
        for (var i = 0; i < in_(_value); i++) {
          final x = from + (i % across) * pitch;
          final y = 154 + (i ~/ across) * 23.0 + (i.isEven ? 0 : 3);
          _rect(canvas, x + 2, y, 5, 2, dark);
          _rect(canvas, x + 1, y + 2, 7, 8, dark);
          _rect(canvas, x + 2, y + 12, 5, 5, dark);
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
        canvas.drawPath(path, line(block, 3));
        canvas.restore();
      case RecapItem.whistle:
        const c = Offset(_mid, 187);
        canvas.drawCircle(c, 9 * recapSpan(s, 0, 0.2), fill(block));
        for (var i = 0; i < 3; i++) {
          if (s < 0.2 + i * 0.25) continue;
          final paint = line(i == 0 ? block : empty, 4)
            ..strokeCap = StrokeCap.square;
          final r = Rect.fromCircle(center: c, radius: 22 + i * 17.0);
          canvas.drawArc(r, -0.6, 1.2, false, paint);
          canvas.drawArc(r, pi - 0.6, 1.2, false, paint);
        }
      case RecapItem.gloves:
        final played = max(1, _of);
        final pitch = 278 / played;
        for (var i = 0; i < in_(played); i++) {
          _rect(canvas, 24 + i * pitch, 174, max(2, pitch - 2), 26,
              i < _value ? block : empty);
        }
      case RecapItem.bingo:
        final c = const Offset(_mid, 112) + _shake(s);
        final open = RecapMotion.calm
            ? 1.0
            : Curves.easeOutCubic.transform(recapSpan(s, 0, 0.5));
        for (final (r, colour) in [
          (59.0, ink),
          (56.0, block),
          (45.0, RecapTone.white),
          (33.0, block),
          (21.0, RecapTone.white),
          (9.0, block),
        ]) {
          canvas.drawCircle(c, r * open, fill(colour));
        }
        _arrows(canvas, c, s);
      case RecapItem.backpack:
        for (var i = 0; i < in_(7); i++) {
          final x = 28 + i * 40.0;
          _rect(canvas, x, 172, 30, 30, block);
          canvas.drawPath(
              Path()
                ..moveTo(x + 7, 188)
                ..lineTo(x + 13, 194)
                ..lineTo(x + 24, 180),
              line(look.onBox, 3.5));
        }
      case RecapItem.torch:
        _row(canvas, s, word, ink, (x, i) {
          // Dim until a flame takes their torch, one after another.
          final lit = _lit(s, i);
          final body = ink.withValues(alpha: 0.35 + 0.65 * lit);
          _rect(canvas, x - 10, 176, 12, 12, body);
          _rect(canvas, x - 14, 190, 20, 18, body);
          _rect(canvas, x - 12, 208, 6, 12, body);
          _rect(canvas, x - 2, 208, 6, 12, body);
          _rect(canvas, x + 6, 192, 6, 4, body);
          _rect(canvas, x + 10, 180, 4, 20,
              _wood.withValues(alpha: 0.5 + 0.5 * lit));
          _rect(canvas, x + 8, 176, 8, 4,
              _wood.withValues(alpha: 0.5 + 0.5 * lit));
          if (lit <= 0) return;
          final tall = (clock() * 6 + i * 2.3).floor().isEven ? 2.0 : 0.0;
          _rect(canvas, x + 8, 176 - 8 * lit - tall, 8, 8 * lit + tall,
              const Color(0xFFFFC22E));
          _rect(canvas, x + 10, 176 - 4 * lit, 4, 4 * lit,
              const Color(0xFFFFF7D6));
        });
      default:
        _row(canvas, s, word, ink, (x, i) {
          final up = Curves.easeOutCubic.transform(_lit(s, i));
          if (up <= 0) return;
          _rect(canvas, x - 16, 208, 32, 6, _wood);
          canvas.save();
          canvas.translate(x, 208);
          canvas.scale(up);
          _rect(canvas, -2, -20, 6, 20, _wood);
          _rect(canvas, -16, -38, 32, 20, const Color(0xFF5DB84B));
          _rect(canvas, -10, -48, 20, 10, const Color(0xFF5DB84B));
          _rect(canvas, -10, -36, 8, 4, const Color(0xFFA5E27F));
          canvas.restore();
        });
    }
  }

  /// Where each arrow sticks, from the middle, and the way it came in.
  static const List<(Offset, double)> _hits = [
    (Offset(-24, -14), -2.5),
    (Offset(20, -22), -0.8),
    (Offset(16, 18), 0.7),
    (Offset(-16, 22), 2.3),
    (Offset(3, -1), -1.7),
  ];

  /// One arrow for each challenge finished, up to five, flying in one after
  /// another, each with a tiny shake of the target.
  void _arrows(Canvas canvas, Offset middle, double s) {
    for (var i = 0; i < min(_value, _hits.length); i++) {
      final at = 0.3 + i * 0.25;
      final fly = RecapMotion.calm
          ? 1.0
          : Curves.easeIn.transform(recapSpan(s, at, at + 0.2));
      if (fly <= 0) continue;
      final (hit, angle) = _hits[i];
      final out = Offset.fromDirection(angle);
      final tip = middle + hit + out * (90 * (1 - fly));
      final end = tip + out * 28;
      final shaft = Paint()
        ..color = _wood
        ..strokeWidth = 3;
      canvas.drawLine(tip, end, shaft);
      final feather = Paint()
        ..color = const Color(0xFF1668E3)
        ..strokeWidth = 4;
      for (final turn in const [-0.7, 0.7]) {
        for (final back in const [0.0, 6.0]) {
          final from = end - out * back;
          canvas.drawLine(
              from, from + Offset.fromDirection(angle + turn, 9), feather);
        }
      }
    }
  }

  /// The target's shake as each arrow lands.
  Offset _shake(double s) {
    for (var i = 0; i < min(_value, _hits.length); i++) {
      final since = s - (0.5 + i * 0.25);
      if (since >= 0 && since < 0.18 && !RecapMotion.calm) {
        return Offset(sin(since * 70) * 2.5 * (1 - since / 0.18), 0);
      }
    }
    return Offset.zero;
  }

  /// Up to five of [one], one for each counted, in a centred row, and the rest
  /// as "+7".
  void _row(
      Canvas canvas,
      double s,
      void Function(String, RecapRole, Color, double, double) word,
      Color ink,
      void Function(double x, int i) one) {
    final count = min(5, max(0, _value));
    final more = _value - count;
    const pitch = 44.0;
    final wide = count * pitch + (more > 0 ? pitch : 0);
    for (var i = 0; i < count; i++) {
      one(_mid - wide / 2 + (i + 0.5) * pitch, i);
    }
    // With the last of them.
    if (more > 0 && _lit(s, count - 1) >= 1) {
      word('+$more', RecapRole.itemName, ink,
          _mid - wide / 2 + (count + 0.5) * pitch, 198);
    }
  }

  /// How far the [i]th of a row has come: quickly from the left, overlapping,
  /// all five within 0.8s.
  static double _lit(double s, int i) => RecapMotion.calm
      ? 1
      : recapSpan(s, 0.2 + i * 0.15, 0.4 + i * 0.15);

  void dispose() {
    for (final set in _cache.values) {
      set.dispose();
    }
    _cache.clear();
  }
}
