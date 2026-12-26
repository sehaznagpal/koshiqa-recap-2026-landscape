import 'dart:math';

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/presentation/audio/recap_sound.dart';
import 'package:koshiqa/recap/constants/recap_depth.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/constants/recap_strings.dart';
import 'package:koshiqa/recap/constants/recap_timings.dart';
import 'package:koshiqa/recap/constants/recap_type.dart';
import 'package:koshiqa/recap/domain/entities/recap_data_entity.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/art/recap_stage.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_keys.dart';
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_title_view.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_dialog.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_ending_view.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_journey.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_hill_view.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_hour_sky.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_item_show.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_village_view.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_journey_view.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_pattern_view.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_pickup.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_progress_bar.dart';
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
        light: darkSky);
  }

  bool get darkSky {
    if (spec.village != null) return true;
    if (spec.hill case final hill?) return hill == RecapHillBeat.steps;
    if (_side case final side?) return side.darkSky;
    if (spec.pattern == RecapBeatOfDay.evening) {
      return RecapPatternView.hourSkyAt(data.peakHour) != RecapHourSky.day;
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

  List<RecapTitleView> _titles = const [];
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
  RecapItemShow? _found;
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
            own: cue.beat.isTitle),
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

  /// What reads best on the sky as it now is, where the words stand.
  RecapTone _tone(double time) {
    final season = RecapScreenSpec.at(spec.seasons, time);
    return RecapTone.on(RecapTone.at(stage.world.theme.sky),
        warm: season == RecapSeason.spring,
        wet: season == RecapSeason.monsoon);
  }

  /// Where this screen's words and bubbles stand, so clouds, suns, stars and
  /// weather keep out from behind them.
  List<Rect> _clear(double time, double height, double leaveAt) => [
        for (final stat in _stats)
          if (stat.shows(time, leaveAt)) stat.area(height).inflate(8),
        for (final dialog in _dialogs)
          if (time >= dialog.cue.at && time < dialog.cue.until)
            dialog.area(height).inflate(8),
      ];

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
          if (cue.beat.isTitle) ...[
            RecapStrings.presents,
            RecapStrings.titleTop,
            RecapStrings.titleBottom,
            RecapStrings.start,
          ],
        ],
        if (ending case final card?) card.label,
        if (_found case final found?) found.label,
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

  static const double _middle = RecapDimens.designWidth / 2;

  /// The ground that passes as an item ahead comes into view.
  static const double _approach = 150;

  double _near(double t) => recapSteady(t, spec.lying!);

  /// Where he is across the screen: in the middle for a stat, easing back as
  /// an item comes into view, which only happens while he walks.
  double _place(double t) => spec.lying == null
      ? _middle
      : _middle + (RecapPickup.from - _middle) * _near(t);

  double _covered = 0;

  /// Where the title's button was last drawn.
  Rect? get button =>
      _titles.map((title) => title.button).whereType<Rect>().firstOrNull;

  /// Set while the button has left the title to become the way in.
  set lifted(bool value) {
    for (final title in _titles) {
      title.lifted = value;
    }
  }

  /// Lays the screen's words out before it is first shown.
  void warm(double textScale) => _prepare(textScale);

  /// Puts the world in this screen's summer at once, with nothing to blend
  /// from, for the welcome to open onto.
  void arrive(RecapKeys keys) {
    stage.world
      ..startIn(spec.seasons.first.$2)
      ..groundIn(RecapLandSet.open);
    advance(0, double.infinity, 0, keys, resting: false, leaving: false);
  }

  /// Moves the world, the console keys and the haptics along with the screen.
  void advance(double time, double leaveAt, double dt, RecapKeys keys,
      {required bool resting, required bool leaving}) {
    final lead = spec.blend < RecapTimings.weatherLead
        ? spec.blend / 2
        : RecapTimings.weatherLead;
    if (_journey case final journey?) {
      _prepare(_textScale == 0 ? 1 : _textScale);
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
    if (spec.lying != null) {
      final covered = _approach * _near(time);
      if (time >= _previous) stage.world.scroll += covered - _covered;
      _covered = covered;
      stage.world.speed = 0;
    }
    if (spec.trophy != null) {
      stage.world.speed = 0;
      if (_onward == null) {
        final covered =
            RecapTimings.walkSpeed * max(0.0, time - leaveAt - 0.3);
        if (time >= _previous) stage.world.scroll += covered - _covered;
        _covered = covered;
      }
    }
    final next = _onward;
    final gone = next == null ? -1.0 : time - _crossAt;
    final onward = next != null && gone > 0
        ? next.journey.lands.first.season
        : null;
    stage.world.advance(
      dt,
      sky: onward ?? RecapScreenSpec.at(spec.seasons, time),
      falling: onward != null
          ? RecapSeason.openSky
          : RecapScreenSpec.at(spec.seasons, time + lead),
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
      blend: onward != null ? _crossTime : spec.blend,
      fade: onward != null
          ? _crossTime
          : (spec.lying != null ? spec.blend : RecapTimings.weatherFade),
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
      if (_previous < trophy.drop && time >= trophy.drop) {
        keys.cue(RecapKey.o);
      }
      const arrive = RecapPickup.arrive;
      _found?.advance(
          _previous - arrive, time - arrive, leaveAt - arrive, keys);
    }
    for (final dialog in _dialogs) {
      dialog.sound(_previous, time, leaveAt, keys);
    }
    _previous = time;
  }

  /// Just above the highest thing he says here.
  double _floor(double height) =>
      _dialogs.map((d) => d.area(height).top).reduce(min) -
      RecapSpace.x4 * recapUnit;

  void _prepare(double textScale) {
    if (_textScale == textScale) return;
    dispose();
    _textScale = textScale;
    _titles = [
      for (final cue in spec.cues)
        if (cue.beat.isTitle) RecapTitleView(cue),
    ];
    _dialogs = [
      for (final cue in spec.cues)
        if (cue.beat.talk != null) RecapDialog(cue, stage, textScale),
    ];
    _stats = [
      for (final cue in spec.cues)
        if (cue.beat.stat != null)
          RecapStatView(cue, stage, floor: _dialogs.isEmpty ? null : _floor),
    ];
    if (spec.trophy != null) {
      _found = RecapItemShow(RecapItem.trophy, data, stage, textScale);
    }
    _journey?.prepare(data, textScale);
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
    stage.camera = null;
    final t = frame.time;
    final height = frame.height;
    final leaveAt = frame.leaveAt;
    stage.clear = [
      ..._clear(t, height, leaveAt),
      ...?_journey?.clear(t, height),
      if (_found case final found? when t >= RecapPickup.arrive)
        found.area(height).inflate(8),
    ];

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
              stat.paint(canvas, t, height, leaveAt, tone: _tone(t));
            }
            for (final dialog in _dialogs) {
              dialog.paint(canvas, t, height, leaveAt, head: journey.head(t));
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
            foot: hill.foot(t, height),
            head: RecapDimens.designWidth / 2);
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
    scene(canvas, stage);
    stage.weather(canvas, height);
    final lying = spec.lying;
    if (lying != null) {
      RecapTrophy.paintLying(canvas, stage, height,
          RecapPickup.lies + _approach * (1 - _near(t)));
    }
    final shift = _shift(t, leaveAt);
    final h = _place(t) + shift;
    final walking = lying != null && t < lying;
    stage.torty(
        canvas,
        height,
        shift != 0 || walking
            ? recapStride(stage.world.scroll + h - RecapDimens.tortyX)
            : _pose(t),
        lift: shift != 0 || walking
            ? 0
            : _bob(t) + (frame.resting ? _breath : 0),
        shift: h - RecapDimens.tortyX);
    for (final title in _titles) {
      title.paint(canvas, t, height, leaveAt: leaveAt);
    }
    for (final stat in _stats) {
      stat.paint(canvas, t, height, leaveAt, tone: _tone(t));
    }
    for (final dialog in _dialogs) {
      dialog.paint(canvas, t, height, leaveAt, head: _place(t));
    }
  }

  /// He sets off once the trophy is in his shell.
  double get _crossAt => spec.trophy!.drop + RecapTrophy.setsOff;

  /// Where the next chapter has him as it begins.
  double get _landsAt => _onward!.journey.startsAt;

  double get _crossTime => recapCrossing(_landsAt);

  /// The ground he walks on the way over.
  double get _walkOver => recapBridgeGround + _landsAt - RecapPickup.stop;

  /// How much of it is behind him, at one pace once under way.
  double _walkedOver(double gone) {
    const ease = 0.6;
    final t = gone.clamp(0.0, _crossTime);
    final pace = _walkOver / (_crossTime - ease / 2);
    return t < ease ? pace * t * t / (2 * ease) : pace * (t - ease / 2);
  }

  /// Where he is across the screen on the way over.
  double _crossingAt(double gone) =>
      RecapPickup.stop +
      (_landsAt - RecapPickup.stop) *
          Curves.easeInOut.transform(recapSpan(gone, 0, _crossTime));

  /// How far the camera has gone.
  double _cameraOver(double gone) =>
      _walkedOver(gone) - (_crossingAt(gone) - RecapPickup.stop);

  /// The trophy screen, and after its last tap the bridge into the next walk:
  /// this land leaves on the left as that one comes in on the right.
  void _paintTrophy(Canvas canvas, RecapFrame frame, RecapTrophy trophy) {
    final t = frame.time;
    final height = frame.height;
    const width = RecapDimens.designWidth;
    final whole = RecapDimens.screen(height);
    final onward = _onward;
    final gone = onward == null ? -1.0 : t - _crossAt;
    // How far short of where the next chapter begins.
    final short = gone <= 0
        ? recapBridgeGround
        : recapBridgeGround - _cameraOver(gone);
    final p = 1 - short / recapBridgeGround;

    canvas.save();
    canvas.clipRect(whole);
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
      final moved = -recapBridgeGround * p;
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
    canvas.restore();

    // With no walk to hand over to, he walks back to the middle.
    final away = onward == null ? t - frame.leaveAt : 0.0;
    final k = RecapPickup.back(away);
    final x = RecapPickup.x(t) + (_middle - RecapPickup.stop) * k;
    if (gone > 0) {
      _paintCrossing(canvas, height, gone, short);
    } else {
      trophy.paintRays(canvas, stage, height, t);
      final cheering =
          t > RecapPickup.arrive + RecapItemShow.played(RecapItem.trophy) &&
              t < trophy.drop;
      final walking = (away > 0.3 && k < 1) || RecapPickup.walking(t);
      stage.torty(
          canvas,
          height,
          walking
              ? recapStride(stage.world.scroll + x - RecapDimens.tortyX)
              : trophy.pose(t)!,
          shift: x - RecapDimens.tortyX,
          lift: walking
              ? 0
              : (cheering
                  ? 3 * sin(stage.world.clock * 5).abs()
                  : (frame.resting ? _breath : 0)));
    }
    if (gone <= 0) {
      final since = t - RecapPickup.arrive;
      final leaves = frame.leaveAt - RecapPickup.arrive;
      trophy.paint(canvas, _found!, height, t);
      _found!.paintStat(canvas, since, height, leaves, _tone(t));
      _found!.paintOver(canvas, since, height, leaves, head: x);
    }
    for (final dialog in _dialogs) {
      dialog.paint(canvas, t, height, frame.leaveAt, head: x);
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
    final h = _crossingAt(gone);
    final u = (h - RecapDimens.tortyX - short - journey.entry) /
        RecapJourney.entryLength;
    final over = u > 0 && u < 1;
    final drop = over ? RecapScenery.drop(u) : 0.0;
    // The camera carries on from where it was.
    stage.camera = stage.world.scroll + recapBridgeGround - short;
    stage.onWood = over;
    stage.torty(
        canvas,
        height,
        recapStride(_walkedOver(gone) - _walkOver + _landsAt - RecapDimens.tortyX),
        shift: h - RecapDimens.tortyX,
        lift: -drop,
        shadow: !over);
    stage.onWood = false;
  }

  /// He walks off, the land sinks and the share card rises.
  void _paintCard(Canvas canvas, double t, double height) {
    final view = ending!;
    final sink = Curves.easeIn.transform(
        recapSpan(t, RecapTimings.landSinks, RecapTimings.landSinks + 1.2));
    stage.paint(canvas, height, landDrop: sink * 160);

    final off = RecapDimens.centreShift + t * RecapTimings.walkOffSpeed;
    final gone = RecapDimens.tortyLeft + off > RecapDimens.designWidth;
    if (!gone) {
      stage.torty(canvas, height, _stride(off), shift: off);
    }
    view.paint(canvas, t, height);
    RecapSound.current
        ?.at('ending', t, RecapTimings.cardFrom + 0.6, 'chime_ending');
  }

  /// The opening chapter's land is drawn for its season.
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

  double get _breath =>
      RecapTimings.breathLift *
      (0.5 + 0.5 * sin(stage.world.clock * 2 * pi / RecapTimings.breath));

  /// The walk frame for ground covered beyond the world's own.
  RecapPose _stride(double distance) =>
      recapStride(stage.world.scroll + distance);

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
      return recapStride(
          world.scroll + _middle - RecapDimens.tortyX, stride);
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
    for (final title in _titles) {
      title.dispose();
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
    _village?.dispose();
    _hill?.dispose();
    _village = null;
    _hill = null;
    _journey?.dispose();
    _titles = const [];
    _dialogs = const [];
    _textScale = 0;
  }
}
