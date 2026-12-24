import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/constants/recap_depth.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/constants/recap_text_styles.dart';
import 'package:koshiqa/recap/constants/recap_timings.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/art/recap_stage.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_keys.dart';
import 'package:koshiqa/recap/presentation/motion/recap_odometer.dart';
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_journey.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_pickup.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_reaction.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_scenery.dart';
import 'package:koshiqa/recap/presentation/world/recap_world.dart';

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
  static const double _home = RecapDimens.tortyLeft + 48;
  static const double _textWidth = _w - RecapDimens.margin * 2;
  static const double _textAt = 0.088;
  static const double _gap = 10;

  /// Text leaves faster than it came.
  static const double _exit = 0.22;

  /// How far back the camera goes over a bridge.
  static const double _wide = 0.56;
  double _previous = 0;
  double _textScale = 0;
  double _textHeight = 0;
  List<Object> _text = const [];

  String get label => [
        for (final line in _step.lines)
          '${line.prefix}${line.text}${line.suffix} ${line.later}'
              '${line.months.join(', ')}',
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
      if (before < pickup.grab && now >= pickup.grab) {
        keys.cue(RecapKey.o);
      }
      if (before < pickup.held && now >= pickup.held) keys.buzz();
    }
    _previous = time;
  }

  /// The camera stops once the screen is over.
  double get _end => _step.duration + RecapTimings.textLeave;

  void paint(Canvas canvas, double t, double height, double leaveAt,
      {required double shift,
      required double textScale,
      required bool resting,
      required double breath,
      double glide = 0,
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

    var drop = 0.0, over = 0.0, onBridge = 0.0;
    for (final bridge in journey.bridges) {
      final u = (camera - bridge) / RecapJourney.bridgeLength;
      if (u > 0 && u < 1) {
        drop = RecapScenery.drop(u);
        onBridge = sin(u * pi);
      }
      // Back from a little before the bridge to a little after it.
      final wide = (camera - bridge + 40) / (RecapJourney.bridgeLength + 80);
      if (wide > 0 && wide < 1) over = sin(wide * pi);
    }

    // Pulled back, the bridge's middle of the walk sits in mid-screen.
    final zoom = 1 - (1 - _wide) * over;
    final focus = _home + (_w / 2 - _home) * over;
    final view = Rect.fromLTRB(_home - focus / zoom, feet - feet / zoom,
        _home + (_w - focus) / zoom, feet + (height - feet) / zoom);

    if (sky) _paintSky(canvas, height, theme, share, camera);
    canvas.save();
    canvas.translate(focus, feet);
    canvas.scale(zoom);
    canvas.translate(-_home, -feet);
    // Both lands' shapes cross over as he does, the haze lying on the water.
    for (final (season, set) in const [
      (RecapSeason.spring, RecapLandSet.hyd),
      (RecapSeason.monsoon, RecapLandSet.assam),
      (RecapSeason.autumn, RecapLandSet.mp),
    ]) {
      final alpha = share(season);
      if (alpha > 0) {
        stage.depth
            .back(canvas, view, height, camera, set, theme,
                alpha: alpha, mistOver: false);
      }
    }
    _scenery.far(canvas, view, feet, camera, share);
    _scenery.middle(canvas, view, feet, camera, share);
    _scenery.signs(canvas, feet, camera);
    for (final (season, set) in const [
      (RecapSeason.spring, RecapLandSet.hyd),
      (RecapSeason.monsoon, RecapLandSet.assam),
      (RecapSeason.autumn, RecapLandSet.mp),
    ]) {
      final alpha = share(season);
      if (alpha > 0) {
        stage.depth
            .mist(canvas, view, height, camera, set, theme, alpha: alpha);
      }
    }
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
            back: back, fallen: i == 0 ? at - journey.halfway[i] : null);
      }
    }
    final hold = RecapHoldPoint(
        _home + shift + glide, RecapStage.headTop(height) + drop, feet + drop);
    final away = recapLeave(t - leaveAt);
    if (!walker) {
      canvas.restore();
      return;
    }
    canvas.save();
    // He sways for balance.
    canvas.translate(hold.x, hold.feet);
    canvas.rotate(sin(at * 9) * 0.07 * onBridge);
    canvas.translate(-hold.x, -hold.feet);
    // While it rests on a missed contest he carries on waiting.
    final waiting = resting && _step.waiting ? _waiting : null;
    _paintTorty(canvas, height, at, hold, shift + glide, shift,
        drop - breath, resting, waiting ?? journey.act(at));
    _paintMedals(canvas, at, hold);
    canvas.restore();
    _paintItems(canvas, at, camera, hold, away, screen);
    canvas.restore();

    paintWeather(canvas, height, textScale);
    _paintText(canvas, t, height, leaveAt, theme, textScale);
  }

  /// The sun, clouds and kites it opens on, for the walk into it.
  void paintArrivingSky(Canvas canvas, double height, double amount) {
    final first = journey.lands.first.season;
    _paintSky(canvas, height, first.theme,
        (s) => s == first ? amount : 0, 0,
        colours: false);
  }

  void _paintSky(Canvas canvas, double height, RecapTheme theme,
      double Function(RecapSeason) share, double camera,
      {bool colours = true}) {
    if (colours) canvas.drawRect(
        Rect.fromLTWH(0, 0, _w, height),
        Paint()
          ..shader = ui.Gradient.linear(
              Offset.zero, Offset(0, height), theme.sky, RecapColors.skyStops));
    stage.vector(canvas, 'open_sun', const Rect.fromLTWH(274, 40, 52, 52),
        share(RecapSeason.spring));
    const clouds = {
      RecapSeason.spring: ('open_cloud', Size(96, 33)),
      RecapSeason.monsoon: ('monsoon_cloud', Size(96, 33)),
      RecapSeason.autumn: ('autumn_cloud', Size(44, 16)),
    };
    for (final MapEntry(key: season, value: (art, size)) in clouds.entries) {
      final alpha = share(season);
      if (alpha <= 0) continue;
      final travel = stage.world.clock * 1.6 + camera * 0.04;
      for (final (x, y) in const [(20.0, 14.0), (240.0, 46.0)]) {
        final left =
            (x - travel + size.width) % (_w + size.width + 60) - size.width;
        stage.vector(canvas, art, Offset(left, y) & size, alpha);
      }
    }
    _scenery.kites(canvas, share(RecapSeason.spring));
  }

  /// Rain and leaves, kept out of the sky the words stand in.
  void paintWeather(Canvas canvas, double height, double textScale,
      {double cleared = 1}) {
    _prepare(textScale);
    final clear = (height * _textAt + _textHeight) * cleared - 40 * (1 - cleared);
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

  /// The latest pickup to have begun, with the seconds since.
  (RecapPickup, double)? _finding(double at) {
    for (final pickup in journey.pickups.reversed) {
      final s = at - pickup.start;
      if (s >= 0) return (pickup, s);
    }
    return null;
  }

  /// Turn and turn about: a look round, then a sip.
  RecapAct get _waiting {
    final beat = stage.world.clock % 3;
    if (beat < 1) {
      return const RecapAct(0, 0, RecapPose.thinking, leaf: true);
    }
    if (beat < 1.6) {
      return const RecapAct(0, 0, RecapPose.side, flip: true, leaf: true);
    }
    return const RecapAct(0, 0, RecapPose.proud, cup: true, leaf: true);
  }

  RecapPose _pose(double at, double shift) {
    RecapPose walking(double distance, double stride) => RecapPose
        .values[RecapPose.walk0.index + (distance.abs() ~/ stride) % 8];
    if (shift != 0) return walking(shift, RecapDimens.stride);
    if (journey.act(at) case final act?) return act.pose;
    final found = _finding(at);
    // Celebrating, until his screen is over.
    if (found case (final pickup, final s)
        when s >= pickup.held && journey.gait(at) == RecapGait.stand) {
      return pickup.celebration.pose(s - pickup.held);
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
      double offset, double shift, double drop, bool resting, RecapAct? act) {
    final found = _finding(at);
    final bend = found == null ? 0.0 : found.$1.bending(found.$2);
    // The rocket pulls him up onto his toes before it goes.
    final tug = found != null && found.$1.reaction.tug
        ? sin(pi * recapSpan(found.$2, found.$1.held, found.$1.held + 0.5))
        : 0.0;
    var pose = act?.pose ?? _pose(at, shift);
    // Standing still at rest, not caught mid stride.
    if (act == null && resting && shift == 0 && _moving(at)) {
      pose = RecapPose.happy;
    }
    final squash = resting ? 0.0 : _squash(at, shift);
    final bob =
        act != null && _moving(at) && (at * 8).floor().isOdd ? 2.0 : 0.0;
    canvas.save();
    canvas.translate(hold.x, hold.feet);
    canvas.rotate(0.22 * bend + (act?.lean ?? 0) + (act?.tilt ?? 0));
    canvas.scale(
        (act?.flip ?? false ? -1 : 1) *
            (1 + 0.06 * bend + 0.04 * squash - 0.03 * tug),
        1 - 0.2 * bend - 0.07 * squash + 0.07 * tug);
    canvas.translate(-hold.x, -hold.feet);
    stage.torty(canvas, height, pose,
        lift: -drop + bob + 6 * tug, shift: offset);
    canvas.restore();
    if (act != null) _paintHeld(canvas, hold, act);
  }

  /// Each falls from above his head and settles on his chest.
  void _paintMedals(Canvas canvas, double at, RecapHoldPoint hold) {
    final paint = Paint()..isAntiAlias = false;
    for (final (i, landed) in journey.medals.indexed) {
      final p = Curves.easeIn.transform(recapSpan(at, landed - 0.5, landed));
      if (p <= 0) continue;
      final x = hold.x + (i.isEven ? -11 : 11);
      final y = hold.head + 66 + (i ~/ 2) * 10 - (1 - p) * 120;
      void box(double dx, double dy, double w, double h, Color colour) =>
          canvas.drawRect(
              Rect.fromLTWH(
                  (x + dx).roundToDouble(), (y + dy).roundToDouble(), w, h),
              paint..color = colour);
      // The ribbon runs up to either side of his neck.
      for (var k = 0; k < 4; k++) {
        box(-4.0 - k * 2, -4.0 - k * 4, 4, 4, RecapColors.kiteRed);
        box(k * 2.0, -4.0 - k * 4, 4, 4, RecapColors.kiteBlue);
      }
      box(-6, 0, 12, 12, RecapColors.plank);
      box(-4, -2, 8, 16, RecapColors.plank);
      box(-4, 0, 8, 12, RecapColors.kiteGold);
      box(-2, 2, 4, 4, RecapColors.lanternCream);
    }
  }

  /// The leaf over his head and the cup at his mouth.
  void _paintHeld(Canvas canvas, RecapHoldPoint hold, RecapAct act) {
    final paint = Paint()..isAntiAlias = false;
    void box(double x, double y, double w, double h, Color colour) =>
        canvas.drawRect(
            Rect.fromLTWH((hold.x + x).roundToDouble(),
                (hold.head + y).roundToDouble(), w, h),
            paint..color = colour);
    if (act.leaf) {
      box(34, 0, 4, 66, RecapColors.teaDark);
      const half = [16.0, 32.0, 44.0, 48.0, 40.0];
      for (var row = 0; row < half.length; row++) {
        box(-half[row] + 4, -22.0 + row * 5, half[row] * 2, 5,
            row < 2 ? RecapColors.teaLight : RecapColors.teaDark);
      }
      box(-40, -9, 80, 2, RecapColors.wetLip);
    }
    if (act.cup) {
      box(-8, 40, 16, 12, RecapColors.lanternCream);
      box(8, 42, 4, 6, RecapColors.lanternCream);
      box(-8, 40, 16, 3, RecapColors.plankShade);
      final rise = (stage.world.clock * 1.4) % 1;
      box(-2 + sin(rise * 6) * 3, 36 - rise * 16, 4, 4,
          RecapColors.opaque.withValues(alpha: 1 - rise));
    }
  }

  void _paintItems(Canvas canvas, double at, double camera, RecapHoldPoint hold,
      double away, double Function(double) screen) {
    for (final pickup in journey.pickups) {
      final s = at - pickup.start;
      final left = screen(pickup.x);
      if (s < pickup.held) {
        if (left > _w + RecapPickup.size) continue;
        pickup.paintWaiting(
            canvas, stage, hold, left, max(0, s), stage.world.clock);
        continue;
      }
      // Its own screen, or a crown he goes on wearing.
      final own = _step.start == pickup.start;
      if (own || pickup == journey.pickups.last) {
        pickup.celebration.paint(
            canvas, stage, pickup.item, hold, s - pickup.held, own ? away : 1);
      }
    }
  }

  RecapWords _words(String text, TextStyle style, double textScale) =>
      RecapWords(text, style,
          maxWidth: _textWidth, textScale: textScale, maxLines: 3);

  void _prepare(double textScale) {
    if (_textScale == textScale) return;
    _disposeText();
    _textScale = textScale;
    _textHeight = 0;
    _text = [
      for (final line in _step.lines)
        switch (line.style) {
          RecapStyle.small || RecapStyle.big => [
              for (final text in [
                line.text,
                if (line.later.isNotEmpty) line.later
              ])
                _words(
                    text,
                    line.style == RecapStyle.big
                        ? RecapTextStyles.statement
                        : RecapTextStyles.caption,
                    textScale),
            ],
          RecapStyle.number => RecapOdometer(
              line.text, RecapTextStyles.number.copyWith(fontSize: 176),
              maxWidth: line.swap == null ? 240 : 210,
              prefix: line.prefix,
              suffix: line.suffix),
          RecapStyle.months => [
              for (final month in line.months)
                _words(month, RecapTextStyles.statement, textScale),
            ],
        },
    ];
    for (final item in _text) {
      _textHeight += switch (item) {
        RecapOdometer number =>
          number.height * RecapDimens.headerBody + _gap * 2,
        List<RecapWords> words => words.map((w) => w.height).reduce(max) + _gap,
        _ => 0,
      };
    }
  }

  /// Words rise from behind a mask in the open sky, and leave upward.
  void _paintText(Canvas canvas, double t, double height, double leaveAt,
      RecapTheme theme, double textScale) {
    _prepare(textScale);
    // A finished beat stays until a tap sends it off.
    final gone = t - min(_step.textUntil, leaveAt);
    final leave = Curves.easeIn.transform(recapSpan(gone, 0, _exit));
    if (leave >= 1) return;
    final colours = RecapTheme(
      sky: theme.sky,
      ink: theme.ink,
      lip: theme.lip,
      label: theme.label,
      dialog: theme.dialog,
      header: theme.ink,
      headerDepth: theme.lip,
      headerShine: theme.ink,
    );
    const centre = _w / 2;
    var y = height * _textAt - leave * 48;
    for (var i = 0; i < _text.length; i++) {
      final line = _step.lines[i];
      switch (_text[i]) {
        case RecapOdometer number:
          final enter = recapEnter(t, line.at);
          final body = number.height * RecapDimens.headerBody;
          final climbed = line.swap == null
              ? 0.0
              : Curves.easeInOut.transform(recapSpan(
                  t, line.swap!, line.swap! + RecapTimings.slowCount));
          final counted = Curves.easeOutCubic.transform(
              recapSpan(t, line.at, line.at + RecapTimings.slowCount));
          final target = double.tryParse(line.text) ?? 0;
          final from = line.from?.toDouble();
          final value = line.ticks.isNotEmpty
              ? line.ticks.where((tick) => t >= tick).length *
                  target /
                  line.ticks.length
              : from != null
                  ? (from * counted + (target - from) * climbed)
                  : (line.count ? target * counted : null);
          final grow = 1 + 0.12 * climbed;
          canvas.save();
          canvas.translate(centre, y + body / 2);
          canvas.scale(grow);
          canvas.translate(-centre, -(y + body / 2));
          number.paint(canvas,
              centre: centre,
              top:
                  y - number.height * RecapDimens.headerLead + (1 - enter) * 16,
              theme: colours,
              value: value?.floorToDouble(),
              opacity: enter * (1 - leave));
          canvas.restore();
          y += body + _gap * 2;
        case List<RecapWords> words when line.style == RecapStyle.months:
          _paintMonth(canvas, t, line, words, y, theme, leave);
          y += words.first.height + _gap;
        case List<RecapWords> words:
          final swapped = line.swap != null && t >= line.swap!;
          final alpha = line.style == RecapStyle.small ? 0.85 : 1.0;
          words[swapped ? words.length - 1 : 0].paint(canvas, t,
              left: centre,
              top: y,
              at: swapped ? line.swap! : line.at,
              color: theme.ink,
              opacity: alpha * (1 - leave),
              masked: true);
          y += words.map((w) => w.height).reduce(max) + _gap;
      }
    }
  }

  /// One month at a time, each flipping over the last like a calendar.
  void _paintMonth(Canvas canvas, double t, RecapContestLine line,
      List<RecapWords> months, double top, RecapTheme theme, double leave) {
    final since = t - line.at;
    if (since < 0) return;
    const every = RecapTimings.monthEvery, flip = RecapContestLine.flip;
    final now = min(months.length - 1, since ~/ every);
    final p = recapSpan(since - now * every, 0, flip);
    // The old one folds away, then the new one unfolds.
    final showing = p < 0.5 && now > 0 ? now - 1 : now;
    final open = now == 0 ? p : (p < 0.5 ? 1 - p * 2 : p * 2 - 1);
    final month = months[showing];
    final middle = top + month.lineHeight / 2;
    canvas.save();
    canvas.translate(0, middle);
    canvas.scale(1, max(0.02, open));
    canvas.translate(0, -middle);
    month.paint(canvas, t,
        left: _w / 2,
        top: top,
        at: -1,
        color: theme.ink,
        opacity: 1 - leave,
        whole: true);
    canvas.restore();
  }

  void _disposeText() {
    for (final item in _text) {
      switch (item) {
        case RecapOdometer number:
          number.dispose();
        case List<RecapWords> words:
          for (final word in words) {
            word.dispose();
          }
      }
    }
    _text = const [];
    _textScale = 0;
  }

  void dispose() {
    _disposeText();
    _scenery.dispose();
  }
}
