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
/// and the look up that comes down on the ending's path.
enum RecapHillBeat { steps, trees, down }

/// One lantern of the many.
class _Lantern {
  _Lantern(this.kind, this.rest, this.at, this.phase);

  /// 0 back, 1 middle, 2 front.
  final int kind;

  /// Where it starts, when it comes out and where its flicker starts.
  final Offset rest;
  final double at, phase;
}

class RecapHillView {
  RecapHillView(this.beat, this.data, this.stage, double textScale) {

    final type = RecapType.of(5);
    const cream = RecapType.light, crimson = Color(0xFFC4163B);
    const white = RecapColors.opaque, navy = Color(0xFF14235C);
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
          '${(data.communitySteps / 1e9).toStringAsFixed(1)}'
              '\u00A0${RecapStrings.billion}',
          type.displayAt(RecapLayout.number).copyWith(color: white)
        )
      ], at: _answers + 0.25, block: crimson),
      RecapSkyRow([(RecapStrings.stepsOnly, hero)], at: _answers + 0.45),
    ], textScale);
    _second = RecapSkyGroup([
      RecapSkyRow([(RecapStrings.planted, lead.copyWith(color: navy))],
          at: _says),
      RecapSkyRow([
        (
          NumberFormat.decimalPattern('en_IN').format(data.communityTrees),
          type
              .displayAt(RecapLayout.longNumber)
              .copyWith(color: white)
        )
      ], at: _says + 0.2, block: crimson),
      RecapSkyRow(
          [(RecapStrings.treesWord, hero.copyWith(color: navy))],
          at: _says + 0.4),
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
    if (beat == RecapHillBeat.down) {
      TextStyle dark(TextStyle style) => style.copyWith(color: navy);
      _ending = RecapSkyGroup([
        RecapSkyRow([
          (
            RecapStrings.whatAYear(data.userName),
            dark(type.bodyAt(RecapLayout.support))
          )
        ], at: _counted),
        RecapSkyRow([
          (
            NumberFormat.decimalPattern('en_IN').format(data.totalSteps),
            type.displayAt(RecapLayout.longNumber).copyWith(color: white)
          )
        ], at: _counted + 0.8, block: crimson, gap: RecapLayout.punch),
        RecapSkyRow(
            [(RecapStrings.everyOne, dark(type.bodyAt(RecapLayout.support)))],
            at: _counted + 1),
      ], textScale);
    }
    label = switch (beat) {
      RecapHillBeat.steps => '$said ${_first.label}',
      RecapHillBeat.trees => _second.label,
      RecapHillBeat.down => _ending!.label,
    };
  }

  final RecapHillBeat beat;
  final RecapDataEntity data;
  final RecapStage stage;
  late final RecapSkyGroup _first, _second;
  late final TextPainter _name;
  RecapDialog? _dialog;
  RecapSkyGroup? _ending;
  late final String label;

  /// On the way down: the words, then about a second after they land, what he
  /// asks.
  static const double _counted = 1.5;
  static const double asks = _counted + 2.5;

  static const double _climbAt = 0, _topAt = 3.8;

  /// Only sky for a moment, then the camera comes down, and as long to go up.
  static const double _skyOnly = 0.2, _tilt = 1.2;

  /// His lantern goes, and then the valley answers.
  static const double _letGo = 5.4, _answers = 6.6;

  static const double _wave = 1.2, _waveFor = 1.8, _says = 3;
  static const double tail = 0.2;

  /// The trees' screen goes on to look up into the morning.
  static const double tiltTail = 1.4;

  /// When he stops on the path, and how fast he walks to there.
  static const double arrives = 4.8, _pace = 60;

  static double restFor(RecapHillBeat beat, RecapDataEntity data) =>
      beat == RecapHillBeat.steps ? _answers + 3.4 : 6.8;

  static double _ease(double t, double from, double to) =>
      Curves.easeInOut.transform(recapSpan(t, from, to));

  double _previous = 0;
  double _covered = 0;

  void advance(double time, double leaveAt, double dt, RecapKeys keys) {
    _dialog?.sound(_previous, time, leaveAt, keys);
    final down = beat == RecapHillBeat.down;
    // Its path is in its own colours from the first frame it shows.
    if (down && _previous == 0 && _covered == 0) {
      stage.world.startIn(RecapSeason.openSky);
    }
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
      // The path moves under him until he stops.
      final covered = _walked(time);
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

  static double _walked(double t) => _pace * min(t, arrives);

  /// 0 looking at the ground, 1 at only sky, coming down.
  static double _comingDown(double t) =>
      1 - _ease(t, _skyOnly, _skyOnly + _tilt);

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
        RecapDimens.screen(height),
        Paint()
          ..shader = ui.Gradient.linear(Offset.zero, Offset(0, height),
              [for (final c in colours) c.withValues(alpha: alpha)], _stops));
  }

  /// The sky of the hill's foot, for the chapter before to settle into.
  static void dusk(Canvas canvas, double height, double alpha) =>
      _gradient(canvas, height, _duskSky, alpha);

  /// The street's sky turning to night as the camera tilts up, [k] of the way.
  static void lookUp(
      Canvas canvas, RecapStage stage, double height, double k) {
    final dusk = _duskSky;
    _gradient(
        canvas,
        height,
        [for (var i = 0; i < 5; i++) Color.lerp(dusk[i], _night[i], k)!],
        k);
    _starry(canvas, stage, height, k);
  }

  static void _starry(
      Canvas canvas, RecapStage stage, double height, double alpha) {
    if (alpha <= 0) return;
    final clock = stage.world.clock;
    for (final (i, star) in _stars.indexed) {
      final fade = i % 6 == 0 ? 0.6 + 0.4 * sin(clock * 0.9 + i) : 1.0;
      final side = i % 4 == 0 ? 3.0 : 2.0;
      canvas.drawRect(
          Rect.fromLTWH(star.dx * RecapDimens.designWidth,
              star.dy * height * 0.68, side, side),
          Paint()
            ..isAntiAlias = false
            ..color =
                (i % 3 == 0 ? const Color(0xFFA9B8F0) : RecapColors.opaque)
                    .withValues(alpha: alpha * fade));
    }
    stage.vector(canvas, 'night_moon', _moon, alpha);
  }

  /// Pebbles and blades in the turf: across, and how deep under the grass.
  static final List<Offset> _tufts = _scatter(Random(13), 80, 20, tall: 220);

  /// The hill in the same chunky pixels as the other lands: stepped columns,
  /// a light grass line and darker tufts and patches.
  static void _land(
      Canvas canvas, double height, double climb, double dawn) {
    Color shade(int night, int day) =>
        Color.lerp(Color(night), Color(day), dawn)!;
    final base = shade(0xFF24388A, 0xFF5FA04E),
        line = shade(0xFF3F5BB5, 0xFF8FD05A),
        second = shade(0xFF34499F, 0xFF76B85C),
        dark = shade(0xFF1B2C70, 0xFF4A8540),
        patch = shade(0xFF2A4092, 0xFF549447);
    final paint = Paint()..isAntiAlias = false;
    void block(double x, double y, double w, double h, Color colour) =>
        canvas.drawRect(Rect.fromLTWH(x, y, w, h), paint..color = colour);
    double step(double x) => (_ground(height, x, climb) / 4).round() * 4;
    const w = RecapDimens.designWidth;
    // The steps travel with the hill.
    final ahead = _ahead * (1 - climb);
    for (var x = ahead % 8 - 8; x < w; x += 8) {
      final top = step(x + 4);
      block(x, top, 8, height - top, base);
      block(x, top, 8, 4, line);
      block(x, top + 4, 8, 4, second);
      block(x, top + 30, 8, 4, patch);
    }
    for (final (i, at) in _tufts.indexed) {
      final x = ((at.dx * (w + 40) + ahead) % (w + 40) - 20).roundToDouble();
      final y = step(x) + 14 + at.dy * 200;
      if (y > height) continue;
      if (i % 3 == 0) {
        block(x, y, 16, 4, dark);
        block(x + 4, y + 4, 12, 4, patch);
      } else if (i % 3 == 1) {
        block(x, y, 2, 6, line);
        block(x + 4, y - 2, 2, 8, line);
        block(x + 8, y + 1, 2, 5, line);
      } else {
        block(x, y, 6, 4, i.isEven ? dark : patch);
      }
    }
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

  /// The three depths, far to near: how big, how far the glow reaches and how
  /// strong it is, how fast it drifts up and how much night lies over it.
  static const List<(Size, double, double, double, double)> _depths = [
    (Size(14, 18), 0, 0, 3, 0.45),
    (Size(22, 28), 22, 0.25, 4.5, 0.2),
    (Size(32, 40), 37, 0.6, 6, 0),
  ];

  /// Back, middle and front.
  static const List<int> _many = [14, 9, 5];

  /// The band they drift round in, from just off the top.
  static const double _ceiling = -40;

  /// Spread evenly over the whole screen, placed once for [height].
  List<_Lantern> _placed(double height) {
    if (_lanterns != null && _lanternsFor == height) return _lanterns!;
    _lanternsFor = height;
    final random = Random(7);
    final tall = height - 60;
    final spots = [
      for (final at in _scatter(
          random, _many.reduce((a, b) => a + b), 66,
          tall: tall))
        Offset(18 + at.dx * (RecapDimens.designWidth - 36), 40 + at.dy * tall)
    ]..shuffle(random);
    // The front ones lean low, some of them over the mountain.
    final low = [...spots]..sort((a, b) => b.dy.compareTo(a.dy));
    final front = [
      ...(low.take(9).toList()..shuffle(random)).take(3),
    ];
    front.addAll(
        spots.where((at) => !front.contains(at)).take(_many[2] - front.length));
    final others = spots.where((at) => !front.contains(at)).toList();
    return _lanterns = [
      for (final (i, at) in [
        ...others.take(_many[0]),
        ...others.skip(_many[0]),
        ...front,
      ].indexed)
        _Lantern(
            i < _many[0] ? 0 : (i < _many[0] + _many[1] ? 1 : 2),
            at,
            random.nextDouble() * 2,
            random.nextDouble() * 2 * pi),
    ];
  }

  /// What no lantern may pass behind or over: the words, the progress bar, the
  /// name, the moon and his face.
  List<Rect> _clear(double height, double textTop) => [
        ..._first.boxes(textTop),
        const Rect.fromLTRB(0, -100, RecapDimens.designWidth, 56),
        Rect.fromCenter(
            center: Offset(RecapDimens.designWidth / 2, _nameAt(height)),
            width: _name.width,
            height: _name.height),
        _moon,
        Rect.fromLTRB(RecapDimens.tortyX - 36, _peak(height) - 96,
            RecapDimens.tortyX + 36, _peak(height) - 30),
      ];

  /// How far the climb has got.
  double _climb(double t) =>
      beat == RecapHillBeat.steps ? _ease(t, _climbAt, _topAt) : 1;

  /// Under the progress bar, where the design has it.
  static double _nameAt(double height) => height * 121 / 844;

  /// Well clear of the name, where the design has it, ending above his head.
  double _textTop(RecapSkyGroup group, double height) {
    final floor = _peak(height) - RecapDimens.torty.height * _small;
    final tall = group.bottom(height, floor) - group.top(height, floor);
    return max(_nameAt(height) + 24,
        min(height * 228 / 844, floor - 24 - tall));
  }

  /// Where the dialog's foot sits over him on the way down.
  double foot(double t, double height) =>
      RecapStage.headTop(height) -
      RecapDimens.dialogGap +
      height * _comingDown(t);

  void paint(Canvas canvas, double t, double height, double leaveAt,
      {required double breath}) {
    const w = RecapDimens.designWidth;
    const x = RecapDimens.tortyX;
    final whole = RecapDimens.screen(height);
    canvas.save();
    canvas.clipRect(whole);
    if (beat == RecapHillBeat.down) {
      _path(canvas, t, height, breath);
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

    // How far the camera is tilted up off the hill.
    final up = steps
        ? _comingDown(t)
        : _ease(t - leaveAt, 0.25, 0.25 + _tilt);
    final drop = up * height;
    _sky(canvas, height, dawn, firstEnd, drop);
    if (!steps) _morningClouds(canvas, height, up);
    canvas.save();
    canvas.translate(0, drop);
    if (dawn > 0.3) _sun(canvas, height, dawn, 1);
    if (!steps) _greenery(canvas, height, dawn);
    canvas.restore();
    // His lantern and all the others go up and away as the trees' screen
    // begins.
    final away = steps ? 0.0 : t;
    canvas.save();
    canvas.translate(0, drop);
    final lanterns = _placed(height);
    final clear = _clear(height, firstTop);
    // The far and middle ones rise from behind the mountain; the near ones
    // float in front of it.
    _fly(canvas, height, lit, away, lanterns, clear, const [0, 1]);
    _land(canvas, height, climb, dawn);
    if (!steps) _planted(canvas, height, t);
    _fly(canvas, height, lit, away, lanterns, clear, const [2]);

    final feet = Offset(x, _ground(height, x, climb));
    final size = 1 - (1 - _small) * climb;
    final slope = atan(
        (_ground(height, x + 12, climb) - _ground(height, x - 12, climb)) / 24);
    _torty(canvas, height, t, feet, size, slope * 0.4, breath);
    if (steps) {
      _lantern(canvas, height, t, firstEnd);
    } else if (t < 3) {
      canvas.translate(
          0, -height * Curves.easeInCubic.transform(recapSpan(t, 0.3, 3)));
      _lantern(canvas, height, since + t, firstEnd);
    }
    canvas.restore();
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
          Offset((w - _name.width) / 2, _nameAt(height) - _name.height / 2));
      canvas.restore();
    }
    _words(canvas, t, textTop, t - leaveAt);
    _dialog?.paint(canvas, t, height, leaveAt,
        foot: feet.dy - RecapDimens.torty.height * size - 26 + drop);
    // Up in the morning sky until the tap.
    _ending?.paint(canvas, t,
        _ending!.top(height, RecapStage.feet(height) - 250), t - leaveAt);
  }

  /// The group, its number lit from inside on the first screen and shone
  /// across once on the second.
  void _words(Canvas canvas, double t, double top, double exit) {
    final steps = beat == RecapHillBeat.steps;
    final group = steps ? _first : _second;
    final boxes = group.boxes(top);
    final number = boxes[1];
    final gone = 1 - recapSpan(exit, 0, RecapLayout.leave);
    // One slow breath every 3s.
    final breath = 0.5 - 0.5 * cos(stage.world.clock * 2 * pi / 3);
    final shown = steps
        ? recapSpan(t, _answers + 0.25, _answers + 0.8) * gone
        : 0.0;
    if (shown > 0) {
      final reach = number.width * 0.85;
      canvas.save();
      canvas.translate(number.center.dx, number.center.dy);
      canvas.scale(1, 0.65);
      canvas.drawCircle(
          Offset.zero,
          reach,
          Paint()
            ..shader = ui.Gradient.radial(Offset.zero, reach, [
              const Color(0xFFFFB45C)
                  .withValues(alpha: (0.25 + 0.2 * breath) * shown),
              const Color(0x00FFB45C),
            ]));
      canvas.restore();
    }
    canvas.saveLayer(null, Paint());
    group.paint(canvas, t, top, exit);
    // Only the digits take what is painted over them.
    if (shown > 0) {
      canvas.drawRect(
          number,
          Paint()
            ..blendMode = BlendMode.srcATop
            ..color = const Color(0xFFFFF4C8)
                .withValues(alpha: 0.22 * breath * shown));
    }
    final shine = steps ? 0.0 : recapSpan(t, _says + 0.8, _says + 1.6);
    if (shine > 0 && shine < 1) {
      final x = number.left - 30 + (number.width + 60) * shine;
      canvas.drawRect(
          number,
          Paint()
            ..blendMode = BlendMode.srcATop
            ..shader = ui.Gradient.linear(
                Offset(x - 18, number.top), Offset(x + 18, number.top + 14),
                const [
                  Color(0x00FFFFFF),
                  Color(0xCCFFFFFF),
                  Color(0x00FFFFFF),
                ],
                const [
                  0,
                  0.5,
                  1
                ]));
    }
    canvas.restore();
  }

  /// Down out of the morning sky onto the sunny path, where he is walking.
  void _path(Canvas canvas, double t, double height, double breath) {
    final up = _comingDown(t);
    stage.paint(canvas, height, ground: false);
    // The hill's morning, giving way to the path's own sky as he walks.
    _gradient(canvas, height, _morning,
        1 - _ease(t, _skyOnly + _tilt, arrives));
    _morningClouds(canvas, height, up);
    canvas.save();
    canvas.translate(0, up * height);
    stage.land(canvas, height);
    var pose = stage.world.clock % RecapTimings.blinkEvery < RecapTimings.blink
        ? RecapPose.blink
        : RecapPose.happy;
    var lift = breath;
    if (t < arrives - 0.15) {
      pose = RecapPose
          .values[RecapPose.walk0.index + (_walked(t) ~/ 5) % 8];
      lift = 0;
    }
    stage.torty(canvas, height, pose, lift: lift);
    canvas.restore();
  }

  /// Two soft clouds that pass as the camera tilts; where they hang at only
  /// sky is the same for both screens.
  void _morningClouds(Canvas canvas, double height, double up) {
    if (up <= 0) return;
    final paint = Paint()
      ..isAntiAlias = false
      ..color = const Color(0xCCFFFFFF);
    for (final (x, y, wide) in const [(30.0, 0.24, 96.0), (210.0, 0.58, 120.0)]) {
      final top = height * (y - (1 - up));
      canvas.drawRect(
          Rect.fromLTWH(x + wide * 0.25, top, wide * 0.45, 10), paint);
      canvas.drawRect(
          Rect.fromLTWH(x + wide * 0.1, top + 10, wide * 0.75, 8), paint);
      canvas.drawRect(Rect.fromLTWH(x, top + 18, wide, 10), paint);
    }
  }

  void _sky(Canvas canvas, double height, double dawn, double textEnd,
      double drop) {
    _gradient(
        canvas,
        height,
        [
          for (var i = 0; i < 5; i++)
            dawn < 0.5
                ? Color.lerp(_night[i], _rising[i], dawn * 2)!
                : Color.lerp(_rising[i], _morning[i], dawn * 2 - 1)!
        ],
        1);
    final night = 1 - dawn;
    if (night > 0) {
      _starry(canvas, stage, height, night);
      // Both below the words, so they never pass behind them.
      final high = max(height * 0.3, textEnd + 18);
      final drift = 12 * sin(stage.world.clock * 0.07);
      _cloud(canvas, Offset(-53 + drift, high + drop), false, night);
      _cloud(canvas, Offset(254 - drift, high + height * 0.15 + drop), true,
          night);
    }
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

  void _greenery(Canvas canvas, double height, double dawn) {
    if (dawn <= 0) return;
    final paint = Paint()..isAntiAlias = false;
    double snap(double v) => (v / 4).round() * 4;
    for (final (x, size) in _bushes) {
      final left = snap(x - size), foot = snap(_ground(height, x)) + 4;
      final wide = snap(size * 2), tall = snap(size);
      canvas.drawRect(Rect.fromLTWH(left, foot - tall, wide, tall),
          paint..color = const Color(0xFF9CC78C).withValues(alpha: dawn));
      canvas.drawRect(
          Rect.fromLTWH(left + 4, foot - tall - 4, wide - 8, 4),
          paint..color = const Color(0xFFB8DAA8).withValues(alpha: dawn));
    }
  }

  /// The trees on his hill, a wave outward from him.
  void _planted(Canvas canvas, double height, double t) {
    for (final tree in _trees) {
      final far = (tree.dx - RecapDimens.tortyX).abs() / 260;
      final from = _wave + far.clamp(0.0, 1.0) * (_waveFor - 0.5);
      final grown =
          Curves.easeOutCubic.transform(recapSpan(t, from, from + 0.5));
      if (grown <= 0) continue;
      final wide = (24 + tree.dy / 100 * 14) * grown;
      stage.vector(
          canvas,
          'round_tree',
          Rect.fromLTWH(
              tree.dx - wide / 2,
              _ground(height, tree.dx) + tree.dy - wide * 1.27,
              wide,
              wide * 1.27));
    }
  }

  /// A lantern [kind] deep at [at], in whatever glow that depth has.
  void _skyLantern(
      Canvas canvas, int kind, Offset at, double alpha, double flicker) {
    if (alpha <= 0) return;
    final (size, reach, glow, _, night) = _depths[kind];
    if (glow > 0) {
      final heart = at + Offset(0, size.height * 0.075);
      const warm = Color(0xFFFFB04A);
      canvas.drawCircle(
          heart,
          reach,
          Paint()
            ..shader = ui.Gradient.radial(heart, reach, [
              warm.withValues(alpha: glow * alpha * flicker),
              warm.withValues(alpha: glow * 0.4 * alpha * flicker),
              warm.withValues(alpha: 0),
            ], const [
              0,
              0.5,
              1
            ]));
    }
    stage.sprite(
        canvas,
        stage.art.lanterns[kind],
        Rect.fromCenter(center: at, width: size.width, height: size.height),
        alpha,
        night > 0 ? const Color(0xFF0F1B4D).withValues(alpha: night) : null);
  }

  /// The lanterns [depths] deep, drifting up and round, each fading out before
  /// it reaches anything it must not cross and back in above it.
  void _fly(Canvas canvas, double height, double lit, double away,
      List<_Lantern> lanterns, List<Rect> clear, List<int> depths) {
    if (lit <= 0) return;
    final clock = stage.world.clock;
    for (final (i, lantern) in lanterns.indexed) {
      if (lit < lantern.at || !depths.contains(lantern.kind)) continue;
      final since = lit - lantern.at;
      final (size, _, _, speed, _) = _depths[lantern.kind];
      final x = lantern.rest.dx + sin(clock * 0.5 + lantern.phase) * 2;
      final round = height + size.height - _ceiling;
      final drifted =
          _ceiling + (lantern.rest.dy - _ceiling - speed * since) % round;
      // Up and out of the top once the next screen begins.
      final delay = (i % 7) * 0.07;
      final up = Curves.easeInCubic
              .transform(recapSpan(away, 0.2 + delay, 2.4 + delay)) *
          (drifted + 80);
      final y = drifted + 30 * exp(-since / 0.9) - up;
      if (y < -size.height) continue;
      var alpha = recapSpan(since, 0, 0.8);
      final box = Rect.fromCenter(
          center: Offset(x, y), width: size.width, height: size.height);
      for (final keep in clear) {
        if (box.right < keep.left - 6 || box.left > keep.right + 6) continue;
        final apart = max(0.0, max(keep.top - box.bottom, box.top - keep.bottom));
        alpha *= recapSpan(apart, 4, 28);
      }
      _skyLantern(canvas, lantern.kind, Offset(x, y), alpha,
          0.85 + 0.15 * sin(clock * (3 + lantern.phase) + lantern.phase));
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
    // Dark until it takes.
    if (lit < 1) {
      final (size, _, _, _, _) = _depths[2];
      stage.sprite(
          canvas,
          stage.art.lanterns[2],
          Rect.fromCenter(center: at, width: size.width, height: size.height),
          here * 0.35);
    }
    _skyLantern(canvas, 2, at, lit, 1);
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
      // Facing us all the way through.
      case RecapHillBeat.trees || RecapHillBeat.down:
        break;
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
    _ending?.dispose();
    _name.dispose();
    _dialog?.dispose();
  }
}
