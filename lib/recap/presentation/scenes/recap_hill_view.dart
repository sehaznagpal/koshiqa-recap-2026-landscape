import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:intl/intl.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';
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
import 'package:koshiqa/recap/presentation/scenes/recap_dialog.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_script.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_sky_group.dart';
import 'package:koshiqa/recap/presentation/world/recap_world.dart';

/// Koshiqa's two taps, the climb and the lanterns and then the trees at dawn,
/// and the walk down into the ending.
enum RecapHillBeat { steps, trees, down }

/// One lantern of the many.
class _Lantern {
  _Lantern(this.depth, this.size, this.rest, this.at, this.phase);

  /// 0 far, 1 middle, 2 close.
  final int depth;

  /// [at] is seconds after the valley answers that it begins to rise.
  final double size, at, phase;

  /// Where it comes to stay.
  final Offset rest;
}

class RecapHillView {
  RecapHillView(this.beat, this.data, this.stage, double textScale) {
    _glow = _spot(const Color(0xFFFFC24A), 64, 0.0);
    _soft = _spot(const Color(0xFFFFB45C), 64, 0.35);

    final type = RecapType.of(5);
    const cream = RecapType.light, pink = Color(0xFFFFB3D1);
    const white = RecapColors.opaque;
    final lead = type.bodyAt(RecapLayout.support).copyWith(color: cream);
    final hero = type.subAt(RecapLayout.statement).copyWith(color: white);
    _name = TextPainter(
        text: TextSpan(
            text: RecapStrings.koshiqaYear,
            style: type
                .bodyAt(RecapLayout.label)
                .copyWith(color: white.withValues(alpha: 0.7))),
        textDirection: ui.TextDirection.ltr)
      ..layout();
    // Kept on the trees' screen too, for where the lanterns hang.
    _first = RecapSkyGroup([
      RecapSkyRow([(RecapStrings.together, lead)], at: _answers),
      RecapSkyRow([
        (
          (data.communitySteps / 1e9).toStringAsFixed(1),
          type.displayAt(RecapLayout.number).copyWith(color: pink)
        )
      ], at: _answers + 0.25),
      RecapSkyRow([
        (
          RecapStrings.billionSteps,
          hero.copyWith(color: const Color(0xFF14235C))
        )
      ], at: _answers + 0.45, block: pink),
    ], textScale);
    _second = RecapSkyGroup([
      RecapSkyRow([(RecapStrings.planted, lead)], at: _says),
      RecapSkyRow([
        (
          NumberFormat.decimalPattern('en_IN').format(data.communityTrees),
          type.displayAt(RecapLayout.longNumber).copyWith(color: white)
        )
      ], at: _says + 0.2),
      RecapSkyRow([(RecapStrings.treesWord, hero)], at: _says + 0.4),
    ], textScale);

    final said = RecapStrings.lookUp(data.userName);
    if (beat == RecapHillBeat.steps) {
      // He finishes as he reaches the top.
      final saidAt = max(0.2, _topAt - recapTalkLength(said));
      _dialog = RecapDialog(
          RecapCue(RecapBeat.talk(said), saidAt,
              saidAt + recapTalkLength(said) + RecapTimings.greetingHold),
          stage,
          textScale,
          chapter: 5,
          waits: false);
    }
    label = switch (beat) {
      RecapHillBeat.steps => '$said ${_first.label}',
      RecapHillBeat.trees => _second.label,
      RecapHillBeat.down => '',
    };
  }

  final RecapHillBeat beat;
  final RecapDataEntity data;
  final RecapStage stage;
  late final ui.Image _glow, _soft;
  late final RecapSkyGroup _first, _second;
  late final TextPainter _name;
  RecapDialog? _dialog;
  late final String label;

  static const double _climbAt = 0.3, _topAt = 3.8;

  /// His lantern goes, and then the valley answers.
  static const double _letGo = 5.4, _answers = 6.6;

  static const double _wave = 1.2, _waveFor = 1.8, _says = 3;
  static const double tail = 0.2;

  /// How far the camera goes down the other side, and when it starts and ends.
  static const double _downhill = 420, _goes = 0.2;
  static const double arrives = 4.8;

  static double restFor(RecapHillBeat beat, RecapDataEntity data) =>
      beat == RecapHillBeat.steps ? _answers + 3.4 : 6.8;

  /// A round glow drawn once and stamped wherever it is wanted.
  static ui.Image _spot(Color colour, int side, double core) {
    final recorder = ui.PictureRecorder();
    final centre = Offset(side / 2, side / 2);
    Canvas(recorder).drawCircle(
        centre,
        side / 2,
        Paint()
          ..shader = ui.Gradient.radial(centre, side / 2, [
            const Color(0xFFFFF4C8),
            colour.withValues(alpha: 0.75),
            colour.withValues(alpha: 0),
          ], [
            core * 0.5,
            0.25 + core * 0.4,
            1
          ]));
    final picture = recorder.endRecording();
    final image = picture.toImageSync(side, side);
    picture.dispose();
    return image;
  }

  static double _ease(double t, double from, double to) =>
      Curves.easeInOut.transform(recapSpan(t, from, to));

  double _previous = 0;
  double _covered = 0;

  void advance(double time, double leaveAt, double dt, RecapKeys keys) {
    _dialog?.sound(_previous, time, leaveAt, keys);
    final down = beat == RecapHillBeat.down;
    stage.world.advance(dt,
        sky: down
            ? RecapSeason.openSky
            : (beat == RecapHillBeat.trees && time > 3
                ? RecapSeason.golden
                : RecapSeason.midnight),
        falling: RecapSeason.openSky,
        targetSpeed: 0,
        blend: 3,
        ground: RecapLandSet.open);
    stage.world.dawn = down ? 1 : null;
    if (down) {
      // The open path moves exactly as far as the camera.
      final covered = _camera(time);
      if (time >= _previous) stage.world.scroll += covered - _covered;
      _covered = covered;
    }
    bool crossed(double at) => _previous < at && time >= at && at < leaveAt;
    if (beat == RecapHillBeat.steps) {
      if (crossed(_letGo)) keys.cue(RecapKey.up);
    } else if (beat == RecapHillBeat.trees && crossed(0.4)) {
      keys.cue(RecapKey.o);
    }
    _previous = time;
  }

  /// Where his feet are on the hilltop, and how small he stands there.
  static double _peak(double height) => height - 200;
  static const double _small = 0.65;

  /// How far right of him the top still is at the foot of the climb.
  static const double _ahead = 380;

  static double _fall(double d) => 150 * (1 - exp(-(d / 135) * (d / 135)));

  /// The hill's top at [x], [climb] of the way up. His feet are on it at
  /// [RecapDimens.tortyX] the whole way.
  static double _ground(double height, double x, [double climb = 1]) {
    final ahead = _ahead * (1 - climb);
    final feet = ui.lerpDouble(RecapStage.feet(height), _peak(height), climb)!;
    return feet + _fall(x - RecapDimens.tortyX - ahead) - _fall(-ahead);
  }

  /// The same hill as the camera walks down its far side, [p] of the way: it
  /// levels off at the height of the path. [at] is measured from where the
  /// climb's screen began.
  static double _descent(double height, double at, double p) {
    final d = at - RecapDimens.tortyX;
    if (d <= 0) return _ground(height, at);
    final drop =
        ui.lerpDouble(150, RecapStage.feet(height) - _peak(height), p)!;
    return _peak(height) + drop * (1 - exp(-(d / 135) * (d / 135)));
  }

  static double _camera(double t) => _downhill * _ease(t, _goes, arrives);

  // The skies, top to horizon.

  static const List<double> _stops = [0, 0.28, 0.54, 0.78, 1];
  static const List<Color> _night = [
    Color(0xFF0F1B4D), Color(0xFF121F59), Color(0xFF172868), //
    Color(0xFF1F347C), Color(0xFF2A4092),
  ];
  static const List<Color> _rising = [
    Color(0xFF3A4C94), Color(0xFF5E67AC), Color(0xFF8F86C0), //
    Color(0xFFC9A0C4), Color(0xFFF2BFB0),
  ];
  static const List<Color> _morning = [
    Color(0xFF7FC4F5), Color(0xFF9AD2F7), Color(0xFFBEE3FA), //
    Color(0xFFE4F0F2), Color(0xFFFFE6C8),
  ];

  static List<Color> get _duskSky {
    final sky = RecapColors.dusk.sky;
    final mid = sky[sky.length ~/ 2];
    return [
      sky.first,
      Color.lerp(sky.first, mid, 0.5)!,
      mid,
      Color.lerp(mid, sky.last, 0.5)!,
      sky.last,
    ];
  }

  static void _gradient(
      Canvas canvas, double height, List<Color> colours, double alpha) {
    if (alpha <= 0) return;
    canvas.drawRect(
        Rect.fromLTWH(0, 0, RecapDimens.designWidth, height),
        Paint()
          ..shader = ui.Gradient.linear(Offset.zero, Offset(0, height),
              [for (final c in colours) c.withValues(alpha: alpha)], _stops));
  }

  /// The sky of the hill's foot, for the chapter before to settle into.
  static void dusk(Canvas canvas, double height, double alpha) =>
      _gradient(canvas, height, _duskSky, alpha);

  /// The grass at the hill's foot from [from] rightwards, the climb [shift]
  /// short of beginning.
  static void grass(Canvas canvas, double height,
          {double from = 0, required double shift}) =>
      _turf(canvas, height, (x) => _ground(height, x - shift, 0),
          const Color(0xFF2F5F4C), const Color(0xFF5C9A5E),
          from: from);

  static void _turf(Canvas canvas, double height, double Function(double) y,
      Color fill, Color edge,
      {double from = 0}) {
    const w = RecapDimens.designWidth;
    if (from >= w) return;
    final top = Path()..moveTo(from, y(from));
    for (var x = from + 6; x <= w + 6; x += 6) {
      top.lineTo(x, y(x));
    }
    canvas.drawPath(
        Path.from(top)
          ..lineTo(w + 6, height)
          ..lineTo(from, height)
          ..close(),
        Paint()..color = fill);
    canvas.drawPath(
        top,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5
          ..color = edge);
  }

  static void _land(
      Canvas canvas, double height, double climb, double dawn) {
    Color shade(int dusk, int night, int day) => Color.lerp(
        Color.lerp(Color(dusk), Color(night), climb), Color(day), dawn)!;
    _turf(
        canvas,
        height,
        (x) => _ground(height, x, climb),
        shade(0xFF2F5F4C, 0xFF24388A, 0xFF5FA04E),
        shade(0xFF5C9A5E, 0xFF3F5BB5, 0xFF86C266));
  }

  /// [count] points in the unit square, none within [apart] of another on a
  /// screen [tall].
  static List<Offset> _scatter(Random random, int count, double apart,
      {double tall = 450, bool Function(Offset)? keep}) {
    final found = <Offset>[];
    var near = apart;
    for (var tries = 1; found.length < count && tries < 6000; tries++) {
      final at = Offset(random.nextDouble(), random.nextDouble());
      if (keep != null && !keep(at)) continue;
      if (found.every((other) =>
          Offset((at.dx - other.dx) * RecapDimens.designWidth,
                  (at.dy - other.dy) * tall)
              .distance >=
          near)) {
        found.add(at);
      }
      if (tries % 400 == 0) near *= 0.85;
    }
    return found;
  }

  static final List<Offset> _stars = _scatter(Random(3), 45, 30);

  /// Where each tree on his hill grows: across, and how far under the top.
  static final List<Offset> _trees = [
    for (final at in _scatter(Random(11), 16, 36, tall: 130, keep: (at) {
      // Clear of where he stands.
      final x = at.dx * RecapDimens.designWidth;
      return (x - RecapDimens.tortyX).abs() > 40 || at.dy > 0.55;
    }))
      Offset(at.dx * RecapDimens.designWidth, 10 + at.dy * 90)
  ]..sort((a, b) => a.dy.compareTo(b.dy));

  /// The low line of greenery behind the hill: across and how big.
  static final List<(double, double)> _bushes = () {
    final random = Random(5);
    return [
      for (var x = 0.0; x < RecapDimens.designWidth + 12;
          x += 9 + random.nextDouble() * 8)
        (x, 7 + random.nextDouble() * 7)
    ];
  }();

  static const Rect _moon = Rect.fromLTWH(264, 12, 52, 52);

  List<_Lantern>? _lanterns;
  double _lanternsFor = 0;

  /// Spread over the whole sky, none behind a letter, placed once for [height].
  List<_Lantern> _placed(double height, double textTop) {
    if (_lanterns != null && _lanternsFor == height) return _lanterns!;
    _lanternsFor = height;
    final random = Random(7);
    final words = [
      ..._first.boxes(textTop),
      Rect.fromCenter(
          center: Offset(RecapDimens.designWidth / 2, _moon.center.dy),
          width: _name.width,
          height: _name.height),
      _moon,
    ];
    final found = <_Lantern>[];
    for (final (depth, count, apart) in const [
      (2, 3, 100.0),
      (1, 18, 46.0),
      (0, 45, 28.0),
    ]) {
      var near = apart;
      var placed = 0;
      for (var tries = 1; placed < count && tries < 8000; tries++) {
        if (tries % 300 == 0) near *= 0.85;
        final size = switch (depth) {
          0 => 3 + random.nextDouble() * 4,
          1 => 12 + random.nextDouble() * 9,
          _ => 40 + random.nextDouble() * 14,
        };
        final x = 6 + random.nextDouble() * (RecapDimens.designWidth - 12);
        final low = _ground(height, x) - 8 - size;
        final at = Offset(x, 8 + random.nextDouble() * (low - 8));
        final reach = size * (depth == 0 ? 0.9 : 0.7);
        if (words.any((box) => box.inflate(reach).contains(at))) continue;
        if (found.any((other) => (other.rest - at).distance < near)) continue;
        found.add(_Lantern(depth, size, at, random.nextDouble() * 2,
            random.nextDouble() * 2 * pi));
        placed++;
      }
    }
    return _lanterns = found;
  }

  /// How far the climb has got.
  double _climb(double t) =>
      beat == RecapHillBeat.steps ? _ease(t, _climbAt, _topAt) : 1;

  /// Below the moon and the name, ending above his head.
  double _textTop(RecapSkyGroup group, double height) => max(
      72,
      group.top(
          height, _peak(height) - RecapDimens.torty.height * _small));

  /// Where the dialog's foot sits over him on the way down.
  double foot(double t, double height) {
    final camera = _camera(t);
    final size = _small + (1 - _small) * camera / _downhill;
    return _descent(
            height, camera + RecapDimens.tortyX, camera / _downhill) -
        RecapDimens.torty.height * size -
        26;
  }

  void paint(Canvas canvas, double t, double height, double leaveAt,
      {required double breath}) {
    const w = RecapDimens.designWidth;
    const x = RecapDimens.tortyX;
    final whole = Rect.fromLTWH(0, 0, w, height);
    canvas.save();
    canvas.clipRect(whole);
    if (beat == RecapHillBeat.down) {
      _wayDown(canvas, t, height, breath);
      canvas.restore();
      return;
    }
    final steps = beat == RecapHillBeat.steps;
    final climb = _climb(t);
    final dawn = steps ? 0.0 : _ease(t, _wave, _wave + _waveFor + 0.6);
    final firstTop = _textTop(_first, height);
    final group = steps ? _first : _second;
    final textTop = _textTop(group, height);
    final firstEnd = firstTop + _first.bottom(height, _peak(height)) -
        _first.top(height, _peak(height));
    // Lanterns carry on from where the first screen left them.
    final since = restFor(RecapHillBeat.steps, data) + tail + RecapTimings.textLeave;
    final lit = steps ? t - _answers : since - _answers + t;

    _sky(canvas, height, climb, dawn, firstEnd);
    if (!steps) _greenery(canvas, height, dawn, 0);
    // His lantern and all the others go up and away as the trees' screen
    // begins.
    final away = steps ? 0.0 : t;
    _fly(canvas, height, lit, away, _placed(height, firstTop));
    _land(canvas, height, climb, dawn);
    if (!steps) _planted(canvas, height, t, 0);

    final feet = Offset(x, _ground(height, x, climb));
    final size = 1 - (1 - _small) * climb;
    final slope = atan(
        (_ground(height, x + 12, climb) - _ground(height, x - 12, climb)) / 24);
    _torty(canvas, height, t, feet, size, slope * 0.4, breath);
    if (steps) {
      _lantern(canvas, height, t, firstEnd);
    } else if (t < 3) {
      canvas.save();
      canvas.translate(0, -height * Curves.easeInCubic.transform(recapSpan(t, 0.3, 3)));
      _lantern(canvas, height, since + t, firstEnd);
      canvas.restore();
    }
    canvas.restore();

    // The name sits level with the moon, navy once the sky is light.
    final named = steps
        ? recapSpan(t, _answers, _answers + 0.4)
        : 1.0;
    final shown = named * (1 - recapSpan(t - leaveAt, 0, RecapLayout.leave));
    if (shown > 0) {
      canvas.saveLayer(
          null,
          Paint()
            ..color = RecapColors.opaque.withValues(alpha: shown)
            ..colorFilter = dawn > 0.5
                ? const ColorFilter.mode(Color(0xFF14235C), BlendMode.srcIn)
                : null);
      _name.paint(canvas,
          Offset((w - _name.width) / 2, _moon.center.dy - _name.height / 2));
      canvas.restore();
    }
    group.paint(canvas, t, textTop, t - leaveAt,
        ink: dawn > 0.5 ? const Color(0xFF14235C) : null);
    _dialog?.paint(canvas, t, height, leaveAt,
        foot: feet.dy - RecapDimens.torty.height * size - 26);
  }

  /// Down the far side into the morning, the hill levelling into the open path.
  void _wayDown(Canvas canvas, double t, double height, double breath) {
    const x = RecapDimens.tortyX;
    final camera = _camera(t);
    final p = camera / _downhill;
    final feet = RecapStage.feet(height);
    stage.paint(canvas, height, ground: false);
    _gradient(canvas, height, _morning, 1 - p);
    _sun(canvas, height, 1, 1 - p);
    _greenery(canvas, height, 1, camera);
    _turf(
        canvas,
        height,
        (at) => _descent(height, at + camera, p),
        const Color(0xFF5FA04E),
        const Color(0xFF86C266));
    _planted(canvas, height, double.infinity, camera);
    // The open path comes in from the right, a tree where the two meet.
    final edge = RecapDimens.designWidth + 48 - camera;
    if (edge < RecapDimens.designWidth) {
      canvas.save();
      canvas.clipRect(Rect.fromLTRB(
          max(0, edge), 0, RecapDimens.designWidth, height));
      stage.land(canvas, height);
      canvas.restore();
      stage.vector(canvas, 'round_tree',
          Rect.fromLTWH(edge - 24, feet - 90, 48, 62));
    }

    final at = Offset(x, _descent(height, camera + x, p));
    final slope = atan((_descent(height, camera + x + 12, p) -
            _descent(height, camera + x - 12, p)) /
        24);
    _torty(canvas, height, t, at, _small + (1 - _small) * p, slope * 0.4,
        breath);
  }

  void _sky(Canvas canvas, double height, double climb, double dawn,
      double textEnd) {
    final dusk = _duskSky;
    _gradient(
        canvas,
        height,
        [
          for (var i = 0; i < 5; i++)
            dawn <= 0
                ? Color.lerp(dusk[i], _night[i], climb)!
                : dawn < 0.5
                    ? Color.lerp(_night[i], _rising[i], dawn * 2)!
                    : Color.lerp(_rising[i], _morning[i], dawn * 2 - 1)!
        ],
        1);
    final night = climb * (1 - dawn);
    if (night > 0) {
      final clock = stage.world.clock;
      for (final (i, star) in _stars.indexed) {
        final fade = i % 6 == 0 ? 0.6 + 0.4 * sin(clock * 0.9 + i) : 1.0;
        final side = i % 4 == 0 ? 3.0 : 2.0;
        canvas.drawRect(
            Rect.fromLTWH(star.dx * RecapDimens.designWidth,
                star.dy * height * 0.68, side, side),
            Paint()
              ..isAntiAlias = false
              ..color = (i % 3 == 0 ? const Color(0xFFA9B8F0) : RecapColors.opaque)
                  .withValues(alpha: night * fade));
      }
      stage.vector(canvas, 'night_moon', _moon, night);
      // Both below the words, so they never pass behind them.
      final high = max(height * 0.3, textEnd + 18);
      final drift = 12 * sin(clock * 0.07);
      _cloud(canvas, Offset(-53 + drift, high), false, night);
      _cloud(canvas, Offset(254 - drift, high + height * 0.15), true, night);
    }
    if (dawn > 0.3) _sun(canvas, height, dawn, 1);
  }

  /// A flat stepped cloud, its tail to the right unless [mirrored].
  void _cloud(Canvas canvas, Offset at, bool mirrored, double alpha) {
    const scale = 0.887, light = Color(0xFF3450A8), deep = Color(0xFF243A8C);
    for (final (x, y, wide, tall, colour) in const [
      (36.0, 0.0, 72.0, 8.0, light),
      (12.0, 8.0, 124.0, 6.0, light),
      (0.0, 14.0, 148.0, 6.0, light),
      (132.0, 20.0, 36.0, 4.0, deep),
      (20.0, 20.0, 112.0, 6.0, deep),
      (44.0, 26.0, 60.0, 6.0, deep),
    ]) {
      final left = mirrored ? 168 - x - wide : x;
      canvas.drawRect(
          Rect.fromLTWH(at.dx + left * scale, at.dy + y * scale, wide * scale,
              tall * scale),
          Paint()
            ..isAntiAlias = false
            ..color = colour.withValues(alpha: alpha));
    }
  }

  void _sun(Canvas canvas, double height, double dawn, double alpha) {
    if (alpha <= 0) return;
    final up = recapSpan(dawn, 0.3, 1);
    final sun = Offset(300, _peak(height) - 40 - 140 * up);
    canvas.drawCircle(
        sun,
        60,
        Paint()
          ..shader = ui.Gradient.radial(sun, 60, [
            const Color(0xFFFFE6A8).withValues(alpha: 0.8 * alpha * up),
            const Color(0x00FFE6A8),
          ]));
    canvas.drawCircle(sun, 22,
        Paint()..color = const Color(0xFFFFE08A).withValues(alpha: alpha * up));
  }

  void _greenery(Canvas canvas, double height, double dawn, double camera) {
    if (dawn <= 0) return;
    final paint = Paint()
      ..color = const Color(0xFFA9CF98).withValues(alpha: dawn);
    for (final (x, size) in _bushes) {
      canvas.drawCircle(
          Offset(x - camera, _ground(height, x) - 4), size, paint);
    }
  }

  /// The trees on his hill, a wave outward from him.
  void _planted(Canvas canvas, double height, double t, double camera) {
    for (final tree in _trees) {
      final x = tree.dx - camera;
      final across = 24 + tree.dy / 100 * 14;
      if (x < -across) continue;
      final far = (tree.dx - RecapDimens.tortyX).abs() / 260;
      final from = _wave + far.clamp(0.0, 1.0) * (_waveFor - 0.5);
      final grown =
          Curves.easeOutCubic.transform(recapSpan(t, from, from + 0.5));
      if (grown <= 0) continue;
      // As far under the top here as it was before the hill levelled.
      final top = camera == 0
          ? _ground(height, tree.dx)
          : _descent(height, tree.dx, camera / _downhill);
      final wide = across * grown;
      stage.vector(
          canvas,
          'round_tree',
          Rect.fromLTWH(x - wide / 2, top + tree.dy - wide * 1.27, wide,
              wide * 1.27));
    }
  }

  /// Every lantern, up from behind the hill and drifting in its place.
  void _fly(Canvas canvas, double height, double lit, double away,
      List<_Lantern> lanterns) {
    if (lit <= 0) return;
    final paint = Paint()..filterQuality = FilterQuality.low;
    final art = stage.art.vector['lantern']!;
    final artSrc =
        Rect.fromLTWH(0, 0, art.width.toDouble(), art.height.toDouble());
    final clock = stage.world.clock;
    for (final (i, lantern) in lanterns.indexed) {
      if (lit < lantern.at) continue;
      final since = lit - lantern.at;
      final depth = lantern.depth;
      final source = depth == 2 ? _soft : _glow;
      final src = Rect.fromLTWH(
          0, 0, source.width.toDouble(), source.height.toDouble());
      final side = depth == 1 ? lantern.size * 1.6 : lantern.size * 1.4;
      final x = lantern.rest.dx +
          sin(clock * (0.5 + depth * 0.2) + lantern.phase) * (2 + depth);
      final start = _ground(height, lantern.rest.dx) + 40;
      // Up and out of the top once the next screen begins.
      final delay = (i % 7) * 0.07;
      final up = Curves.easeInCubic
              .transform(recapSpan(away, 0.2 + delay, 2.4 + delay)) *
          (lantern.rest.dy + 80);
      final y = lantern.rest.dy +
          (start - lantern.rest.dy) * exp(-since / (1.4 - depth * 0.3)) +
          sin(clock * 0.8 + lantern.phase) * 2 -
          up;
      if (y < -side) continue;
      var a = recapSpan(since, 0, 0.8) *
          (0.85 + 0.15 * sin(clock * (3 + lantern.phase) + lantern.phase));
      if (depth == 2) a *= 0.7;
      if (a <= 0.01) continue;
      paint.color = RecapColors.opaque.withValues(alpha: a.clamp(0, 1));
      canvas.drawImageRect(source, src,
          Rect.fromCenter(center: Offset(x, y), width: side, height: side),
          paint);
      if (depth > 0) {
        final size = lantern.size * (depth == 2 ? 0.7 : 1);
        canvas.drawImageRect(
            art,
            artSrc,
            Rect.fromCenter(
                center: Offset(x, y), width: size, height: size * 96 / 88),
            paint);
      }
    }
  }

  /// Beside him at the top, then lit in his hands, then let go.
  void _lantern(Canvas canvas, double height, double t, double textEnd) {
    if (t < _topAt - 0.4) return;
    final ground = Offset(RecapDimens.tortyX + 40, _peak(height) - 4);
    final hands = Offset(RecapDimens.tortyX + 22, _peak(height) - 32);
    final here = recapSpan(t, _topAt - 0.4, _topAt);
    var at = Offset.lerp(ground, hands, _ease(t, _topAt + 0.1, _topAt + 0.8))!;
    final lit = recapSpan(t, _topAt + 0.8, _topAt + 1.2);
    final gone = max(0.0, t - _letGo);
    // Up to just under the words, and there it stays.
    final rise = max(0.0, hands.dy - textEnd - 40);
    at += Offset(
        sin(gone * 1.4) * 8 + gone * 4, -rise * (1 - exp(-gone / 5)));
    if (lit > 0) {
      canvas.drawCircle(
          at,
          34,
          Paint()
            ..shader = ui.Gradient.radial(at, 34, [
              const Color(0xFFFFB45C).withValues(alpha: 0.6 * lit),
              const Color(0x00FFB45C),
            ]));
    }
    // Dark until it takes.
    canvas.drawRect(
        Rect.fromCenter(center: at, width: 12, height: 16),
        Paint()..color = const Color(0xFF6B4527).withValues(alpha: here));
    stage.vector(canvas, 'lantern',
        Rect.fromCenter(center: at, width: 34, height: 37), lit);
  }

  void _torty(Canvas canvas, double height, double t, Offset feet, double size,
      double slope, double breath) {
    var pose = stage.world.clock % RecapTimings.blinkEvery < RecapTimings.blink
        ? RecapPose.blink
        : RecapPose.happy;
    var bend = 0.0, lift = breath;
    switch (beat) {
      case RecapHillBeat.steps:
        if (t < _topAt) {
          pose = RecapPose.values[RecapPose.walk0.index + (t * 8).floor() % 8];
          lift = 0;
        } else if (t > _letGo) {
          pose = RecapPose.thinking;
        }
        bend = sin(pi * recapSpan(t, _topAt, _topAt + 0.9));
      case RecapHillBeat.trees:
        // Looking out at the sunrise.
        if (t > _wave) pose = RecapPose.side;
      case RecapHillBeat.down:
        if (t < _goes) {
          pose = RecapPose.side;
        } else if (t < arrives - 0.15) {
          pose = RecapPose.values[
              RecapPose.walk0.index + (_camera(t) ~/ 8) % 8];
          lift = 0;
        }
    }
    final base = RecapStage.feet(height);
    canvas.save();
    canvas.translate(feet.dx, feet.dy - lift * size);
    canvas.rotate(0.2 * bend + slope);
    canvas.scale(size, size * (1 - 0.14 * bend));
    canvas.translate(-RecapDimens.tortyX, -base);
    stage.torty(canvas, height, pose);
    canvas.restore();
  }

  void dispose() {
    _first.dispose();
    _second.dispose();
    _name.dispose();
    _dialog?.dispose();
    _glow.dispose();
    _soft.dispose();
  }
}
