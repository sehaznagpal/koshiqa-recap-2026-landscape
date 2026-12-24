import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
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
import 'package:koshiqa/recap/presentation/scenes/recap_item_card.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_script.dart';
import 'package:koshiqa/recap/presentation/world/recap_world.dart';

/// The items on the clouds, in the order he climbs to them.
List<RecapItem> recapSideItems(RecapDataEntity data) => [
      if (data.tortyHours > 0) RecapItem.whistle,
      if (data.matchesWon > 0) RecapItem.gloves,
      if (data.bingoCards > 0) RecapItem.bingo,
      if (data.sunMornings > 0) RecapItem.clock,
      if (data.triedEverything) RecapItem.backpack,
    ];

RecapCard _cardFor(RecapItem item, RecapDataEntity data) => switch (item) {
      RecapItem.whistle => RecapCard.side(RecapCardKind.whistle,
          lead: RecapStrings.cameToHour,
          total: data.tortyHours,
          tail: RecapStrings.noticed),
      RecapItem.gloves => RecapCard.side(RecapCardKind.gloves,
          lead: RecapStrings.youWon,
          total: data.matchesWon,
          count: data.matchesPlayed,
          tail: RecapStrings.ofMatches(data.matchesPlayed)),
      RecapItem.bingo => RecapCard.side(RecapCardKind.bullseye,
          lead: RecapStrings.youFinished,
          total: data.bingoCards,
          tail: RecapStrings.bullseye),
      RecapItem.clock => RecapCard.side(RecapCardKind.clock,
          lead: RecapStrings.upFor,
          total: data.sunMornings,
          tail: RecapStrings.sunKnows),
      _ => const RecapCard.side(RecapCardKind.backpack,
          lead: RecapStrings.youTried,
          hero: RecapStrings.everything,
          tail: RecapStrings.buildMore,
          places: RecapStrings.tried),
    };

/// The tunnel, the climb through the clouds and the way back down. One screen
/// to an item, then one for the way down.
class RecapSideView {
  RecapSideView(this.step, this.data, this.stage, double textScale)
      : items = recapSideItems(data) {
    if (step == 0) {
      _dialog = RecapDialog(
          RecapCue(const RecapBeat.talk(RecapStrings.hiddenGems), _saidAt,
              _saidUntil),
          stage,
          textScale,
          chapter: 3,
          waits: false);
    }
    if (step < items.length) {
      _card = RecapItemCard(_cardFor(items[step], data), stage,
          ink: _boxed(items[step]) ? null : _inkAt((step + 1).toDouble()),
          left: step.isEven);
    }
  }

  final int step;
  final RecapDataEntity data;
  final RecapStage stage;
  final List<RecapItem> items;
  RecapDialog? _dialog;
  RecapItemCard? _card;

  String get label => [
        if (step == 0) RecapStrings.hiddenGems,
        if (step < items.length) _card!.card.label,
      ].join(' ');

  static bool _boxed(RecapItem item) =>
      item == RecapItem.gloves || item == RecapItem.backpack;

  // Screen times.

  static const double _saidAt = 0.5;
  static final double _saidUntil = _saidAt +
      recapTalkLength(RecapStrings.hiddenGems) +
      RecapTimings.greetingHold;

  /// He stands at the tunnel until the words have been held and gone.
  static const double _arrives = 4;
  static final double _pause = max(0, _saidUntil + 0.2 - _arrives);
  static double _way(double t) => t - (t - _arrives).clamp(0.0, _pause);

  /// The way in, before the first jump.
  static final double _intro = 15.2 + _pause;
  static const double _look = 0.9;
  static const double _react = 4;
  static const double _drop = 0.6;
  static const double _down = 11;

  static double _from(int step) => step == 0 ? _intro : 0;
  static double _jumpTime(RecapItem item) =>
      item == RecapItem.clock ? 2.2 : 1.5;

  static double _landAt(int step, RecapItem item) =>
      _from(step) + _look + _jumpTime(item);

  /// When the screen waits for its tap, or for the way down, ends.
  static double restOf(int step, List<RecapItem> items) {
    if (step >= items.length) return _down;
    final item = items[step];
    return _landAt(step, item) +
        _react +
        RecapItemCard.settleOf(switch (item) {
          RecapItem.whistle => RecapCardKind.whistle,
          RecapItem.gloves => RecapCardKind.gloves,
          RecapItem.bingo => RecapCardKind.bullseye,
          RecapItem.clock => RecapCardKind.clock,
          _ => RecapCardKind.backpack,
        });
  }

  static const double tail = _drop;

  // The staircase: cloud 0 carries him up, cloud k holds item k.

  static const double _rise = 150, _run = 150;
  static const List<double> _widths = [176, 160, 184, 156, 170, 164];

  /// How far below cloud 0 the night ground lies, in steps.
  static const double _ground = -3;

  static const List<List<Color>> _skies = [
    [Color(0xFF120C3A), Color(0xFF231A5E), Color(0xFF3A2D7C)],
    [Color(0xFF3B2477), Color(0xFF59379A), Color(0xFF7D52B5)],
    [Color(0xFF9C84D6), Color(0xFFBBA4E6), Color(0xFFD8C6F2)],
    [Color(0xFFF29CC0), Color(0xFFF9BACF), Color(0xFFFFD9DC)],
    [Color(0xFFFFBE5C), Color(0xFFFFD884), Color(0xFFFFEFC0)],
  ];

  List<Color> _skyAt(double level) {
    final at = (level / max(1, items.length)).clamp(0.0, 1.0) *
        (_skies.length - 1);
    final low = min(at.floor(), _skies.length - 2);
    return [
      for (var i = 0; i < 3; i++)
        Color.lerp(_skies[low][i], _skies[low + 1][i], at - low)!,
    ];
  }

  Color _inkAt(double level) => _skyAt(level).first.computeLuminance() > 0.22
      ? const Color(0xFF2A1458)
      : RecapColors.opaque;

  double _ease(double t, double from, double to) =>
      Curves.easeInOut.transform(recapSpan(t, from, to));

  double _previous = 0;
  double _covered = 0;

  /// Ground covered on foot.
  double _walked(double time) {
    final t = step == 0 ? _way(time) : time;
    if (step == 0) {
      return 300 * _ease(t, 0, 4) +
          150 * recapSpan(t, 5.6, 8.8) +
          30 * recapSpan(t, 9.4, 10.2);
    }
    if (step == items.length) return 250 * _ease(t, 5, 8.2);
    return 0;
  }

  void advance(double time, double leaveAt, double dt, RecapKeys keys) {
    final down = step == items.length;
    final season = step == 0 && _way(time) < 9
        ? RecapSeason.golden
        : down
            ? RecapSeason.blossom
            : RecapSeason.midnight;
    stage.world.advance(dt,
        sky: season,
        falling: season,
        targetSpeed: 0,
        ground: down ? RecapLandSet.bloom : RecapLandSet.mp);
    final covered = _walked(time);
    if (time >= _previous) stage.world.scroll += covered - _covered;
    _covered = covered;
    bool crossed(double at) => _previous < at && time >= at && at < leaveAt;
    _dialog?.sound(_previous, time, leaveAt, keys);
    if (step < items.length) {
      final land = _landAt(step, items[step]);
      if (crossed(_from(step) + _look)) keys.cue(RecapKey.up);
      if (crossed(land + 0.9)) keys.cue(RecapKey.o);
      if (crossed(land + _react)) keys.buzz();
    }
    _previous = time;
  }

  void paint(Canvas canvas, double t, double height, double leaveAt,
      {required double breath, VoidCallback? behind}) {
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, RecapDimens.designWidth, height));
    if (step >= items.length) {
      _wayDown(canvas, t, height, breath);
    } else if (step == 0 && _way(t) < 9.4) {
      _wayIn(canvas, _way(t), height, breath, behind,
          waiting: t > _arrives && t < _arrives + _pause);
    } else {
      _clouds(canvas, t, height, leaveAt, breath);
    }
    canvas.restore();
    _dialog?.paint(canvas, t, height, leaveAt);
  }

  // Shared pieces.

  void _fill(Canvas canvas, double height, List<Color> sky) {
    canvas.drawRect(
        Rect.fromLTWH(0, 0, RecapDimens.designWidth, height),
        Paint()
          ..shader = ui.Gradient.linear(
              Offset.zero, Offset(0, height), sky, const [0, 0.55, 1]));
  }

  void _stars(Canvas canvas, double height, double alpha, double drift) {
    if (alpha <= 0) return;
    for (var i = 0; i < 40; i++) {
      final x = (i * 97.0) % RecapDimens.designWidth;
      final y = (i * 61.0 + drift) % (height * 0.75);
      final side = i % 5 == 0 ? 3.0 : 2.0;
      final twinkle = 0.6 + 0.4 * sin(stage.world.clock * 2 + i);
      canvas.drawRect(Rect.fromLTWH(x, y, side, side),
          Paint()..color = RecapColors.opaque.withValues(alpha: alpha * twinkle));
    }
  }

  void _cloud(Canvas canvas, double centre, double top, double wide,
          [double alpha = 1]) =>
      stage.vector(canvas, 'cloud_step',
          Rect.fromLTWH(centre - wide / 2, top - 8, wide, wide * 60 / 184), alpha);

  RecapPose _walk() => RecapPose.values[RecapPose.walk0.index +
      (stage.world.scroll ~/ RecapDimens.stride) % 8];

  RecapPose _stand() =>
      stage.world.clock % RecapTimings.blinkEvery < RecapTimings.blink
          ? RecapPose.blink
          : RecapPose.happy;

  /// Torty with his feet at [at].
  void _torty(Canvas canvas, double height, Offset at, RecapPose pose,
      {double lean = 0,
      double squash = 0,
      double turn = 0,
      double size = 1,
      bool shadow = false}) {
    final feet = RecapStage.feet(height);
    canvas.save();
    canvas.translate(at.dx, at.dy - 60);
    canvas.rotate(turn);
    canvas.translate(0, 60);
    canvas.rotate(lean);
    canvas.scale(size * (1 + 0.1 * squash), size * (1 - 0.18 * squash));
    canvas.translate(-RecapDimens.tortyX, -feet);
    stage.torty(canvas, height, pose, shadow: shadow);
    canvas.restore();
  }

  Rect _doorway(double centre, double height) => Rect.fromLTWH(
      centre - 166, RecapStage.feet(height) + 8 - 248, 331, 248);

  /// The dark of a doorway, closing in until it is all there is.
  void _dark(Canvas canvas, double height, Offset from, double p) {
    if (p <= 0) return;
    final paint = Paint()..color = const Color(0xFF1B1733);
    if (p >= 1) {
      canvas.drawRect(
          Rect.fromLTWH(0, 0, RecapDimens.designWidth, height), paint);
      return;
    }
    canvas.drawCircle(from, height * 1.2 * p * p, paint);
  }

  // The way in.

  void _wayIn(Canvas canvas, double t, double height, double breath,
      VoidCallback? behind,
      {required bool waiting}) {
    const x = RecapDimens.tortyX;
    final feet = RecapStage.feet(height);
    if (t < 5.6) {
      // The evening path, with the tunnel coming up it.
      stage.paint(canvas, height, sunk: 1, behind: behind);
      final door = x + 46 + 300 * (1 - _ease(t, 0, 4)) - 46 * _ease(t, 4.6, 5.6);
      stage.vector(canvas, 'tunnel_entrance', _doorway(door, height));
      final peek = sin(pi * recapSpan(t, 4, 4.8));
      final into = _ease(t, 4.8, 5.6);
      _torty(
          canvas,
          height,
          Offset(x, feet - 6 * into),
          waiting ? _stand() : (peek > 0.2 ? RecapPose.curious : _walk()),
          lean: 0.18 * peek,
          size: 1 - 0.25 * into,
          shadow: true);
      _dark(canvas, height, Offset(x, feet - 70), recapSpan(t, 5.1, 5.6));
      return;
    }
    _inside(canvas, t, height);
    _torty(canvas, height, Offset(x, feet), _walk(), shadow: true);
    // Out of the dark at the top, into it at the start.
    final dark = 1 - recapSpan(t, 5.6, 6);
    if (dark > 0) {
      canvas.drawRect(Rect.fromLTWH(0, 0, RecapDimens.designWidth, height),
          Paint()..color = const Color(0xFF1B1733).withValues(alpha: dark));
    }
    // The far end opens into the night.
    final out = recapSpan(t, 8.6, 9.4);
    if (out > 0) {
      canvas.drawCircle(
          Offset(RecapDimens.designWidth - 20, feet - 70),
          height * 1.3 * out * out,
          Paint()..color = _skies.first[1]);
    }
  }

  void _inside(Canvas canvas, double t, double height) {
    const w = RecapDimens.designWidth;
    final feet = RecapStage.feet(height);
    final image = stage.art.vector['tunnel_inside']!;
    final k = image.width / 392;
    final paint = Paint()..filterQuality = FilterQuality.none;
    canvas.drawRect(Rect.fromLTWH(0, 0, w, height),
        Paint()..color = const Color(0xFF1B1733));
    final scroll = stage.world.scroll % 392;
    for (var x = -scroll; x < w; x += 392) {
      // Roof at the top, floor under his feet.
      canvas.drawImageRect(image, Rect.fromLTWH(0, 0, 392 * k, 140 * k),
          Rect.fromLTWH(x, 0, 393, 140), paint);
      canvas.drawImageRect(
          image,
          Rect.fromLTWH(0, 772 * k, 392 * k, 72 * k),
          Rect.fromLTWH(x, feet, 393, height - feet),
          paint);
    }
    // The glow at the far end, nearer all the time.
    final near = recapSpan(t, 5.6, 8.8);
    final glow = Offset(w - 10, feet - 80);
    final reach = 60 + 130 * near;
    canvas.drawCircle(
        glow,
        reach,
        Paint()
          ..shader = ui.Gradient.radial(glow, reach, const [
            Color(0xFFD9D2FF),
            Color(0xB38C7BE0),
            Color(0x008C7BE0),
          ], const [
            0,
            0.4,
            1
          ]));
    for (var x = 90 - stage.world.scroll % 190; x < w + 60; x += 190) {
      stage.vector(canvas, 'lantern',
          Rect.fromLTWH(x - 44, feet - 250, 88, 96));
    }
  }

  // The climb.

  void _clouds(Canvas canvas, double t, double height, double leaveAt,
      double breath) {
    const x = RecapDimens.tortyX;
    final feet = RecapStage.feet(height);
    final item = items[step];
    final from = _from(step) + _look;
    final air = _jumpTime(item);
    final land = from + air;

    // Where he is on the staircase, and where the camera is.
    var level = step + recapSpan(t, from + 0.3, land);
    var camera = step + _ease(t, from + 0.4, land + 0.5);
    var riding = false;
    final u = _way(t);
    if (step == 0 && t < _intro) {
      final up = _ease(u, 12, 15);
      level = camera = _ground * (1 - up);
      riding = true;
    }
    Offset screen(double k) =>
        Offset(x + (k - camera) * _run, feet - (k - camera) * _rise);

    final sky = _skyAt(camera);
    var opens = land + _react;
    final shown = _ease(t, opens, opens + 0.5) *
        (1 - (t > leaveAt ? recapSpan(t, leaveAt, leaveAt + _drop) : 0));
    final soft = riding ? 0.0 : shown;
    final dawn = item == RecapItem.clock
        ? _ease(t, opens, opens + 3.2)
        : 0.0;
    canvas.save();
    if (soft > 0.01) {
      canvas.saveLayer(
          Rect.fromLTWH(0, 0, RecapDimens.designWidth, height),
          Paint()
            ..imageFilter = ui.ImageFilter.blur(
                sigmaX: 4 * soft, sigmaY: 4 * soft, tileMode: TileMode.clamp));
    }
    _fill(canvas, height, [
      for (var i = 0; i < 3; i++) Color.lerp(sky[i], _skies.last[i], dawn)!,
    ]);
    _stars(canvas, height,
        (1 - camera / max(1, items.length) * 2.4).clamp(0.0, 1.0),
        camera * 20);
    if (dawn > 0) {
      // Up from behind the clouds.
      final sun = Offset(270, feet - 80 - 190 * dawn);
      canvas.drawCircle(
          sun,
          70,
          Paint()
            ..shader = ui.Gradient.radial(sun, 70, const [
              Color(0xCCFFF2B0),
              Color(0x00FFF2B0),
            ]));
      canvas.drawCircle(sun, 30, Paint()..color = const Color(0xFFFFE27A));
    }

    // The night's ground of soft clouds.
    final floor = screen(_ground).dy;
    if (floor < height + 40) {
      canvas.drawRect(Rect.fromLTRB(0, floor + 22, 346, height + 200),
          Paint()..color = const Color(0xFF8E7FD0));
      final travel = stage.world.scroll % 110;
      for (var i = 0; i < 6; i++) {
        _cloud(canvas, i * 110.0 - travel - 30, floor, 184);
      }
    }

    // Each cloud dips as he lands on it.
    double dip(int k) {
      final since = t - land;
      if (k != step + 1 || since < 0) return 0;
      return 9 * exp(-since * 3) * sin(since * 9);
    }

    for (var k = max(0, step - 2); k <= items.length; k++) {
      final at = screen(k.toDouble());
      if (at.dy < -80 || at.dy > height + 80) continue;
      var drift = 0.0;
      if (k == 0 && step == 0 && u < 12) {
        // It drifts down to him.
        if (u < 10) continue;
        drift = -260 * (1 - _ease(u, 10, 11.4));
      }
      final sink = dip(k);
      _cloud(canvas, at.dx + 26, at.dy + drift + sink,
          _widths[k % _widths.length]);
      // Waiting on it, part hidden by a puff.
      if (k > step && !(k == step + 1 && t >= land + 0.9)) {
        _image(canvas, items[k - 1], Offset(at.dx + 62, at.dy - 26 + sink), 56);
        _cloud(canvas, at.dx + 68, at.dy - 6 + sink, 56);
      }
    }
    if (item == RecapItem.backpack && !riding) {
      // A small cloud to bounce off.
      final mid = screen(step + 0.55);
      _cloud(canvas, mid.dx, mid.dy + 26, 70);
    }
    if (soft > 0.01) canvas.restore();
    canvas.restore();

    if (riding) {
      // Out of the tunnel, a few steps, then up onto the cloud.
      final on = recapSpan(u, 11.4, 12);
      _torty(
          canvas,
          height,
          Offset(x, screen(level).dy - 14 * sin(pi * on) - breath),
          u < 10.2 ? _walk() : (u < 12 ? RecapPose.starstruck : RecapPose.happy),
          shadow: true);
      return;
    }
    _climber(canvas, t, height, leaveAt, breath, screen, item, from, land);
    _card!.paint(canvas, height,
        s: t - opens,
        fallen: t - leaveAt,
        from: Offset(x, feet - 130),
        shell: _shell(height));
  }

  Offset _shell(double height) => Offset(RecapDimens.tortyX - 12,
      RecapStage.headTop(height) + RecapDimens.shellDepth);

  void _image(Canvas canvas, RecapItem item, Offset centre, double side,
      [double turn = 0]) {
    canvas.save();
    canvas.translate(centre.dx, centre.dy);
    canvas.rotate(turn);
    stage.image(canvas, stage.art.items[item]!,
        Rect.fromCenter(center: Offset.zero, width: side, height: side));
    canvas.restore();
  }

  /// The jump, the pickup and what he makes of the thing.
  void _climber(
      Canvas canvas,
      double t,
      double height,
      double leaveAt,
      double breath,
      Offset Function(double) screen,
      RecapItem item,
      double from,
      double land) {
    final p = recapSpan(t, from, land);
    final start = screen(step.toDouble());
    final end = screen(step + 1.0);
    var at = start;
    var pose = _stand();
    var squash = 0.0, turn = 0.0, lean = 0.0;

    if (t < from) {
      // He looks up, sees it and wants it.
      final since = t - _from(step);
      pose = since < 0.3 ? RecapPose.curious : RecapPose.starstruck;
      at -= Offset(0, 10 * sin(pi * recapSpan(since, 0.35, 0.7)));
      if (item == RecapItem.gloves) squash = recapSpan(since, 0.6, _look) * 1.4;
      if (item == RecapItem.clock) pose = RecapPose.yawn;
      if (item == RecapItem.bingo) {
        // On tiptoe at the edge, one eye shut.
        at += Offset(18 * recapSpan(since, 0.4, _look), 0);
        pose = since < 0.3 ? RecapPose.curious : RecapPose.wink;
        squash = -0.4 * recapSpan(since, 0.4, _look);
      }
    } else if (p < 1) {
      Offset arc(Offset a, Offset b, double q, double high) =>
          Offset.lerp(a, b, q)! - Offset(0, high * sin(pi * q));
      pose = RecapPose.laugh;
      switch (item) {
        case RecapItem.gloves:
          // Out of a deep crouch.
          squash = 1.4 * (1 - recapSpan(p, 0, 0.15));
          final q = recapSpan(p, 0.1, 1);
          at = arc(start, end, q, 130);
        case RecapItem.bingo:
          final edge = start + const Offset(18, 0);
          at = arc(edge, end, Curves.easeInOut.transform(p), 45);
          pose = RecapPose.wink;
        case RecapItem.clock:
          // Short of it: he hangs, then pulls himself up.
          final short = end + const Offset(-52, 66);
          if (p < 0.45) {
            at = arc(start, short, p / 0.45, 70);
            pose = RecapPose.yawn;
          } else {
            final up = _ease(p, 0.68, 1);
            at = Offset.lerp(short, end, up)!;
            turn = 0.08 * sin(p * 30) * (1 - up);
            pose = RecapPose.worried;
          }
        case RecapItem.backpack:
          final mid = screen(step + 0.55) + const Offset(0, 26);
          if (p < 0.45) {
            at = arc(start, mid, p / 0.45, 60);
          } else {
            final q = (p - 0.45) / 0.55;
            at = arc(mid, end, q, 95);
            turn = q * 2 * pi;
          }
        default:
          squash = 1 - recapSpan(p, 0, 0.15);
          at = arc(start, end, recapSpan(p, 0.1, 1), 70);
      }
    } else {
      at = end;
      final s = t - land;
      squash = 0.8 * sin(pi * recapSpan(s, 0, 0.3));
      lean = 0.22 * sin(pi * recapSpan(s, 0.5, 1.2));
    }

    final s = t - land;
    final away = t - leaveAt;
    if (p >= 1 && s >= 1.2) {
      final since = s - 1.2;
      pose = switch (item) {
        RecapItem.whistle => since < 0.8
            ? RecapPose.curious
            : (since < 1.4 ? RecapPose.zapped : RecapPose.laugh),
        RecapItem.gloves => since < 0.5 ? RecapPose.happy : RecapPose.proud,
        RecapItem.bingo => since < 0.6
            ? RecapPose.wink
            : (since < 1.6 ? RecapPose.zapped : RecapPose.laugh),
        RecapItem.clock => since < 0.7
            ? RecapPose.yawn
            : (since < 1.9 ? RecapPose.zapped : RecapPose.happy),
        _ => since < 1.3 ? RecapPose.hug : RecapPose.proud,
      };
      // The whistle makes him jump.
      if (item == RecapItem.whistle) {
        at -= Offset(0, 16 * sin(pi * recapSpan(since, 0.8, 1.2)));
      }
      if (since > 2.8) pose = _stand();
    }
    _torty(canvas, height, at - Offset(0, p >= 1 ? breath : 0), pose,
        lean: lean, squash: squash, turn: turn);
    if (p >= 1 && s >= 0.9) _holding(canvas, item, at, s, away, height);
  }

  /// The item once it is off the cloud.
  void _holding(Canvas canvas, RecapItem item, Offset feet, double s,
      double away, double height) {
    final since = s - 1.2;
    final lying = feet + const Offset(62, -26);
    final hands = feet + const Offset(26, -46);
    final up = _ease(s, 0.9, 1.3);
    var at = Offset.lerp(lying, hands, up)!;
    var side = 56.0;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;

    void into() {
      if (away > 0) {
        final p = Curves.easeInCubic.transform(recapSpan(away, 0, _drop));
        at = Offset.lerp(at, _shell(height), p)!;
        side += (20 - side) * p;
      }
    }

    if (away >= _drop) return;
    switch (item) {
      case RecapItem.whistle:
        at = Offset.lerp(at, feet + const Offset(12, -66),
            _ease(since, 0, 0.3) - _ease(since, 1.4, 1.8))!;
        for (var i = 0; i < 3; i++) {
          final ring = recapSpan(since, 0.5 + i * 0.15, 1.3 + i * 0.15);
          if (ring <= 0 || ring >= 1) continue;
          canvas.drawCircle(
              at,
              20 + 70 * ring,
              stroke
                ..color = RecapColors.opaque.withValues(alpha: 1 - ring));
        }
      case RecapItem.gloves:
        if (since >= 0.3 && away <= 0) {
          // One on each hand, jabbing in turn.
          for (final way in const [-1.0, 1.0]) {
            final jab = since < 2.8
                ? max(0.0, sin(since * 11 + (way > 0 ? pi : 0))) * 16
                : 0.0;
            _image(canvas, item,
                feet + Offset(way * 38 + jab, -52 - jab * 0.3), 34);
          }
          return;
        }
      case RecapItem.bingo:
        // The dart, thrown up and away.
        final thrown = recapSpan(since, 0.6, 1.6);
        if (since >= 0 && thrown < 1) {
          final a = feet + const Offset(22, -66);
          final dart = Offset.lerp(a, a + const Offset(200, -240), thrown)!;
          canvas.drawLine(
              dart,
              dart + const Offset(-16, 19),
              stroke..color = const Color(0xFF2B1A05));
          canvas.drawCircle(dart, 4, Paint()..color = const Color(0xFFE5484D));
        }
      case RecapItem.clock:
        if (since > 0.7 && since < 1.9) {
          at += Offset(sin(since * 60) * 4, 0);
          for (var i = 0; i < 5; i++) {
            final a = -pi * (0.1 + i * 0.2);
            final dir = Offset(cos(a), sin(a));
            canvas.drawLine(at + dir * 34, at + dir * 46,
                stroke..color = const Color(0xFFFFD562));
          }
        }
      case RecapItem.backpack:
        final hug = _ease(since, 0, 0.3);
        at = Offset.lerp(at, feet + const Offset(0, -40), hug)!;
        side = 56 + 10 * hug;
        // Then onto his back, behind him.
        if (since >= 1.3) {
          at = feet + const Offset(-36, -50);
          side = 44;
        }
      default:
    }
    into();
    _image(canvas, item, at, side);
  }

  // The way down.

  void _wayDown(Canvas canvas, double t, double height, double breath) {
    const x = RecapDimens.tortyX;
    const w = RecapDimens.designWidth;
    final feet = RecapStage.feet(height);
    final p = _ease(t, 0.4, 4.4);
    const lilac = [Color(0xFFB9A3E8), Color(0xFFD3C2F2), Color(0xFFF1E6FB)];
    final day = RecapColors.blossom.sky;
    final gold = _skies.last;
    final lower = [day.first, day[day.length ~/ 2], day.last];
    final sky = [
      for (var i = 0; i < 3; i++)
        p < 0.5
            ? Color.lerp(gold[i], lilac[i], p * 2)!
            : Color.lerp(lilac[i], lower[i], p * 2 - 1)!,
    ];
    _fill(canvas, height, sky);

    // Clouds go by overhead as he sinks.
    for (var i = 0; i < 5; i++) {
      final y = feet - 180 * i + 120 - p * 700;
      if (y > -60) {
        _cloud(canvas, 250.0 - (i % 3) * 90, y, _widths[i], 1 - p);
      }
    }
    // Spring land comes up to meet him.
    final rise = (1 - _ease(t, 2.4, 4.4)) * 320;
    canvas.save();
    canvas.translate(0, rise);
    for (final (at, size) in const [(150.0, 1.0), (300.0, 0.8), (480.0, 1.1)]) {
      final left = at - stage.world.scroll % 560;
      _tree(canvas, left < -60 ? left + 560 : left, feet - 30, size);
    }
    stage.land(canvas, height);
    canvas.restore();

    final door = w + 180 - (w + 180 - x - 46) * _ease(t, 5, 8.2) -
        46 * _ease(t, 8.2, 9);
    if (t > 4.4) {
      stage.vector(canvas, 'tunnel_entrance', _doorway(door, height));
    }
    final into = _ease(t, 8.4, 9.4);
    // The cloud that brought him stays behind.
    if (t < 5.6) {
      _cloud(canvas, x + 26 - 300 * _walked(t) / 250, feet + 2, 170,
          1 - recapSpan(t, 4.8, 5.6));
    }
    _torty(
        canvas,
        height,
        Offset(x, feet - 6 * into - (t < 4.4 ? breath : 0)),
        t >= 5 && t < 9.4 ? _walk() : RecapPose.happy,
        size: 1 - 0.3 * into,
        shadow: t > 4.4);
    _dark(canvas, height, Offset(x, feet - 70), recapSpan(t, 9.2, 10.4));
  }

  /// A blossom tree in lilac.
  void _tree(Canvas canvas, double x, double foot, double size) {
    canvas.drawRect(
        Rect.fromLTWH(x - 5 * size, foot - 60 * size, 10 * size, 60 * size),
        Paint()..color = const Color(0xFF7A5236));
    for (final (dx, dy, r, colour) in const [
      (-24.0, -68.0, 24.0, Color(0xFFB79BE8)),
      (24.0, -70.0, 24.0, Color(0xFFB79BE8)),
      (0.0, -92.0, 30.0, Color(0xFFCBB4F2)),
      (-8.0, -70.0, 22.0, Color(0xFFD9C8F7)),
      (12.0, -96.0, 14.0, Color(0xFFE7DBFB)),
    ]) {
      canvas.drawCircle(Offset(x + dx * size, foot + dy * size), r * size,
          Paint()..color = colour);
    }
  }

  void dispose() {
    _dialog?.dispose();
    _card?.dispose();
  }
}
