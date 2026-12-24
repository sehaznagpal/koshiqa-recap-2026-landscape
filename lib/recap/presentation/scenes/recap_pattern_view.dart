import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:intl/intl.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/constants/recap_depth.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/constants/recap_strings.dart';
import 'package:koshiqa/recap/constants/recap_timings.dart';
import 'package:koshiqa/recap/constants/recap_type.dart';
import 'package:koshiqa/recap/domain/entities/recap_data_entity.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/art/recap_stage.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_keys.dart';
import 'package:koshiqa/recap/presentation/motion/recap_text_image.dart';
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_dialog.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_four_texts.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_item_card.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_script.dart';
import 'package:koshiqa/recap/presentation/world/recap_world.dart';

/// Your pattern: one screen to a tap, each resting at [rest] and going on for
/// [tail] after it.
enum RecapBeatOfDay {
  evening(6.6, 0.2),
  bolt(8.6, 0.8),
  // The shoe's card, then the bandage: see [restFor].
  shoe(0, 1.2);

  const RecapBeatOfDay(this.rest, this.tail);
  final double rest, tail;

  /// When it waits for the tap. The last waits on as many windows as broke.
  double restFor(RecapDataEntity data) => this == RecapBeatOfDay.shoe
      ? RecapPatternView.patchedAt(data.brokenStreaks) + 0.65 + 0.4 + 1
      : rest;
}

/// An item on the path, found [at] that time: it scrolls into view as he
/// walks, he notices it, wonders, walks over and picks it up.
class _Find {
  const _Find(this.item, this.at);
  final RecapItem item;
  final double at;

  static const double seen = 0.9;
  static const double curious = 1.4;
  static const double over = 1.8;
  static const double grab = 3;
  static const double held = 3.4;

  /// How far the path moves before he stops, and on to the item.
  static const double first = 80, second = 167;

  /// Where it is taken from, in front of him.
  static const double reach = 50;

  static const double size = 56;

  double walked(double t) =>
      first * recapSpan(t, at, at + seen) +
      second *
          Curves.easeInOut.transform(recapSpan(t, at + over, at + grab));

  double x(double t) =>
      RecapDimens.tortyX + reach + first + second - walked(t);
}

/// The evening stat, the bolt, then the shoe running into the bandage.
class RecapPatternView {
  RecapPatternView(this.beat, this.data, this.stage, double textScale) {
    final number = NumberFormat.decimalPattern('en_IN');
    switch (beat) {
      case RecapBeatOfDay.evening:
        _evening = RecapEveningText(data.peakHour);
        _dialog = RecapDialog(
            const RecapCue(RecapBeat.talk(RecapStrings.afternoonsAnswer),
                RecapEveningText.says, double.infinity),
            stage,
            textScale,
            chapter: 2);
        label = _evening!.label;
      case RecapBeatOfDay.bolt:
        _bolt = RecapBoltText('${data.bigHourDays}',
            number.format(data.bigHourSteps), _shoot + 0.4);
        label = _bolt!.label;
      case RecapBeatOfDay.shoe:
        _patch =
            RecapPatchText(data.comebacks, patchedAt(data.brokenStreaks));
        label = '${RecapStrings.streakBroke(data.brokenStreaks)} '
            '${_patch!.label} ${_card!.card.label}';
    }
  }

  final RecapBeatOfDay beat;
  final RecapDataEntity data;
  final RecapStage stage;
  RecapPatchText? _patch;
  RecapEveningText? _evening;
  RecapDialog? _dialog;
  RecapBoltText? _bolt;
  late final String label;

  late final RecapItemCard? _card = beat != RecapBeatOfDay.shoe
      ? null
      : RecapItemCard(
          RecapCard.shoe(
              lead: RecapStrings.tenKEveryDay,
              total: data.tenKRunDays,
              places: [
                _day(data.tenKRunFrom),
                _day(data.tenKRunTo)
              ]),
          stage);

  /// The world's season under each beat, by the hour on the first.
  static RecapSeason skyFor(RecapBeatOfDay beat, RecapDataEntity data) =>
      beat == RecapBeatOfDay.evening &&
              RecapEveningText.skyAt(data.peakHour) == RecapHourSky.night
          ? RecapSeason.midnight
          : RecapSeason.golden;

  /// Whether the chapter opened here, with no walk before it.
  bool? _alone;

  /// Where the path stops on the first beat.
  double _stopsAt(double t) =>
      stage.world.scroll + RecapTimings.walkSpeed * max(0, 3.4 - t);

  static String _day(DateTime? date) =>
      date == null ? '' : DateFormat('d MMMM').format(date);

  // Bolt: up out of his hands, the sky darkens, one strike.
  static const double _zap = 3, _dizzy = 3.8, _shoot = 4.6, _strike = 5.6;

  // Shoe: sniffed, scrunched at, held up, then its card.
  static const double _sniff = 3.4, _scrunch = 4.2, _proud = 4.9;
  static const double _opens = 5.6;
  static const double _closes = _opens + RecapItemCard.shoeSettles + 2.5;

  // Bandage, and then the heartbeat.
  static const double bandageAt = _closes + RecapCard.fall;
  static const double _teary = bandageAt + _Find.held;
  static const double _hugs = _teary + 0.8;
  static const double _blurAt = _hugs + 1;

  static const double _drop = 0.6;

  /// When the first window pops up.
  static const double _popsAt = _blurAt + 0.2;

  static int _windows(int broken) => broken.clamp(0, _pile.length);

  /// Windows 0.12 apart, bandages 0.08 apart, and a moment to see them.
  static double _bandaged(int count) =>
      _popsAt + max(0, count - 1) * 0.12 + 0.25;
  static double _pileGoes(int count) =>
      _bandaged(count) + max(0, count - 1) * 0.08 + 0.15 + 0.6;

  /// When the words take over from the pile.
  static double patchedAt(int broken) => _pileGoes(_windows(broken)) + 0.3;

  /// Where each window lands, from the middle of the pile.
  static const List<Offset> _pile = [
    Offset(-44, 56),
    Offset(46, 28),
    Offset(-22, -12),
    Offset(58, -52),
    Offset(-40, -74),
    Offset(24, -100),
  ];

  late final RecapTextImage _broken = RecapTextImage(
      RecapStrings.streakBroken, RecapType.of(2).bodyAt(RecapLayout.label));

  List<_Find> get _finds => switch (beat) {
        RecapBeatOfDay.evening => const [],
        RecapBeatOfDay.bolt => const [_Find(RecapItem.bolt, 0)],
        RecapBeatOfDay.shoe => const [
            _Find(RecapItem.shoe, 0),
            _Find(RecapItem.bandage, bandageAt),
          ],
      };

  /// Ground covered [t] seconds in.
  double _walked(double t, double leaveAt) {
    var walked = 0.0;
    if (beat == RecapBeatOfDay.evening) {
      walked = RecapTimings.walkSpeed * min(t, 3.4);
    }
    for (final find in _finds) {
      walked += find.walked(t);
    }
    // After the last tap he carries straight on.
    if (beat == RecapBeatOfDay.shoe) {
      walked += RecapTimings.walkSpeed * max(0, t - leaveAt);
    }
    return walked;
  }

  double _previous = 0;
  double _covered = 0;

  void advance(double time, double leaveAt, double dt, RecapKeys keys) {
    final evening = beat == RecapBeatOfDay.evening;
    _alone ??= stage.world.clock == 0;
    // It carries on from the autumn road unless it opens here.
    final season = evening && time < 0.3 && !_alone!
        ? RecapSeason.autumn
        : skyFor(beat, data);
    stage.world.advance(dt,
        sky: season,
        falling:
            season == RecapSeason.midnight ? RecapSeason.openSky : season,
        targetSpeed: 0,
        blend: evening ? 3 : RecapTimings.themeBlend,
        ground: RecapLandSet.mp);
    // The path moves exactly as far as the item on it does.
    final covered = _walked(time, leaveAt);
    if (time >= _previous) stage.world.scroll += covered - _covered;
    _covered = covered;
    bool crossed(double at) => _previous < at && time >= at && at < leaveAt;
    _dialog?.sound(_previous, time, leaveAt, keys);
    for (final find in _finds) {
      if (crossed(find.at + _Find.grab)) keys.cue(RecapKey.o);
    }
    if (beat == RecapBeatOfDay.bolt && crossed(_strike)) keys.buzz();
    if (beat == RecapBeatOfDay.shoe && crossed(_opens)) keys.cue(RecapKey.o);
    _previous = time;
  }

  void paint(Canvas canvas, double t, double height, double leaveAt,
      {required double breath, VoidCallback? behind}) {
    const w = RecapDimens.designWidth;
    final whole = Rect.fromLTWH(0, 0, w, height);
    final away = t - leaveAt;
    final gone = away <= 0 ? 0.0 : recapSpan(away, 0, _drop);

    final soft = beat == RecapBeatOfDay.shoe
        ? Curves.easeInOut.transform(recapSpan(t, _blurAt, _blurAt + 0.6)) *
            (1 - gone)
        : beat == RecapBeatOfDay.bolt
            ? recapSpan(t, _shoot, _shoot + 0.8) *
                (1 - (away <= 0 ? 0 : recapSpan(away, 0, 0.7)))
            : 0.0;
    canvas.save();
    canvas.clipRect(whole);
    if (soft > 0.01) {
      canvas.saveLayer(
          whole,
          Paint()
            ..imageFilter = ui.ImageFilter.blur(
                sigmaX: 4 * soft, sigmaY: 4 * soft, tileMode: TileMode.clamp));
    }
    // The sun goes down as he walks, and stays down.
    final sunk = beat == RecapBeatOfDay.evening
        ? Curves.easeInOut.transform(recapSpan(t, 0.3, 3.3))
        : 1.0;
    final evening = _evening;
    if (evening == null) {
      stage.paint(canvas, height, sunk: sunk, behind: behind);
    } else {
      // The hour is the sun here.
      stage.paint(canvas, height, sunk: sunk, sun: false, ground: false);
      evening.paintSky(canvas, t, height, leaveAt,
          scroll: _stopsAt(t), alone: _alone ?? false);
      stage.land(canvas, height, behind: behind);
    }
    stage.weather(canvas, height);
    if (soft > 0.01) canvas.restore();
    canvas.restore();

    final night = beat == RecapBeatOfDay.bolt
        ? Curves.easeInOut.transform(recapSpan(t, _shoot, _shoot + 0.8)) *
            (1 - (away <= 0 ? 0 : recapSpan(away, 0, 0.7)))
        : 0.0;
    if (night > 0) _night(canvas, height, night);

    for (final find in _finds) {
      _lying(canvas, find, t, height);
    }
    _torty(canvas, t, height, leaveAt, breath);
    _items(canvas, t, height, leaveAt);
    if (beat == RecapBeatOfDay.shoe) _popups(canvas, t, height, 1 - gone);
    _patch?.paint(canvas, t, height, leaveAt);
    _evening?.paint(canvas, t, height, leaveAt, scroll: _stopsAt(t));
    _dialog?.paint(canvas, t, height, leaveAt);
    _bolt?.paint(canvas, t, height, leaveAt);
    _card?.paint(canvas, height,
        s: t - _opens,
        fallen: t - _closes,
        from: Offset(RecapDimens.tortyX, RecapStage.headTop(height) - 22),
        shell: _shell(height));
  }

  Offset _shell(double height) => Offset(RecapDimens.tortyX - 12,
      RecapStage.headTop(height) + RecapDimens.shellDepth);

  /// The softened scene floods with warm gold.
  void _night(Canvas canvas, double height, double night) {
    final feet = RecapStage.feet(height);
    canvas.drawRect(
        Rect.fromLTWH(0, 0, RecapDimens.designWidth, height),
        Paint()
          ..shader = ui.Gradient.linear(Offset.zero, Offset(0, height), [
            const Color(0xFFF7BE45).withValues(alpha: 0.97 * night),
            const Color(0xFFFFD66B).withValues(alpha: 0.95 * night),
            const Color(0xFFFFC24A).withValues(alpha: 0.45 * night),
          ], [
            0,
            (feet - 130) / height,
            (feet + 10) / height,
          ]));
  }

  void _image(Canvas canvas, RecapItem item, Offset centre, double side,
      [double turn = 0]) {
    canvas.save();
    canvas.translate(centre.dx, centre.dy);
    canvas.rotate(turn);
    stage.image(canvas, stage.art.items[item]!,
        Rect.fromCenter(center: Offset.zero, width: side, height: side));
    canvas.restore();
  }

  /// On the path until he picks it up.
  void _lying(Canvas canvas, _Find find, double t, double height) {
    if (t < find.at || t >= find.at + _Find.grab) return;
    final x = find.x(t);
    if (x > RecapDimens.designWidth + _Find.size) return;
    final feet = RecapStage.feet(height);
    stage.depth.shadow(canvas, x, feet + 2, _Find.size);
    _image(canvas, find.item, Offset(x, feet - _Find.size / 2 + 2), _Find.size);
  }

  RecapPose _walk() => RecapPose.values[RecapPose.walk0.index +
      (stage.world.scroll ~/ RecapDimens.stride) % 8];

  RecapPose _stand() =>
      stage.world.clock % RecapTimings.blinkEvery < RecapTimings.blink
          ? RecapPose.blink
          : RecapPose.happy;

  _Find? _current(double t) {
    _Find? found;
    for (final find in _finds) {
      if (t >= find.at) found = find;
    }
    return found;
  }

  RecapPose _pose(double t, double leaveAt) {
    if (beat == RecapBeatOfDay.shoe && t > leaveAt) return _walk();
    if (beat == RecapBeatOfDay.evening) {
      // Passing the afternoon.
      if (t >= 1.2 && t < 2.5) return RecapPose.yawn;
      return t < 3.4 ? _walk() : _stand();
    }
    final find = _current(t)!;
    final s = t - find.at;
    if (s < _Find.seen) return _walk();
    final bandage = find.item == RecapItem.bandage;
    if (s < _Find.curious) return RecapPose.thinking;
    if (s < _Find.over) {
      return find.item == RecapItem.bolt ? RecapPose.curious : RecapPose.thinking;
    }
    if (s < _Find.grab) return _walk();
    if (beat == RecapBeatOfDay.bolt) {
      if (t < _zap + 0.1) return RecapPose.curious;
      if (t < _dizzy) return RecapPose.zapped;
      if (t < _shoot + 0.6) return RecapPose.dizzy;
      return _stand();
    }
    if (bandage) {
      if (s < _Find.held) return RecapPose.thinking;
      if (t < _hugs) return RecapPose.teary;
      if (t < _blurAt + 0.4) return RecapPose.hug;
      return _stand();
    }
    if (t < _sniff) return RecapPose.happy;
    if (t < _scrunch) return RecapPose.sniff;
    if (t < _proud) return RecapPose.scrunch;
    if (t < _closes) return RecapPose.proud;
    return _stand();
  }

  bool get _zapping => beat == RecapBeatOfDay.bolt;

  void _torty(
      Canvas canvas, double t, double height, double leaveAt, double breath) {
    final feet = RecapStage.feet(height);
    const x = RecapDimens.tortyX;
    final find = _current(t);
    var lean = 0.0, bend = 0.0, shake = 0.0, hop = 0.0, tilt = 0.0;
    if (find != null) {
      final s = t - find.at;
      // Leaning in, then bending to take it.
      lean = find.item == RecapItem.bolt
          ? sin(pi * recapSpan(s, _Find.curious, _Find.over))
          : 0;
      tilt = find.item == RecapItem.bandage
          ? sin(pi * recapSpan(s, _Find.seen, _Find.over))
          : 0;
      bend = sin(pi * recapSpan(s, _Find.grab - 0.2, _Find.held));
    }
    if (_zapping && t >= _zap + 0.1 && t < _dizzy) {
      shake = sin(t * 60) * 3;
      hop = 8 * sin(pi * recapSpan(t, _zap + 0.1, _zap + 0.5));
    }
    // Sniffs.
    final sniffing = beat == RecapBeatOfDay.shoe && t >= _sniff && t < _scrunch;
    final sniff = sniffing ? 2 * sin((t - _sniff) * 16).abs() : 0.0;

    canvas.save();
    canvas.translate(x + shake, feet);
    canvas.rotate(0.14 * lean + 0.2 * bend + 0.16 * tilt);
    canvas.scale(1 + 0.05 * bend, 1 - 0.18 * bend);
    canvas.translate(-x, -feet);
    stage.torty(canvas, height, _pose(t, leaveAt), lift: hop + sniff + breath);
    canvas.restore();

    if (_zapping && t >= _zap + 0.1 && t < _dizzy) _sparks(canvas, t, height);
  }

  void _sparks(Canvas canvas, double t, double height) {
    final centre = Offset(RecapDimens.tortyX, RecapStage.feet(height) - 62);
    final paint = Paint()..color = const Color(0xFFFFD562);
    final p = (t * 5) % 1;
    for (var i = 0; i < 7; i++) {
      final a = i * 2 * pi / 7 + (t * 3).floor() * 0.6;
      final at = centre + Offset(cos(a), sin(a)) * (50 + 16 * p);
      canvas.drawRect(Rect.fromCenter(center: at, width: 8, height: 3), paint);
      canvas.drawRect(Rect.fromCenter(center: at, width: 3, height: 8), paint);
    }
  }

  /// Whatever is off the path: in his hands, in the sky or into his shell.
  void _items(Canvas canvas, double t, double height, double leaveAt) {
    final head = RecapStage.headTop(height);
    final feet = RecapStage.feet(height);
    const x = RecapDimens.tortyX;
    const size = _Find.size;
    final floor = Offset(x + _Find.reach, feet - size / 2 + 2);
    final hands = Offset(x + 26, head + 72);
    final overhead = Offset(x, head - 22);
    double ease(double from, double to) =>
        Curves.easeInOutCubic.transform(recapSpan(t, from, to));

    if (beat == RecapBeatOfDay.bolt) {
      if (t < _Find.grab) return;
      final high = _bolt!.bolt(height);
      final held = Offset.lerp(floor, hands, ease(_Find.grab, _Find.held))!;
      if (t < _shoot) {
        _image(canvas, RecapItem.bolt, held, size);
        return;
      }
      final away = t - leaveAt;
      if (away >= _drop) return;
      final up = Curves.easeOutCubic.transform(recapSpan(t, _shoot, _shoot + 0.5));
      var at = Offset.lerp(held, high, up)!;
      var side = size + (130 - size) * up;
      var turn = 0.2 * up;
      if (away > 0) {
        final p = Curves.easeInCubic.transform(recapSpan(away, 0, _drop));
        at = Offset.lerp(high, _shell(height), p)!;
        side = 130 + (20 - 130) * p;
        turn = 0.2 + p * pi * 2;
      }
      final charged = away <= 0 ? t - _shoot - 0.8 : -1.0;
      if (charged >= 0) _charge(canvas, at, side, turn, charged % 3);
      _image(canvas, RecapItem.bolt, at, side, turn);
      return;
    }

    if (beat != RecapBeatOfDay.shoe) return;
    // The shoe, until its card takes it.
    if (t >= _Find.grab && t < _opens) {
      final nose = Offset(x + 24, head + 52);
      var at = Offset.lerp(floor, hands, ease(_Find.grab, _sniff - 0.1))!;
      at = Offset.lerp(at, nose, ease(_sniff - 0.1, _sniff + 0.2))!;
      // Held well away from his face.
      at = Offset.lerp(at, hands, ease(_scrunch, _scrunch + 0.2))!;
      at = Offset.lerp(at, overhead, ease(_proud, _proud + 0.3))!;
      _image(canvas, RecapItem.shoe, at, size);
    }
    // The bandage, hugged until the last tap.
    final away = t - leaveAt;
    if (t >= bandageAt + _Find.grab && away < _drop) {
      final chest = Offset(x, head + 82);
      var at = Offset.lerp(
          floor, chest, ease(bandageAt + _Find.grab, bandageAt + _Find.held))!;
      var side = size;
      if (away > 0) {
        final p = Curves.easeInCubic.transform(recapSpan(away, 0, _drop));
        at = Offset.lerp(chest, _shell(height), p)!;
        side = size + (20 - size) * p;
      }
      _image(canvas, RecapItem.bandage, at, side);
      // His arms round it.
      if (t >= _hugs && away <= 0) {
        for (final way in const [-1.0, 1.0]) {
          final arm = Path()
            ..moveTo(x + way * 34, head + 74)
            ..lineTo(x + way * 6, head + 92 + way * 4);
          for (final (colour, width) in const [
            (Color(0xFF1C140E), 14.0),
            (Color(0xFFB4D83A), 9.0),
          ]) {
            canvas.drawPath(
                arm,
                Paint()
                  ..style = PaintingStyle.stroke
                  ..strokeCap = StrokeCap.round
                  ..strokeWidth = width
                  ..color = colour);
          }
        }
      }
    }
  }

  /// The bolt's soft glow, flickering twice every 3s, [p] into that, with a
  /// few pixel sparks off its tip.
  void _charge(
      Canvas canvas, Offset centre, double side, double turn, double p) {
    final flicker = p < 0.08 || (p > 0.16 && p < 0.24) ? 1.0 : 0.0;
    final reach = side * 0.75;
    canvas.drawCircle(
        centre,
        reach,
        Paint()
          ..shader = ui.Gradient.radial(centre, reach, [
            const Color(0xFFFFFFFF).withValues(alpha: 0.3 + 0.25 * flicker),
            const Color(0x00FFFFFF),
          ]));
    if (p >= 0.3) return;
    final tip = centre +
        Offset.fromDirection(pi / 2 + turn + 0.25, side * 0.42);
    final paint = Paint()
      ..isAntiAlias = false
      ..color = const Color(0xFFFFFFFF).withValues(alpha: 1 - p / 0.3);
    for (var i = 0; i < 3; i++) {
      final at = tip +
          Offset.fromDirection(pi / 2 + (i - 1) * 0.9, 6 + 60 * p);
      canvas.drawRect(Rect.fromCenter(center: at, width: 4, height: 4), paint);
    }
  }

  /// A loose pile of windows above him, each then bandaged.
  void _popups(Canvas canvas, double t, double height, double alpha) {
    final count = _windows(data.brokenStreaks);
    // The whole pile shrinks and fades.
    final goes = Curves.easeInOutCubic.transform(
        recapSpan(t, _pileGoes(count), _pileGoes(count) + 0.3));
    final shown = alpha * (1 - goes);
    if (t < _popsAt || shown <= 0 || count == 0) return;
    const size = Size(132, 70);
    // Centred on the screen by what is in it.
    final across = [for (final spot in _pile.take(count)) spot.dx];
    final middle = Offset(
        RecapDimens.designWidth / 2 -
            (across.reduce(min) + across.reduce(max)) / 2,
        RecapStage.headTop(height) - 150);
    const edge = Color(0xFF2B1205);
    Paint fill(Color colour) => Paint()..color = colour.withValues(alpha: shown);
    canvas.save();
    canvas.translate(middle.dx, middle.dy - 20);
    canvas.scale(1 - 0.4 * goes);
    canvas.translate(-middle.dx, 20 - middle.dy);
    for (var i = 0; i < count; i++) {
      final s = t - _popsAt - i * 0.12;
      if (s < 0) continue;
      final pop =
          0.6 + 0.4 * Curves.easeOutCubic.transform(recapSpan(s, 0, 0.15));
      final at = middle + _pile[i];
      canvas.save();
      canvas.translate(at.dx, at.dy);
      canvas.scale(pop);
      final window = Rect.fromCenter(
          center: Offset.zero, width: size.width, height: size.height);
      canvas.drawRect(window.inflate(3), fill(edge));
      canvas.drawRect(window, fill(const Color(0xFFFFF4DF)));
      final bar = Rect.fromLTWH(window.left, window.top, size.width, 22);
      canvas.drawRect(bar, fill(const Color(0xFFA3123A)));
      _broken.paint(
          canvas,
          Offset(window.left + 8, bar.center.dy - _broken.height / 2),
          const Color(0xFFFFF4DF),
          shown);
      canvas.drawRect(
          Rect.fromLTWH(window.right - 17, window.top + 6, 10, 10),
          fill(const Color(0xFFFFF4DF)));
      // A pixel cross in the body.
      for (var k = -2; k <= 2; k++) {
        for (final x in {k * 6.0, -k * 6.0}) {
          canvas.drawRect(Rect.fromLTWH(x - 3, 9 + k * 6, 6, 6),
              fill(const Color(0xFFD9363E)));
        }
      }
      canvas.restore();
      final slapped = _bandaged(count) + i * 0.08;
      final on = recapSpan(t, slapped, slapped + 0.15);
      if (on > 0) {
        final art = stage.art.items[RecapItem.bandage]!;
        stage.image(
            canvas,
            art,
            Rect.fromCenter(
                center: at + Offset(0, -18 * (1 - on)), width: 84, height: 84),
            on * shown);
      }
    }
    canvas.restore();
  }

  void dispose() {
    _patch?.dispose();
    _evening?.dispose();
    _dialog?.dispose();
    _bolt?.dispose();
    _card?.dispose();
    if (beat == RecapBeatOfDay.shoe) _broken.dispose();
  }
}
