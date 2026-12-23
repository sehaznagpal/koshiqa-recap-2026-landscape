import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/constants/recap_timings.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/art/recap_stage.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_keys.dart';
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_block_view.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_dialog.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_hud.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_item_view.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_scene.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_script.dart';

/// Draws any entry of the script over the shared world.
class RecapScriptScene extends RecapScene {
  RecapScriptScene(this.spec, this.stage, this.hud,
      {required this.carried,
      required this.chapterBefore,
      required this.chapterLength});

  final RecapScreenSpec spec;
  final RecapStage stage;
  final RecapHud hud;

  /// Items already in the shell.
  final int carried;
  final double chapterBefore, chapterLength;

  List<RecapBlockView> _blocks = const [];
  List<RecapDialog> _dialogs = const [];
  RecapItemView? _item;
  double _textScale = 0;
  double _previous = 0;

  @override
  RecapTimeline get timeline =>
      RecapTimeline(intro: spec.duration, hold: 0);

  @override
  String get semanticsLabel => [
        for (final dialog in spec.dialogs) dialog.text,
        for (final block in spec.blocks)
          for (final line in block.lines) '${line.text}${line.suffix}',
        if (spec.moment case final moment?) ...[
          moment.name,
          moment.stat,
          moment.message,
        ],
      ].join(' ');

  /// Moves the world, the console keys and the haptics along with the screen.
  void advance(double time, double dt, RecapKeys keys) {
    final lead = spec.blend < RecapTimings.weatherLead
        ? spec.blend / 2
        : RecapTimings.weatherLead;
    stage.world.advance(
      dt,
      sky: RecapScreenSpec.at(spec.seasons, time),
      falling: RecapScreenSpec.at(spec.seasons, time + lead),
      targetSpeed: RecapScreenSpec.at(spec.speeds, time),
      blend: spec.blend,
    );
    keys.walking = stage.world.speed > 0;
    if (time < _previous) _previous = 0;
    bool crossed(double? at) =>
        at != null && _previous < at && time >= at;
    if (crossed(spec.pressAt)) keys.cue(RecapKey.a);
    final moment = spec.moment;
    if (moment != null) {
      if (crossed(moment.grab) || crossed(moment.land)) keys.cue(RecapKey.a);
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
      for (final block in spec.blocks)
        RecapBlockView(block, stage, textScale),
    ];
    _dialogs = [
      for (final dialog in spec.dialogs) RecapDialog(dialog, stage, textScale),
    ];
    if (spec.moment case final moment?) {
      _item = RecapItemView(moment, stage, textScale);
    }
  }

  @override
  void paint(Canvas canvas, RecapFrame frame) {
    _prepare(frame.textScale);
    final t = frame.time;
    final height = frame.height;
    final item = _item;
    final moment = spec.moment;

    stage.paint(canvas, height);
    final dim = item?.dim(t) ?? 0;
    if (dim > 0) {
      canvas.drawRect(
          Rect.fromLTWH(0, 0, RecapDimens.designWidth, height),
          Paint()..color = RecapColors.dim.withValues(alpha: 0.4 * dim));
    }
    stage.torty(canvas, height, _pose(t), lift: _bob(t));
    stage.weather(canvas, height);
    item?.paintPanel(canvas, t, height);
    _paintText(canvas, frame);

    final found = moment != null && t >= moment.land;
    hud.paint(
      canvas,
      chapter: spec.chapter,
      fill: ((chapterBefore + t) / chapterLength).clamp(0.0, 1.0),
      count: carried + (found ? 1 : 0),
      pulse: moment == null
          ? 0
          : recapSpan(
              t, moment.land, moment.land + RecapTimings.shellPulse),
    );
    item?.paintItem(canvas, t, height, hud.shellCentre(carried));
  }

  @override
  void paintLeaving(Canvas canvas, RecapFrame frame) {
    _prepare(frame.textScale);
    _paintText(canvas, frame);
  }

  void _paintText(Canvas canvas, RecapFrame frame) {
    for (final block in _blocks) {
      block.paint(canvas, frame.time, frame.height,
          leaving: frame.leaving, pressAt: spec.pressAt);
    }
    for (final dialog in _dialogs) {
      dialog.paint(canvas, frame.time, frame.height, frame.leaving);
    }
  }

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
    _item = null;
    _blocks = const [];
    _dialogs = const [];
    _textScale = 0;
  }
}
