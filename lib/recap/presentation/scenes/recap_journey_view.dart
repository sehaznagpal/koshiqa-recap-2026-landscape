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
import 'package:koshiqa/recap/presentation/world/recap_world.dart';

/// (art, size, which of the land's stops, left edge on screen there).
typedef _Prop = (String, Size, int, double);

class _Look {
  const _Look(this.land, this.surface, this.cloud, this.cloudSize, this.props);
  final String land, cloud;
  final double surface;
  final Size cloudSize;
  final List<_Prop> props;
}

const Map<RecapSeason, _Look> _looks = {
  RecapSeason.openSky: _Look('open_land', 20, 'open_cloud', Size(96, 33), [
    ('land_charminar', Size(160, 192), 0, 160),
    ('land_boulders', Size(144, 80), 0, 390),
  ]),
  RecapSeason.monsoon:
      _Look('monsoon_land', 20, 'monsoon_cloud', Size(96, 33), [
    ('land_teagarden', Size(288, 104), 0, -10),
    ('land_stilthouse', Size(136, 128), 0, 196),
  ]),
  RecapSeason.autumn: _Look('autumn_land', 28, 'autumn_cloud', Size(44, 16), [
    ('land_fort', Size(240, 144), 0, 110),
    ('land_saltree', Size(112, 208), 0, 370),
    ('land_saltree', Size(112, 208), 1, 210),
    ('land_saltree', Size(84, 156), 1, 300),
  ]),
};

/// Draws one screen of the walk: the world at this moment of it, Torty, the
/// items and the screen's own words.
class RecapJourneyView {
  RecapJourneyView(this.journey, this.index, this.stage);

  final RecapJourney journey;
  final int index;
  final RecapStage stage;

  RecapStep get _step => journey.steps[index];

  static const double _w = RecapDimens.designWidth;
  static const double _home = RecapDimens.tortyLeft + 48;
  static const double _textWidth = _w - RecapDimens.margin * 2;
  static const double _textAt = 0.17;
  static const double _gap = 8;

  final Paint _flat = Paint()..isAntiAlias = false;
  double _previous = 0;
  double _textScale = 0;
  List<Object> _text = const [];

  String get label => [
        for (final line in _step.lines)
          '${line.text}${line.suffix} ${line.other}',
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
    stage.world.advance(dt,
        sky: season,
        falling: season,
        targetSpeed: !resting && _moving(at) ? RecapTimings.walkSpeed : 0,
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

    _paintSky(canvas, height, theme, share, camera);
    _paintRiver(canvas, height);
    for (final land in journey.lands) {
      _paintLand(canvas, height, land, screen, camera);
    }
    _paintMist(canvas, feet, share(RecapSeason.monsoon));
    for (final bridge in journey.bridges) {
      _paintBridge(canvas, feet, screen(bridge), back: true);
    }
    for (final bridge in journey.bridges) {
      _paintBridge(canvas, feet, screen(bridge), back: false);
    }
    stage.weather(canvas, height);

    var drop = 0.0;
    for (final bridge in journey.bridges) {
      final u = (camera - bridge) / RecapJourney.bridgeLength;
      if (u > 0 && u < 1) drop = _sag(u) + 4 * sin(u * pi);
    }
    final hold = RecapHoldPoint(
        _home + shift, RecapStage.headTop(height) + drop, feet + drop);
    final away = recapLeave(t - leaveAt);
    _paintTorty(canvas, height, at, hold, shift, drop - breath, resting);
    _paintItems(canvas, at, camera, hold, away, screen);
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
        share(RecapSeason.openSky));
    for (final MapEntry(key: season, value: look) in _looks.entries) {
      final alpha = share(season);
      if (alpha <= 0) continue;
      final travel = stage.world.clock * 1.6 + camera * 0.04;
      for (final (x, y) in const [(20.0, 44.0), (240.0, 76.0)]) {
        final size = look.cloudSize;
        final left =
            (x - travel + size.width) % (_w + size.width + 60) - size.width;
        stage.vector(canvas, look.cloud, Offset(left, y) & size, alpha);
      }
    }
  }

  void _paintRiver(Canvas canvas, double height) {
    final flow = (stage.world.clock * 14) % 192;
    for (var x = -flow; x < _w; x += 192) {
      stage.vector(canvas, 'river', Rect.fromLTWH(x, height - 32, 192.5, 32));
    }
  }

  /// The land's tiles, cut into stepped cliffs where it meets the river, with
  /// its landmarks standing on it.
  void _paintLand(Canvas canvas, double height, RecapLand land,
      double Function(double) screen, double camera) {
    final look = _looks[land.season]!;
    final left = screen(land.from), right = screen(land.to);
    if (right < -100 || left > _w + 100) return;
    final feet = RecapStage.feet(height);
    final top = feet - look.surface;
    double step(double y) => ((y - top) / 2 / 4).floor() * 4;
    final shape = Path()..moveTo(left, 0);
    shape.lineTo(right, 0);
    shape.lineTo(right, top);
    for (var y = top; y < height; y += 8) {
      shape
        ..lineTo(right - step(y), y)
        ..lineTo(right - step(y), y + 8);
    }
    for (var y = height; y > top; y -= 8) {
      final edge = left + step(y - 8);
      shape
        ..lineTo(edge, y)
        ..lineTo(edge, y - 8);
    }
    shape
      ..lineTo(left, top)
      ..close();

    canvas.save();
    canvas.clipPath(shape, doAntiAlias: false);
    for (final (art, size, stop, x) in look.props) {
      if (land.stands.isEmpty) break;
      final stand = land.stands[min(stop, land.stands.length - 1)];
      final at = screen(stand) - _home + x;
      if (at > _w || at + size.width < 0) continue;
      stage.vector(canvas, art, Offset(at, feet - 16 - size.height) & size);
    }
    final image = stage.art.vector[look.land]!;
    final tile = Size(image.width / 3, image.height / 3);
    for (var x = -(camera % tile.width); x < _w; x += tile.width) {
      stage.image(
          canvas, image, Rect.fromLTWH(x, top, tile.width + 0.5, tile.height));
    }
    _flat.color = RecapColors.dim.withValues(alpha: 0.25);
    for (var y = top; y < height; y += 8) {
      canvas.drawRect(Rect.fromLTWH(right - step(y) - 6, y, 6, 8), _flat);
      canvas.drawRect(Rect.fromLTWH(left + step(y), y, 6, 8), _flat);
    }
    canvas.restore();
  }

  /// A few thin bands drifting over the tea garden.
  void _paintMist(Canvas canvas, double feet, double alpha) {
    if (alpha <= 0) return;
    _flat.color = RecapColors.opaque.withValues(alpha: 0.16 * alpha);
    for (var i = 0; i < 4; i++) {
      final x = (stage.world.clock * (6 + i * 2) + i * 130) % (_w + 200) - 180;
      canvas.drawRect(Rect.fromLTWH(x, feet - 100 + i * 22, 180, 10), _flat);
    }
  }

  static double _sag(double u) => 8 * sin(u * pi);

  /// Planks and ropes: the hand rail behind him, the deck under him. It gives
  /// a little where he stands.
  void _paintBridge(Canvas canvas, double feet, double left,
      {required bool back}) {
    const length = RecapJourney.bridgeLength;
    if (left > _w || left + length < 0) return;
    double deck(double x) {
      final near = max(0.0, 1 - (x + left - _home).abs() / 70);
      return feet + _sag(x / length) + 4 * near * sin(x / length * pi);
    }

    void box(double x, double y, double w, double h, Color colour) {
      _flat.color = colour;
      canvas.drawRect(Rect.fromLTWH(left + x, y.roundToDouble(), w, h), _flat);
    }

    if (back) {
      for (var x = 16.0; x < length - 16; x += 4) {
        box(x, deck(x) - 32, 4, 4, RecapColors.bridgeRope);
        if (x % 32 == 16) {
          box(x, deck(x) - 28, 4, 28, RecapColors.bridgeRope);
        }
      }
      return;
    }
    for (var x = 16.0; x < length - 16; x += 16) {
      final y = deck(x + 6);
      box(x, y, 12, 4, RecapColors.plankLight);
      box(x, y + 4, 12, 4, RecapColors.plank);
      box(x, y + 8, 12, 4, RecapColors.plankShade);
    }
    for (final x in const [0.0, length - 16]) {
      box(x, feet - 48, 16, 4, RecapColors.plankLight);
      box(x, feet - 44, 4, 60, RecapColors.plank);
      box(x + 4, feet - 44, 8, 60, RecapColors.plankShade);
      box(x + 12, feet - 44, 4, 60, RecapColors.post);
    }
  }

  /// The latest pickup to have begun, with the seconds since.
  (RecapPickup, double)? _finding(double at) {
    for (final pickup in journey.pickups.reversed) {
      final s = at - pickup.start;
      if (s >= 0) return (pickup, s);
    }
    return null;
  }

  RecapPose _pose(double at, double shift) {
    RecapPose walking(double distance, double stride) => RecapPose
        .values[RecapPose.walk0.index + (distance.abs() ~/ stride) % 8];
    if (shift != 0) return walking(shift, RecapDimens.stride);
    final found = _finding(at);
    // Celebrating, until his screen is over.
    if (found case (final pickup, final s)
        when s >= RecapPickup.arrive && journey.gait(at) == RecapGait.stand) {
      if (s < RecapPickup.held) return RecapPose.happy;
      return pickup.celebration.pose(s - RecapPickup.held);
    }
    final gait = journey.gait(at);
    if (gait == RecapGait.walk) {
      return walking(journey.camera(at), RecapDimens.stride);
    }
    if (gait == RecapGait.run) {
      return walking(journey.camera(at), RecapDimens.sprintStride);
    }
    if (gait == RecapGait.look) {
      return const [
        RecapPose.thinking,
        RecapPose.side,
        RecapPose.frontQuarter,
        RecapPose.happy,
      ][(at / 0.8).floor() % 4];
    }
    if (found case (_, final s) when s < RecapPickup.arrive) {
      return RecapPose.thinking;
    }
    return RecapPose.happy;
  }

  void _paintTorty(Canvas canvas, double height, double at, RecapHoldPoint hold,
      double shift, double drop, bool resting) {
    final found = _finding(at);
    final bend = found == null ? 0.0 : found.$1.bending(found.$2);
    canvas.save();
    canvas.translate(hold.x, hold.feet);
    canvas.rotate(0.22 * bend);
    canvas.scale(1 + 0.06 * bend, 1 - 0.2 * bend);
    canvas.translate(-hold.x, -hold.feet);
    var pose = _pose(at, shift);
    // Standing still at rest, not caught mid stride.
    if (resting && shift == 0 && _moving(at)) pose = RecapPose.happy;
    stage.torty(canvas, height, pose, lift: -drop, shift: shift);
    canvas.restore();
  }

  void _paintItems(Canvas canvas, double at, double camera, RecapHoldPoint hold,
      double away, double Function(double) screen) {
    for (final pickup in journey.pickups) {
      final s = at - pickup.start;
      final left = screen(pickup.x);
      if (s < RecapPickup.held) {
        if (left > _w + RecapPickup.size) continue;
        pickup.paintWaiting(
            canvas, stage, hold, left, max(0, s), stage.world.clock);
        continue;
      }
      // Its own screen, or a crown he goes on wearing.
      final own = _step.start == pickup.start;
      if (own || pickup == journey.pickups.last) {
        pickup.celebration.paint(canvas, stage, pickup.item, hold,
            s - RecapPickup.held, own ? away : 1);
      }
    }
  }

  void _prepare(double textScale) {
    if (_textScale == textScale) return;
    dispose();
    _textScale = textScale;
    RecapOdometer number(String text, double size, String suffix) =>
        RecapOdometer(text, RecapTextStyles.number.copyWith(fontSize: size),
            maxWidth: 240, suffix: suffix);
    _text = [
      for (final line in _step.lines)
        switch (line.style) {
          RecapStyle.small => RecapWords(line.text, RecapTextStyles.bodySmall,
              maxWidth: _textWidth, textScale: textScale),
          RecapStyle.big => RecapWords(line.text, RecapTextStyles.statement,
              maxWidth: _textWidth, textScale: textScale),
          RecapStyle.number => number(line.text, 170, line.suffix),
          RecapStyle.compare => (
              number(line.text, 110, line.suffix),
              number(line.other, 74, line.suffix),
              RecapWords(RecapStrings.contestDays, RecapTextStyles.caption,
                  maxWidth: 150, textScale: textScale),
              RecapWords(RecapStrings.otherDays, RecapTextStyles.caption,
                  maxWidth: 140, textScale: textScale),
            ),
        },
    ];
  }

  /// Lines rise and fade in one by one in the open sky, and leave upward.
  void _paintText(Canvas canvas, double t, double height, double leaveAt,
      RecapTheme theme, double textScale) {
    _prepare(textScale);
    final leave = recapLeave(t - min(_step.textUntil, leaveAt));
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
    var y = height * _textAt - leave * 32;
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
        case RecapWords words:
          words.paint(canvas, t,
              left: centre,
              top: y + rise,
              at: line.at,
              color: theme.ink,
              opacity: alpha * (line.style == RecapStyle.small ? 0.85 : 1),
              whole: true);
          y += words.height + _gap;
        case RecapOdometer number:
          final body = number.height * RecapDimens.headerBody;
          final grow = line.pop ? 0.6 + 0.4 * enter : 1.0;
          canvas.save();
          canvas.translate(centre, y + body / 2);
          canvas.scale(grow);
          canvas.translate(-centre, -(y + body / 2));
          number.paint(canvas,
              centre: centre,
              top: y - number.height * RecapDimens.headerLead + rise,
              theme: colours,
              value: value(line.text),
              opacity: alpha);
          canvas.restore();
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
          for (final (words, x, faded) in [
            (under, 112.0, 1.0),
            (beside, 252.0, 0.7)
          ]) {
            words.paint(canvas, t,
                left: x,
                top: y + rise,
                at: line.at,
                color: theme.ink,
                opacity: alpha * faded,
                whole: true);
          }
          y += under.height + _gap;
      }
    }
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
      }
    }
    _text = const [];
    _textScale = 0;
  }
}
