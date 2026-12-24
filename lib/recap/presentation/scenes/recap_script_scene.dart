import 'dart:math';

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/constants/recap_depth.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/constants/recap_timings.dart';
import 'package:koshiqa/recap/domain/entities/recap_data_entity.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/art/recap_stage.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_keys.dart';
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_block_view.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_climb_view.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_crowd_view.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_dialog.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_ending_view.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_item_view.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_journey_view.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_scene.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_script.dart';

/// Draws any entry of the script over the shared world.
class RecapScriptScene extends RecapScene {
  RecapScriptScene(this.spec, this.stage,
      {required this.data,
      required this.fromIndex,
      required this.carried,
      required this.segment,
      required this.segments});

  final RecapScreenSpec spec;
  final RecapStage stage;

  final RecapDataEntity data;

  final bool fromIndex;

  late final RecapEndingView? ending = spec.ending == null
      ? null
      : RecapEndingView(stage, data, fromIndex: fromIndex);

  /// Items already in the shell.
  final int carried;

  /// This screen's place among its chapter's.
  final int segment, segments;

  /// A chapter's last screen sees Torty off; later chapters see him in.
  bool get _ends => segment == segments - 1 && spec.walkOff;
  bool get _begins => segment == 0 && spec.chapter > 0 && spec.walkIn;

  List<RecapBlockView> _blocks = const [];
  List<RecapDialog> _dialogs = const [];
  RecapItemView? _item;
  late final RecapCrowdView? _crowd =
      spec.crowd == null ? null : RecapCrowdView(spec.crowd!, stage);
  late final RecapClimbView? _climb =
      spec.climb == null ? null : RecapClimbView(spec.climb!, stage);
  late final RecapJourneyView? _journey = switch (spec.leg) {
    (final journey, final step) => RecapJourneyView(journey, step, stage),
    null => null,
  };
  double _textScale = 0;
  double _previous = 0;

  /// The beats: each dialog, each block of text, each found item. A beat rests
  /// once it is all in, and carries on from where it would have left.
  List<RecapStop> get _stops {
    if (spec.ending == RecapEnding.card) {
      return [RecapStop(ending!.actionsAt, null)];
    }
    if (spec.leg case (final journey, final index)) {
      final step = journey.steps[index];
      if (step.cues.isEmpty) return [RecapStop(step.rest, step.textUntil)];
      final talk = step.cues.first;
      return [
        RecapStop(min(step.rest, talk.at), talk.at),
        RecapStop(talk.at + talk.beat.enter, talk.until),
      ];
    }
    final moment = spec.moment;
    final beats = [
      for (final cue in spec.cues)
        RecapStop(cue.at + cue.beat.enter, cue.until,
            own: cue.beat.lines
                .any((line) => line.kind == RecapLineKind.button)),
      if (moment != null)
        RecapStop(moment.beat(3) + RecapTimings.beatEnter, moment.close),
    ]..sort((a, b) => a.rest.compareTo(b.rest));
    return [
      for (var i = 0; i < beats.length; i++)
        RecapStop(
            beats[i].rest,
            // The title's button presses itself on the way out.
            min(beats[i].own ? spec.pressAt! : beats[i].resume!,
                i + 1 < beats.length ? beats[i + 1].rest : spec.duration),
            own: beats[i].own),
    ];
  }

  double get _entrance => switch (spec.leg) {
        (final journey, final index) => RecapTimings.moveBetween +
            (journey.steps[index].long
                ? RecapTimings.entranceLong
                : RecapTimings.entranceText),
        null => RecapTimings.entranceMax,
      };

  @override
  late final RecapTimeline timeline = RecapTimeline(
        intro: spec.duration,
        hold: 0,
        stops: _stops,
        entrance: _entrance,
        outro: spec.ending == RecapEnding.card
            ? 0
            : RecapTimings.textLeave +
                (_ends
                    ? RecapTimings.walkOff
                    : spec.tail ?? RecapTimings.quiet),
      );

  @override
  String get semanticsLabel => [
        if (_journey case final journey?) journey.label,
        for (final cue in spec.cues) ...[
          if (cue.beat.talk case final talk?) talk,
          for (final line in cue.beat.lines) '${line.text}${line.suffix}',
        ],
        if (spec.moment case final moment?) ...[
          moment.name,
          moment.stat,
          moment.message,
        ],
      ].join(' ');

  /// How long Torty has been walking off, or null.
  double? _off(double time, double leaveAt) {
    final since = time - leaveAt - RecapTimings.textLeave;
    return _ends && since > 0 ? since : null;
  }

  /// How far he still is from his place as he walks in, or past it as he goes.
  double _shift(double time, double leaveAt) {
    final off = _off(time, leaveAt);
    if (off != null) return off * RecapTimings.walkOffSpeed;
    if (!_begins || time >= RecapTimings.walkIn) return 0;
    return -(RecapDimens.tortyLeft + RecapDimens.torty.width) *
        (1 - time / RecapTimings.walkIn);
  }

  /// Moves the world, the console keys and the haptics along with the screen.
  void advance(double time, double leaveAt, double dt, RecapKeys keys,
      {required bool resting, required bool leaving}) {
    final lead = spec.blend < RecapTimings.weatherLead
        ? spec.blend / 2
        : RecapTimings.weatherLead;
    if (_journey case final journey?) {
      journey.advance(time, dt, keys, resting: resting, blend: spec.blend);
      _previous = time;
      return;
    }
    stage.world.advance(
      dt,
      sky: RecapScreenSpec.at(spec.seasons, time),
      falling: RecapScreenSpec.at(spec.seasons, time + lead),
      // The world waits while he walks out of it.
      // At rest he stands; a tap sets him off at once.
      targetSpeed: resting || _off(time, leaveAt) != null
          ? 0
          : leaving && spec.climb == null && spec.poses.isEmpty
              ? max(
                  RecapTimings.walkSpeed, RecapScreenSpec.at(spec.speeds, time))
              : RecapScreenSpec.at(spec.speeds, time),
      blend: spec.blend,
      glimmer: spec.glimmer,
      ground: _lands[spec.chapter],
    );
    if (_lands[spec.chapter] == RecapLandSet.hood) {
      stage.world.windows = _lit(time);
    }
    final dawn = spec.dawn;
    stage.world.dawn = dawn == null ? null : recapSpan(time, dawn.$1, dawn.$2);
    if (time < _previous) _previous = time;
    if (ending?.pressed(_previous, time) ?? false) keys.buzz();
    bool crossed(double? at) =>
        at != null && _previous < at && time >= at && at < leaveAt;
    if (crossed(spec.pressAt)) keys.cue(RecapKey.o);
    for (final (at, key) in spec.climb?.keys ?? const <(double, RecapKey)>[]) {
      if (crossed(at)) keys.cue(key);
    }
    final moment = spec.moment;
    if (moment != null) {
      if (crossed(moment.grab) || crossed(moment.land)) keys.cue(RecapKey.o);
      for (var i = 0; i < 4; i++) {
        if (crossed(moment.beat(i))) keys.buzz();
      }
    }
    _previous = time;
  }

  void _prepare(double textScale) {
    if (_textScale == textScale) return;
    dispose();
    _textScale = textScale;
    _blocks = [
      for (final cue in spec.cues)
        if (cue.beat.talk == null) RecapBlockView(cue, stage, textScale),
    ];
    _dialogs = [
      for (final cue in spec.cues)
        if (cue.beat.talk != null) RecapDialog(cue, stage, textScale),
    ];
    if (spec.moment case final moment?) {
      _item = RecapItemView(moment, stage, textScale, climb: _climb);
    }
  }

  @override
  void paint(Canvas canvas, RecapFrame frame) {
    _prepare(frame.textScale);
    final t = frame.time;
    final height = frame.height;
    final leaveAt = frame.leaveAt;
    final item = _item;

    if (spec.ending == RecapEnding.card) {
      _paintCard(canvas, t, height);
      return;
    }

    if (_journey case final journey?) {
      journey.paint(canvas, t, height, leaveAt,
          shift: _shift(t, leaveAt),
          textScale: frame.textScale,
          resting: frame.resting,
          breath: frame.resting ? _breath : 0);
      for (final dialog in _dialogs) {
        dialog.paint(canvas, t, height, leaveAt);
      }
      return;
    }

    final climb = _climb;
    if (climb == null) {
      stage.paint(canvas, height);
      stage.weather(canvas, height);
    } else {
      climb.paintWorld(canvas, t, height);
    }
    _crowd?.paint(canvas, t, height, leaveAt, _shift(t, leaveAt));
    // Only the world dims: Torty and the item are drawn after.
    final dim = item?.dim(t, leaveAt) ?? 0;
    if (dim > 0) {
      canvas.drawRect(Rect.fromLTWH(0, 0, RecapDimens.designWidth, height),
          Paint()..color = RecapColors.dim.withValues(alpha: 0.4 * dim));
    }
    final shift = _shift(t, leaveAt);
    if (climb == null) {
      stage.torty(canvas, height, shift != 0 ? _stride(shift) : _pose(t),
          lift: shift != 0
              ? 0
              : _bob(t) + (item?.dip(t) ?? 0) + (frame.resting ? _breath : 0),
          shift: shift);
    } else {
      canvas.save();
      canvas.translate(0, frame.resting ? -_breath : 0);
      climb.paintTorty(canvas, t, height, pose: item?.pose(t), shift: shift);
      canvas.restore();
    }
    item?.paintPanel(canvas, t, height, leaveAt);
    for (final block in _blocks) {
      block.paint(canvas, t, height, leaveAt: leaveAt, pressAt: spec.pressAt);
    }
    for (final dialog in _dialogs) {
      dialog.paint(canvas, t, height, leaveAt);
    }

    if (item != null) {
      // Found items go into the shell on his back.
      final (x, head) = climb?.anchor(height) ??
          (
            RecapDimens.tortyLeft + RecapDimens.torty.width / 2,
            RecapStage.headTop(height),
          );
      item.paintItem(canvas, t, height,
          Offset(x - 12, head + RecapDimens.shellDepth), leaveAt);
    }
  }

  /// He walks off, the land sinks and the album page fills.
  void _paintCard(Canvas canvas, double t, double height) {
    final view = ending!;
    final sink = Curves.easeIn.transform(
        recapSpan(t, RecapTimings.landSinks, RecapTimings.landSinks + 1.2));
    stage.paint(canvas, height, landDrop: sink * 160);

    final off = t * RecapTimings.walkOffSpeed;
    final gone = RecapDimens.tortyLeft + off > RecapDimens.designWidth;
    if (!gone) {
      stage.torty(canvas, height, _stride(off), shift: off);
    }

    view.paintForming(
        canvas, t, height, const Offset(RecapDimens.designWidth / 2, -30));
    view.paintActions(canvas, t, height);
  }

  /// Each chapter's land.
  static const Map<int, RecapLandSet> _lands = {
    0: RecapLandSet.open,
    1: RecapLandSet.hyd,
    2: RecapLandSet.pattern,
    3: RecapLandSet.open,
    4: RecapLandSet.hood,
    5: RecapLandSet.hill,
    6: RecapLandSet.open,
  };

  /// A window lights as each person joins.
  int _lit(double time) {
    final crowd = spec.crowd;
    if (crowd == null || crowd.kind != RecapCrowdKind.join) return 8;
    return [
      for (var i = 0; i < 8; i++)
        i == 0
            ? RecapTimings.firstLight
            : crowd.from + (i - 1) * RecapTimings.joinStagger,
    ].where((from) => time >= from).length;
  }

  double get _breath =>
      RecapTimings.breathLift *
      (0.5 + 0.5 * sin(stage.world.clock * 2 * pi / RecapTimings.breath));

  /// The walk frame for ground covered beyond the world's own.
  RecapPose _stride(double distance) => RecapPose.values[
      RecapPose.walk0.index + (distance.abs() ~/ RecapDimens.stride) % 8];

  RecapPose? _emote(double t) {
    for (final (from, to, pose) in spec.emotes) {
      if (t >= from && t < to) return pose;
    }
    return _item?.pose(t);
  }

  /// A step's bounce while an expression replaces the walk frames.
  double _bob(double t) => _emote(t) != null &&
          stage.world.speed > 0 &&
          (stage.world.scroll ~/ (RecapDimens.stride * 2)).isOdd
      ? 1.5
      : 0;

  RecapPose _pose(double t) {
    final world = stage.world;
    final emote = _emote(t);
    if (emote != null) return emote;
    if (world.speed > 0) {
      final stride = world.speed > RecapTimings.walkSpeed * 2
          ? RecapDimens.sprintStride
          : RecapDimens.stride;
      return RecapPose
          .values[RecapPose.walk0.index + (world.scroll ~/ stride) % 8];
    }
    if (world.still < RecapTimings.turnFrame) return RecapPose.side;
    if (world.still < RecapTimings.turnFrame * 2) return RecapPose.frontQuarter;
    final pose = spec.poses.isEmpty
        ? RecapPose.happy
        : RecapScreenSpec.at(spec.poses, t);
    if (pose == RecapPose.wave) {
      return (t / RecapTimings.waveFrame).floor().isEven
          ? RecapPose.wave
          : RecapPose.happy;
    }
    final blinking = world.clock % RecapTimings.blinkEvery < RecapTimings.blink;
    return pose == RecapPose.happy && blinking ? RecapPose.blink : pose;
  }

  @override
  void dispose() {
    for (final block in _blocks) {
      block.dispose();
    }
    for (final dialog in _dialogs) {
      dialog.dispose();
    }
    _item?.dispose();
    _journey?.dispose();
    _item = null;
    _blocks = const [];
    _dialogs = const [];
    _textScale = 0;
  }
}
