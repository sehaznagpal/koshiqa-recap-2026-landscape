import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/animation.dart';
import 'package:flutter/foundation.dart' show VoidCallback;
import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/constants/recap_depth.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/constants/recap_text_styles.dart';
import 'package:koshiqa/recap/constants/recap_timings.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/art/recap_depth_scene.dart';
import 'package:koshiqa/recap/presentation/art/recap_stage.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_keys.dart';
import 'package:koshiqa/recap/presentation/motion/recap_text_image.dart';
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_item_card.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_journey.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_pickup.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_reaction.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_scenery.dart';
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
  static const double _home = _w / 2;

  /// Where the calendar and the medals stand.
  static const double _monthsAt = 0.2;
  static const double _medalsAt = 0.29;
  double _previous = 0;
  final Map<String, RecapTextImage> _labels = {};
  late final List<RecapItemCard> _cards = [
    for (final pickup in journey.pickups) RecapItemCard(pickup.card, stage),
  ];

  String get label => [
        ..._step.months,
        ..._step.medals,
        for (final pickup in journey.pickups)
          if (pickup.start >= _step.start &&
              pickup.start < _step.start + _step.duration)
            pickup.card.label,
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
        falling: falling,
        targetSpeed: !resting && _moving(at) ? RecapTimings.walkSpeed : 0,
        ground: RecapLandSet.hyd,
        blend: blend);
    stage.world.dawn = null;
    if (time < _previous) _previous = time;
    for (final pickup in journey.pickups) {
      final now = at - pickup.start, before = now - (time - _previous);
      if (before < RecapPickup.grab && now >= RecapPickup.grab) {
        keys.cue(RecapKey.o);
      }
      if (before < RecapPickup.held && now >= RecapPickup.held) keys.buzz();
    }
    _previous = time;
  }

  /// The camera stops once the screen is over.
  double get _end => _step.duration + RecapTimings.textLeave;

  /// The pickup in hand, with the seconds since he noticed it.
  (int, double)? _finding(double at) {
    for (var i = journey.pickups.length - 1; i >= 0; i--) {
      final s = at - journey.pickups[i].start;
      if (s >= 0) {
        return at < journey.pickups[i].drop + RecapCard.fall ? (i, s) : null;
      }
    }
    return null;
  }

  /// How soft the world behind a card is, 0 to 1.
  double _blur(double at) {
    final found = _finding(at);
    if (found == null) return 0;
    final (i, s) = found;
    final drop = journey.pickups[i].drop;
    return Curves.easeInOut.transform(
            recapSpan(s, RecapPickup.opens, RecapPickup.opens + 0.6)) -
        Curves.easeInOut.transform(recapSpan(at, drop, drop + RecapCard.fall));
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
    final view = Rect.fromLTWH(0, 0, _w, height);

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
    RecapLandSet set(RecapSeason season) => switch (season) {
          RecapSeason.monsoon => RecapLandSet.assam,
          RecapSeason.autumn => RecapLandSet.mp,
          _ => RecapLandSet.hyd,
        };

    final soft = walker ? _blur(at) : 0.0;
    if (soft > 0.01) {
      canvas.saveLayer(
          view,
          Paint()
            ..imageFilter = ui.ImageFilter.blur(
                sigmaX: 5 * soft, sigmaY: 5 * soft, tileMode: TileMode.clamp));
    }
    if (sky) _paintSky(canvas, height, theme, share, camera);
    for (final (i, slide) in lands) {
      final season = journey.lands[i].season;
      stage.depth.back(canvas, view, height, camera, set(season), theme,
          mistOver: false, slide: slide);
    }
    _scenery.far(canvas, view, feet, camera, share);
    _scenery.middle(canvas, view, feet, camera, share);
    for (final (i, slide) in lands) {
      final season = journey.lands[i].season;
      stage.depth.mist(canvas, view, height, camera, set(season), theme,
          slide: slide);
    }
    _scenery.river(canvas, view, height);
    // The gap he leapt: soft clouds below the first ledge.
    final ledge = screen(journey.lands.first.from);
    if (sky && ledge > 0) _scenery.clouds(canvas, -400, ledge, height);
    if (journey.bridges.isNotEmpty) {
      _scenery.boat(canvas, screen(journey.bridges.first), height);
    }
    for (final land in journey.lands) {
      _scenery.ground(canvas, view, feet, camera, land, height);
    }
    for (final back in const [true, false]) {
      for (final (i, bridge) in journey.bridges.indexed) {
        _scenery.bridge(canvas, feet, screen(bridge), i, back: back);
      }
    }
    if (sky) paintWeather(canvas, height);
    _paintBoards(canvas, height, camera);
    if (soft > 0.01) canvas.restore();

    if (!walker) return;
    final drop = onBridge == 0
        ? 0.0
        : RecapScenery.drop(_onDeck(camera));
    final hold = RecapHoldPoint(
        _home + shift, RecapStage.headTop(height) + drop, feet + drop);
    // A skipping step or two of excitement over the water.
    final hop = onBridge > 0 && _moving(at) ? 4 * sin(at * 9).abs() : 0.0;
    _paintTorty(canvas, height, at, hold, shift, drop - breath - hop, resting);
    _paintItems(canvas, at, camera, hold, screen, height);
    if (t < leaveAt + RecapTimings.textLeave) {
      _paintMonths(canvas, t, height, leaveAt, theme);
      _paintMedals(canvas, t, height, leaveAt, theme);
    }
    words?.call();
    for (final (i, pickup) in journey.pickups.indexed) {
      final s = at - pickup.start;
      if (s < RecapPickup.opens) continue;
      _cards[i].paint(canvas, height,
          s: s - RecapPickup.opens,
          fallen: at - pickup.drop,
          from: hold.overhead,
          shell: Offset(hold.x - 12, hold.head + RecapDimens.shellDepth));
    }
  }

  /// How far over a bridge [camera] is, 0 to 1.
  double _onDeck(double camera) {
    for (final bridge in journey.bridges) {
      final u = (camera - bridge) / RecapJourney.bridgeLength;
      if (u > 0 && u < 1) return u;
    }
    return 0;
  }

  /// The clouds in the gap, while he is crossing it.
  void paintGap(Canvas canvas, double left, double right, double height) =>
      _scenery.clouds(canvas, left, right, height);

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
      {bool colours = true}) {
    if (colours) {
      canvas.drawRect(
          Rect.fromLTWH(0, 0, _w, height),
          Paint()
            ..shader = ui.Gradient.linear(Offset.zero, Offset(0, height),
                theme.sky, RecapColors.skyStops));
    }
    stage.vector(canvas, 'open_sun', const Rect.fromLTWH(292, 10, 40, 40),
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
      for (final (x, y) in const [(20.0, 8.0), (240.0, 28.0)]) {
        final left =
            (x - travel + size.width) % (_w + size.width + 60) - size.width;
        stage.vector(canvas, art, Offset(left, y) & size, alpha);
      }
    }
    _scenery.kites(canvas, share(RecapSeason.spring));
  }

  /// Rain and leaves. [cleared] keeps them out of the very top of the sky.
  void paintWeather(Canvas canvas, double height, {double cleared = 1}) {
    final clear = 56 * cleared - 40 * (1 - cleared);
    final whole = Rect.fromLTWH(0, 0, _w, height);
    canvas.saveLayer(whole, Paint());
    stage.weather(canvas, height);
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

  RecapTextImage _label(String text, double size, FontWeight weight) =>
      _labels['$text|$size'] ??=
          RecapTextImage(text, RecapTextStyles.card(size, weight));

  /// The welcome boards beside the path, in front of the mist, about his
  /// height. The weather falls only thinly over them.
  void _paintBoards(Canvas canvas, double height, double camera) {
    final feet = RecapStage.feet(height);
    final flat = Paint()..isAntiAlias = false;
    void box(double x, double y, double w, double h, Color colour) =>
        canvas.drawRect(Rect.fromLTWH(x.roundToDouble(), y, w, h),
            flat..color = colour);
    for (final land in journey.lands) {
      final stop = land.board;
      if (stop == null) continue;
      final x = 8 + stop - camera;
      if (x > _w || x < -120) continue;
      const width = 112.0, tall = 84.0;
      final top = feet - 120;
      box(x + 16, top + tall, 8, 120 - tall, RecapColors.post);
      box(x + width - 24, top + tall, 8, 120 - tall, RecapColors.post);
      box(x, top, width, tall, RecapColors.post);
      box(x + 4, top + 4, width - 8, tall - 8, RecapColors.lanternCream);
      final lines = [
        _label('Welcome to', 14, FontWeight.w500),
        for (final part in land.contest.name.split(' '))
          _label(part, 19, FontWeight.w700),
      ];
      var y = top +
          (tall - lines.fold<double>(0, (all, l) => all + l.height - 3)) / 2;
      for (final line in lines) {
        line.paint(canvas, Offset(x + (width - line.width) / 2, y),
            RecapColors.post);
        y += line.height - 3;
      }
      final board = Rect.fromLTWH(x, top, width, tall);
      canvas.save();
      canvas.clipRect(board);
      canvas.saveLayer(
          board, Paint()..color = RecapColors.opaque.withValues(alpha: 0.2));
      stage.weather(canvas, height);
      canvas.restore();
      canvas.restore();
    }
  }

  /// One month at a time, rolling up like a calendar.
  void _paintMonths(Canvas canvas, double t, double height, double leaveAt,
      RecapTheme theme) {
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
    const window = 64.0;
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, middle - window / 2, _w, window));
    void month(int i, double offset, double alpha) {
      final image = _label(months[i], 44, FontWeight.w700);
      image.paint(
          canvas,
          Offset((_w - image.width) / 2, middle - image.height / 2 + offset),
          theme.ink,
          alpha * (1 - gone));
    }

    if (now > 0 && p < 1) month(now - 1, -window * p, 1 - p);
    month(now, window * (1 - p), p);
    canvas.restore();
  }

  /// Two large medals swinging in side by side, centred as a pair.
  void _paintMedals(Canvas canvas, double t, double height, double leaveAt,
      RecapTheme theme) {
    final places = _step.medals;
    if (places.isEmpty) return;
    final leave = recapLeave(t - min(_step.rest, leaveAt));
    if (leave >= 1) return;
    final paint = Paint()..isAntiAlias = false;
    final pivot = height * _medalsAt - 84;
    for (var i = 0; i < places.length; i++) {
      final s = t - _step.medalsAt - i * 0.35;
      if (s < 0) continue;
      final x = _w / 2 + (places.length == 1 ? 0 : (i == 0 ? -76.0 : 76.0));
      final alpha = recapSpan(s, 0, 0.25) * (1 - leave);
      void box(double dx, double dy, double w, double h, Color colour) =>
          canvas.drawRect(Rect.fromLTWH(dx, dy, w, h),
              paint..color = colour.withValues(alpha: alpha));
      canvas.save();
      canvas.translate(x, pivot);
      canvas.rotate((i == 0 ? 1 : -1) * 0.9 * exp(-s * 2.2) * cos(s * 7));
      // Ribbon.
      for (var k = 0; k < 9; k++) {
        box(-28.0 + k * 2.5, k * 8.0, 14, 8, RecapColors.kiteRed);
        box(14.0 - k * 2.5, k * 8.0, 14, 8, RecapColors.kiteBlue);
      }
      // A round gold face, built in steps.
      const rows = [20.0, 32.0, 40.0, 44.0, 44.0, 40.0, 32.0, 20.0];
      for (var row = 0; row < rows.length; row++) {
        box(-rows[row], 66.0 + row * 11, rows[row] * 2, 11,
            RecapColors.plank);
        box(-rows[row] + 7, 66.0 + row * 11, rows[row] * 2 - 14, 11,
            RecapColors.kiteGold);
      }
      box(-12, 98, 24, 24, RecapColors.lanternCream);
      canvas.restore();
      final label = _label(places[i], 16, FontWeight.w700);
      label.paint(canvas, Offset(x - label.width / 2, pivot + 164), theme.ink,
          alpha);
    }
  }

  RecapPose _pose(double at, double shift) {
    RecapPose walking(double distance, double stride) => RecapPose
        .values[RecapPose.walk0.index + (distance.abs() ~/ stride) % 8];
    if (shift != 0) return walking(shift, RecapDimens.stride);
    if (journey.act(at) case final act?) return act.pose;
    final found = _finding(at);
    if (found case (final i, final s)) {
      if (journey.pickups[i].pose(s) case final pose?) return pose;
    }
    final gait = journey.gait(at);
    if (gait == RecapGait.walk) {
      return walking(journey.camera(at), RecapDimens.stride);
    }
    if (gait == RecapGait.run) {
      return walking(journey.camera(at), RecapDimens.sprintStride);
    }
    return RecapPose.happy;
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
      double shift, double drop, bool resting) {
    final found = _finding(at);
    final bend =
        found == null ? 0.0 : journey.pickups[found.$1].bending(found.$2);
    final act = journey.act(at);
    var pose = _pose(at, shift);
    // Standing still at rest, not caught mid stride.
    if (act == null && resting && shift == 0 && _moving(at)) {
      pose = RecapPose.happy;
    }
    final squash = resting ? 0.0 : _squash(at, shift);
    // Shoulders up, a tilt of the head, and down again.
    final shrug = act != null && act.shrug
        ? sin(pi * recapSpan(at, act.from, act.to))
        : 0.0;
    // Thrilled enough to bounce.
    final thrilled =
        pose == RecapPose.cheer ? 4 * sin(stage.world.clock * 7).abs() : 0.0;
    canvas.save();
    canvas.translate(hold.x, hold.feet);
    canvas.rotate(0.22 * bend + 0.07 * shrug);
    canvas.scale(1 + 0.06 * bend + 0.04 * squash + 0.05 * shrug,
        1 - 0.2 * bend - 0.07 * squash - 0.08 * shrug);
    canvas.translate(-hold.x, -hold.feet);
    stage.torty(canvas, height, pose, lift: -drop + thrilled, shift: shift);
    canvas.restore();
    if (act != null && act.leaf) _paintLeaf(canvas, hold);
  }

  /// The leaf he holds over his head.
  void _paintLeaf(Canvas canvas, RecapHoldPoint hold) {
    final paint = Paint()..isAntiAlias = false;
    void box(double x, double y, double w, double h, Color colour) =>
        canvas.drawRect(
            Rect.fromLTWH((hold.x + x).roundToDouble(),
                (hold.head + y).roundToDouble(), w, h),
            paint..color = colour);
    box(34, 0, 4, 66, RecapColors.teaDark);
    const half = [16.0, 32.0, 44.0, 48.0, 40.0];
    for (var row = 0; row < half.length; row++) {
      box(-half[row] + 4, -22.0 + row * 5, half[row] * 2, 5,
          row < 2 ? RecapColors.teaLight : RecapColors.teaDark);
    }
    box(-40, -9, 80, 2, RecapColors.wetLip);
  }

  /// Items lie on the path well before he reaches them.
  void _paintItems(Canvas canvas, double at, double camera, RecapHoldPoint hold,
      double Function(double) screen, double height) {
    for (final pickup in journey.pickups) {
      final s = at - pickup.start;
      final left = screen(pickup.x);
      if (s < 0 && (left > _w + RecapPickup.size || left < -RecapPickup.size)) {
        continue;
      }
      pickup.paint(canvas, stage, s, left,
          x: hold.x, head: hold.head, feet: RecapStage.feet(height));
    }
  }

  void dispose() {
    for (final label in _labels.values) {
      label.dispose();
    }
    _labels.clear();
    for (final card in _cards) {
      card.dispose();
    }
  }
}
