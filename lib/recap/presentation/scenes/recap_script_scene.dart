import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_depth.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/constants/recap_timings.dart';
import 'package:koshiqa/recap/domain/entities/recap_data_entity.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/art/recap_stage.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_keys.dart';
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_block_view.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_dialog.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_ending_view.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_journey.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_four_texts.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_hill_view.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_item_card.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_village_view.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_journey_view.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_pattern_view.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_progress_bar.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_scene.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_scenery.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_side_view.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_script.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_stat_view.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_tiles.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_trophy.dart';
import 'package:koshiqa/recap/presentation/world/recap_world.dart';

/// Draws any entry of the script over the shared world.
class RecapScriptScene extends RecapScene {
  RecapScriptScene(this.spec, this.stage,
      {required this.data,
      required this.carried,
      required this.segment,
      required this.segments,
      this.chapters = const [],
      this.behind});

  /// Every chapter that has a segment on the bar.
  final List<int> chapters;

  @override
  RecapProgress? progress(double time) {
    // Not on the opening, the title, the ending or the share card.
    if (spec.pressAt != null || !chapters.contains(spec.chapter)) return null;
    final through = (time / max(0.1, spec.duration)).clamp(0.0, 1.0);
    return RecapProgress(
        chapters: chapters,
        chapter: spec.chapter,
        fill: (segment + through) / segments,
        light: _darkSky);
  }

  bool get _darkSky {
    if (spec.village != null) return true;
    if (spec.hill case final hill?) return hill == RecapHillBeat.steps;
    if (_side case final side?) return side.darkSky;
    if (spec.pattern == RecapBeatOfDay.evening) {
      return RecapEveningText.skyAt(data.peakHour) != RecapHourSky.day;
    }
    return stage.world.theme.sky.first.computeLuminance() < 0.22;
  }

  /// The walk whose road this screen carries on along.
  final RecapJourney? behind;

  late final RecapScenery? _road =
      behind == null ? null : RecapScenery(behind!, stage);

  final RecapScreenSpec spec;
  final RecapStage stage;

  final RecapDataEntity data;

  late final RecapEndingView? ending = spec.ending == null
      ? null
      : RecapEndingView(stage, data);

  /// Items already in the shell.
  final int carried;

  /// This screen's place among its chapter's.
  final int segment, segments;

  /// A chapter's last screen sees Torty off; later chapters see him in.
  bool get _ends => segment == segments - 1 && spec.walkOff;
  bool get _begins => segment == 0 && spec.chapter > 0 && spec.walkIn;

  List<RecapBlockView> _blocks = const [];
  List<RecapDialog> _dialogs = const [];
  RecapVillageView? _village;
  RecapHillView? _hill;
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
  RecapItemCard? _found;
  RecapStepsText? _steps;
  double _textScale = 0;
  double _previous = 0;

  /// The beats: each dialog, each block of text, each found item. A beat rests
  /// once it is all in, and carries on from where it would have left.
  List<RecapStop> get _stops {
    if (spec.stops case final stops?) return stops;
    if (spec.ending == RecapEnding.card) {
      return [RecapStop(ending!.actionsAt, null)];
    }
    final beats = [
      for (final cue in spec.cues)
        RecapStop(cue.at + cue.beat.enter, cue.until,
            own: cue.beat.lines
                .any((line) => line.kind == RecapLineKind.button)),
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
        if (spec.steps case final count?) RecapStepsText.labelOf(count),
        if (_journey case final journey?) journey.label,
        if (_pattern case final pattern?) pattern.label,
        if (_side case final side?) side.label,
        for (final cue in spec.cues) ...[
          if (cue.beat.talk case final talk?) talk,
          if (cue.beat.stat case final stat?) stat.label,
          for (final line in cue.beat.lines) '${line.text}${line.suffix}',
        ],
        if (ending case final card?) card.label,
        if (spec.trophy case final trophy?) trophy.card.label,
        if (_village case final village?) village.label,
        if (_hill case final hill?) hill.label,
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
      for (final dialog in _dialogs) {
        dialog.sound(_previous, time, leaveAt, keys);
      }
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
    if (spec.village != null || spec.hill != null) {
      _prepare(_textScale == 0 ? 1 : _textScale);
      _village?.advance(time, leaveAt, dt, keys);
      _hill?.advance(time, leaveAt, dt, keys);
      for (final dialog in _dialogs) {
        dialog.sound(_previous, time, leaveAt, keys);
      }
      _previous = time;
      return;
    }
    final next = _onward;
    final gone = next == null ? -1.0 : time - _crossAt;
    // Under the turned tiles the world is already summer.
    final turn = spec.pressAt;
    if (turn != null &&
        time >= turn + RecapTimings.turned &&
        stage.world.season == RecapSeason.winter) {
      stage.world
        ..startIn(RecapSeason.openSky)
        ..groundIn(RecapLandSet.open);
    }
    // The sky turns and the petals thin as he crosses.
    final onward = next != null && gone > 0
        ? next.journey.lands.first.season
        : null;
    stage.world.advance(
      dt,
      sky: onward ?? RecapScreenSpec.at(spec.seasons, time),
      falling: onward != null
          ? RecapSeason.openSky
          // The welcome's snow lasts until its tiles turn.
          : RecapScreenSpec.at(
              spec.seasons, time + (turn == null ? lead : 0)),
      // The world waits while he walks out of it.
      // At rest he stands; a tap sets him off at once.
      targetSpeed: onward != null || resting || _off(time, leaveAt) != null
          ? 0
          : leaving &&
                  spec.poses.isEmpty &&
                  spec.lying == null &&
                  spec.trophy == null
              ? max(
                  RecapTimings.walkSpeed, RecapScreenSpec.at(spec.speeds, time))
              : RecapScreenSpec.at(spec.speeds, time),
      blend: onward != null ? recapCrossing : spec.blend,
      fade: onward != null ? recapCrossing : RecapTimings.weatherFade,
      glimmer: spec.glimmer,
      ground: _land(time),
    );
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
      if (crossed(RecapTrophy.opens + RecapCard.lands)) keys.buzz();
    }
    for (final dialog in _dialogs) {
      dialog.sound(_previous, time, leaveAt, keys);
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
        if (cue.beat.stat != null) RecapStatView(cue, stage, textScale, chapter: spec.chapter),
    ];
    _dialogs = [
      for (final cue in spec.cues)
        if (cue.beat.talk != null)
          RecapDialog(cue, stage, textScale,
              chapter: spec.chapter, waits: _waits(cue)),
    ];
    if (spec.trophy?.card case final card?) {
      _found = RecapItemCard(card, stage);
    }
    if (spec.steps case final count?) _steps = RecapStepsText(count);
    if (spec.side case final step?) {
      _side = RecapSideView(step, data, stage, textScale);
    }
    if (spec.pattern case final beat?) {
      _pattern = RecapPatternView(beat, data, stage, textScale);
    }
    if (spec.village case final beat?) {
      _village = RecapVillageView(beat, data, stage, textScale);
    }
    if (spec.hill case final beat?) {
      _hill = RecapHillView(beat, data, stage, textScale);
    }
  }

  @override
  void paint(Canvas canvas, RecapFrame frame) {
    _paintScene(canvas, frame);
    if (spec.fromDark && frame.time < 0.4) {
      canvas.drawRect(
          RecapDimens.screen(frame.height),
          Paint()
            ..color = const Color(0xFF1B1733)
                .withValues(alpha: 1 - recapSpan(frame.time, 0, 0.4)));
    }
  }

  void _paintScene(Canvas canvas, RecapFrame frame) {
    _prepare(frame.textScale);
    final t = frame.time;
    final height = frame.height;
    final leaveAt = frame.leaveAt;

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
            for (final dialog in _dialogs) {
              dialog.paint(canvas, t, height, leaveAt);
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

    final breath = frame.resting ? _breath : 0.0;
    if (_village case final village?) {
      village.paint(canvas, t, height, leaveAt, breath: breath);
      return;
    }
    if (_hill case final hill?) {
      hill.paint(canvas, t, height, leaveAt, breath: breath);
      // Only the way down takes its words from the script.
      for (final dialog in _dialogs) {
        dialog.paint(canvas, t, height, leaveAt,
            foot: hill.foot(t, height));
      }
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
    void scene(Canvas canvas, RecapStage stage) => stage.paint(canvas, height,
        behind: road == null
            ? null
            : () => road.middle(
                canvas,
                Rect.fromLTWH(0, 0, RecapDimens.designWidth, height),
                RecapStage.feet(height),
                stage.world.scroll,
                (_) => 0));
    void title(Canvas canvas) {
      for (final block in _blocks) {
        block.paint(canvas, t, height, leaveAt: leaveAt, pressAt: spec.pressAt);
      }
    }

    // After "Let's walk" the snow and the title turn over into summer.
    final pressed = spec.pressAt;
    final since =
        pressed == null ? -1.0 : t - pressed - RecapTimings.intoScreen;
    final turning = since > 0 && since < RecapTiles.lasts;
    if (turning) {
      final feet = RecapStage.feet(height);
      RecapTiles.paint(canvas, height,
          since: since,
          from: Offset(RecapDimens.tortyX, feet - 60),
          front: (canvas) {
            scene(canvas, stage);
            stage.weather(canvas, height);
            title(canvas);
          },
          back: (canvas) => scene(canvas, _summer()));
    } else {
      scene(canvas, stage);
    }
    if (!turning) stage.weather(canvas, height);
    final lying = spec.lying;
    if (lying != null) {
      RecapTrophy.paintLying(canvas, stage, height,
          RecapTrophy.lies + RecapTimings.walkSpeed * max(0, lying - t));
    }
    final shift = _shift(t, leaveAt);
    stage.torty(canvas, height, shift != 0 ? _stride(shift) : _pose(t),
        lift: shift != 0
            ? 0
            : _bob(t) + (frame.resting ? _breath : 0),
        shift: shift);
    // The title leaves with the tiles.
    if (since <= 0) title(canvas);
    for (final stat in _stats) {
      stat.paint(canvas, t, height, leaveAt);
    }
    for (final dialog in _dialogs) {
      dialog.paint(canvas, t, height, leaveAt);
    }
    _steps?.paint(canvas, t, height, leaveAt, stage.world.theme.sky[1]);
  }

  RecapStage? _back;

  /// The open land the welcome turns into, standing where the world is.
  RecapStage _summer() {
    final back = _back ??= RecapStage(stage.art);
    back.world
      ..startIn(RecapSeason.openSky)
      ..clock = stage.world.clock
      ..scroll = stage.world.scroll;
    return back;
  }

  /// He sets off once the trophy is in his shell.
  double get _crossAt => spec.trophy!.drop + RecapTrophy.setsOff;

  static const double _ease = 0.6;

  /// How far into the crossing, 0 to 1: a relaxed walk, gently in and out.
  static double _across(double gone) {
    final whole = recapCrossing;
    final t = gone.clamp(0.0, whole);
    final cruise = 1 / (whole - _ease);
    if (t < _ease) return cruise * t * t / (2 * _ease);
    if (t > whole - _ease) {
      return 1 - cruise * (whole - t) * (whole - t) / (2 * _ease);
    }
    return cruise * (t - _ease / 2);
  }

  /// The ground he covers: the short bridge and just enough land either side
  /// that it begins off the screen.
  static const double _crossing = 490;

  /// The trophy screen, and after its last tap the bridge into the next walk:
  /// this land leaves on the left as that one comes in on the right.
  void _paintTrophy(Canvas canvas, RecapFrame frame, RecapTrophy trophy) {
    final t = frame.time;
    final height = frame.height;
    const width = RecapDimens.designWidth;
    final whole = RecapDimens.screen(height);
    final onward = _onward;
    final gone = onward == null ? -1.0 : t - _crossAt;
    final p = _across(gone);
    // How far short of where the next chapter begins.
    final short = _crossing * (1 - p);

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
      final journey = onward!.journey;
      stage.paint(canvas, height, ground: false, decor: false);
      onward.paintArrivingSky(canvas, height, p);
      onward.paintRiver(canvas, height);
      // This land ends where the bridge begins.
      final edge = journey.entry +
          RecapJourney.overlap +
          short +
          RecapDimens.tortyX;
      final moved = -_crossing * p;
      canvas.save();
      canvas.clipPath(_ledge(edge, height), doAntiAlias: false);
      canvas.translate(moved, 0);
      stage.land(canvas, height, extra: -moved);
      canvas.restore();
      // The next land slides in from the right.
      canvas.save();
      canvas.clipRect(Rect.fromLTRB(
          max(0, short + journey.entry + RecapDimens.tortyX),
          -RecapDimens.safeTop, width, height));
      canvas.translate(short, 0);
      onward.paint(canvas, 0, height, double.infinity,
          shift: 0,
          textScale: frame.textScale,
          resting: false,
          breath: 0,
          sky: false,
          walker: false);
      canvas.restore();
      onward.paintEntry(canvas, height, -short);
      onward.paintWeather(canvas, height, cleared: p);
    }
    if (soft > 0.01) canvas.restore();
    canvas.restore();

    if (gone > 0) {
      _paintCrossing(canvas, height, gone, short);
    } else {
      final bend = trophy.bend(t);
      // With no walk to hand over to, he leaves the screen as usual.
      final off = _shift(t, frame.leaveAt);
      final shift = off;
      final x = RecapDimens.tortyLeft + RecapDimens.torty.width / 2 + shift;
      final feet = RecapStage.feet(height);
      trophy.paintRays(canvas, stage, height, t);
      canvas.save();
      canvas.translate(x, feet);
      canvas.rotate(0.22 * bend);
      canvas.scale(1 + 0.06 * bend, 1 - 0.2 * bend);
      canvas.translate(-x, -feet);
      final cheering = t > RecapTrophy.opens + RecapCard.lands && t < trophy.drop;
      stage.torty(canvas, height, off != 0 ? _stride(off) : trophy.pose(t),
          shift: shift,
          lift: cheering
              ? 3 * sin(stage.world.clock * 5).abs()
              : (frame.resting ? _breath : 0));
      canvas.restore();
    }
    trophy.paint(canvas, stage, _found!, height, t);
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

  /// He walks over the bridge, the deck giving under him, and steps off in
  /// the first frame of the walk that follows.
  void _paintCrossing(
      Canvas canvas, double height, double gone, double short) {
    final journey = _onward!.journey;
    final u = (-short - journey.entry) / RecapJourney.entryLength;
    final over = u > 0 && u < 1;
    final drop = over ? RecapScenery.drop(u) : 0.0;
    final hop = over ? 4 * sin(gone * 9).abs() : 0.0;
    // Frames follow the ground covered, never above 18 a second.
    final stride =
        max(RecapDimens.stride, _crossing / (recapCrossing - _ease) / 18);
    final step = -(short ~/ stride) % 8;
    stage.torty(
        canvas, height, RecapPose.values[RecapPose.walk0.index + step],
        lift: hop - drop, shadow: !over);
  }

  /// He walks off, the land sinks and the share card rises.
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
    view.paint(canvas, t, height);
  }

  /// The opening chapter's land is drawn for its season.
  RecapLandSet? _land(double time) {
    if (spec.chapter != 0) return _lands[spec.chapter];
    return switch (RecapScreenSpec.at(spec.seasons, time)) {
      RecapSeason.winter => RecapLandSet.snow,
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
    return null;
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
    _found?.dispose();
    _found = null;
    _steps?.dispose();
    _steps = null;
    _village?.dispose();
    _hill?.dispose();
    _village = null;
    _hill = null;
    _journey?.dispose();
    _blocks = const [];
    _dialogs = const [];
    _textScale = 0;
  }
}
