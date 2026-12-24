import 'dart:math';
import 'dart:ui' as ui;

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
import 'package:koshiqa/recap/presentation/scenes/recap_crowd_view.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_dialog.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_ending_view.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_item_view.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_journey.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_item_card.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_journey_view.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_pattern_view.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_scene.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_scenery.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_side_view.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_script.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_stat_view.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_trophy.dart';
import 'package:koshiqa/recap/presentation/world/recap_world.dart';

/// Draws any entry of the script over the shared world.
class RecapScriptScene extends RecapScene {
  RecapScriptScene(this.spec, this.stage,
      {required this.data,
      required this.fromIndex,
      required this.carried,
      required this.segment,
      required this.segments,
      this.behind});

  /// The walk whose road this screen carries on along.
  final RecapJourney? behind;

  late final RecapScenery? _road =
      behind == null ? null : RecapScenery(behind!, stage);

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
  late final RecapJourneyView? _journey = switch (spec.leg) {
    (final journey, final step) => RecapJourneyView(journey, step, stage),
    null => null,
  };
  late final RecapJourneyView? _onward = switch (spec.handoff) {
    (final journey, final step) => RecapJourneyView(journey, step, stage),
    null => null,
  };
  RecapPatternView? _pattern;
  RecapSideView? _side;
  List<RecapStatView> _stats = const [];
  late final RecapItemCard? _card =
      spec.trophy == null ? null : RecapItemCard(spec.trophy!.card, stage);
  double _textScale = 0;
  double _previous = 0;

  /// The beats: each dialog, each block of text, each found item. A beat rests
  /// once it is all in, and carries on from where it would have left.
  List<RecapStop> get _stops {
    if (spec.stops case final stops?) return stops;
    if (spec.ending == RecapEnding.card) {
      return [RecapStop(ending!.actionsAt, null)];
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

  /// Whether the story stops for a tap while [cue] is up.
  bool _waits(RecapCue cue) => _stops.any((stop) =>
      !stop.own &&
      stop.resume != null &&
      stop.rest > cue.at &&
      stop.rest <= cue.until + 0.001);

  @override
  late final RecapTimeline timeline = RecapTimeline(
        intro: spec.duration,
        hold: 0,
        stops: _stops,
        unhurried: spec.stops != null,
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
        if (_pattern case final pattern?) pattern.label,
        if (_side case final side?) side.label,
        for (final cue in spec.cues) ...[
          if (cue.beat.talk case final talk?) talk,
          if (cue.beat.stat case final stat?) stat.label,
          for (final line in cue.beat.lines) '${line.text}${line.suffix}',
        ],
        if (spec.trophy case final trophy?) trophy.card.label,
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
    // The walk across the lands has him in the middle of the screen.
    final from = spec.leg == null
        ? RecapDimens.tortyLeft + RecapDimens.torty.width
        : (RecapDimens.designWidth + RecapDimens.torty.width) / 2;
    return -from * (1 - time / RecapTimings.walkIn);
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
    if (spec.pattern != null) {
      _prepare(_textScale == 0 ? 1 : _textScale);
      _pattern!.advance(time, leaveAt, dt, keys);
      _previous = time;
      return;
    }
    if (spec.side != null) {
      _prepare(_textScale == 0 ? 1 : _textScale);
      _side!.advance(time, leaveAt, dt, keys);
      _previous = time;
      return;
    }
    final next = _onward;
    final gone = next == null ? -1.0 : time - leaveAt;
    // The sky turns while he is in the air.
    final onward = next != null && gone >= RecapTimings.leapFrom
        ? next.journey.lands.first.season
        : null;
    final running = gone > 0 && gone < RecapTimings.runEnds;
    final leaping = gone > 0 && !running;
    final turning = spec.blend == RecapTimings.seasonTurn;
    stage.world.advance(
      dt,
      sky: onward ?? RecapScreenSpec.at(spec.seasons, time),
      falling: onward != null
          ? RecapSeason.openSky
          : RecapScreenSpec.at(spec.seasons, time + lead),
      // The world waits while he walks out of it.
      // At rest he stands; a tap sets him off at once.
      targetSpeed: running
          ? RecapTimings.runUp
          : leaping || resting || _off(time, leaveAt) != null
          ? 0
          : leaving &&
                  spec.poses.isEmpty &&
                  spec.lying == null &&
                  spec.trophy == null
              ? max(
                  RecapTimings.walkSpeed, RecapScreenSpec.at(spec.speeds, time))
              : RecapScreenSpec.at(spec.speeds, time),
      blend: onward != null
          ? RecapTimings.leapTo - RecapTimings.leapFrom
          : spec.blend,
      fade: turning ? spec.blend : RecapTimings.weatherFade,
      glimmer: spec.glimmer,
      ground: _land(time),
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
    if (spec.trophy case final trophy?) {
      if (crossed(RecapTrophy.grab) ||
          (_previous < trophy.drop && time >= trophy.drop)) {
        keys.cue(RecapKey.o);
      }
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
        if (cue.beat.talk == null && cue.beat.stat == null)
          RecapBlockView(cue, stage, textScale),
    ];
    _stats = [
      for (final cue in spec.cues)
        if (cue.beat.stat != null) RecapStatView(cue, stage, textScale),
    ];
    _dialogs = [
      for (final cue in spec.cues)
        if (cue.beat.talk != null)
          RecapDialog(cue, stage, textScale, waits: _waits(cue)),
    ];
    if (spec.side case final step?) {
      _side = RecapSideView(step, data, stage, textScale);
    }
    if (spec.pattern case final beat?) {
      _pattern = RecapPatternView(beat, data, stage, textScale);
    }
    if (spec.moment case final moment?) {
      _item = RecapItemView(moment, stage, textScale);
    }
  }

  @override
  void paint(Canvas canvas, RecapFrame frame) {
    _paintScene(canvas, frame);
    if (spec.fromDark && frame.time < 0.9) {
      canvas.drawRect(
          Rect.fromLTWH(0, 0, RecapDimens.designWidth, frame.height),
          Paint()
            ..color = const Color(0xFF1B1733)
                .withValues(alpha: 1 - recapSpan(frame.time, 0, 0.9)));
    }
  }

  void _paintScene(Canvas canvas, RecapFrame frame) {
    _prepare(frame.textScale);
    final t = frame.time;
    final height = frame.height;
    final leaveAt = frame.leaveAt;
    final item = _item;

    if (spec.ending == RecapEnding.card) {
      _paintCard(canvas, t, height);
      return;
    }

    if (spec.trophy case final trophy?) {
      _paintTrophy(canvas, frame, trophy);
      return;
    }

    if (_journey case final journey?) {
      journey.paint(canvas, t, height, leaveAt,
          shift: _shift(t, leaveAt),
          textScale: frame.textScale,
          resting: frame.resting,
          breath: frame.resting ? _breath : 0,
          words: () {
            for (final stat in _stats) {
              stat.paint(canvas, t, height, leaveAt);
            }
          });
      return;
    }

    if (_pattern case final pattern?) {
      final road = _road;
      pattern.paint(canvas, t, height, leaveAt,
          breath: frame.resting ? _breath : 0,
          behind: road == null
              ? null
              : () => road.middle(
                  canvas,
                  Rect.fromLTWH(0, 0, RecapDimens.designWidth, height),
                  RecapStage.feet(height),
                  stage.world.scroll,
                  (_) => 0));
      return;
    }

    if (_side case final side?) {
      final road = _road;
      side.paint(canvas, t, height, leaveAt,
          breath: frame.resting ? _breath : 0,
          behind: road == null
              ? null
              : () => road.middle(
                  canvas,
                  Rect.fromLTWH(0, 0, RecapDimens.designWidth, height),
                  RecapStage.feet(height),
                  stage.world.scroll,
                  (_) => 0));
      return;
    }

    final road = _road;
    stage.paint(canvas, height,
        behind: road == null
            ? null
            : () => road.middle(
                canvas,
                Rect.fromLTWH(0, 0, RecapDimens.designWidth, height),
                RecapStage.feet(height),
                stage.world.scroll,
                (_) => 0));
    stage.weather(canvas, height);
    _crowd?.paint(canvas, t, height, leaveAt, _shift(t, leaveAt));
    // Only the world dims: Torty and the item are drawn after.
    final dim = item?.dim(t, leaveAt) ?? 0;
    if (dim > 0) {
      canvas.drawRect(Rect.fromLTWH(0, 0, RecapDimens.designWidth, height),
          Paint()..color = RecapColors.dim.withValues(alpha: 0.4 * dim));
    }
    final lying = spec.lying;
    if (lying != null) {
      RecapTrophy.paintLying(canvas, stage, height,
          RecapTrophy.lies + RecapTimings.walkSpeed * max(0, lying - t));
    }
    final shift = _shift(t, leaveAt);
    stage.torty(canvas, height, shift != 0 ? _stride(shift) : _pose(t),
        lift: shift != 0
            ? 0
            : _bob(t) + (item?.dip(t) ?? 0) + (frame.resting ? _breath : 0),
        shift: shift);
    item?.paintPanel(canvas, t, height, leaveAt);
    for (final block in _blocks) {
      block.paint(canvas, t, height, leaveAt: leaveAt, pressAt: spec.pressAt);
    }
    for (final stat in _stats) {
      stat.paint(canvas, t, height, leaveAt);
    }
    for (final dialog in _dialogs) {
      dialog.paint(canvas, t, height, leaveAt);
    }

    if (item != null) {
      // Found items go into the shell on his back.
      const x = RecapDimens.tortyX;
      final head = RecapStage.headTop(height);
      item.paintItem(canvas, t, height,
          Offset(x - 12, head + RecapDimens.shellDepth), leaveAt);
    }
  }

  /// The trophy screen, and after its last tap the road into the next walk:
  /// this land leaves on the left as that one comes in on the right.
  void _paintTrophy(Canvas canvas, RecapFrame frame, RecapTrophy trophy) {
    final t = frame.time;
    final height = frame.height;
    const width = RecapDimens.designWidth;
    final whole = Rect.fromLTWH(0, 0, width, height);
    final onward = _onward;
    final gone = onward == null ? -1.0 : t - frame.leaveAt;
    double span(double from, double to) => recapSpan(gone, from, to);
    // The road ahead ends in a ledge; then the next one comes to meet him.
    final near = Curves.easeInOut.transform(span(0.1, RecapTimings.runEnds));
    final e = Curves.easeInOut
        .transform(span(RecapTimings.leapFrom, RecapTimings.leapTo));
    const ledge = RecapDimens.tortyX + 34;
    // Where the next road begins, once he is on it.
    const landing = RecapDimens.tortyX - 53;
    double lerp(double a, double b, double p) => a + (b - a) * p;
    final leaving = e > 0
        ? lerp(ledge, -90, e)
        : lerp(width + 60, ledge, near);
    // Never closer than the gap between them.
    final road = lerp(width + 60, landing, e), behind = lerp(width + 60, 0, e);

    final soft = trophy.blur(t);
    canvas.save();
    canvas.clipRect(whole);
    if (soft > 0.01) {
      canvas.saveLayer(
          whole,
          Paint()
            ..imageFilter = ui.ImageFilter.blur(
                sigmaX: 5 * soft, sigmaY: 5 * soft, tileMode: TileMode.clamp));
    }
    if (gone <= 0) {
      stage.paint(canvas, height);
      stage.weather(canvas, height);
    } else {
      stage.paint(canvas, height, ground: false, decor: false);
      onward!.paintArrivingSky(canvas, height, e);
      final moved = e > 0 ? leaving - ledge : 0.0;
      canvas.save();
      canvas.clipPath(_ledge(leaving, height), doAntiAlias: false);
      canvas.translate(moved, 0);
      stage.land(canvas, height, extra: -moved);
      canvas.restore();
      if (e > 0) {
        canvas.save();
        canvas.clipRect(Rect.fromLTRB(behind, 0, width, height));
        canvas.translate(road - landing, 0);
        onward.paint(canvas, 0, height, double.infinity,
            shift: 0,
            textScale: frame.textScale,
            resting: false,
            breath: 0,
            sky: false,
            walker: false);
        canvas.restore();
      }
      onward.paintGap(canvas, leaving, e > 0 ? road : width + 60, height);
      if (e <= 0) {
        stage.weather(canvas, height);
      } else {
        onward.paintWeather(canvas, height, cleared: e);
      }
    }
    if (soft > 0.01) canvas.restore();
    canvas.restore();

    if (gone > 0) {
      _paintLeap(canvas, height, gone);
    } else {
      final bend = trophy.bend(t);
      // With no walk to hand over to, he leaves the screen as usual.
      final off = _shift(t, frame.leaveAt);
      final shift = off;
      final x = RecapDimens.tortyLeft + RecapDimens.torty.width / 2 + shift;
      final feet = RecapStage.feet(height);
      canvas.save();
      canvas.translate(x, feet);
      canvas.rotate(0.22 * bend);
      canvas.scale(1 + 0.06 * bend, 1 - 0.2 * bend);
      canvas.translate(-x, -feet);
      final cheering = t > RecapTrophy.rise && t < trophy.drop;
      stage.torty(canvas, height, off != 0 ? _stride(off) : trophy.pose(t),
          shift: shift,
          lift: cheering
              ? 3 * sin(stage.world.clock * 5).abs()
              : (frame.resting ? _breath : 0));
      canvas.restore();
    }
    trophy.paint(canvas, stage, _card!, height, t);
    for (final dialog in _dialogs) {
      dialog.paint(canvas, t, height, frame.leaveAt);
    }
  }

  /// The end of a road: a clean, stepped cliff with everything to its left.
  Path _ledge(double right, double height) {
    final top = RecapStage.feet(height) - RecapDimens.pathAboveFeet - 2;
    double step(double y) => ((y - top) / 8).floor() * 4;
    final shape = Path()
      ..moveTo(-10, 0)
      ..lineTo(right, 0)
      ..lineTo(right, top);
    for (var y = top; y < height; y += 8) {
      shape
        ..lineTo(right - step(y), y)
        ..lineTo(right - step(y), y + 8);
    }
    return shape
      ..lineTo(-10, height + 8)
      ..close();
  }

  /// He runs up, crouches, leaps in one arc and lands with a puff of dust,
  /// [gone] seconds after the tap. He stays in the middle as the lands move.
  void _paintLeap(Canvas canvas, double height, double gone) {
    double span(double from, double to) => recapSpan(gone, from, to);
    const x = RecapDimens.tortyX;
    const from = RecapTimings.leapFrom, to = RecapTimings.leapTo;
    final feet = RecapStage.feet(height);
    final air = span(from, to);
    final flying = air > 0 && air < 1;
    final squash = flying
        ? 0.0
        : (span(RecapTimings.runEnds, RecapTimings.runEnds + 0.2) -
                    span(from - 0.05, from))
                .clamp(0.0, 1.0) +
            0.7 * sin(pi * span(to, to + 0.22));
    final bounce = 12 * sin(pi * span(to + 0.22, RecapTimings.bounceEnds));
    final lift = 115 * 4 * air * (1 - air) + bounce;
    final RecapPose pose;
    if (gone < RecapTimings.runEnds) {
      pose = RecapPose.values[RecapPose.walk0.index +
          (gone * RecapTimings.runUp ~/ RecapDimens.sprintStride) % 8];
    } else if (flying || (gone > to + 0.22 && gone < RecapTimings.bounceEnds)) {
      pose = RecapPose.laugh;
    } else if (gone >= RecapTimings.bounceEnds) {
      // The first frame of the walk that follows.
      pose = RecapPose.walk0;
    } else {
      pose = RecapPose.happy;
    }
    canvas.save();
    canvas.translate(x, feet);
    canvas.scale(1 + 0.12 * squash, 1 - 0.18 * squash);
    canvas.translate(-x, -feet);
    stage.torty(canvas, height, pose,
        lift: lift, shadow: !flying);
    canvas.restore();

    final dust = span(to, to + 0.5);
    if (dust <= 0 || dust >= 1) return;
    final paint = Paint()
      ..color = RecapColors.paper.withValues(alpha: 0.9 * (1 - dust));
    for (final side in const [-1.0, 1.0]) {
      for (var i = 0; i < 3; i++) {
        canvas.drawCircle(
            Offset(x + side * (30 + i * 12 + 26 * dust), feet - 3 - i * 4 * dust),
            (7 - i * 1.5) * (0.6 + dust),
            paint);
      }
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

  /// The opening chapter's open land is drawn for its season.
  RecapLandSet? _land(double time) {
    if (spec.chapter != 0) return _lands[spec.chapter];
    return switch (RecapScreenSpec.at(spec.seasons, time)) {
      RecapSeason.winter => RecapLandSet.snow,
      RecapSeason.blossom => RecapLandSet.bloom,
      _ => RecapLandSet.open,
    };
  }

  /// Each chapter's land.
  static const Map<int, RecapLandSet> _lands = {
    0: RecapLandSet.open,
    1: RecapLandSet.hyd,
    // Your pattern carries on along the last contest road.
    2: RecapLandSet.mp,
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
    if (pose == RecapPose.wave) return pose;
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
    for (final stat in _stats) {
      stat.dispose();
    }
    _stats = const [];
    _onward?.dispose();
    _pattern?.dispose();
    _pattern = null;
    _side?.dispose();
    _side = null;
    _card?.dispose();
    _item?.dispose();
    _journey?.dispose();
    _item = null;
    _blocks = const [];
    _dialogs = const [];
    _textScale = 0;
  }
}
