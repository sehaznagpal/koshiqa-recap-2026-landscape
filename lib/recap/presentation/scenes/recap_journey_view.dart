import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/constants/recap_depth.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/constants/recap_strings.dart';
import 'package:koshiqa/recap/constants/recap_type.dart';
import 'package:koshiqa/recap/constants/recap_timings.dart';
import 'package:koshiqa/recap/domain/entities/recap_data_entity.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/art/recap_depth_scene.dart';
import 'package:koshiqa/recap/presentation/art/recap_stage.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_keys.dart';
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_find.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_item_show.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_journey.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_pickup.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_reaction.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_scenery.dart';
import 'package:koshiqa/recap/presentation/type/recap_line.dart';
import 'package:koshiqa/recap/presentation/world/recap_world.dart';

/// Where he is while he handles an item.
class RecapHoldPoint {
  const RecapHoldPoint(this.x, this.head, this.feet);

  /// His middle, the top of his head and his feet, on screen.
  final double x, head, feet;

  /// Where a held item rests.
  Offset get overhead => Offset(x, head - 22);
}

/// Draws one screen of the walk: the world at this moment of it, Torty, the
/// items and the screen's own words.
class RecapJourneyView {
  RecapJourneyView(this.journey, this.index, this.stage)
      : _scenery = RecapScenery(journey, stage);

  final RecapJourney journey;
  final int index;
  final RecapStage stage;
  final RecapScenery _scenery;

  RecapStep get _step => journey.steps[index];

  static const double _w = RecapDimens.designWidth;
  static const double _home = RecapDimens.tortyX;

  /// Where the calendar stands.
  static const double _monthsAt = 0.2;
  double _previous = 0;
  final Map<String, RecapSet> _labels = {};

  /// Where he is across the screen, [t] seconds into this one.
  double head(double t) => journey.across(_step.start + min(t, _end));
  List<RecapItemShow> _shows = const [];
  double _textScale = 0;

  /// Lays out what is said of each item.
  void prepare(RecapDataEntity data, double textScale) {
    if (_textScale == textScale) return;
    _disposeShows();
    _textScale = textScale;
    _shows = [
      for (final pickup in journey.pickups)
        RecapItemShow(pickup.item, data, stage, textScale),
    ];
  }

  bool _here(RecapFind find) =>
      find.start >= _step.start && find.start < _step.start + _step.duration;

  /// Where this screen's item words stand at [t].
  List<Rect> clear(double t, double height) => [
        for (final (i, pickup) in journey.pickups.indexed)
          if (_here(pickup) &&
              _step.start + t >= pickup.start + RecapPickup.arrive)
            _shows[i].area(height).inflate(8),
      ];

  String get label => [
        ..._step.months,
        for (final (i, pickup) in journey.pickups.indexed)
          if (_here(pickup) && _shows.isNotEmpty) _shows[i].label,
      ].join(' ');

  /// Which side of the river the sky has got to: two lands and the blend.
  (RecapSeason, RecapSeason, double) _sky(double camera) {
    var land = 0;
    for (var i = 0; i < journey.bridges.length; i++) {
      final p = recapSpan(camera, journey.bridges[i],
          journey.bridges[i] + RecapJourney.bridgeLength);
      if (p >= 1) {
        land = i + 1;
      } else if (p > 0) {
        return (
          journey.lands[i].season,
          journey.lands[i + 1].season,
          p * p * (3 - 2 * p)
        );
      }
    }
    final season = journey.lands[land].season;
    return (season, season, 0);
  }

  bool _moving(double time) {
    final gait = journey.gait(time);
    return gait == RecapGait.walk || gait == RecapGait.run;
  }

  void advance(double time, double dt, RecapKeys keys,
      {required bool resting, required double blend}) {
    final at = _step.start + min(time, _end);
    journey.follow(dt);
    final (from, to, mix) = _sky(journey.camera(at));
    final season = mix < 0.5 ? from : to;
    // What falls changes as he passes the middle of a bridge.
    var falling = journey.lands.first.season;
    for (var i = 0; i < journey.halfway.length; i++) {
      if (at >= journey.halfway[i]) falling = journey.lands[i + 1].season;
    }
    stage.world.advance(dt,
        sky: season,
        // Nothing drifts down over Hyderabad.
        falling: falling == RecapSeason.spring ? RecapSeason.openSky : falling,
        targetSpeed: !resting && _moving(at) ? RecapTimings.walkSpeed : 0,
        ground: _set(season),
        blend: blend);
    stage.world.dawn = null;
    // The next chapter carries on along this same road.
    stage.world.scroll = journey.camera(at);
    if (time < _previous) _previous = time;
    for (final (i, pickup) in journey.pickups.indexed) {
      if (!_here(pickup)) continue;
      final since = pickup.start + RecapPickup.arrive - _step.start;
      _shows[i].advance(_previous - since, time - since,
          pickup.drop - pickup.start - RecapPickup.arrive, keys);
    }
    _previous = time;
  }

  /// The camera stops once the screen is over.
  double get _end => _step.duration + RecapTimings.textLeave + _step.tail;

  static RecapLandSet _set(RecapSeason season) => switch (season) {
        RecapSeason.monsoon => RecapLandSet.assam,
        RecapSeason.autumn => RecapLandSet.mp,
        _ => RecapLandSet.hyd,
      };

  /// The pickup in hand, with the seconds since he noticed it.
  (int, double)? _finding(double at) {
    for (var i = journey.pickups.length - 1; i >= 0; i--) {
      final s = at - journey.pickups[i].start;
      if (s >= 0) {
        return at < journey.pickups[i].drop + 0.5 ? (i, s) : null;
      }
    }
    return null;
  }

  void paint(Canvas canvas, double t, double height, double leaveAt,
      {required double shift,
      required double textScale,
      required bool resting,
      required double breath,
      VoidCallback? words,
      bool sky = true,
      bool walker = true}) {
    final at = _step.start + min(t, _end);
    final camera = journey.camera(at);
    final (from, to, mix) = _sky(camera);
    final theme = RecapTheme.lerp(from.theme, to.theme, mix);
    double share(RecapSeason s) =>
        (s == from ? 1 - mix : 0) + (s == to ? mix : 0);
    final feet = RecapStage.feet(height);
    double screen(double x) => x - camera + _home;
    final view = RecapDimens.screen(height);

    // The bridge he is on: the land behind, and how far the next has slid in.
    var sliding = -1, progress = 0.0, onBridge = 0.0;
    for (final (i, bridge) in journey.bridges.indexed) {
      final u = (camera - bridge) / RecapJourney.bridgeLength;
      if (u > 0 && u < 1) onBridge = sin(u * pi);
      final p = recapSpan(camera, bridge - 60,
          bridge + RecapJourney.bridgeLength + 60);
      if (p > 0 && p < 1) {
        sliding = i;
        progress = p;
      }
    }
    var here = 0;
    for (final (i, bridge) in journey.bridges.indexed) {
      if (camera >= bridge + RecapJourney.bridgeLength + 60) here = i + 1;
    }
    final lands = <(int, RecapSlide?)>[
      if (sliding < 0)
        (here, null)
      else ...[
        (sliding, (progress, false)),
        (sliding + 1, (progress, true)),
      ],
    ];
    if (sky) {
      // No kites while there are words on screen.
      _paintSky(canvas, height, theme, share, camera,
          kites: _step.cues.isEmpty ? 1 : 1 - recapSpan(t, 0, 0.3));
    }
    for (final (i, slide) in lands) {
      final season = journey.lands[i].season;
      stage.depth.back(canvas, view, height, camera, _set(season), theme,
          mistOver: false, slide: slide);
    }
    _scenery.middle(canvas, view, feet, camera, share);
    _scenery.assam(canvas, feet, camera, share(RecapSeason.monsoon));
    for (final (i, slide) in lands) {
      final season = journey.lands[i].season;
      stage.depth.mist(canvas, view, height, camera, _set(season), theme,
          slide: slide);
    }
    _scenery.rhinos(canvas, feet, camera, share(RecapSeason.monsoon));
    _scenery.river(canvas, view, height);
    if (journey.bridges.isNotEmpty) {
      _scenery.boat(canvas, screen(journey.bridges.first), height);
    }
    for (final land in journey.lands) {
      _scenery.ground(canvas, view, feet, camera, land, height);
    }
    for (final back in const [true, false]) {
      for (final (i, bridge) in journey.bridges.indexed) {
        _scenery.bridge(canvas, feet, screen(bridge), i,
            back: back, torty: journey.across(at));
      }
      // On the walk in, whoever hands over draws it.
      if (walker) {
        _scenery.bridge(canvas, feet, screen(journey.entry), 0,
            back: back,
            length: RecapJourney.entryLength,
            torty: journey.across(at));
      }
    }
    if (sky) paintWeather(canvas, height, eased: _lull(t));
    _paintBoards(canvas, height, camera);

    if (!walker) return;
    final h = journey.across(at);
    final deck = _onDeck(camera + h - _home);
    final drop = onBridge == 0 ? 0.0 : RecapScenery.drop(deck);
    final across = shift + h - _home;
    final hold = RecapHoldPoint(
        _home + across, RecapStage.headTop(height) + drop, feet + drop);
    // A skipping step or two of excitement over the water.
    final hop = onBridge > 0 && _moving(at) ? 4 * sin(at * 9).abs() : 0.0;
    _paintRays(canvas, at, screen, height);
    stage.onWood = onBridge > 0;
    _paintTorty(canvas, height, at, hold, shift, across,
        drop - breath - hop, resting);
    stage.onWood = false;
    _paintItems(canvas, at, camera, hold, height);
    if (t < leaveAt + RecapTimings.textLeave) {
      _paintMonths(canvas, t, height, leaveAt);
    }
    words?.call();
    final tone = RecapTone.on(RecapTone.at(theme.sky),
        warm: share(RecapSeason.spring) > 0.5,
        wet: share(RecapSeason.monsoon) > 0.5);
    for (final (i, pickup) in journey.pickups.indexed) {
      final since = at - pickup.start - RecapPickup.arrive;
      final leaves = pickup.drop - pickup.start - RecapPickup.arrive;
      _shows[i].paintStat(canvas, since, height, leaves, tone);
      _shows[i].paintOver(canvas, since, height, leaves, head: hold.x);
    }
  }

  /// Every item still to be picked up has its rays.
  void _paintRays(Canvas canvas, double at, double Function(double) screen,
      double height) {
    for (final pickup in journey.pickups) {
      final left = screen(pickup.x);
      if (left < -_itemSide || left > _w + _itemSide) continue;
      recapFindRays(canvas, stage, pickup.item,
          g: at - pickup.start - RecapPickup.grab,
          lies: recapResting(left, RecapStage.feet(height) + 2));
    }
  }

  static const double _itemSide = 60;

  /// How far over a bridge [camera] is, 0 to 1.
  double _onDeck(double camera) {
    for (final bridge in journey.bridges) {
      final u = (camera - bridge) / RecapJourney.bridgeLength;
      if (u > 0 && u < 1) return u;
    }
    return 0;
  }

  /// The bridge into the first land with [camera] short of where it begins.
  void paintEntry(Canvas canvas, double height, double camera) {
    for (final back in const [true, false]) {
      _scenery.bridge(
          canvas, RecapStage.feet(height), journey.entry - camera + _home, 0,
          back: back,
          length: RecapJourney.entryLength,
          torty: journey.startsAt);
    }
  }

  /// The water under it.
  void paintRiver(Canvas canvas, double height) =>
      _scenery.river(canvas, RecapDimens.screen(height), height);

  /// The sun, clouds and kites it opens on, for the walk into it.
  void paintArrivingSky(Canvas canvas, double height, double amount) {
    final first = journey.lands.first.season;
    _paintSky(
        canvas, height, first.theme, (s) => s == first ? amount : 0, 0,
        colours: false);
  }

  /// The sun and clouds keep to the very top, clear of the words.
  void _paintSky(Canvas canvas, double height, RecapTheme theme,
      double Function(RecapSeason) share, double camera,
      {bool colours = true, double kites = 1}) {
    if (colours) {
      canvas.drawRect(
          RecapDimens.screen(height),
          Paint()
            ..shader = ui.Gradient.linear(Offset.zero, Offset(0, height),
                theme.sky, RecapColors.skyStops));
    }
    stage.vector(canvas, 'open_sun', const Rect.fromLTWH(292, 56, 40, 40),
        share(RecapSeason.spring));
    const clouds = {
      RecapSeason.spring: ('open_cloud', Size(72, 25)),
      RecapSeason.monsoon: ('monsoon_cloud', Size(96, 33)),
      RecapSeason.autumn: ('autumn_cloud', Size(44, 16)),
    };
    for (final MapEntry(key: season, value: (art, size)) in clouds.entries) {
      final alpha = share(season);
      if (alpha <= 0) continue;
      final travel = stage.world.clock * 1.6 + camera * 0.04;
      for (final (x, y) in const [(20.0, 56.0), (240.0, 88.0)]) {
        final left =
            (x - travel + size.width) % (_w + size.width + 60) - size.width;
        final area = Offset(left, y) & size;
        if (!stage.blocked(area)) stage.vector(canvas, art, area, alpha);
      }
    }
    _scenery.kites(canvas, share(RecapSeason.spring) * kites);
  }

  /// The rain eases off for a moment as a missed contest is let go, 0 to 1.
  double _lull(double t) {
    for (final cue in _step.cues) {
      final stat = cue.beat.stat;
      if (stat == null || !stat.lulls) continue;
      final since = t - cue.at - stat.parts.last.at;
      return sin(pi * recapSpan(since, 0, 2.2));
    }
    return 0;
  }

  /// Rain and leaves. [cleared] keeps them out of the very top of the sky.
  void paintWeather(Canvas canvas, double height,
      {double cleared = 1, double eased = 0}) {
    final clear = 56 * cleared - 40 * (1 - cleared);
    final whole = RecapDimens.screen(height);
    canvas.saveLayer(whole, Paint());
    stage.weather(canvas, height, alpha: 1 - 0.8 * eased);
    canvas.drawRect(
        whole,
        Paint()
          ..blendMode = BlendMode.dstIn
          ..shader = ui.Gradient.linear(
              Offset(0, clear), Offset(0, clear + 40), const [
            RecapColors.clear,
            RecapColors.opaque,
          ]));
    canvas.restore();
  }

  RecapSet _label(String text, RecapRole role, Color colour) =>
      _labels['$text|${role.name}|$colour'] ??=
          RecapSet(text, role, colour: colour);

  /// The welcome boards beside the path, in front of the mist, about his
  /// height. The weather falls behind them.
  void _paintBoards(Canvas canvas, double height, double camera) {
    final feet = RecapStage.feet(height);
    final flat = Paint()..isAntiAlias = false;
    void box(double x, double y, double w, double h, Color colour) =>
        canvas.drawRect(Rect.fromLTWH(x.roundToDouble(), y, w, h),
            flat..color = colour);
    for (final land in journey.lands) {
      final stop = land.board;
      if (stop == null) continue;
      // Short of where an item lies, so the two never overlap.
      final x = 114 + stop - camera;
      if (x > _w || x < -136) continue;
      const width = 112.0, tall = 84.0;
      final top = feet - 120;
      box(x + 16, top + tall, 8, 120 - tall, RecapColors.post);
      box(x + width - 24, top + tall, 8, 120 - tall, RecapColors.post);
      box(x, top, width, tall, RecapColors.post);
      box(x + 4, top + 4, width - 8, tall - 8, RecapColors.lanternCream);
      final lines = [
        _label(RecapStrings.welcomeTo, RecapRole.cardText, RecapColors.post),
        for (final part in land.contest.name.split(' '))
          _label(part, RecapRole.itemName, RecapColors.post),
      ];
      const gap = RecapSpace.x8 * recapUnit;
      var y = top +
          (tall -
                  lines.fold<double>(
                      -gap, (all, l) => all + l.height * recapUnit + gap)) /
              2;
      for (final line in lines) {
        canvas.save();
        canvas.translate(x + width / 2, y);
        canvas.scale(recapUnit);
        line.paint(canvas, 0, 0);
        canvas.restore();
        y += line.height * recapUnit + gap;
      }
    }
  }

  /// One month at a time, rolling up like a calendar.
  void _paintMonths(
      Canvas canvas, double t, double height, double leaveAt) {
    final months = _step.months;
    final since = t - _step.monthsAt;
    if (months.isEmpty || since < 0) return;
    final gone = recapSpan(t - min(_step.monthsUntil, leaveAt), 0, 0.3);
    if (gone >= 1) return;
    const every = RecapTimings.monthEvery, roll = RecapTimings.monthRoll;
    final now = min(months.length - 1, since ~/ every);
    final p = Curves.easeInOutCubic
        .transform(recapSpan(since - now * every, 0, roll));
    final middle = height * _monthsAt;
    const window = 32.0;
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, middle - window / 2, _w, window));
    final ink = RecapTone.on(RecapTone.at(stage.world.theme.sky, _monthsAt))
        .text;
    void month(int i, double offset, double alpha) {
      final set = _label(months[i], RecapRole.lead, ink);
      canvas.saveLayer(
          null,
          Paint()
            ..color = RecapColors.opaque.withValues(alpha: alpha * (1 - gone)));
      canvas.translate(
          _w / 2 - _w / 2 * gone, middle - set.height * recapUnit / 2 + offset);
      canvas.scale(recapUnit);
      set.paint(canvas, 0, 0);
      canvas.restore();
    }

    if (now > 0 && p < 1) month(now - 1, -window * p, 1 - p);
    month(now, window * (1 - p), p);
    canvas.restore();
  }

  RecapPose _pose(double at, double shift) {
    final world = journey.camera(at) + journey.across(at) - _home + shift;
    if (shift != 0) return recapStride(world);
    if (journey.act(at) case final act?) return act.pose;
    final found = _finding(at);
    if (found case (final i, final s)) {
      final find = journey.pickups[i];
      final pose = RecapPickup.pose(find.item, s,
          noticed: find.noticed, reacts: find.reacts);
      if (pose != null) return pose;
    }
    return switch (journey.gait(at)) {
      RecapGait.walk => recapStride(world),
      RecapGait.run => recapStride(world, RecapDimens.sprintStride),
      _ => RecapPose.happy,
    };
  }

  /// A small squash as one face gives way to the next, 0 to 1.
  double _squash(double at, double shift) {
    const lasts = 0.14;
    bool face(RecapPose p) =>
        p.index < RecapPose.walk0.index || p.index > RecapPose.walk7.index;
    bool waving(RecapPose a, RecapPose b) =>
        {a, b}.containsAll(const [RecapPose.wave, RecapPose.happy]);
    final now = _pose(at, shift);
    if (!face(now)) return 0;
    for (var since = 0.02; since < lasts; since += 0.02) {
      final before = _pose(at - since, shift);
      if (before != now) {
        return waving(before, now) ? 0 : sin(pi * since / lasts);
      }
    }
    return 0;
  }

  void _paintTorty(Canvas canvas, double height, double at, RecapHoldPoint hold,
      double shift, double place, double drop, bool resting) {
    final found = _finding(at);
    final act = journey.act(at);
    var pose = _pose(at, shift);
    // Standing still at rest, not caught mid stride.
    if (act == null && resting && shift == 0 && _moving(at)) {
      pose = RecapPose.happy;
    }
    final squash = resting ? 0.0 : _squash(at, shift);
    // The head dips once and comes up.
    final nod = act != null && act.nod
        ? sin(pi * recapSpan(at, act.from, act.to))
        : 0.0;
    // Thrilled enough to bounce.
    final thrilled =
        pose == RecapPose.cheer ? 4 * sin(stage.world.clock * 7).abs() : 0.0;
    var (across, up, lean) = (0.0, 0.0, 0.0);
    if (found case (final i, final s)) {
      (across, up, lean) =
          RecapPlay.body(journey.pickups[i].item, s - RecapPickup.grab);
    }
    canvas.save();
    canvas.translate(hold.x + across, hold.feet - up);
    canvas.rotate(0.12 * nod + lean);
    canvas.scale(1 + 0.04 * squash, 1 - 0.07 * squash - 0.05 * nod);
    canvas.translate(-hold.x, -hold.feet);
    stage.torty(canvas, height, pose, lift: -drop + thrilled, shift: place);
    // The crown sits on his head, so it moves as he does.
    if (found case (final i, final s)
        when journey.pickups[i].item == RecapItem.queencrown &&
            s >= RecapPickup.arrive) {
      _shows[i].paintItem(canvas, s - RecapPickup.arrive,
          lies: _lies(journey.pickups[i], journey.camera(at), hold.feet),
          at: Offset(hold.x, RecapStage.feet(height) + drop - thrilled));
    }
    canvas.restore();
  }

  Offset _lies(RecapFind find, double camera, double feet) =>
      recapResting(find.x - camera + _home, feet + 2);

  /// Items lie on the path well before he reaches them, and stay where they
  /// are until he takes them.
  void _paintItems(Canvas canvas, double at, double camera, RecapHoldPoint hold,
      double height) {
    final feet = RecapStage.feet(height);
    for (final (i, find) in journey.pickups.indexed) {
      final since = at - find.start - RecapPickup.arrive;
      final lies = _lies(find, camera, feet);
      final waiting = at < find.start + RecapPickup.grab;
      if (waiting && (lies.dx > _w + _itemSide || lies.dx < -_itemSide)) {
        continue;
      }
      if (!waiting && find.item == RecapItem.queencrown) continue;
      _shows[i].paintItem(canvas, since,
          lies: lies, at: Offset(hold.x, hold.feet));
    }
  }

  void _disposeShows() {
    for (final show in _shows) {
      show.dispose();
    }
    _shows = const [];
    _textScale = 0;
  }

  void dispose() {
    for (final label in _labels.values) {
      label.dispose();
    }
    _labels.clear();
    _disposeShows();
  }
}
