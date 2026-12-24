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

/// Koshiqa's two taps: the climb and the lanterns, then the trees at dawn.
enum RecapHillBeat { steps, trees }

/// One lantern of the many.
class _Lantern {
  _Lantern(Random random, this.depth, this.x, this.at)
      : rest = random.nextDouble(),
        phase = random.nextDouble() * 2 * pi,
        size = switch (depth) {
          0 => 3 + random.nextDouble() * 4,
          1 => 12 + random.nextDouble() * 10,
          _ => 46 + random.nextDouble() * 16,
        };

  /// 0 far, 1 middle, 2 close.
  final int depth;

  /// Seconds after the valley answers that it begins to rise.
  final double at;

  /// [rest] is how far down the open sky it comes to stay, 0 to 1.
  final double x, rest, phase, size;
}

class RecapHillView {
  RecapHillView(this.beat, this.data, this.stage, double textScale) {
    final random = Random(7);
    // Either side of him, never one straight up the middle.
    double side() {
      final x = 8 + random.nextDouble() * 244;
      return x < 130 ? x : x + 86;
    }

    _lanterns = [
      for (var i = 0; i < 60; i++)
        _Lantern(random, 0, side(), random.nextDouble() * 2.5),
      for (var i = 0; i < 22; i++)
        _Lantern(random, 1, side(), i < 3 ? i * 0.2 : random.nextDouble() * 2),
      for (final (i, x) in const [24.0, 280.0, 322.0].indexed)
        _Lantern(random, 2, x, 0.6 + i * 0.5),
    ];
    _glow = _spot(const Color(0xFFFFC24A), 64, 0.0);
    _soft = _spot(const Color(0xFFFFB45C), 64, 0.35);

    final type = RecapType.of(5);
    final white = RecapColors.opaque;
    final lead = type.bodyAt(RecapLayout.support).copyWith(color: white);
    final hero = type.subAt(RecapLayout.statement).copyWith(color: white);
    final from = beat == RecapHillBeat.steps ? _answers : _wave;
    final name = RecapSkyRow([
      (
        RecapStrings.koshiqaYear,
        type
            .bodyAt(RecapLayout.label)
            .copyWith(color: white.withValues(alpha: 0.7))
      )
    ], at: from);
    _group = RecapSkyGroup(
        beat == RecapHillBeat.steps
            ? [
                name,
                RecapSkyRow([(RecapStrings.together, lead)], at: from),
                RecapSkyRow([
                  (
                    (data.communitySteps / 1e9).toStringAsFixed(1),
                    type
                        .displayAt(RecapLayout.number)
                        .copyWith(color: RecapType.accent)
                  )
                ], at: from + 0.25),
                RecapSkyRow([
                  (
                    RecapStrings.billionSteps,
                    hero.copyWith(color: const Color(0xFF14235C))
                  )
                ], at: from + 0.45, block: RecapType.accent),
              ]
            : [
                name,
                RecapSkyRow([(RecapStrings.planted, lead)], at: from),
                RecapSkyRow([
                  (
                    NumberFormat.decimalPattern('en_IN')
                        .format(data.communityTrees),
                    type
                        .displayAt(RecapLayout.longNumber)
                        .copyWith(color: white)
                  )
                ], at: from + 0.2),
                RecapSkyRow([(RecapStrings.treesWord, hero)], at: from + 0.4),
              ],
        textScale);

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
    label = [if (_dialog != null) said, _group.label].join(' ');
  }

  final RecapHillBeat beat;
  final RecapDataEntity data;
  final RecapStage stage;
  late final List<_Lantern> _lanterns;
  late final ui.Image _glow, _soft;
  late final RecapSkyGroup _group;
  RecapDialog? _dialog;
  late final String label;

  static const double _climbAt = 0.3, _topAt = 3.8;

  /// His lantern goes, and then the valley answers.
  static const double _letGo = 5.4, _answers = 6.6;

  static const double _wave = 1.2, _waveFor = 1.8;
  static const double tail = 0.2;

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

  void advance(double time, double leaveAt, double dt, RecapKeys keys) {
    _dialog?.sound(_previous, time, leaveAt, keys);
    stage.world.advance(dt,
        sky: beat == RecapHillBeat.trees && time > 3
            ? RecapSeason.golden
            : RecapSeason.midnight,
        falling: RecapSeason.openSky,
        targetSpeed: 0,
        blend: 3,
        ground: RecapLandSet.open);
    bool crossed(double at) => _previous < at && time >= at && at < leaveAt;
    if (beat == RecapHillBeat.steps) {
      if (crossed(_letGo)) keys.cue(RecapKey.up);
    } else if (crossed(0.4)) {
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

  static const List<Color> _night = [
    Color(0xFF0B0A2A), Color(0xFF171A52), Color(0xFF28327A) //
  ];

  static void _gradient(
      Canvas canvas, double height, List<Color> colours, double alpha) {
    canvas.drawRect(
        Rect.fromLTWH(0, 0, RecapDimens.designWidth, height),
        Paint()
          ..shader = ui.Gradient.linear(
              Offset.zero,
              Offset(0, _peak(height) + 90),
              [for (final c in colours) c.withValues(alpha: alpha)],
              const [0, 0.55, 1]));
  }

  static List<Color> get _duskSky {
    final sky = RecapColors.dusk.sky;
    return [sky.first, sky[sky.length ~/ 2], sky.last];
  }

  /// The sky of the hill's foot, for the chapter before to fade into.
  static void dusk(Canvas canvas, double height, double alpha) =>
      _gradient(canvas, height, _duskSky, alpha);

  /// The grass and the foot of the hill, [shift] short of where the climb
  /// begins.
  static void foot(Canvas canvas, double height, double shift) {
    canvas.save();
    canvas.translate(shift, 0);
    _land(canvas, height, 0, 0);
    canvas.restore();
  }

  static void _land(
      Canvas canvas, double height, double climb, double dawn) {
    const w = RecapDimens.designWidth;
    final top = Path()..moveTo(0, _ground(height, 0, climb));
    for (var x = 6.0; x <= w + 6; x += 6) {
      top.lineTo(x, _ground(height, x, climb));
    }
    Color shade(int dusk, int night, int day) => Color.lerp(
        Color.lerp(Color(dusk), Color(night), climb), Color(day), dawn)!;
    canvas.drawPath(
        Path.from(top)
          ..lineTo(w + 6, height)
          ..lineTo(0, height)
          ..close(),
        Paint()..color = shade(0xFF2F5F4C, 0xFF1C2E75, 0xFF5FA04E));
    canvas.drawPath(
        top,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5
          ..color = shade(0xFF5C9A5E, 0xFF34479C, 0xFF86C266));
  }

  /// How far the climb has got.
  double _climb(double t) =>
      beat == RecapHillBeat.steps ? _ease(t, _climbAt, _topAt) : 1;

  /// The lowest the words may come.
  double _floor(double height) => beat == RecapHillBeat.steps
      ? _peak(height) - RecapDimens.torty.height * _small
      : _ridge(height, 2, 0) - 26;

  void paint(Canvas canvas, double t, double height, double leaveAt,
      {required double breath}) {
    const w = RecapDimens.designWidth;
    const x = RecapDimens.tortyX;
    final whole = Rect.fromLTWH(0, 0, w, height);
    final steps = beat == RecapHillBeat.steps;
    final climb = _climb(t);
    final dawn = steps ? 0.0 : _ease(t, _wave, _wave + _waveFor + 0.6);
    // Lanterns carry on from where the first screen left them.
    final lit =
        steps ? t - _answers : restFor(RecapHillBeat.steps, data) - _answers + t;
    final textTop = _group.top(height, _floor(height));
    final textEnd = _group.bottom(height, _floor(height));

    canvas.save();
    canvas.clipRect(whole);
    _sky(canvas, height, climb, dawn);
    if (!steps) _ridges(canvas, height, t, dawn);
    _fly(canvas, height, lit, 0, 1 - dawn, textEnd);
    _fly(canvas, height, lit, 1, 1 - dawn, textEnd);
    _land(canvas, height, climb, dawn);
    if (!steps) _planted(canvas, height, t, 0);

    final feet = Offset(x, _ground(height, x, climb));
    // The whole sky's light on the hill and on him.
    final warm = recapSpan(lit, 0.5, 4) * (1 - dawn);
    if (warm > 0) {
      final centre = feet - const Offset(0, 30);
      canvas.drawCircle(
          centre,
          90,
          Paint()
            ..shader = ui.Gradient.radial(centre, 90, [
              const Color(0xFFFFB45C).withValues(alpha: 0.22 * warm),
              const Color(0x00FFB45C),
            ]));
    }
    final size = 1 - (1 - _small) * climb;
    final slope = atan(
        (_ground(height, x + 12, climb) - _ground(height, x - 12, climb)) / 24);
    _torty(canvas, height, t, feet, size, slope * 0.4, breath);
    if (steps) _lantern(canvas, height, t, textEnd);
    _fly(canvas, height, lit, 2, 1 - dawn, textEnd);
    canvas.restore();

    // White on the night, deep navy once the sky is light.
    _group.paint(canvas, t, textTop, t - leaveAt,
        ink: dawn > 0.5 ? const Color(0xFF14235C) : null);
    _dialog?.paint(canvas, t, height, leaveAt,
        foot: feet.dy - RecapDimens.torty.height * size - 26);
  }

  void _sky(Canvas canvas, double height, double climb, double dawn) {
    const violet = [Color(0xFF3A2D7C), Color(0xFF6E4FA8), Color(0xFFA77BC4)];
    const day = [Color(0xFFAFA6E8), Color(0xFFE8B8D0), Color(0xFFFFC9A0)];
    final dusk = _duskSky;
    _gradient(
        canvas,
        height,
        [
          for (var i = 0; i < 3; i++)
            dawn <= 0
                ? Color.lerp(dusk[i], _night[i], climb)!
                : dawn < 0.5
                    ? Color.lerp(_night[i], violet[i], dawn * 2)!
                    : Color.lerp(violet[i], day[i], dawn * 2 - 1)!
        ],
        1);
    final stars = climb * (1 - dawn);
    for (var i = 0; i < 46; i++) {
      canvas.drawRect(
          Rect.fromLTWH((i * 97.0) % 346, (i * 61.0) % (height * 0.6), 2, 2),
          Paint()
            ..color = RecapColors.opaque.withValues(
                alpha: stars *
                    (0.6 + 0.4 * sin(stage.world.clock * 2 + i))));
    }
    // Small and high, clear of the words.
    stage.vector(
        canvas, 'night_moon', const Rect.fromLTWH(304, 14, 30, 30), stars);
    if (dawn > 0.3) {
      final up = recapSpan(dawn, 0.3, 1);
      final sun = Offset(300, _peak(height) - 40 - 140 * up);
      canvas.drawCircle(
          sun,
          60,
          Paint()
            ..shader = ui.Gradient.radial(sun, 60, const [
              Color(0xCCFFE6A8),
              Color(0x00FFE6A8),
            ]));
      canvas.drawCircle(sun, 22, Paint()..color = const Color(0xFFFFE08A));
    }
  }

  /// The top of the ridge [i] behind his hill, 0 nearest.
  static double _ridge(double height, int i, double x) =>
      _peak(height) -
      const [10.0, 62.0, 112.0][i] +
      18 * sin(x / const [60.0, 74.0, 52.0][i] + const [1.0, 3.4, 5.0][i]);

  /// Paler with distance, each with its own few trees.
  void _ridges(Canvas canvas, double height, double t, double dawn) {
    final shown = _ease(t, 0, 1);
    const night = [Color(0xFF2A3D85), Color(0xFF3D5199), Color(0xFF5768AC)];
    const day = [Color(0xFF86B872), Color(0xFFA9CF98), Color(0xFFC9E0BC)];
    for (var i = 2; i >= 0; i--) {
      final path = Path()..moveTo(0, height);
      for (var x = 0.0; x <= RecapDimens.designWidth + 8; x += 8) {
        path.lineTo(x, _ridge(height, i, x));
      }
      path
        ..lineTo(RecapDimens.designWidth + 8, height)
        ..close();
      canvas.drawPath(
          path,
          Paint()
            ..color = Color.lerp(night[i], day[i], dawn)!
                .withValues(alpha: shown));
      _planted(canvas, height, t, i + 1);
    }
  }

  /// (x, how far below the top) on his hill, then on each ridge behind.
  static const List<List<(double, double)>> _clusters = [
    [(176, 26), (196, 40), (262, 20), (288, 34), (310, 22), (18, 34)],
    [
      (34, 14), (52, 24), (70, 16), (150, 20), (170, 12), (232, 18), //
      (252, 28), (330, 16), (312, 26), (130, 30)
    ],
    [
      (12, 12), (28, 20), (108, 14), (124, 22), (196, 10), (214, 18), //
      (292, 14), (306, 22), (228, 24), (92, 24)
    ],
    [
      (58, 10), (72, 16), (86, 8), (160, 12), (176, 18), (262, 10), //
      (276, 16), (336, 12), (146, 20)
    ],
  ];

  /// A wave of round trees, outward from him.
  void _planted(Canvas canvas, double height, double t, int hill) {
    const wide = [30.0, 21.0, 16.0, 12.0];
    const alpha = [1.0, 0.88, 0.72, 0.56];
    for (final (x, down) in _clusters[hill]) {
      final y = (hill == 0
              ? _ground(height, x)
              : _ridge(height, hill - 1, x)) +
          down;
      final far = (Offset(x, y) - Offset(RecapDimens.tortyX, _peak(height)))
              .distance /
          300;
      final from = _wave + far.clamp(0.0, 1.0) * (_waveFor - 0.5);
      final grown = Curves.easeOutCubic.transform(recapSpan(t, from, from + 0.5));
      if (grown <= 0) continue;
      final across = wide[hill] * grown;
      stage.vector(
          canvas,
          'round_tree',
          Rect.fromLTWH(
              x - across / 2, y - across * 1.27, across, across * 1.27),
          alpha[hill]);
    }
  }

  /// Every lantern of one depth, rising to stay under the words.
  void _fly(Canvas canvas, double height, double lit, int depth, double alpha,
      double textEnd) {
    if (lit <= 0 || alpha <= 0) return;
    final paint = Paint()..filterQuality = FilterQuality.low;
    final source = depth == 2 ? _soft : _glow;
    final src = Rect.fromLTWH(
        0, 0, source.width.toDouble(), source.height.toDouble());
    final art = stage.art.vector['lantern']!;
    final artSrc =
        Rect.fromLTWH(0, 0, art.width.toDouble(), art.height.toDouble());
    final clock = stage.world.clock;
    for (final lantern in _lanterns) {
      if (lantern.depth != depth || lit < lantern.at) continue;
      final since = lit - lantern.at;
      final side = depth == 1 ? lantern.size * 1.6 : lantern.size * 1.4;
      final high = textEnd + 16 + side / 2;
      final low = max(high, _peak(height) - (depth == 2 ? 60 : -30));
      final rest = high + (low - high) * lantern.rest;
      final x = lantern.x +
          sin(clock * (0.5 + depth * 0.2) + lantern.phase) * (3 + depth * 2);
      final start = depth == 2 ? height + side : _ground(height, x) + 30;
      final y = rest +
          (start - rest) * exp(-since / (2.6 - depth * 0.4)) +
          sin(clock * 0.8 + lantern.phase) * 3;
      var a = alpha *
          recapSpan(since, 0, 0.8) *
          (0.85 + 0.15 * sin(clock * (3 + lantern.phase) + lantern.phase));
      if (depth == 2) a *= 0.7;
      if (a <= 0.01) continue;
      paint.color = RecapColors.opaque.withValues(alpha: a.clamp(0, 1));
      canvas.drawImageRect(source, src,
          Rect.fromCenter(center: Offset(x, y), width: side, height: side),
          paint);
      if (depth > 0) {
        canvas.drawImageRect(
            art,
            artSrc,
            Rect.fromCenter(
                center: Offset(x, y),
                width: lantern.size * (depth == 2 ? 0.7 : 1),
                height: lantern.size * (depth == 2 ? 0.7 : 1) * 96 / 88),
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
    final steps = beat == RecapHillBeat.steps;
    var pose = stage.world.clock % RecapTimings.blinkEvery < RecapTimings.blink
        ? RecapPose.blink
        : RecapPose.happy;
    var bend = 0.0;
    if (steps) {
      if (t < _topAt) {
        pose = RecapPose.values[RecapPose.walk0.index + (t * 8).floor() % 8];
      } else if (t > _letGo) {
        pose = RecapPose.thinking;
      }
      bend = sin(pi * recapSpan(t, _topAt, _topAt + 0.9));
    } else if (t > _wave) {
      // Looking out at the sunrise.
      pose = RecapPose.side;
    }
    final base = RecapStage.feet(height);
    canvas.save();
    canvas.translate(feet.dx, feet.dy - (t < _topAt ? 0 : breath * size));
    canvas.rotate(0.2 * bend + slope);
    canvas.scale(size, size * (1 - 0.14 * bend));
    canvas.translate(-RecapDimens.tortyX, -base);
    stage.torty(canvas, height, pose);
    canvas.restore();
  }

  void dispose() {
    _group.dispose();
    _dialog?.dispose();
    _glow.dispose();
    _soft.dispose();
  }
}
