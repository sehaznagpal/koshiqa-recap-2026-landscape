import 'dart:math';

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/constants/recap_strings.dart';
import 'package:koshiqa/recap/constants/recap_timings.dart';
import 'package:koshiqa/recap/constants/recap_type.dart';
import 'package:koshiqa/recap/domain/entities/recap_data_entity.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/art/recap_stage.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_keys.dart';
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_dialog.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_find.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_hour_sky.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_item_show.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_pickup.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_script.dart';
import 'package:koshiqa/recap/constants/recap_depth.dart';
import 'package:koshiqa/recap/presentation/world/recap_world.dart';

/// Your pattern: one screen to a tap, each resting at [rest] and going on for
/// [tail] after it.
enum RecapBeatOfDay {
  evening(0.2),
  bolt(0.8),
  // The running shoe, then the mended heart.
  shoe(1.6);

  const RecapBeatOfDay(this.tail);
  final double tail;

  /// When it waits for the tap.
  double restFor(RecapDataEntity data) {
    double card(RecapItem item) =>
        _Find.arrives + RecapItemShow.settled(item);
    return switch (this) {
      RecapBeatOfDay.evening => 6.6,
      RecapBeatOfDay.bolt => card(RecapItem.bolt),
      RecapBeatOfDay.shoe => data.comebacks > 0
          ? RecapPatternView.bandageAt + card(RecapItem.bandage)
          : card(RecapItem.shoe),
    };
  }
}

/// An item on the path: from [at] it comes into view as he walks, the camera
/// stops, and it is picked up as any other. [starts] is where he is across the
/// screen as that walk begins.
class _Find {
  const _Find(this.item, this.at, this.reacts,
      {this.starts = RecapPickup.stop});
  final RecapItem item;
  final double at, starts;

  /// His face once it is his.
  final RecapPose reacts;

  /// The walk that brings it into view, and the ground that passes.
  static const double approach = 1.9, ground = 180;

  /// When he is beside it, and when it leaves the ground.
  static const double arrives = approach + RecapPickup.arrive;
  static const double grab = approach + RecapPickup.grab;

  double _near(double t) => recapSteady(t - at, approach);
  double walked(double t) => ground * _near(t);

  /// Where it lies, still once the camera is.
  double lies(double t) => RecapPickup.lies + ground * (1 - _near(t));

  /// Where he is.
  double x(double t) => t - at < approach
      ? starts + (RecapPickup.from - starts) * _near(t)
      : RecapPickup.x(t - at - approach);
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
        _textScale = textScale;
        label = [for (final show in _shows) show.label].join(' ');
    }
  }

  final RecapBeatOfDay beat;
  final RecapDataEntity data;
  final RecapStage stage;
  double _textScale = 1;
  RecapEvening? _evening;
  RecapDialog? _dialog;
  late final String label;

  /// What the sky at that hour is.
  static RecapHourSky hourSkyAt(int hour) => RecapEvening.skyAt(hour);

  static const double _middle = RecapDimens.designWidth / 2;

  late final List<_Find> _finds = switch (beat) {
    RecapBeatOfDay.evening => const [],
    RecapBeatOfDay.bolt => const [
        _Find(RecapItem.bolt, 0, RecapPose.cheer, starts: _middle)
      ],
    RecapBeatOfDay.shoe => [
        const _Find(RecapItem.shoe, 0, RecapPose.proud),
        if (data.comebacks > 0)
          _Find(RecapItem.bandage, bandageAt, RecapPose.happy),
      ],
  };

  late final List<RecapItemShow> _shows = [
    for (final find in _finds)
      RecapItemShow(find.item, data, stage, _textScale),
  ];

  /// The shoe is read and leaves, and the path goes on to the heart.
  static final double _closes =
      _Find.arrives + RecapItemShow.settled(RecapItem.shoe) + 1.8;
  static final double bandageAt = _closes + 0.5;

  /// When the tap, or its own time, sends a find's words away.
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
    _leaveAt = leaveAt;
    for (final find in _finds) {
      walked += find.walked(t);
    }
    // After the last tap he carries straight on.
    if (beat == RecapBeatOfDay.shoe) {
      walked += RecapTimings.walkSpeed * max(0, t - leaveAt - 0.3);
    }
    return walked;
  }

  double _previous = 0;
  double _covered = 0;
  double _leaveAt = double.infinity;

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
    _dialog?.sound(_previous, time, leaveAt, keys);
    for (var i = 0; i < _finds.length; i++) {
      final since = _finds[i].at + _Find.arrives;
      _shows[i].advance(_previous - since, time - since,
          _gone(i, leaveAt) - since, keys);
    }
    _previous = time;
  }

  void paint(Canvas canvas, double t, double height, double leaveAt,
      {required double breath, VoidCallback? behind}) {
    _leaveAt = leaveAt;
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
    Offset lies(_Find find) => recapResting(find.lies(t), feet + 2);
    double since(_Find find) => t - find.at - _Find.grab;
    final i = current == null ? -1 : _finds.indexOf(current);
    // Lit until it leaves the ground.
    if (current != null) {
      recapFindRays(canvas, stage, current.item,
          g: since(current), lies: lies(current));
    }
    _torty(canvas, t, height, leaveAt, breath);
    if (current != null) {
      _shows[i].paintItem(canvas, t - current.at - _Find.arrives,
          lies: lies(current), at: at);
    }
    _evening?.paint(canvas, t, height, leaveAt);
    _dialog?.paint(canvas, t, height, leaveAt, head: _tortyX(t));
    final tone = RecapTone.on(RecapTone.at(stage.world.theme.sky));
    for (var i = 0; i < _finds.length; i++) {
      final from = _finds[i].at + _Find.arrives;
      final leaves = _gone(i, leaveAt) - from;
      _shows[i].paintStat(canvas, t - from, height, leaves, tone);
      _shows[i].paintOver(canvas, t - from, height, leaves,
          head: _tortyX(t));
    }
  }

  /// He stands in the middle while the hour is read; after that each find
  /// says where he is.
  double _tortyX(double t) {
    final x = _current(t)?.x(t) ?? _middle;
    // After the last card he walks back to the middle.
    if (beat != RecapBeatOfDay.shoe) return x;
    return x + (_middle - x) * RecapPickup.back(t - _leaveAt);
  }

  RecapPose _walk(double t) =>
      recapStride(stage.world.scroll + _tortyX(t) - RecapDimens.tortyX);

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
    if (beat == RecapBeatOfDay.shoe && t > leaveAt + 0.3) {
      return _walk(t);
    }
    if (beat == RecapBeatOfDay.evening) {
      // Passing the afternoon.
      if (t >= 1.2 && t < 2.5) return RecapPose.yawn;
      return t < 3.4 ? _walk(t) : _stand();
    }
    final find = _current(t)!;
    final s = t - find.at;
    if (s < _Find.approach) return _walk(t);
    return RecapPickup.pose(find.item, s - _Find.approach,
            noticed: RecapPose.thinking, reacts: find.reacts) ??
        _walk(t);
  }

  void _torty(
      Canvas canvas, double t, double height, double leaveAt, double breath) {
    final feet = RecapStage.feet(height);
    final x = _tortyX(t);
    final find = _current(t);
    var across = 0.0, up = 0.0, lean = 0.0;
    if (find != null) {
      (across, up, lean) =
          RecapPlay.body(find.item, t - find.at - _Find.grab);
    }
    canvas.save();
    canvas.translate(x + across, feet - up);
    canvas.rotate(lean);
    canvas.translate(-x, -feet);
    final pose = _pose(t, leaveAt);
    final walking = pose.index >= RecapPose.walk0.index &&
        pose.index <= RecapPose.walk7.index;
    stage.torty(canvas, height, pose,
        lift: walking ? 0 : breath, shift: x - RecapDimens.tortyX);
    canvas.restore();
  }

  void dispose() {
    _evening?.dispose();
    _dialog?.dispose();
    if (beat != RecapBeatOfDay.evening) {
      for (final show in _shows) {
        show.dispose();
      }
    }
  }
}
