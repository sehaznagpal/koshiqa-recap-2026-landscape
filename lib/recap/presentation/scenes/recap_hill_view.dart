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
import 'package:koshiqa/recap/domain/entities/recap_data_entity.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/art/recap_stage.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_keys.dart';
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_dialog.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_script.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_stat_view.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_village_view.dart';
import 'package:koshiqa/recap/presentation/world/recap_world.dart';

/// Koshiqa's two taps: the lanterns, then the trees at dawn.
enum RecapHillBeat { steps, trees }

/// One lantern of the many.
class _Lantern {
  _Lantern(Random random, this.depth, this.at)
      : x = random.nextDouble() * RecapDimens.designWidth,
        y = random.nextDouble(),
        phase = random.nextDouble() * 2 * pi,
        size = switch (depth) {
          0 => 3 + random.nextDouble() * 4,
          1 => 12 + random.nextDouble() * 10,
          _ => 54 + random.nextDouble() * 30,
        },
        speed = switch (depth) {
          0 => 3 + random.nextDouble() * 4,
          1 => 9 + random.nextDouble() * 8,
          _ => 18 + random.nextDouble() * 10,
        };

  /// 0 far, 1 middle, 2 close.
  final int depth;

  /// Seconds after the valley answers that it begins to show.
  final double at;
  final double x, y, phase, size, speed;
}

class RecapHillView {
  RecapHillView(this.beat, this.data, this.stage, double textScale) {
    final random = Random(7);
    // One, then three, then hundreds.
    double when(int i) => i == 0
        ? 0
        : (i < 4 ? 0.5 : 1 + 3 * sqrt(random.nextDouble()));
    _lanterns = [
      for (var i = 0; i < 90; i++) _Lantern(random, 1, when(i)),
      for (var i = 0; i < 240; i++)
        _Lantern(random, 0, 1 + 3 * sqrt(random.nextDouble())),
      for (var i = 0; i < 7; i++)
        _Lantern(random, 2, 2 + 2 * random.nextDouble()),
    ];
    _glow = _spot(const Color(0xFFFFC24A), 64, 0.0);
    _soft = _spot(const Color(0xFFFFB45C), 64, 0.35);

    final billions = (data.communitySteps / 1e9).toStringAsFixed(1);
    final stat = beat == RecapHillBeat.steps
        ? RecapStat(RecapStrings.together,
            layout: RecapStatLayout.scene,
            number: billions,
            closing: RecapStrings.billionSteps,
            leadAt: _answers,
            numberAt: _answers + 0.2,
            closingAt: _answers + 3.8,
            countFor: 4)
        : RecapStat(RecapStrings.planted,
            layout: RecapStatLayout.lockup,
            grows: true,
            number:
                NumberFormat.decimalPattern('en_IN').format(data.communityTrees),
            unit: RecapStrings.treesWord,
            leadAt: _wave,
            numberAt: _wave + 0.1,
            );
    _text = RecapStatView(
        RecapCue(RecapBeat.stat(stat), 0, restOf(beat)), stage, textScale,
        chapter: 5);
    final said = RecapStrings.lookUp(data.userName);
    if (beat == RecapHillBeat.steps) {
      _dialog = RecapDialog(
          RecapCue(RecapBeat.talk(said), _saidAt, _saidUntil(said)),
          stage,
          textScale,
          chapter: 5,
          waits: false);
    }
    label = [if (_dialog != null) said, stat.label].join(' ');
  }

  final RecapHillBeat beat;
  final RecapDataEntity data;
  final RecapStage stage;
  late final List<_Lantern> _lanterns;
  late final ui.Image _glow, _soft;
  late final RecapStatView _text;
  RecapDialog? _dialog;
  late final String label;

  static const double _saidAt = 3;

  static double _saidUntil(String said) =>
      _saidAt + recapTalkLength(said) + RecapTimings.greetingHold;

  /// When the valley answers: after the words, the lantern picked up and let
  /// go, and a moment with only that one in the sky.
  late final double _answers =
      _saidUntil(RecapStrings.lookUp(data.userName)) + 3.3;

  static const double _wave = 1.8, _waveFor = 3;
  static const double tail = 0.2;

  double restOf(RecapHillBeat beat) =>
      beat == RecapHillBeat.steps ? _answers + 6 : 6.8;

  /// The same, for the script.
  static double restFor(RecapHillBeat beat, RecapDataEntity data) =>
      beat == RecapHillBeat.steps
          ? _saidUntil(RecapStrings.lookUp(data.userName)) + 9.3
          : 6.8;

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
    final way = beat == RecapHillBeat.steps && time < 3;
    stage.world.advance(dt,
        sky: beat == RecapHillBeat.trees && time > 3
            ? RecapSeason.golden
            : (time < 0.3 && beat == RecapHillBeat.steps
                ? RecapSeason.dusk
                : RecapSeason.midnight),
        falling: RecapSeason.openSky,
        targetSpeed: 0,
        blend: 3,
        ground: way ? RecapLandSet.hood : RecapLandSet.open);
    bool crossed(double at) => _previous < at && time >= at && at < leaveAt;
    if (beat == RecapHillBeat.steps) {
      if (crossed(_saidUntil(RecapStrings.lookUp(data.userName)) + 1.6)) {
        keys.cue(RecapKey.up);
      }
    } else if (crossed(1)) {
      keys.cue(RecapKey.o);
    }
    _previous = time;
  }

  /// Where his feet are on the hilltop, and how small he stands there.
  static double _peak(double height) => height - 200;
  static const double _small = 0.65;

  /// The hill's top at [x], near enough for things to stand on it.
  static double _ground(double height, double x) {
    final off = (x - RecapDimens.tortyX) / 135;
    return _peak(height) + 150 * (1 - exp(-off * off));
  }

  void paint(Canvas canvas, double t, double height, double leaveAt,
      {required double breath}) {
    const w = RecapDimens.designWidth;
    const x = RecapDimens.tortyX;
    final whole = Rect.fromLTWH(0, 0, w, height);
    final steps = beat == RecapHillBeat.steps;
    // Lanterns carry on from where the first screen left them.
    final night = steps ? t : restOf(RecapHillBeat.steps) + t;
    final away = steps ? _ease(t, 0, 3) : 1.0;
    final dawn = steps ? 0.0 : _ease(t, _wave, _wave + _waveFor + 0.6);

    canvas.save();
    canvas.clipRect(whole);
    if (away < 1) {
      stage.paint(canvas, height);
      // The houses sink below.
      canvas.save();
      canvas.translate(0, away * 520);
      RecapVillageView.houses(
          canvas, stage, height, RecapVillageView.endShift, (_) => 1);
      canvas.restore();
    }
    _sky(canvas, height, away, dawn);
    final lit = night - _answers;
    _fly(canvas, height, lit, 0, (1 - dawn), t, steps);

    _text.paintBehind(canvas, t, height, leaveAt, ink: RecapColors.opaque);

    // The hill comes up as the camera draws back.
    canvas.save();
    canvas.translate(0, (1 - away) * 460);
    _hill(canvas, height, dawn, steps ? 0 : t);
    _walkers(canvas, height, 1 - dawn);
    canvas.restore();

    _fly(canvas, height, lit, 1, (1 - dawn), t, steps);
    // The whole sky's light on the hill and on him.
    final warm = recapSpan(lit, 0.5, 4) * (1 - dawn);
    final feet = Offset.lerp(Offset(x, RecapStage.feet(height)),
        Offset(x, _peak(height)), away)!;
    if (warm > 0) {
      final centre = feet - const Offset(0, 30);
      canvas.drawCircle(
          centre,
          170,
          Paint()
            ..shader = ui.Gradient.radial(centre, 170, [
              const Color(0xFFFFB45C).withValues(alpha: 0.28 * warm),
              const Color(0x00FFB45C),
            ]));
    }
    _torty(canvas, height, t, feet, 1 - (1 - _small) * away, breath);
    if (steps) {
      _lantern(canvas, height, t);
    } else {
      _sapling(canvas, height, t);
    }
    _fly(canvas, height, lit, 2, (1 - dawn), t, steps);
    canvas.restore();

    // White on the night, deep purple once the sky is light.
    _text.paint(canvas, t, height, leaveAt,
        ink: Color.lerp(RecapColors.opaque, const Color(0xFF2A1458),
            recapSpan(dawn, 0.35, 0.7)));
    _dialog?.paint(canvas, t, height, leaveAt,
        foot: _peak(height) - RecapDimens.torty.height * _small - 26);
  }

  void _sky(Canvas canvas, double height, double alpha, double dawn) {
    if (alpha <= 0) return;
    const night = [Color(0xFF0B0A2A), Color(0xFF171A52), Color(0xFF28327A)];
    const violet = [Color(0xFF3A2D7C), Color(0xFF6E4FA8), Color(0xFFA77BC4)];
    const day = [Color(0xFFAFA6E8), Color(0xFFE8B8D0), Color(0xFFFFC9A0)];
    final colours = [
      for (var i = 0; i < 3; i++)
        (dawn < 0.5
                ? Color.lerp(night[i], violet[i], dawn * 2)!
                : Color.lerp(violet[i], day[i], dawn * 2 - 1)!)
            .withValues(alpha: alpha),
    ];
    final rect = Rect.fromLTWH(0, 0, RecapDimens.designWidth, height);
    canvas.drawRect(
        rect,
        Paint()
          ..shader = ui.Gradient.linear(Offset.zero,
              Offset(0, _peak(height) + 90), colours, const [0, 0.55, 1]));
    final stars = alpha * (1 - dawn);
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
        canvas, 'night_moon', const Rect.fromLTWH(296, 22, 34, 34), stars);
    if (dawn > 0.3) {
      final up = recapSpan(dawn, 0.3, 1);
      final sun = Offset(268, _peak(height) + 130 - 140 * up);
      canvas.drawCircle(
          sun,
          84,
          Paint()
            ..shader = ui.Gradient.radial(sun, 84, const [
              Color(0xCCFFE6A8),
              Color(0x00FFE6A8),
            ]));
      canvas.drawCircle(sun, 26, Paint()..color = const Color(0xFFFFE08A));
    }
  }

  void _hill(Canvas canvas, double height, double dawn, double t) {
    const scale = 0.9;
    final rect = Rect.fromLTWH(RecapDimens.tortyX - 400 * scale,
        _peak(height) - 30 * scale, 784 * scale, 240 * scale);
    stage.vector(canvas, 'hilltop', rect);
    canvas.drawRect(
        Rect.fromLTRB(0, rect.bottom - 1, RecapDimens.designWidth, height),
        Paint()..color = const Color(0xFF1C2E75));
    if (dawn <= 0) return;
    // Green as the day finds it.
    stage.tinted(canvas, 'hilltop', rect,
        const Color(0xFF5FA04E).withValues(alpha: 0.85 * dawn));
    canvas.drawRect(
        Rect.fromLTRB(0, rect.bottom - 1, RecapDimens.designWidth, height),
        Paint()..color = const Color(0xFF5FA04E).withValues(alpha: 0.85 * dawn));
    // A wave of trees, outward from him.
    for (var i = 0; i < 130; i++) {
      final x = (i * 83.0 + i * i * 7) % 370 - 12;
      final down = 8 + (i * 47) % 150;
      final y = _ground(height, x) + down;
      final far = (Offset(x, y) -
                  Offset(RecapDimens.tortyX + 26, _peak(height)))
              .distance /
          360;
      final grown = Curves.easeOutBack.transform(recapSpan(
          t,
          _wave + far.clamp(0.0, 1.0) * (_waveFor - 0.6),
          _wave + far.clamp(0.0, 1.0) * (_waveFor - 0.6) + 0.6));
      if (grown > 0) _tree(canvas, Offset(x, y), grown * (0.6 + down / 240), i);
    }
  }

  void _tree(Canvas canvas, Offset foot, double size, int i) {
    canvas.drawRect(
        Rect.fromLTWH(foot.dx - 1.5 * size, foot.dy - 9 * size, 3 * size,
            9 * size),
        Paint()..color = const Color(0xFF6B4527));
    canvas.drawCircle(
        foot - Offset(0, 14 * size),
        8 * size,
        Paint()
          ..color =
              i.isEven ? const Color(0xFF3F8A3C) : const Color(0xFF6FBF4A));
  }

  /// Walkers with their lanterns, climbing the path below.
  void _walkers(Canvas canvas, double height, double alpha) {
    if (alpha <= 0) return;
    for (final (y, speed, lean) in const [
      (132.0, 7.0, -0.1),
      (62.0, -5.0, 0.08),
    ]) {
      canvas.save();
      canvas.translate(0, height - y);
      canvas.rotate(lean);
      final travel = (stage.world.clock * speed) % 392;
      for (var x = travel - 392; x < 392; x += 392) {
        stage.vector(canvas, 'walkers', Rect.fromLTWH(x, 0, 392, 64), alpha);
      }
      canvas.restore();
    }
  }

  /// Every lantern of one depth.
  void _fly(Canvas canvas, double height, double lit, int depth, double alpha,
      double t, bool steps) {
    if (lit <= 0 || alpha <= 0) return;
    final paint = Paint()..filterQuality = FilterQuality.low;
    final source = depth == 2 ? _soft : _glow;
    final src = Rect.fromLTWH(
        0, 0, source.width.toDouble(), source.height.toDouble());
    final art = stage.art.vector['lantern']!;
    final artSrc =
        Rect.fromLTWH(0, 0, art.width.toDouble(), art.height.toDouble());
    final clock = stage.world.clock;
    // Faint behind the words, once they are up.
    final words = steps ? recapSpan(t, _answers, _answers + 1) : 1.0;
    final top = -60.0;
    final bottom = height * (depth == 0 ? 0.78 : 1.05);
    for (final lantern in _lanterns) {
      if (lantern.depth != depth || lit < lantern.at) continue;
      final since = lit - lantern.at;
      final span = bottom - top;
      final start = height * 0.42 + lantern.y * (bottom - height * 0.42);
      final y = (start - lantern.speed * since - top) % span + top;
      final x = lantern.x +
          sin(clock * (0.5 + depth * 0.2) + lantern.phase) * (3 + depth * 7);
      // In and out gently, never suddenly.
      var a = alpha *
          recapSpan(since, 0, 1.2) *
          recapSpan(y, top, top + 70) *
          recapSpan(bottom - y, 0, 60) *
          (0.85 + 0.15 * sin(clock * (3 + lantern.phase) + lantern.phase));
      final behind = recapSpan(y, 50, 90) * (1 - recapSpan(y, 270, 310));
      a *= 1 - 0.85 * behind * words;
      if (depth == 2) a *= 0.7;
      if (a <= 0.01) continue;
      paint.color = RecapColors.opaque.withValues(alpha: a.clamp(0, 1));
      final side = depth == 1 ? lantern.size * 1.6 : lantern.size * 1.4;
      canvas.drawImageRect(source, src,
          Rect.fromCenter(center: Offset(x, y), width: side, height: side),
          paint);
      if (depth == 1) {
        canvas.drawImageRect(
            art,
            artSrc,
            Rect.fromCenter(
                center: Offset(x, y),
                width: lantern.size,
                height: lantern.size * 96 / 88),
            paint);
      }
    }
  }

  /// Beside him, then lit in his hands, then let go.
  void _lantern(Canvas canvas, double height, double t) {
    final from = _saidUntil(RecapStrings.lookUp(data.userName));
    final ground = Offset(RecapDimens.tortyX + 40, _peak(height) - 4);
    final hands = Offset(RecapDimens.tortyX + 22, _peak(height) - 32);
    var at = Offset.lerp(ground, hands, _ease(t, from, from + 0.8))!;
    final lit = recapSpan(t, from + 0.8, from + 1.2);
    final gone = max(0.0, t - from - 1.6);
    at += Offset(sin(gone * 1.4) * 8, -15 * gone);
    if (t < 3) at += Offset(0, (1 - _ease(t, 0, 3)) * 460);
    if (lit > 0) {
      canvas.drawCircle(
          at,
          46,
          Paint()
            ..shader = ui.Gradient.radial(at, 46, [
              const Color(0xFFFFB45C).withValues(alpha: 0.6 * lit),
              const Color(0x00FFB45C),
            ]));
    }
    // Dark until it takes.
    canvas.drawRect(Rect.fromCenter(center: at, width: 12, height: 16),
        Paint()..color = const Color(0xFF6B4527));
    stage.vector(canvas, 'lantern',
        Rect.fromCenter(center: at, width: 34, height: 37), lit);
  }

  /// Pressed into the hilltop, the first of them.
  void _sapling(Canvas canvas, double height, double t) {
    final grown = Curves.easeOutBack.transform(recapSpan(t, 1, 1.9));
    if (grown <= 0) return;
    const x = RecapDimens.tortyX + 30;
    _tree(canvas, Offset(x, _ground(height, x) + 3), 1.7 * grown, 1);
  }

  void _torty(Canvas canvas, double height, double t, Offset feet, double size,
      double breath) {
    final steps = beat == RecapHillBeat.steps;
    var pose = stage.world.clock % RecapTimings.blinkEvery < RecapTimings.blink
        ? RecapPose.blink
        : RecapPose.happy;
    var bend = 0.0;
    if (steps) {
      final from = _saidUntil(RecapStrings.lookUp(data.userName));
      if (t < 2.4) {
        pose = RecapPose.values[RecapPose.walk0.index + (t * 6).floor() % 8];
      } else if (t > from + 1.6) {
        pose = RecapPose.thinking;
      }
      bend = sin(pi * recapSpan(t, from - 0.2, from + 0.7));
    } else {
      bend = sin(pi * recapSpan(t, 0.2, 1.2));
      // Looking out at the sunrise.
      if (t > _wave) pose = RecapPose.side;
    }
    final base = RecapStage.feet(height);
    canvas.save();
    canvas.translate(feet.dx, feet.dy - breath * size);
    canvas.rotate(0.2 * bend);
    canvas.scale(size, size * (1 - 0.14 * bend));
    canvas.translate(-RecapDimens.tortyX, -base);
    stage.torty(canvas, height, pose);
    canvas.restore();
  }

  void dispose() {
    _text.dispose();
    _dialog?.dispose();
    _glow.dispose();
    _soft.dispose();
  }
}
