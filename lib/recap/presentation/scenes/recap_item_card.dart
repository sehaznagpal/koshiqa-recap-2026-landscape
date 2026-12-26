import 'dart:math';

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:intl/intl.dart' show DateFormat, NumberFormat;
import 'package:koshiqa/recap/presentation/audio/recap_sound.dart';
import 'package:koshiqa/recap/constants/recap_strings.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/constants/recap_type.dart';
import 'package:koshiqa/recap/domain/entities/recap_data_entity.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/art/recap_stage.dart';
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_highlight.dart';
import 'package:koshiqa/recap/presentation/type/recap_line.dart';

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
      this.together,
      this.everyone = 0});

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
            value: data.referrals,
            tail: RecapStrings.cardTorchTail(data.referrals),
            together: data.communityReferrals > 0
                ? RecapStrings.peopleTogether(n(data.communityReferrals))
                : null,
            everyone: data.communityReferrals);
      default:
        return RecapCard._(RecapItem.wateringCan,
            lead: RecapStrings.cardCanLead,
            big: n(data.treesPlanted),
            value: data.treesPlanted,
            tail: RecapStrings.cardCanTail(data.treesPlanted),
            together: data.communityTrees > 0
                ? RecapStrings.treesTogether(n(data.communityTrees))
                : null,
            everyone: data.communityTrees);
    }
  }

  final RecapItem item;
  final String lead, tail;

  /// What stands on the block. The bullseye and the clock have none.
  final String? big;
  final int value, of;
  final List<String> names;
  final String? together;

  /// The number in [together].
  final int everyone;

  /// When all of it has settled: the "Together" footer comes last.
  double get settled => together == null ? settles : lands + 2.2;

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

  /// Seconds after the card appears that the item leaves him, that it lands
  /// and that the whole card has settled.
  static const double takes = 0.3, lands = 0.95, settles = 2.2;

  /// How long the card takes to leave after the tap.
  static const double fall = 0.5;
}

/// The one item card, in the 358 wide units it was designed on: a shorter one
/// while the item flies to its silhouette, growing as it lands. Everything in
/// it is centred and its height fits what it says.
class RecapItemCard {
  RecapItemCard(this.card, this.stage);

  final RecapCard card;
  final RecapStage stage;
  final Map<String, RecapSet> _cache = {};

  static const double _wide = 326;
  static const double _mid = _wide / 2;
  static const double _textWide = _wide - RecapSpace.x24 * 2;

  /// The reason's room, 16 in from each side of the card.
  static const double _whyWide = _wide - RecapSpace.x16 * 2;

  static const double _art = 108;

  /// Under the progress bar's label.
  static const double top = 64 * recapUnit;

  static const Color _ink = RecapTone.plum;
  static const Color _white = RecapTone.white;

  _Look get _look => _looks[card.item] ?? _looks[RecapItem.trophy]!;

  /// Where each picture is drawn from, and how tall it is.
  (double, double) get _picture => switch (card.item) {
        RecapItem.trophy => (160, 54),
        RecapItem.rocket => (169, 38),
        RecapItem.yoyo => (160, 56),
        RecapItem.queencrown || RecapItem.crown => (164, 56),
        RecapItem.bolt => (156, 64),
        RecapItem.shoe => (154, 64),
        RecapItem.bandage => (164, 52),
        RecapItem.whistle => (155, 64),
        RecapItem.gloves => (174, 28),
        RecapItem.bingo => (53, 120),
        RecapItem.clock => (0, 64),
        RecapItem.backpack => (172, 32),
        RecapItem.torch => (166, 54),
        _ => (160, 54),
      };

  RecapSet _set(String text, RecapRole role, Color colour,
          [double max = _textWide]) =>
      _cache['$text|${role.name}|$colour|$max'] ??=
          RecapSet(text, role, max: max, colour: colour);

  bool get _phrase =>
      card.big != null && !RegExp(r'^[#\d]').hasMatch(card.big!);

  RecapSet? get _big => switch (card.big) {
        final big? => _set(big, _phrase ? RecapRole.cardPhrase
            : RecapRole.cardNumber, _phrase ? _ink : _white),
        null => null,
      };

  double get _boxTall {
    final big = _big!;
    final ink = big.height + (big.hangs ? big.role.drop : 0);
    return RecapSpace.snap(ink) + RecapSpace.x4 * 2;
  }

  RecapSet get _lead => _set(card.lead, RecapRole.cardText, _ink);
  RecapSet get _tail => _set(card.tail, RecapRole.cardText, _ink, 232);

  static double _tall(RecapSet set) => RecapSpace.snap(set.height);

  /// The gaps that give way on a short screen: the card's own top, above "You
  /// found", either side of the item and below the reason.
  double _head = RecapSpace.x28,
      _above = RecapSpace.x28,
      _near = RecapSpace.x16,
      _below = RecapSpace.x24;

  /// The tops of the lead, the box, the tail and the picture, and where the
  /// picture and its words end.
  (double, double, double, double, double) get _rows {
    final lead = _head;
    var y = lead + _tall(_lead) + RecapSpace.x12;
    final double box, tail, picture;
    if (card.big != null) {
      box = y;
      tail = box + _boxTall + RecapSpace.x12;
      picture = tail + _tall(_tail) + RecapSpace.x24;
      y = picture + _picture.$2;
    } else {
      box = y;
      picture = y;
      tail = picture + _picture.$2 + RecapSpace.x12;
      y = tail + _inkOf(_tail);
    }
    return (lead, box, tail, picture, y);
  }

  /// From a line's capitals to the lowest thing in it.
  static double _inkOf(RecapSet set) =>
      set.height + (set.hangs ? set.role.drop : 0);

  /// The clear edge above and below each sticker, as shares of its square.
  (double, double) get _margins => switch (card.item) {
        RecapItem.rocket => (0.13, 0.09),
        RecapItem.shoe => (0.19, 0.13),
        RecapItem.wateringCan => (0.15, 0.07),
        RecapItem.gloves => (0.07, 0.11),
        RecapItem.queencrown || RecapItem.crown => (0.09, 0.11),
        RecapItem.trophy => (0.09, 0.09),
        _ => (0.07, 0.08),
      };

  RecapSet get _foundSet => _set(RecapStrings.found, RecapRole.cardText, _ink);
  RecapSet get _name => _set(card._found.$1, RecapRole.cardTitle, _ink,
      _wide - RecapSpace.x8 * 2);
  RecapSet get _why => _set(_reason(card._found.$2), RecapRole.cardText, _ink,
      _whyWide);

  final Map<String, String> _reasons = {};

  /// A sentence to a line; a long one on two even lines, broken at a pause,
  /// three words or more on each.
  String _reason(String why) => _reasons[why] ??= () {
        final sentences = why.split(RegExp(r'(?<=[.!?]) '));
        if (sentences.length > 1) {
          return '${sentences.first}\n${sentences.skip(1).join(' ')}';
        }
        double wide(String text) {
          final set = RecapSet(text, RecapRole.cardText, max: 4000);
          final width = set.width;
          set.dispose();
          return width;
        }

        if (wide(why) <= _whyWide) return why;
        final words = why.split(' ');
        var best = why;
        var most = 0.0;
        for (var i = 3; i <= words.length - 3; i++) {
          final one = words.take(i).join(' '), two = words.skip(i).join(' ');
          final a = wide(one), b = wide(two);
          if (a > _whyWide || b > _whyWide) continue;
          final even = min(a, b) / max(a, b);
          var score = even;
          // Among even enough breaks, a natural pause wins.
          if (even >= 0.7) {
            score += 1;
            if (one.endsWith(',')) score += 0.5;
            if (const {'and', 'on', 'for', 'to', 'when', 'with', 'of', 'terms'}
                .contains(words[i])) {
              score += 0.3;
            }
          }
          if (score > most) {
            most = score;
            best = '$one\n$two';
          }
        }
        return best;
      }();

  double get _foundTop => _rows.$5 + _above;
  double get _nameTop =>
      _foundTop + RecapRole.cardText.cap + RecapSpace.x4;
  double get _itemTop =>
      _nameTop + _inkOf(_name) + _near - _margins.$1 * _art;
  Offset get _itemAt => Offset(_mid, _itemTop + _art / 2);
  double get _whyTop => _itemTop + _art * (1 - _margins.$2) + _near;

  /// Where the card's words end, and the footer begins.
  double get _footTop => _whyTop + _inkOf(_why) + _below;

  double get _footTall => card.together == null
      ? 0
      : 2 + RecapSpace.x12 * 2 + RecapSpace.snap(RecapRole.cardSmall.cap + 2);

  /// The card's whole height, the same from the moment it appears: the border
  /// takes the last 10.
  double get _height => _footTop + _footTall + 10;

  /// Gives up the large gaps first where the card would reach him, and only
  /// then shrinks it evenly.
  double _fit(double height) {
    _head = RecapSpace.x28;
    _above = RecapSpace.x28;
    _near = RecapSpace.x16;
    _below = RecapSpace.x24;
    final room = (RecapStage.headTop(height) - 4 - top) / recapUnit;
    var over = _height - room;
    double give(double most) {
      final given = over.clamp(0.0, most);
      over -= given;
      return given;
    }

    if (over > 0) {
      final first = give(28);
      _above -= first * 16 / 28;
      _below -= first * 12 / 28;
      _head -= give(12);
      _near -= give(16) / 2;
    }
    return min(1, room / _height);
  }

  /// Centred on [x], the capitals at [top], risen from behind its foot by
  /// [shown].
  void _put(Canvas canvas, RecapSet set, double x, double top,
      [double shown = 1]) {
    if (shown <= 0) return;
    if (shown >= 1) return set.paint(canvas, x, top);
    final p = const Cubic(0.22, 1, 0.36, 1).transform(shown);
    canvas.save();
    canvas.clipRect(Rect.fromLTRB(x - set.width / 2 - 4, top - 8,
        x + set.width / 2 + 4, top + set.height + set.role.drop + 2));
    set.paint(canvas, x, top + (set.role.cap + set.role.drop + 4) * (1 - p));
    canvas.restore();
  }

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
    final sound = RecapSound.current;
    if (exit < 0 &&
        (sound?.crossed(('card', card.item), s, RecapCard.lands) ?? false)) {
      sound!.collected(card.item.name);
    }
    if (s < 0) return;
    final gone = Curves.easeInOutCubic
        .transform(recapSpan(exit, 0, RecapCard.fall));
    if (gone >= 1) return;
    if (gone == 0) sound?.cardOpen();
    final shown = recapSpan(s, 0, 0.25) * (1 - gone);
    if (shown <= 0) return;
    final fit = _fit(height);
    final scale = recapUnit * fit;
    final left = (RecapDimens.designWidth - _wide * scale) / 2 - 200 * gone;
    final tall = _height;

    canvas.save();
    canvas.translate(left, top);
    canvas.scale(scale);
    canvas.saveLayer(Rect.fromLTWH(-12, -12, _wide + 24, tall + 24),
        Paint()..color = _white.withValues(alpha: shown));
    final look = _look;
    recapBlock(canvas, Rect.fromLTWH(0, 0, _wide, tall), look.lip, step: 4);
    recapBlock(
        canvas, Rect.fromLTWH(0, 0, _wide, tall - 6), look.border,
        step: 4);
    recapBlock(canvas, Rect.fromLTWH(4, 4, _wide - 8, tall - 14), look.panel,
        step: 3);
    _words(canvas, s);
    canvas.save();
    canvas.translate(0, _rows.$4 - _picture.$1);
    _visual(canvas, s - 0.2);
    canvas.restore();
    _foundLines(canvas, s - RecapCard.lands);
    _footer(canvas, s - RecapCard.lands - 0.7, tall);
    // The silhouette gives way as the item lands on it.
    final shade = 1 - recapSpan(s, RecapCard.lands, RecapCard.lands + 0.15);
    if (shade > 0) {
      canvas.saveLayer(
          Rect.fromCircle(center: _itemAt, radius: 64),
          Paint()
            ..colorFilter = ColorFilter.mode(
                look.shape.withValues(alpha: shade), BlendMode.srcIn));
      stage.item(canvas, card.item, _itemAt, _art);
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
    final side = RecapStage.small + (_art * scale - RecapStage.small) * p;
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
    final (lead, box, tail, _, _) = _rows;
    _put(canvas, _lead, _mid, lead, recapSpan(s, 0.05, 0.55));
    final linked = card.item == RecapItem.trophy;
    if (linked) {
      _linked(canvas, s - 0.35, box);
    } else if (_big case final big?) {
      final side = _phrase ? RecapSpace.x8 : RecapSpace.x12;
      final area = Rect.fromLTWH(_mid - big.width / 2 - side, box,
          big.width + side * 2, _boxTall);
      final ink = big.height + (big.hangs ? big.role.drop : 0);
      recapBlock(canvas, area, _phrase ? _white : look.block,
          wipe: recapWipe(s - 0.15),
          draw: () =>
              big.paint(canvas, _mid, box + (area.height - ink) / 2));
    }
    if (!linked) {
      return _put(canvas, _tail, _mid, tail, recapSpan(s, 0.19, 0.69));
    }
    // In, and up a little, as the number settles.
    final p = _soft.transform(recapSpan(s, 1.15, 1.75));
    if (p <= 0) return;
    canvas.saveLayer(null, Paint()..color = _white.withValues(alpha: p));
    _tail.paint(canvas, _mid, tail + RecapSpace.x8 * (1 - p));
    canvas.restore();
  }

  static const Curve _soft = Cubic(0.16, 1, 0.3, 1);

  /// Days in a row: each digit slides in from the right and the block widens to
  /// hold it, [s] seconds in.
  void _linked(Canvas canvas, double s, double top) {
    final big = _big!;
    final painter = big.painter(0);
    final text = big.text;
    final calm = RecapMotion.calm;
    final shown = [
      for (var i = 0; i < text.length; i++)
        calm ? 1.0 : _soft.transform(recapSpan(s - 0.2 * i, 0, 0.8)),
    ];
    final wide = [
      for (var i = 0; i < text.length; i++)
        painter
            .getBoxesForSelection(
                TextSelection(baseOffset: i, extentOffset: i + 1))
            .fold(0.0, (sum, box) => sum + box.right - box.left),
    ];
    var held = wide.first;
    for (var i = 1; i < text.length; i++) {
      held += wide[i] * shown[i];
    }
    final area = Rect.fromLTWH(
        _mid - held / 2 - RecapSpace.x12, top, held + RecapSpace.x12 * 2,
        _boxTall);
    final alpha = calm ? recapSpan(s, 0, 0.3) : recapSpan(s, -0.1, 0.1);
    if (alpha <= 0) return;
    recapBlock(canvas, area, _look.block.withValues(alpha: alpha));
    final at = big.origin(0, _mid, top + (area.height - big.height) / 2);
    var x = _mid - held / 2;
    for (var i = 0; i < text.length; i++) {
      if (shown[i] <= 0) continue;
      final from = wide.take(i).fold(0.0, (a, b) => a + b);
      canvas.saveLayer(
          null,
          Paint()
            ..color = _white.withValues(alpha: min(alpha, shown[i])));
      canvas.clipRect(Rect.fromLTWH(x + 16 * (1 - shown[i]), top - 8,
          wide[i], _boxTall + 16));
      painter.paint(
          canvas, Offset(x - from + 16 * (1 - shown[i]), at.dy));
      canvas.restore();
      x += wide[i] * shown[i];
    }
  }

  void _faded(Canvas canvas, double alpha, VoidCallback draw) {
    if (alpha <= 0) return;
    canvas.saveLayer(null,
        Paint()..color = _white.withValues(alpha: alpha.clamp(0.0, 1.0)));
    draw();
    canvas.restore();
  }

  /// [since] the item landed: what it is, then why.
  void _foundLines(Canvas canvas, double since) {
    _faded(canvas, recapSpan(since, 0, 0.3), () {
      _foundSet.paint(canvas, _mid, _foundTop);
      _name.paint(canvas, _mid, _nameTop);
    });
    _faded(canvas, recapSpan(since, 0.3, 0.6),
        () => _why.paint(canvas, _mid, _whyTop));
  }

  /// The "Together" strip rises from the card's bottom edge, then its number
  /// counts up, once. [since] is when it starts to rise.
  void _footer(Canvas canvas, double since, double tall) {
    final together = card.together;
    if (together == null || since <= 0) return;
    final look = _look;
    final up = RecapMotion.calm ? 1.0 : _soft.transform(recapSpan(since, 0, 0.5));
    final y = _footTop + (1 - up) * (tall - _footTop);
    canvas.save();
    canvas.clipRect(Rect.fromLTRB(0, y, _wide, tall));
    recapBlock(canvas, Rect.fromLTWH(4, 4, _wide - 8, tall - 14),
        Color.lerp(look.panel, look.border, 0.1)!,
        step: 3);
    _rect(canvas, 4, y, _wide - 8, 2,
        Color.lerp(look.panel, look.border, 0.35)!);

    final format = NumberFormat.decimalPattern('en_IN');
    final number = format.format(card.everyone);
    final at = together.indexOf(number);
    final before = _set(together.substring(0, at).trim(), RecapRole.cardSmall,
        _ink, _wide);
    final after = _set(together.substring(at + number.length).trim(),
        RecapRole.cardSmall, _ink, _wide);
    RecapSet figure(String text) => RecapSet(text, RecapRole.cardSmall,
        style: RecapFonts.sora(RecapRole.cardSmall.size).copyWith(
            color: look.border,
            height: RecapRole.cardSmall.line / RecapRole.cardSmall.size));
    final whole = figure(number);
    final run = RecapMotion.calm
        ? 1.0
        : Curves.easeOutCubic.transform(recapSpan(since, 0.5, 1.3));
    final counted = figure(format.format((card.everyone * run).round()));
    final row = before.width + whole.width + after.width + RecapSpace.x4 * 2;
    final words = y + 2 + RecapSpace.x12;
    var x = _mid - row / 2;
    before.paint(canvas, x + before.width / 2, words);
    x += before.width + RecapSpace.x4;
    counted.paint(canvas, x + whole.width / 2, words);
    x += whole.width + RecapSpace.x4;
    after.paint(canvas, x + after.width / 2, words);
    counted.dispose();
    whole.dispose();
    canvas.restore();
  }

  /// The morning counter's two pages, the last turning once to its number.
  void _counter(Canvas canvas, double s) {
    final digits = card.value.toString().padLeft(2, '0');
    final before = max(0, card.value - 1).toString().padLeft(2, '0');
    const tile = Size(48, 60), gap = RecapSpace.x8;
    final wide = digits.length * tile.width + (digits.length - 1) * gap;
    final turn = Curves.easeInOut.transform(recapSpan(s, 0.5, 1));
    for (var i = 0; i < digits.length; i++) {
      final x = _mid - wide / 2 + i * (tile.width + gap);
      final page = Rect.fromLTWH(x, 0, tile.width, tile.height);
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              page.shift(const Offset(0, 4)), const Radius.circular(10)),
          Paint()..color = const Color(0xFFE8D48E));
      canvas.drawRRect(
          RRect.fromRectAndRadius(page, const Radius.circular(10)),
          Paint()..color = const Color(0xFFFFFCF1));
      final turns = digits[i] != before[i];
      final now = _set(digits[i], RecapRole.cardNumber, _ink);
      final old = _set(before[i], RecapRole.cardNumber, _ink);
      final at = (tile.height - now.height) / 2;
      void half(RecapSet set, bool upper, [double squeeze = 1]) {
        canvas.save();
        canvas.translate(0, tile.height / 2);
        canvas.scale(1, squeeze);
        canvas.translate(0, -tile.height / 2);
        canvas.clipRect(Rect.fromLTWH(
            x, upper ? 0 : tile.height / 2, tile.width, tile.height / 2));
        canvas.drawRect(page, Paint()..color = const Color(0xFFFFFCF1));
        set.paint(canvas, x + tile.width / 2, at);
        canvas.restore();
      }

      if (!turns || turn >= 1) {
        now.paint(canvas, x + tile.width / 2, at);
      } else {
        half(now, true);
        half(old, false);
        // The flap falls from the top half over the bottom one.
        turn < 0.5
            ? half(old, true, 1 - turn * 2)
            : half(now, false, turn * 2 - 1);
      }
      _rect(canvas, x, tile.height / 2 - 0.5, tile.width, 1,
          const Color(0xFFDCCB91));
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
    void word(String text, RecapRole role, Color colour, double x, double y) {
      final set = _set(text, role, colour);
      set.paint(canvas, x, y - set.height / 2);
    }

    switch (card.item) {
      case RecapItem.trophy:
        const soft = Color(0xFFC5BAF2);
        // The board slides along and stops on theirs, which then fills. Begins
        // as the streak has settled; [s] is 0.2 behind the card.
        final slid = RecapMotion.calm
            ? 1.0
            : _soft.transform(recapSpan(s, 1.2, 2.1));
        final filled = Curves.easeInOut.transform(recapSpan(s, 1.9, 2.3));
        final along = 120 * (1 - slid);
        canvas.save();
        canvas.clipRect(const Rect.fromLTWH(16, 150, 294, 90));
        canvas.saveLayer(null,
            Paint()..color = _white.withValues(alpha: recapSpan(s, 0, 0.4)));
        for (var k = -4; k <= 2; k++) {
          final rank = card.value + k;
          if (rank < 1) continue;
          final mine = k == 0;
          final middle = 163 + along + k * 60 + (k.sign * 2);
          _rect(
              canvas,
              middle - (mine ? 27 : 25),
              mine ? 160 : 170,
              mine ? 54 : 50,
              mine ? 54 : 34,
              mine ? Color.lerp(soft, look.block, filled)! : soft);
          word('$rank', mine ? RecapRole.itemName : RecapRole.cardSmall,
              mine && filled > 0.5 ? _white : _ink, middle, 187);
        }
        canvas.restore();
        canvas.restore();
      case RecapItem.rocket:
        final days = max(1, card.of);
        final across = max(1, (days / 3).ceil());
        final pitch = 276 / max(1, across - 1);
        final side = min(10.0, pitch - 3);
        final from = _mid - (side + (across - 1) * pitch) / 2;
        for (var i = 0; i < in_(days); i++) {
          _rect(canvas, from + (i % across) * pitch,
              169 + (i ~/ across) * 14.0, side, 10,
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
            word(card.names[i], RecapRole.cardSmall, look.border, c.dx, 208);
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
            word('$place', mine ? RecapRole.itemName : RecapRole.cardSmall,
                mine ? _white : _ink, x + 23, 220 - h / 2);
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
          word('${card.value}', RecapRole.cardNumber, look.block, c.dx, c.dy);
        }
      case RecapItem.clock:
        _counter(canvas, s);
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
        _row(canvas, s, word, look.border, (x, i) {
          // Dim until a flame takes their torch, one after another.
          final lit = _lit(s, i);
          final body = look.border.withValues(alpha: 0.35 + 0.65 * lit);
          _rect(canvas, x - 10, 176, 12, 12, body);
          _rect(canvas, x - 14, 190, 20, 18, body);
          _rect(canvas, x - 12, 208, 6, 12, body);
          _rect(canvas, x - 2, 208, 6, 12, body);
          _rect(canvas, x + 6, 192, 6, 4, body);
          _rect(canvas, x + 10, 180, 4, 20,
              const Color(0xFF6B4423).withValues(alpha: 0.5 + 0.5 * lit));
          _rect(canvas, x + 8, 176, 8, 4,
              const Color(0xFF6B4423).withValues(alpha: 0.5 + 0.5 * lit));
          if (lit <= 0) return;
          final tall =
              (stage.world.clock * 6 + i * 2.3).floor().isEven ? 2.0 : 0.0;
          _rect(canvas, x + 8, 176 - 8 * lit - tall, 8, 8 * lit + tall,
              const Color(0xFFFFC22E));
          _rect(canvas, x + 10, 176 - 4 * lit, 4, 4 * lit,
              const Color(0xFFFFF7D6));
        });
      default:
        _row(canvas, s, word, look.border, (x, i) {
          final up = Curves.easeOutCubic.transform(_lit(s, i));
          if (up <= 0) return;
          _rect(canvas, x - 16, 208, 32, 6, const Color(0xFF6B4423));
          canvas.save();
          canvas.translate(x, 208);
          canvas.scale(up);
          _rect(canvas, -2, -20, 6, 20, const Color(0xFF6B4423));
          _rect(canvas, -16, -38, 32, 20, const Color(0xFF5DB84B));
          _rect(canvas, -10, -48, 20, 10, const Color(0xFF5DB84B));
          _rect(canvas, -10, -36, 8, 4, const Color(0xFFA5E27F));
          canvas.restore();
        });
    }
  }

  /// Up to five of [one], one for each counted, in a centred row, and the rest
  /// as "+7".
  void _row(
      Canvas canvas,
      double s,
      void Function(String, RecapRole, Color, double, double) word,
      Color ink,
      void Function(double x, int i) one) {
    final count = min(5, max(0, card.value));
    final more = card.value - count;
    const pitch = 44.0;
    final wide = count * pitch + (more > 0 ? pitch : 0);
    for (var i = 0; i < count; i++) {
      one(_mid - wide / 2 + (i + 0.5) * pitch, i);
    }
    if (more > 0) {
      // With the last of them.
      _faded(
          canvas,
          _lit(s, count - 1),
          () => word('+$more', RecapRole.itemName, ink,
              _mid - wide / 2 + (count + 0.5) * pitch, 198));
    }
  }

  /// How far the [i]th of a row has come: quickly from the left, overlapping,
  /// all five within 0.8s.
  static double _lit(double s, int i) =>
      recapSpan(s, 0.2 + i * 0.15, 0.4 + i * 0.15);

  void dispose() {
    for (final set in _cache.values) {
      set.dispose();
    }
    _cache.clear();
  }
}
