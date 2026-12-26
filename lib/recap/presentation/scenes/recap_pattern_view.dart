import 'dart:math';

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/constants/recap_strings.dart';
import 'package:koshiqa/recap/constants/recap_timings.dart';
import 'package:koshiqa/recap/domain/entities/recap_data_entity.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/art/recap_stage.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_keys.dart';
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_dialog.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_find.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_hour_sky.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_item_card.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_script.dart';
import 'package:koshiqa/recap/constants/recap_depth.dart';
import 'package:koshiqa/recap/presentation/world/recap_world.dart';

/// Your pattern: one screen to a tap, each resting at [rest] and going on for
/// [tail] after it.
enum RecapBeatOfDay {
  evening(0.2),
  bolt(0.8),
  // The shoe's card, then the mended heart's.
  shoe(0.8);

  const RecapBeatOfDay(this.tail);
  final double tail;

  /// When it waits for the tap.
  double restFor(RecapDataEntity data) {
    double card(RecapItem item) =>
        _Find.grab + RecapPlay.card(item) + RecapCard.settles + 0.5;
    return switch (this) {
      RecapBeatOfDay.evening => 6.6,
      RecapBeatOfDay.bolt => card(RecapItem.bolt),
      RecapBeatOfDay.shoe => data.comebacks > 0
          ? RecapPatternView.bandageAt + card(RecapItem.bandage)
          : card(RecapItem.shoe),
    };
  }
}

/// An item on the path, found [at] that time: it scrolls into view as he
/// walks, he notices it, wonders, walks over and stops. He picks it up, plays
/// with it and its card appears.
class _Find {
  const _Find(this.item, this.at, this.reacts);
  final RecapItem item;
  final double at;

  /// His face once it has gone to the card.
  final RecapPose reacts;

  static const double seen = 0.9;
  static const double over = 1.8;
  static const double arrive = 3;

  /// When he takes hold of it.
  static const double grab = 3.2;

  /// How far the path moves before he stops, and on to the item.
  static const double first = 80, second = 167;

  /// Where it is taken from, in front of him.
  static const double reach = 50;

  double walked(double t) =>
      first * recapSpan(t, at, at + seen) +
      second *
          Curves.easeInOut.transform(recapSpan(t, at + over, at + arrive));

  double x(double t) =>
      RecapDimens.tortyX + reach + first + second - walked(t);
}

/// The evening stat, the bolt, then the shoe running into the bandage.
class RecapPatternView {
  RecapPatternView(this.beat, this.data, this.stage, double textScale) {
    switch (beat) {
      case RecapBeatOfDay.evening:
        _evening = RecapEvening(data.peakHour);
        _dialog = RecapDialog(
            const RecapCue(RecapBeat.talk(RecapStrings.afternoonsAnswer),
                RecapEvening.says, double.infinity),
            stage,
            textScale);
        label = _evening!.label;
      case RecapBeatOfDay.bolt || RecapBeatOfDay.shoe:
        label = [for (final card in _cards) card.card.label].join(' ');
    }
  }

  final RecapBeatOfDay beat;
  final RecapDataEntity data;
  final RecapStage stage;
  RecapEvening? _evening;
  RecapDialog? _dialog;
  late final String label;

  /// What the sky at that hour is.
  static RecapHourSky hourSkyAt(int hour) => RecapEvening.skyAt(hour);

  late final List<_Find> _finds = switch (beat) {
    RecapBeatOfDay.evening => const [],
    RecapBeatOfDay.bolt => const [
        _Find(RecapItem.bolt, 0, RecapPose.cheer)
      ],
    RecapBeatOfDay.shoe => [
        const _Find(RecapItem.shoe, 0, RecapPose.proud),
        if (data.comebacks > 0)
          _Find(RecapItem.bandage, bandageAt, RecapPose.happy),
      ],
  };

  late final List<RecapItemCard> _cards = [
    for (final find in _finds)
      RecapItemCard(RecapCard.of(find.item, data), stage),
  ];

  /// The shoe's card is read and leaves, and the path goes on to the heart.
  static final double _closes = _Find.grab +
      RecapPlay.card(RecapItem.shoe) +
      RecapCard.settles +
      1.8;
  static final double bandageAt = _closes + RecapCard.fall;

  /// When the tap, or its own time, sends a find's card away.
  double _gone(int i, double leaveAt) =>
      i + 1 < _finds.length ? _closes : leaveAt;

  /// The world's season under each beat, by the hour on the first.
  static RecapSeason skyFor(RecapBeatOfDay beat, RecapDataEntity data) =>
      beat == RecapBeatOfDay.evening &&
              RecapEvening.skyAt(data.peakHour) == RecapHourSky.night
          ? RecapSeason.midnight
          : RecapSeason.golden;

  /// Whether the chapter opened here, with no walk before it.
  bool? _alone;

  /// Where the path stops on the first beat.
  double _stopsAt(double t) =>
      stage.world.scroll + RecapTimings.walkSpeed * max(0, 3.4 - t);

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
      final grab = find.at + _Find.grab;
      if (crossed(grab)) keys.cue(RecapKey.o);
      if (crossed(grab + RecapPlay.card(find.item) + RecapCard.lands)) {
        keys.buzz();
      }
    }
    _previous = time;
  }

  void paint(Canvas canvas, double t, double height, double leaveAt,
      {required double breath, VoidCallback? behind}) {
    final whole = RecapDimens.screen(height);
    canvas.save();
    canvas.clipRect(whole);
    // The sun goes down as he walks, and stays down.
    final sunk = beat == RecapBeatOfDay.evening
        ? Curves.easeInOut.transform(recapSpan(t, 0.3, 3.3))
        : 1.0;
    final evening = _evening;
    if (evening == null) {
      stage.paint(canvas, height, sunk: sunk, behind: behind);
    } else {
      // The hour is the sun here.
      stage.clear = [
        if (t < leaveAt) evening.block.area(height).inflate(8),
      ];
      stage.paint(canvas, height, sunk: sunk, sun: false, ground: false);
      evening.paintSky(canvas, t, height, leaveAt,
          scroll: _stopsAt(t), alone: _alone ?? false);
      stage.land(canvas, height, behind: behind);
    }
    stage.weather(canvas, height);
    canvas.restore();

    final feet = RecapStage.feet(height);
    final at = Offset(_tortyX(t), feet);
    final current = _current(t);
    Offset lies(_Find find) =>
        recapResting(find.x(min(t, find.at + _Find.arrive)), feet + 2);
    double since(_Find find) => t - find.at - _Find.grab;
    // Lit until he takes it.
    if (current != null) {
      recapFindRays(canvas, stage, current.item,
          g: since(current), lies: lies(current));
    }
    _torty(canvas, t, height, leaveAt, breath);
    if (current != null) {
      RecapPlay.paint(canvas, stage, current.item,
          g: since(current), lies: lies(current), at: at);
    }
    _evening?.paint(canvas, t, height, leaveAt);
    _dialog?.paint(canvas, t, height, leaveAt, head: _tortyX(t));
    for (var i = 0; i < _finds.length; i++) {
      _cards[i].paint(canvas, height,
          s: since(_finds[i]) - RecapPlay.card(_finds[i].item),
          exit: t - _gone(i, leaveAt),
          from: RecapPlay.end(_finds[i].item, at));
    }
  }

  /// He stands in the middle while the hour is read, and walks back to where
  /// items are found as the bolt's screen begins.
  double _tortyX(double t) {
    const middle = RecapDimens.tortyX + RecapDimens.centreShift;
    return switch (beat) {
      RecapBeatOfDay.evening => middle,
      RecapBeatOfDay.bolt => middle -
          RecapDimens.centreShift *
              Curves.easeInOut.transform(recapSpan(t, 0, _Find.seen)),
      RecapBeatOfDay.shoe => RecapDimens.tortyX,
    };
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
    if (s < _Find.over) return RecapPose.thinking;
    if (s < _Find.arrive) return _walk();
    final g = s - _Find.grab;
    if (g < 0) return _stand();
    return RecapPlay.pose(find.item, g) ?? find.reacts;
  }

  void _torty(
      Canvas canvas, double t, double height, double leaveAt, double breath) {
    final feet = RecapStage.feet(height);
    final x = _tortyX(t);
    final find = _current(t);
    var bend = 0.0, across = 0.0, up = 0.0, lean = 0.0;
    if (find != null) {
      final g = t - find.at - _Find.grab;
      bend = sin(pi * recapSpan(g, -0.2, 0.25)).clamp(0.0, 1.0);
      (across, up, lean) = RecapPlay.body(find.item, g);
    }
    canvas.save();
    canvas.translate(x + across, feet - up);
    canvas.rotate(0.2 * bend + lean);
    canvas.scale(1 + 0.05 * bend, 1 - 0.18 * bend);
    canvas.translate(-x, -feet);
    stage.torty(canvas, height, _pose(t, leaveAt),
        lift: breath, shift: x - RecapDimens.tortyX);
    canvas.restore();
  }

  void dispose() {
    _evening?.dispose();
    _dialog?.dispose();
    if (beat != RecapBeatOfDay.evening) {
      for (final card in _cards) {
        card.dispose();
      }
    }
  }
}
