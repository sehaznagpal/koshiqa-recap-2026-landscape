import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/constants/recap_strings.dart';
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
  static const double _textAt = 0.15;
  static const double _gap = 10;

  /// Text leaves faster than it came.
  static const double _exit = 0.22;

  /// How far back the camera goes over a bridge.
  static const double _wide = 0.56;
  double _previous = 0;
  double _textScale = 0;
  List<Object> _text = const [];

  String get label => [
        for (final line in _step.lines)
          '${line.prefix}${line.text}${line.suffix} ${line.other}'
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

  /// How far the camera has pulled back to show everything, 0 to 1.
  double _overview(double t) {
    double eased(double p) => Curves.easeInOut.transform(p);
    if (_step.overview) return eased(recapSpan(t, 0, 0.9));
    if (index > 0 && journey.steps[index - 1].overview) {
      return 1 - eased(recapSpan(t, 0, 0.7));
    }
    return 0;
  }

  void paint(Canvas canvas, double t, double height, double leaveAt,
      {required double shift,
      required double textScale,
      required bool resting,
      required double breath}) {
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
    final overview = _overview(t);

    // Pulled back, the bridge's middle of the walk sits in mid-screen.
    final zoom = 1 - (1 - _wide) * over - 0.3 * overview;
    final focus = _home + (_w / 2 - _home) * over;
    final view = Rect.fromLTRB(_home - focus / zoom, feet - feet / zoom,
        _home + (_w - focus) / zoom, feet + (height - feet) / zoom);

    _paintSky(canvas, height, theme, share, camera);
    canvas.save();
    canvas.translate(focus, feet);
    canvas.scale(zoom);
    canvas.translate(-_home, -feet);
    _scenery.far(canvas, view, feet, camera, share);
    _scenery.middle(canvas, view, feet, camera, share);
    _scenery.river(canvas, view, height);
    if (journey.bridges.isNotEmpty) {
      _scenery.boat(canvas, screen(journey.bridges.first), height);
    }
    for (final land in journey.lands) {
      _scenery.ground(canvas, view, feet, camera, land);
    }
    for (final back in const [true, false]) {
      for (final (i, bridge) in journey.bridges.indexed) {
        _scenery.bridge(canvas, feet, screen(bridge), i,
            back: back, fallen: i == 0 ? at - journey.halfway[i] : null);
      }
    }
    final hold = RecapHoldPoint(
        _home + shift, RecapStage.headTop(height) + drop, feet + drop);
    final away = recapLeave(t - leaveAt);
    canvas.save();
    // He sways for balance.
    canvas.translate(hold.x, hold.feet);
    canvas.rotate(sin(at * 9) * 0.07 * onBridge);
    canvas.translate(-hold.x, -hold.feet);
    // While it rests on a missed contest he carries on waiting.
    final waiting = resting && _step.waiting ? _waiting : null;
    _paintTorty(canvas, height, at, hold, shift, drop - breath, resting,
        waiting ?? journey.act(at));
    canvas.restore();
    _paintItems(canvas, at, camera, hold, away, screen);
    canvas.restore();

    stage.weather(canvas, height);
    if (overview > 0) _paintOverview(canvas, height, theme, overview);
    _paintText(canvas, t, height, leaveAt, theme, textScale);
  }

  void _paintSky(Canvas canvas, double height, RecapTheme theme,
      double Function(RecapSeason) share, double camera) {
    canvas.drawRect(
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
      for (final (x, y) in const [(20.0, 44.0), (240.0, 76.0)]) {
        final left =
            (x - travel + size.width) % (_w + size.width + 60) - size.width;
        stage.vector(canvas, art, Offset(left, y) & size, alpha);
      }
    }
    _scenery.kites(canvas, share(RecapSeason.spring));
  }

  /// Every land and bridge in one view, a missed one faded.
  void _paintOverview(
      Canvas canvas, double height, RecapTheme theme, double shown) {
    final whole = Rect.fromLTWH(0, 0, _w, height);
    canvas.saveLayer(
        whole, Paint()..color = RecapColors.opaque.withValues(alpha: shown));
    canvas.drawRect(
        whole,
        Paint()
          ..shader = ui.Gradient.linear(
              Offset.zero, Offset(0, height), theme.sky, RecapColors.skyStops));
    final paint = Paint()..isAntiAlias = false;
    void box(Rect rect, Color colour) =>
        canvas.drawRect(rect, paint..color = colour);

    final count = journey.lands.length;
    const gap = 26.0;
    final wide = (_w - 24 - gap * (count - 1)) / count;
    final top = height - 150;
    box(Rect.fromLTWH(0, top + 44, _w, height - top), RecapColors.riverDeep);
    for (final (i, land) in journey.lands.indexed) {
      final left = 12 + i * (wide + gap);
      final (art, size, base, lip) = switch (land.season) {
        RecapSeason.monsoon => (
            'land_stilthouse',
            const Size(136, 128),
            RecapColors.wetGround,
            RecapColors.wetLip
          ),
        RecapSeason.autumn => (
            'land_fort',
            const Size(240, 144),
            RecapColors.ochreGround,
            RecapColors.ochreLip
          ),
        _ => (
            'land_charminar',
            const Size(160, 192),
            RecapColors.sandGround,
            RecapColors.sandLip
          ),
      };
      final missed = !land.contest.joined;
      canvas.saveLayer(
          null,
          Paint()
            ..color = RecapColors.opaque.withValues(alpha: missed ? 0.45 : 1));
      final fit = min(wide / size.width, 130 / size.height);
      stage.vector(
          canvas,
          art,
          Rect.fromLTWH(left + (wide - size.width * fit) / 2,
              top - size.height * fit, size.width * fit, size.height * fit));
      box(Rect.fromLTWH(left, top, wide, 60), base);
      box(Rect.fromLTWH(left, top, wide, 6), lip);
      canvas.restore();
      if (i < count - 1) {
        for (var x = 0.0; x < gap; x += 6) {
          final sag = 6 * sin(x / gap * pi);
          box(Rect.fromLTWH(left + wide + x, top + sag, 4, 6),
              RecapColors.plank);
          box(Rect.fromLTWH(left + wide + x, top - 14 + sag, 6, 3),
              RecapColors.bridgeRope);
        }
      }
    }
    stage.image(
        canvas,
        stage.art.torty[RecapPose.cheer.index],
        Rect.fromLTWH(
            12 + (count - 1) * (wide + gap) + wide / 2 - 20, top - 46, 40, 50));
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
      double shift, double drop, bool resting, RecapAct? act) {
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
        lift: -drop + bob + 6 * tug, shift: shift);
    canvas.restore();
    if (act != null) _paintHeld(canvas, hold, act);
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

  RecapWords _words(String text, TextStyle style, double textScale,
          [double width = _textWidth]) =>
      RecapWords(text, style,
          maxWidth: width, textScale: textScale, maxLines: 3);

  void _prepare(double textScale) {
    if (_textScale == textScale) return;
    dispose();
    _textScale = textScale;
    RecapOdometer number(
            RecapContestLine line, String text, double size, double width) =>
        RecapOdometer(text, RecapTextStyles.number.copyWith(fontSize: size),
            maxWidth: width, prefix: line.prefix, suffix: line.suffix);
    _text = [
      for (final line in _step.lines)
        switch (line.style) {
          RecapStyle.small =>
            _words(line.text, RecapTextStyles.caption, textScale),
          RecapStyle.big =>
            _words(line.text, RecapTextStyles.statement, textScale),
          RecapStyle.number => number(line, line.text, 176, 240),
          RecapStyle.compare => (
              number(line, line.text, 112, 148),
              number(line, line.other, 74, 100),
              _words(RecapStrings.contestDays, RecapTextStyles.caption,
                  textScale, 130),
              _words(RecapStrings.otherDays, RecapTextStyles.caption, textScale,
                  120),
            ),
          RecapStyle.months => [
              for (final month in line.months)
                _words(month, RecapTextStyles.statement, textScale),
            ],
        },
    ];
  }

  /// Words rise from behind a mask in the open sky, and leave upward.
  void _paintText(Canvas canvas, double t, double height, double leaveAt,
      RecapTheme theme, double textScale) {
    _prepare(textScale);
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
    void words(RecapWords text, double x, double at, double alpha) =>
        text.paint(canvas, t,
            left: x,
            top: y,
            at: at,
            color: theme.ink,
            opacity: alpha * (1 - leave),
            masked: true);
    for (var i = 0; i < _text.length; i++) {
      final line = _step.lines[i];
      final enter = recapEnter(t, line.at);
      final alpha = enter * (1 - leave);
      final rise = (1 - enter) * 16;
      final count = Curves.easeOutCubic
          .transform(recapSpan(t, line.at, line.at + RecapTimings.countUp));
      double? value(String text) =>
          line.count ? (int.tryParse(text) ?? 0) * count : null;
      switch (_text[i]) {
        case RecapWords text:
          words(
              text, centre, line.at, line.style == RecapStyle.small ? 0.85 : 1);
          y += text.height + _gap;
        case RecapOdometer number:
          final body = number.height * RecapDimens.headerBody;
          number.paint(canvas,
              centre: centre,
              top: y - number.height * RecapDimens.headerLead + rise,
              theme: colours,
              value: value(line.text),
              opacity: alpha);
          y += body + _gap * 2;
        case (
            RecapOdometer big,
            RecapOdometer small,
            RecapWords under,
            RecapWords beside
          ):
          final body = big.height * RecapDimens.headerBody;
          big.paint(canvas,
              centre: 112,
              top: y - big.height * RecapDimens.headerLead + rise,
              theme: colours,
              value: value(line.text),
              opacity: alpha);
          small.paint(canvas,
              centre: 252,
              top: y +
                  body -
                  small.height *
                      (RecapDimens.headerLead + RecapDimens.headerBody) +
                  rise,
              theme: colours,
              value: value(line.other),
              opacity: alpha * 0.6);
          y += body + _gap * 2;
          words(under, 108, line.at, 1);
          words(beside, 250, line.at, 0.7);
          y += under.height + _gap;
        case List<RecapWords> months:
          _paintMonth(canvas, t, line, months, y, theme, leave);
          y += months.first.height + _gap;
      }
    }
  }

  /// One month at a time, each flipping over the last like a calendar.
  void _paintMonth(Canvas canvas, double t, RecapContestLine line,
      List<RecapWords> months, double top, RecapTheme theme, double leave) {
    final since = t - line.at;
    if (since < 0) return;
    const every = RecapContestLine.monthEvery, flip = RecapContestLine.flip;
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

  void dispose() {
    for (final item in _text) {
      switch (item) {
        case RecapWords words:
          words.dispose();
        case RecapOdometer number:
          number.dispose();
        case (
            RecapOdometer big,
            RecapOdometer small,
            RecapWords under,
            RecapWords beside
          ):
          big.dispose();
          small.dispose();
          under.dispose();
          beside.dispose();
        case List<RecapWords> months:
          for (final month in months) {
            month.dispose();
          }
      }
    }
    _text = const [];
    _textScale = 0;
    _scenery.dispose();
  }
}
