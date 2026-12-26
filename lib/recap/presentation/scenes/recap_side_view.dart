import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/presentation/audio/recap_sound.dart';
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
import 'package:koshiqa/recap/presentation/motion/recap_jump.dart';
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_dialog.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_item_show.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_pickup.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_script.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_find.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_tunnel.dart';
import 'package:koshiqa/recap/presentation/world/recap_world.dart';

/// The items on the clouds, in the order he climbs to them.
List<RecapItem> recapSideItems(RecapDataEntity data) => [
      if (data.tortyHours > 0) RecapItem.whistle,
      if (data.matchesWon > 0) RecapItem.gloves,
      if (data.bingoCards > 0) RecapItem.bingo,
      if (data.sunMornings > 0) RecapItem.clock,
      if (data.triedEverything) RecapItem.backpack,
    ];

/// The tunnel, the climb through the clouds and the way back down. One screen
/// to an item, then one for the way down.
class RecapSideView {
  RecapSideView(this.step, this.data, this.stage, double textScale)
      : items = recapSideItems(data) {
    if (step == 0) {
      _dialog = RecapDialog(
          RecapCue(const RecapBeat.talk(RecapStrings.hiddenGems), _saidAt,
              _door),
          stage,
          textScale);
    }
    if (step < items.length) {
      _show = RecapItemShow(items[step], data, stage, textScale);
    }
  }

  final int step;
  final RecapDataEntity data;
  final RecapStage stage;
  final List<RecapItem> items;
  RecapDialog? _dialog;
  RecapItemShow? _show;

  String get label => [
        if (step == 0) RecapStrings.hiddenGems,
        if (step < items.length) _show!.label,
      ].join(' ');

  // Screen times.

  static const double _saidAt = 0.3;

  /// He talks as he walks, and is done as he reaches the tunnel.
  static final double _door =
      max(4, _saidAt + recapTalkLength(RecapStrings.hiddenGems) + 1.2);

  // At the door he walks in, the camera follows, and inside a rocky passage
  // the pink cloud picks him up.
  static const double _enter = 1.3, _push = 0.8;
  static const double _cloudIn = 0.7, _stops = 1.6;

  /// He looks at it, crouches, leaps, and it dips before it rises.
  static const double _leap = 2.2, _lands = 2.65;
  static const double _boards = _lands + 0.4, _up = _boards + 1.85;

  /// When the dark of the doorway fills the screen.
  static final double _through = _door + _enter + _push;

  /// The way in, before the first jump.
  static final double _intro = _through + _up + 0.1;
  /// From landing to standing beside the item, its stat entering.
  static const double _react = 0.3;
  static const double _drop = 0.5;
  static const double _down = 7;

  static double _from(int step) => step == 0 ? _intro : 0;
  static double _lookFor(int step) => step == 0 ? 0.3 : 0.9;
  static double _jumpTime(RecapItem item) =>
      item == RecapItem.clock ? 2.2 : 1.5;

  static double _landAt(int step, RecapItem item) =>
      _from(step) + _lookFor(step) + _jumpTime(item);

  /// Off the ground, per item.
  static double _air(RecapItem item) => switch (item) {
        RecapItem.clock => 2.05,
        RecapItem.backpack => 1.35,
        _ => 0.9,
      };

  /// When he crouches to jump, having looked long enough.
  static double _leaves(int step, RecapItem item) =>
      _landAt(step, item) - _air(item) - RecapJump.crouch;

  /// When the screen waits for its tap, or for the way down, ends.
  static double restOf(int step, List<RecapItem> items) {
    if (step >= items.length) return _down;
    return _landAt(step, items[step]) +
        _react +
        RecapItemShow.settled(items[step]);
  }

  static const double tail = _drop;

  // The zigzag: platform k holds item k, right then left. The pink cloud is
  // where he jumps from to the first.

  /// From cloud to cloud: an item's is at the middle of the screen while the
  /// one he is on is at his feet, about a third of the screen below.
  static double _rise(double height) => RecapStage.feet(height) - height / 2;

  /// How far to one side of where he lands the item waits.
  static const double _beside = 72;
  static const double _w = RecapDimens.designWidth;
  static const List<double> _widths = [176, 160, 184, 156, 170, 164];
  static const List<double> _jitter = [0, 8, -6, 10, -8, 4];
  static const Color _pink = Color(0xFFFFB3D1);

  static double _xOf(int k) => _w * (k.isOdd ? 0.73 : 0.27);
  // The pink cloud, at level 0, waits where he stands: see [_clouds].

  /// Platform [k] with the camera at level [camera].
  Offset _at(int k, double camera, double height) => Offset(
      _xOf(k),
      RecapStage.feet(height) -
          (k - camera) * _rise(height) +
          _jitter[k % _jitter.length]);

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

  /// Whether the top of the sky is dark enough for white over it.
  bool get darkSky =>
      step < items.length &&
      _skyAt(step.toDouble()).first.computeLuminance() < 0.22;

  double _ease(double t, double from, double to) =>
      Curves.easeInOut.transform(recapSpan(t, from, to));

  double _previous = 0;
  double _covered = 0;

  /// Ground covered on the path, which stops once the tunnel is in view.
  double _walked(double t) => step == 0 ? 300 * _ease(t, 0, _door) : 0;

  void advance(double time, double leaveAt, double dt, RecapKeys keys) {
    final down = step == items.length;
    final season = step == 0 && time < _through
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
    final sound = RecapSound.current;
    if (step == 0) {
      if (crossed(_through + _leap)) sound?.play('hop');
      if (crossed(_through + _lands)) sound?.play('puff');
    }
    // Onto the pink cloud on the way down, and the little hop off it.
    if (down) {
      for (final (from, to) in const [(0.7, 1.1), (4.0, 4.25)]) {
        if (crossed(from)) sound?.play('hop');
        if (crossed(to)) sound?.play('puff');
      }
    }
    if (step < items.length) {
      final off = _leaves(step, items[step]) + RecapJump.crouch;
      if (crossed(off)) sound?.play('hop');
      if (crossed(_landAt(step, items[step]))) sound?.play('puff');
      final land = _landAt(step, items[step]);
      if (crossed(_leaves(step, items[step]))) keys.cue(RecapKey.up);
      final since = land + _react;
      _show!.advance(_previous - since, time - since, leaveAt - since, keys);
    }
    _previous = time;
  }

  void paint(Canvas canvas, double t, double height, double leaveAt,
      {required double breath, VoidCallback? behind}) {
    canvas.save();
    canvas.clipRect(RecapDimens.screen(height));
    if (step >= items.length) {
      _wayDown(canvas, t, height, breath);
    } else if (step == 0 && t < _intro) {
      _wayIn(canvas, t, height, breath, behind);
    } else {
      _clouds(canvas, t, height, leaveAt, breath);
    }
    canvas.restore();
    // Where he is on the way in, the only time he speaks here.
    const middle = RecapDimens.designWidth / 2;
    _dialog?.paint(canvas, t, height, leaveAt,
        head: middle + (RecapDimens.tortyX - middle) * _ease(t, 0, _door));
  }

  // Shared pieces.

  void _fill(Canvas canvas, double height, List<Color> sky) {
    canvas.drawRect(
        RecapDimens.screen(height),
        Paint()
          ..shader = ui.Gradient.linear(
              Offset.zero, Offset(0, height), sky, const [0, 0.55, 1]));
  }

  void _stars(Canvas canvas, double height, double alpha, double drift) {
    if (alpha <= 0) return;
    for (var i = 0; i < 40; i++) {
      final x = (i * 97.0) % _w;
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

  void _pinkCloud(Canvas canvas, double centre, double top) => stage.tinted(
      canvas,
      'cloud_step',
      Rect.fromLTWH(centre - 72, top - 8, 144, 144 * 60 / 184),
      _pink);

  RecapPose _walk(double x) =>
      recapStride(stage.world.scroll + x - RecapDimens.tortyX);

  RecapPose _stand() =>
      stage.world.clock % RecapTimings.blinkEvery < RecapTimings.blink
          ? RecapPose.blink
          : RecapPose.happy;

  /// Torty with his feet at [at], facing left if [flip].
  void _torty(Canvas canvas, double height, Offset at, RecapPose pose,
      {double lean = 0,
      double sx = 1,
      double sy = 1,
      double turn = 0,
      bool flip = false,
      bool shadow = false}) {
    final feet = RecapStage.feet(height);
    final way = flip ? -1.0 : 1.0;
    canvas.save();
    canvas.translate(at.dx, at.dy - 60);
    canvas.rotate(turn * way);
    canvas.translate(0, 60);
    canvas.rotate(lean * way);
    canvas.scale(way * sx, sy);
    canvas.translate(-RecapDimens.tortyX, -feet);
    stage.torty(canvas, height, pose, shadow: shadow);
    canvas.restore();
  }

  // The way in: along the path, into the tunnel, through a passage and up.

  RecapPose _stride(double t) => recapStride(t * 54);

  /// The doorway with him walking from [from] into it, [p] of the way, then
  /// the camera following, [push] of the way. [scene] is what stands behind.
  void _entering(Canvas canvas, double height,
      {required double door,
      required double from,
      required double p,
      required double push,
      required double t,
      required RecapPose standing,
      required VoidCallback scene}) {
    final feet = RecapStage.feet(height);
    final centre = door + RecapTunnel.offset;
    final x = from + (centre + 36 - from) * p;
    final inside = recapSpan(x, centre - 36, centre + 34);
    RecapTunnel.push(canvas, push, door, feet, height);
    scene();
    RecapTunnel.back(canvas, stage, door, feet);
    RecapTunnel.shaded(canvas, inside, () {
      canvas.save();
      canvas.translate(x, feet);
      canvas.scale(1 - 0.15 * inside);
      canvas.translate(-x, -feet);
      stage.inTunnel = inside > 0.3;
      _torty(canvas, height, Offset(x, feet),
          p > 0 && p < 1 ? _stride(t) : standing,
          shadow: true);
      stage.inTunnel = false;
      canvas.restore();
    });
    RecapTunnel.front(canvas, stage, door, feet);
    canvas.restore();
  }

  void _wayIn(Canvas canvas, double t, double height, double breath,
      VoidCallback? behind) {
    const x = RecapDimens.tortyX;
    final feet = RecapStage.feet(height);
    if (t < _through) {
      // On from the middle, easing back as he walks.
      const middle = RecapDimens.designWidth / 2;
      final from = middle + (x - middle) * _ease(t, 0, _door);
      // The tunnel comes up with the path, then neither moves again.
      final door = 177 + 300 * (1 - _ease(t, 0, _door));
      _entering(canvas, height,
          door: door,
          from: from,
          p: recapSpan(t, _door, _door + _enter),
          push: recapSpan(t, _door + _enter, _through),
          t: t,
          standing: t < _door ? _walk(from) : _stand(),
          scene: () => stage.paint(canvas, height, sunk: 1, behind: behind));
      return;
    }

    final since = t - _through;
    final rise = _ease(since, _boards, _up);
    // The same sky and stars the climb starts under.
    _fill(canvas, height, _skyAt(0));
    _stars(canvas, height, 1, 200);
    if (rise > 0) {
      canvas.save();
      canvas.translate(0, -(1 - rise) * height);
      _platforms(canvas, height, 0);
      canvas.restore();
    }
    if (rise < 1) {
      canvas.save();
      canvas.translate(0, rise * height * 0.6);
      _passage(canvas, height, 150 * _ease(since, 0, 1.5));
      canvas.restore();
    }

    // The pink cloud drifts in and stops beside him, a little off the ground.
    final arrives =
        Curves.easeOutCubic.transform(recapSpan(since, _cloudIn, _stops));
    final dip = RecapJump.dip(since - _lands);
    // Up it goes, as the ground falls away under it.
    final cloudTop = feet -
        24 +
        (24 + _jitter[1] - 2) * rise -
        60 * sin(pi * rise) +
        dip;
    const meet = x + 100;
    final under = meet + (x - meet) * rise;
    final cloudX = under + (_w + 80 - under) * (1 - arrives);
    if (arrives > 0) _pinkCloud(canvas, cloudX, cloudTop);

    // The same hop as on the way down.
    final top = Offset(meet, cloudTop + 2);
    final jump = RecapJump.at(since - (_leap - RecapJump.crouch),
        air: _lands - _leap,
        from: const Offset(x, 0) + Offset(0, feet),
        to: top,
        high: 48);
    final landed = since >= _lands + RecapJump.settle;
    final at = landed ? Offset(cloudX, cloudTop + 2 - breath * rise) : jump.at;
    stage.inTunnel = since < 1.5;
    _torty(
        canvas,
        height,
        at,
        since < 1.5
            ? _stride(since)
            : (since < _stops
                ? _stand()
                : (jump.turned
                    ? jump.pose
                    : (since < _leap ? RecapPose.curious : RecapPose.happy))),
        sx: jump.sx,
        sy: jump.sy,
        shadow: since < _leap);
    stage.inTunnel = false;
    RecapJump.puff(canvas, top, since - _lands);

    // Eyes adjusting.
    final adjusting = 1 - recapSpan(since, 0, 0.4);
    if (adjusting > 0) {
      canvas.drawRect(RecapDimens.screen(height),
          Paint()..color = RecapTunnel.dark.withValues(alpha: adjusting));
    }
  }

  /// Uneven stone ground, low rock walls and a few old timbers, open to the
  /// sky, [travel] units along.
  void _passage(Canvas canvas, double height, double travel) {
    final feet = RecapStage.feet(height);
    final paint = Paint()..isAntiAlias = false;
    void block(Rect rect, Color colour) =>
        canvas.drawRect(rect, paint..color = colour);
    const wide = 26.0;
    final first = (travel / wide).floor();
    // The wall, never above 35% of the screen.
    for (var i = first; i * wide - travel < _w; i++) {
      final x = i * wide - travel;
      final top = height * 0.66 + ((i * 37 + i * i * 11) % 7) * 6.0;
      block(Rect.fromLTRB(x, top, x + wide + 1, feet),
          const Color(0xFF3F3552));
      for (var y = top + 3; y < feet - 4; y += 22) {
        final row = ((y - top) / 22).round();
        block(
            Rect.fromLTWH(x + 2 + (row.isEven ? 0 : 4), y, wide - 6, 17),
            (i + row) % 3 == 0
                ? const Color(0xFF75698A)
                : const Color(0xFF5B4F73));
      }
      block(Rect.fromLTWH(x + 4, top - 4, wide - 12, 6),
          const Color(0xFF8D819F));
    }
    // Two posts and their beam, a lantern hanging at each end.
    final beam = max(height * 0.66, feet - 176);
    final left = 96 - travel + 60, right = 270 - travel + 60;
    const wood = Color(0xFF6B4527), grain = Color(0xFF8A5C36);
    for (final x in [left, right]) {
      block(Rect.fromLTRB(x - 6, beam, x + 6, feet), wood);
      block(Rect.fromLTRB(x - 3, beam, x, feet), grain);
    }
    block(Rect.fromLTRB(left - 22, beam, right + 22, beam + 11), wood);
    block(Rect.fromLTRB(left - 22, beam, right + 22, beam + 3), grain);
    for (final x in [left + 30, right - 30]) {
      block(Rect.fromLTWH(x - 1, beam + 11, 2, 8), RecapTunnel.dark);
      stage.vector(
          canvas, 'lantern', Rect.fromLTWH(x - 17, beam + 17, 34, 37));
    }
    // The ground under his feet.
    block(Rect.fromLTRB(0, feet, _w, height), const Color(0xFF4A3F62));
    for (var i = first; i * wide - travel < _w; i++) {
      final x = i * wide - travel;
      block(Rect.fromLTWH(x + 1, feet - ((i % 3) * 2), wide - 3, 9),
          const Color(0xFF8D819F));
      for (var row = 0; row < 4; row++) {
        block(
            Rect.fromLTWH(x + (row.isEven ? 3 : 15), feet + 14 + row * 20,
                wide - 8, 12),
            (i + row).isEven
                ? const Color(0xFF5B4F73)
                : const Color(0xFF3F3552));
      }
    }
  }

  // The climb.

  /// How strongly cloud [k] and what is on it show, [b] of the way from the
  /// last item to this screen's own.
  double _focus(int k, double b) {
    const done = 0.4, next = 0.4, later = 0.15;
    if (k < step) return done;
    if (k == step) return 1 + (done - 1) * b;
    if (k == step + 1) return next + (1 - next) * b;
    if (k == step + 2) return later + (next - later) * b;
    return later;
  }

  /// The platforms, with what waits on them. Only the one he is going to is at
  /// full strength, with its rays.
  void _platforms(Canvas canvas, double height, double camera,
      {double t = 0, double land = double.infinity, double faded = 0}) {
    final bright = _ease(t - _from(step), 0, 0.5);
    for (var k = max(1, step - 2); k <= items.length; k++) {
      final at = _at(k, camera, height);
      if (at.dy < -80 || at.dy > height + 80) continue;
      // Toward the middle of the screen.
      final inward = k.isOdd ? -1.0 : 1.0;
      final since = t - land;
      final sink = k == step + 1 ? RecapJump.dip(since) : 0.0;
      // Those above him are behind the words, and give way to them.
      final alpha = _focus(k, bright) * (k > step + 1 ? 1 - faded : 1);
      _cloud(canvas, at.dx + inward * 20, at.dy + sink,
          _widths[k % _widths.length], alpha);
      // Waiting on it, part hidden by a puff.
      final picked = t >= land + _react + RecapItemShow.lifts;
      final lies = Offset(at.dx + inward * _beside, at.dy - 26 + sink);
      if (k == step + 1 && bright > 0) {
        // They grow out from it as it brightens.
        canvas.save();
        canvas.translate(lies.dx, lies.dy);
        canvas.scale(bright);
        canvas.translate(-lies.dx, -lies.dy);
        recapFindRays(canvas, stage, items[k - 1],
            lies: lies,
            g: t - land - _react - RecapItemShow.lifts,
            alpha: bright);
        canvas.restore();
      }
      if (k > step && !(k == step + 1 && picked)) {
        _image(canvas, items[k - 1], lies, 60,
            flip: inward < 0, alpha: alpha);
        _cloud(canvas, at.dx + inward * (_beside + 6), at.dy - 6 + sink, 56,
            alpha);
      }
    }
  }

  void _clouds(Canvas canvas, double t, double height, double leaveAt,
      double breath) {
    final feet = RecapStage.feet(height);
    final item = items[step];
    final from = _leaves(step, item);
    final land = _landAt(step, item);

    final arrives = land + _react;
    final grab = arrives + RecapItemShow.lifts;
    // Still while he jumps; once he has landed the scene eases down, leaving
    // the next item's cloud at the middle. It only ever moves up.
    final camera = step +
        Curves.easeInOutSine.transform(recapSpan(t, land, land + 1.2));
    final start = step == 0
        ? Offset(RecapDimens.tortyX, feet + _jitter[1])
        : _at(step, camera, height);
    // The first jump leaves from the pink cloud, level with him.
    final end = _at(step + 1, camera, height);

    final sky = _skyAt(camera);
    // How far the clouds behind the words have faded out for them.
    final shown = _ease(t, arrives, arrives + 0.4) *
        (1 - (t > leaveAt ? recapSpan(t, leaveAt, leaveAt + _drop) : 0));
    final dawn =
        item == RecapItem.clock ? _ease(t, grab, grab + 1.5) : 0.0;
    canvas.save();
    _fill(canvas, height, [
      for (var i = 0; i < 3; i++) Color.lerp(sky[i], _skies.last[i], dawn)!,
    ]);
    _stars(canvas, height,
        (1 - camera / max(1, items.length) * 2.4).clamp(0.0, 1.0),
        step == 0 ? 200 : camera * 20 + 180);
    if (dawn > 0) {
      // Up from behind the clouds, across from him.
      final sun = Offset(_w - end.dx, feet - 80 - 190 * dawn);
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
    _platforms(canvas, height, camera, t: t, land: land, faded: shown);
    if (item == RecapItem.backpack) {
      // A small cloud to bounce off.
      final mid = Offset.lerp(start, end, 0.55)!;
      _cloud(canvas, mid.dx, mid.dy + 26, 70);
    }
    canvas.restore();

    if (step == 0) {
      // It drifts away once he has left it.
      final gone = _ease(t, from + 0.4, from + 2.4);
      if (gone < 1) {
        _pinkCloud(canvas, start.dx - 200 * gone,
            start.dy - 2 + camera * _rise(height));
      }
    }
    _climber(canvas, t, height, leaveAt, breath, start, end, item, from, land);
    // The words, on the bare sky: dark or light to suit it.
    final tone = RecapTone.on(
        Color.lerp(sky[0], sky[1], RecapSpace.highlightAt / 0.55)!);
    final leaves = leaveAt - arrives;
    _show!.paintStat(canvas, t - arrives, height, leaves, tone);
    _show!.paintOver(canvas, t - arrives, height, leaves, head: end.dx);
  }

  void _image(Canvas canvas, RecapItem item, Offset centre, double side,
      {double turn = 0, bool flip = false, double alpha = 1}) {
    canvas.save();
    canvas.translate(centre.dx, centre.dy);
    canvas.rotate(turn);
    if (flip) canvas.scale(-1, 1);
    stage.item(canvas, item, Offset.zero, side, alpha);
    canvas.restore();
  }

  /// The jump, the pickup and what he makes of the thing.
  void _climber(
      Canvas canvas,
      double t,
      double height,
      double leaveAt,
      double breath,
      Offset start,
      Offset end,
      RecapItem item,
      double from,
      double land) {
    // Which way the jump goes.
    final way = end.dx > start.dx ? 1.0 : -1.0;
    // Bingo is jumped from the edge he tiptoes to.
    final edge = item == RecapItem.bingo ? Offset(18 * way, 0) : Offset.zero;
    final air = _air(item);
    final jump = RecapJump.at(t - from,
        air: air,
        from: start + edge,
        to: end,
        high: _rise(height) * 0.45);
    // Through the air, 0 to 1.
    final p = recapSpan(t, from + RecapJump.crouch, land);
    var at = jump.at;
    var pose = _stand();
    var turn = 0.0;

    Offset arc(Offset a, Offset b, double q, double high) =>
        Offset.lerp(a, b, q)! - Offset(0, high * 4 * q * (1 - q));

    if (t < from) {
      // He looks up, sees it and wants it.
      final since = t - _from(step);
      final look = _lookFor(step);
      pose = since < 0.3 ? RecapPose.curious : RecapPose.starstruck;
      if (item == RecapItem.clock) pose = RecapPose.yawn;
      if (item == RecapItem.bingo) {
        // On tiptoe at the edge, one eye shut.
        at += edge * (recapSpan(since, 0, look) - 1);
        pose = RecapPose.wink;
      }
    } else if (p > 0 && p < 1) {
      switch (item) {
        case RecapItem.clock:
          // Short of it: he hangs, then pulls himself up.
          // Low enough to hang under the item, not across it.
          final short = end + Offset(-52 * way, 130);
          if (p < 0.45) {
            at = arc(start, short, p / 0.45, 70);
          } else {
            final up = _ease(p, 0.68, 1);
            at = Offset.lerp(short, end, up)!;
            turn = 0.08 * sin(p * 30) * (1 - up);
          }
        case RecapItem.backpack:
          // Off the small cloud and right over.
          final mid = Offset.lerp(start, end, 0.55)! + const Offset(0, 26);
          if (p < 0.45) {
            at = arc(start, mid, p / 0.45, 60);
          } else {
            final q = (p - 0.45) / 0.55;
            at = arc(mid, end, q, 95);
            turn = q * 2 * pi;
          }
        default:
      }
    }
    if (jump.turned) pose = jump.pose;

    // He faces the way he jumps, then in toward the middle.
    // Landed, or hauling himself up, he faces what he came for.
    final facing = p >= 1 || (item == RecapItem.clock && p > 0.68);
    final flip = facing
        ? end.dx > _w / 2
        : (jump.turned ? way < 0 : at.dx > _w / 2);
    final s = t - land;
    final g = s - _react - RecapItemShow.lifts;
    var lean = 0.0;
    var shift = Offset.zero;
    if (p >= 1 && g >= 0) {
      final since = g - RecapPlay.done(item);
      pose = RecapPlay.pose(item, g) ??
          (since > 1.2 ? _stand() : RecapPose.cheer);
      final (across, up, tip) = RecapPlay.body(item, g);
      shift = Offset(across, -up);
      lean = tip;
    }
    _torty(canvas, height, at + shift - Offset(0, p >= 1 ? breath : 0), pose,
        sx: jump.sx, sy: jump.sy, turn: turn, lean: lean, flip: flip);
    RecapJump.puff(canvas, end, s);
    if (p >= 1) {
      final face = end.dx > _w / 2 ? -1.0 : 1.0;
      _show!.paintItem(canvas, s - _react,
          lies: end + Offset(_beside * face, -26), at: end, face: face);
    }
  }

  // The way down.

  void _wayDown(Canvas canvas, double t, double height, double breath) {
    final feet = RecapStage.feet(height);
    final count = items.length;
    final p = _ease(t, 1.1, 4.1);
    const lilac = [Color(0xFFB9A3E8), Color(0xFFD3C2F2), Color(0xFFF1E6FB)];
    final day = RecapColors.blossom.sky;
    final gold = _skies.last;
    final lower = [day.first, day[day.length ~/ 2], day.last];
    _fill(canvas, height, [
      for (var i = 0; i < 3; i++)
        p < 0.5
            ? Color.lerp(gold[i], lilac[i], p * 2)!
            : Color.lerp(lilac[i], lower[i], p * 2 - 1)!,
    ]);

    // The platforms go by as the camera sinks.
    final camera = count - 4.5 * p;
    for (var k = max(1, count - 4); k <= count; k++) {
      final at = _at(k, camera, height);
      if (at.dy > height + 80) continue;
      final inward = k.isOdd ? -1.0 : 1.0;
      _cloud(canvas, at.dx + inward * 20, at.dy, _widths[k % _widths.length],
          (k == count ? 1 - 0.6 * _ease(t, 0, 0.5) : 0.4) *
              (1 - recapSpan(p, 0.6, 1)));
    }

    final face = _xOf(count) > _w / 2 ? -1.0 : 1.0;
    final perch = _at(count, count.toDouble(), height);
    // Where the pink cloud picks him up, and where it sets him down.
    final meet = perch.dx + face * 90;
    const landing = _w * 0.27;
    final ride = meet + (landing - meet) * p;
    // Spring land comes up to meet him, the tunnel already standing on it.
    final rise = (1 - _ease(t, 2, 4.1)) * (height - feet + 340);
    const door = _w * 0.7 - RecapTunnel.offset;

    void land() {
      canvas.save();
      canvas.translate(0, rise);
      for (final (at, size) in const [(40.0, 1.0), (330.0, 0.8)]) {
        _tree(canvas, at, feet - 30, size);
      }
      stage.land(canvas, height);
      canvas.restore();
    }

    final comes = Curves.easeOutCubic.transform(recapSpan(t, 0, 0.7));
    final cloudY = feet + (perch.dy - feet) * (1 - p);
    void cloud() => _pinkCloud(
        canvas,
        ride - 260 * _ease(t, 4.5, 5.8),
        cloudY - 2 + (height - cloudY + 40) * (1 - comes));

    if (t >= 4.5) {
      _entering(canvas, height,
          door: door,
          from: landing,
          p: recapSpan(t, 4.5, 6.2),
          push: recapSpan(t, 6.2, 7),
          t: t,
          standing: RecapPose.happy,
          scene: () {
            _fill(canvas, height, lower);
            land();
            cloud();
          });
      return;
    }

    land();
    canvas.save();
    canvas.translate(0, rise);
    RecapTunnel.back(canvas, stage, door, feet);
    canvas.restore();
    cloud();
    // Onto the cloud, and later off it again.
    const on = 0.7, onAir = 0.4, off = 3.85, offAir = 0.25;
    final Offset at;
    var sx = 1.0, sy = 1.0;
    var pose = RecapPose.happy;
    var flip = false;
    if (t < off) {
      final top = Offset(meet, perch.dy);
      final jump = RecapJump.at(t - (on - RecapJump.crouch),
          air: onAir, from: perch, to: top, high: 30);
      final riding = t >= on + onAir + RecapJump.settle;
      at = riding ? Offset(ride, cloudY) : jump.at + Offset(ride - meet, 0) *
          (t >= on + onAir ? 1 : 0);
      sx = jump.sx;
      sy = jump.sy;
      if (jump.turned) {
        pose = jump.pose;
        flip = face < 0;
      }
      RecapJump.puff(canvas, top, t - (on + onAir));
    } else {
      final jump = RecapJump.at(t - off,
          air: offAir,
          from: Offset(ride, cloudY),
          to: Offset(ride, cloudY),
          high: 14);
      at = jump.at;
      sx = jump.sx;
      sy = jump.sy;
      if (jump.turned) pose = jump.pose;
    }
    _torty(canvas, height, at - Offset(0, t < off ? breath : 0), pose,
        sx: sx, sy: sy, flip: flip);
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
    _show?.dispose();
  }
}
