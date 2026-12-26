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

  // At the door he walks in and the camera follows. He walks out of the far
  // end onto the first cloud, the bank already over him.
  static const double _enter = 1.3, _push = 0.8, _out = 1.2;

  /// When the dark of the doorway fills the screen.
  static final double _through = _door + _enter + _push;

  // Every move to an item is the same: the bank parts, one small jump, the
  // scene eases down and the bank closes over him.
  static const double _parts = 0.4, _air = 0.6, _react = 1.15;
  static const double _drop = 0.5;

  // The way down: the parachute arrives, lifts him, floats him down, and he
  // walks on into the tunnel.
  static const double _grab = 0.9, _floats = 1.5, _touch = 4.0;
  static const double _walks = 4.9, _inside = 6.5, _down = 7.3;

  /// When the bank starts to part.
  static double _from(int step) => step == 0 ? _through + _out : 0;
  static double _leaves(int step) => _from(step) + _parts;
  static double _landAt(int step) => _leaves(step) + RecapJump.crouch + _air;

  /// When the screen waits for its tap, or for the way down, ends.
  static double restOf(int step, List<RecapItem> items) {
    if (step >= items.length) return _down;
    return _landAt(step) + _react + RecapItemShow.settled(items[step]);
  }

  static const double tail = _drop;

  // The zigzag: cloud k holds item k, right then left. Cloud 0 is the pink
  // one he walks out onto.

  /// From one cloud to the next: under his own height.
  static const double _rise = 112;

  /// How far to one side of where he lands the item waits.
  static const double _beside = 72;
  static const double _w = RecapDimens.designWidth;
  static const List<double> _widths = [176, 160, 184, 156, 170, 164];
  static const List<double> _jitter = [0, 3, -3, 4, -4, 2];
  static const Color _pink = Color(0xFFFFB3D1);

  static double _xOf(int k) => _w * (k.isOdd ? 0.66 : 0.34);

  /// Cloud [k] with the camera at level [camera].
  Offset _at(int k, double camera, double height) => Offset(
      _xOf(k),
      RecapStage.feet(height) -
          (k - camera) * _rise +
          _jitter[k % _jitter.length]);

  // Night to morning, the sky and the bank of cloud over it.
  static const List<List<Color>> _skies = [
    [Color(0xFF120C3A), Color(0xFF231A5E), Color(0xFF3A2D7C)],
    [Color(0xFF3B2477), Color(0xFF59379A), Color(0xFF7D52B5)],
    [Color(0xFF9C84D6), Color(0xFFBBA4E6), Color(0xFFD8C6F2)],
    [Color(0xFFF29CC0), Color(0xFFF9BACF), Color(0xFFFFD9DC)],
    [Color(0xFFFFBE5C), Color(0xFFFFD884), Color(0xFFFFEFC0)],
  ];
  static const List<Color> _banks = [
    Color(0xFF241C5E),
    Color(0xFF3D2F7E),
    Color(0xFFCDBBEF),
    Color(0xFFFFD3DF),
    Color(0xFFFFF0C8),
  ];

  /// Where [level] falls between two of the five times of day.
  (int, double) _time(double level) {
    final at = (level / max(1, items.length)).clamp(0.0, 1.0) *
        (_skies.length - 1);
    final low = min(at.floor(), _skies.length - 2);
    return (low, at - low);
  }

  List<Color> _skyAt(double level) {
    final (low, part) = _time(level);
    return [
      for (var i = 0; i < 3; i++)
        Color.lerp(_skies[low][i], _skies[low + 1][i], part)!,
    ];
  }

  Color _bankAt(double level) {
    final (low, part) = _time(level);
    return Color.lerp(_banks[low], _banks[low + 1], part)!;
  }

  /// Whether the bank at the top is dark enough for white over it.
  bool get darkSky =>
      step < items.length &&
      _bankAt(step + 1.0).computeLuminance() < 0.22;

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
    // Lifted off the cloud, and down on the ground.
    if (down) {
      if (crossed(_grab)) sound?.play('hop');
      if (crossed(_touch)) sound?.play('puff');
    }
    if (step < items.length) {
      final land = _landAt(step);
      if (crossed(_leaves(step) + RecapJump.crouch)) sound?.play('hop');
      if (crossed(land)) sound?.play('puff');
      if (crossed(_leaves(step))) keys.cue(RecapKey.up);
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
    } else if (step == 0 && t < _through) {
      _wayIn(canvas, t, height, behind);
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

  /// A pixel cloud puff, in 4 wide steps.
  void _puff(Canvas canvas, Offset centre, double r, Color colour) {
    final paint = Paint()
      ..isAntiAlias = false
      ..color = colour;
    double grid(double v, [double step = 4]) => (v / step).round() * step;
    final x = grid(centre.dx, 2), y = grid(centre.dy, 2);
    for (var dy = -grid(r); dy < grid(r); dy += 4) {
      final half = grid(sqrt(max(0, r * r - (dy + 2) * (dy + 2))));
      canvas.drawRect(
          Rect.fromLTRB(x - half, y + dy, x + half, y + dy + 4), paint);
    }
  }

  /// Puffs with their shade below them, one colour so what is behind them is
  /// all cloud.
  void _puffs(Canvas canvas, List<(Offset, double)> puffs, Color body,
      [double alpha = 1]) {
    const violet = Color(0xFF7A5FC4);
    final shade = Color.lerp(body, violet, 0.45)!;
    final rim = Color.lerp(body, violet, 0.2)!;
    for (final (colour, down) in [(shade, 8.0), (rim, 4.0), (body, 0.0)]) {
      for (final (centre, r) in puffs) {
        _puff(canvas, centre + Offset(0, down), r,
            colour.withValues(alpha: alpha));
      }
    }
  }

  /// The thick bank over the top of the screen, its foot at [edge], drifting
  /// very slowly.
  void _bank(Canvas canvas, double edge, Color body, [double alpha = 1]) {
    if (alpha <= 0) return;
    const pitch = 34.0;
    const shapes = [(32.0, 0.0), (24.0, -8.0), (36.0, 6.0), (28.0, -4.0)];
    final drift = stage.world.clock * 3;
    final first = (drift / pitch).floor();
    _puffs(
        canvas,
        [
          for (var i = first - 1; (i - 1) * pitch - drift < _w; i++)
            (
              Offset(i * pitch - drift,
                  edge + shapes[i % 4].$2 - shapes[i % 4].$1),
              shapes[i % 4].$1
            ),
        ],
        body,
        alpha);
    canvas.drawRect(
        Rect.fromLTRB(0, -RecapDimens.safeTop, _w, edge - 34),
        Paint()
          ..isAntiAlias = false
          ..color = body.withValues(alpha: alpha));
  }

  /// The lower part of the bank, hanging over where cloud [k] will show,
  /// [open] of the way parted.
  void _hanging(Canvas canvas, double height, int k, double open, Color body) {
    if (open >= 1) return;
    final edge = height * _edge;
    final x = _xOf(k) + (k.isOdd ? -30.0 : 30.0);
    final low = RecapStage.headTop(height) - edge;
    for (final way in const [-1.0, 1.0]) {
      final aside = Offset(way * 90 * open, -24 * open);
      _puffs(
          canvas,
          [
            for (final (dx, down, r) in const [
              (22.0, 0.0, 38.0),
              (62.0, 0.15, 28.0),
              (30.0, 0.6, 30.0),
              (8.0, 0.85, 24.0),
            ])
              (Offset(x + way * dx, edge + down * low - 8) + aside, r),
          ],
          body,
          1 - open);
    }
  }

  /// The bank's foot, as a share of the screen's height.
  static const double _edge = 0.56;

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

  // The way in: along the path and into the tunnel.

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

  void _wayIn(
      Canvas canvas, double t, double height, VoidCallback? behind) {
    // On from the middle, easing back as he walks.
    const middle = RecapDimens.designWidth / 2;
    final from =
        middle + (RecapDimens.tortyX - middle) * _ease(t, 0, _door);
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
  }

  // The climb.

  /// The clouds as far as the one he is on, and the next one, [reveal] of the
  /// way out from the bank. Nothing further is ever drawn.
  void _platforms(Canvas canvas, double height, double camera,
      {double t = 0, double reveal = 0}) {
    final land = _landAt(step);
    for (var k = max(0, step - 2); k <= min(step + 1, items.length); k++) {
      final next = k == step + 1;
      final alpha = next ? reveal : 1.0;
      final at = _at(k, camera, height);
      if (alpha <= 0 || at.dy > height + 80) continue;
      if (k == 0) {
        _pinkCloud(canvas, at.dx, at.dy - 2);
        continue;
      }
      // Toward the middle of the screen.
      final inward = k.isOdd ? -1.0 : 1.0;
      final sink = next ? RecapJump.dip(t - land) : 0.0;
      _cloud(canvas, at.dx + inward * 20, at.dy + sink,
          _widths[k % _widths.length], alpha);
      if (!next) continue;
      // Waiting on it, part hidden by a puff.
      final lies = Offset(at.dx + inward * _beside, at.dy - 26 + sink);
      recapFindRays(canvas, stage, items[k - 1],
          lies: lies,
          g: t - land - _react - RecapItemShow.lifts,
          alpha: alpha);
      // From his landing it is the item show's to draw.
      if (t < land) {
        _image(canvas, items[k - 1], lies, 60,
            flip: inward < 0, alpha: alpha);
      }
      _cloud(canvas, at.dx + inward * (_beside + 6), at.dy - 6 + sink, 56,
          alpha);
    }
  }

  void _clouds(Canvas canvas, double t, double height, double leaveAt,
      double breath) {
    final item = items[step];
    final leaves = _leaves(step);
    final land = _landAt(step);
    final arrives = land + _react;
    final grab = arrives + RecapItemShow.lifts;
    // Still while he jumps; then it eases down. It only ever moves up.
    final camera = step +
        Curves.easeInOutSine.transform(recapSpan(t, land + 0.2, land + 1));
    final reveal = _ease(t, _from(step), _from(step) + _parts);
    // Morning comes with the alarm clock, and stays.
    final clock = items.indexOf(RecapItem.clock);
    final dawn = step == clock
        ? _ease(t, grab, grab + 1.5)
        : (clock >= 0 && step > clock ? 1.0 : 0.0);
    final sky = _skyAt(camera);
    _fill(canvas, height, [
      for (var i = 0; i < 3; i++) Color.lerp(sky[i], _skies.last[i], dawn)!,
    ]);
    _stars(canvas, height,
        (1 - camera / max(1, items.length) * 2.4).clamp(0.0, 1.0),
        camera * 20 + 180);
    final end = _at(step + 1, camera, height);
    if (dawn > 0 && step == clock) {
      // Up from below the clouds, across from him.
      final sun =
          Offset(_w - end.dx, RecapStage.feet(height) - 40 - 150 * dawn);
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
    final body = Color.lerp(_bankAt(camera), _banks.last, dawn)!;
    _bank(canvas, height * _edge, body);
    // Parted over the next cloud until he is on it, then closed again over
    // the one after.
    if (t < land) {
      _hanging(canvas, height, step + 1, reveal, body);
    } else {
      _hanging(canvas, height, step + 2,
          1 - _ease(t, land + 0.5, land + 1.1), body);
    }
    // The way out of the tunnel stays behind, on the first cloud.
    if (step <= 2) {
      final out = _at(0, camera, height).dy;
      if (out < height + 240) RecapTunnel.back(canvas, stage, 20, out);
    }
    _platforms(canvas, height, camera, t: t, reveal: reveal);

    _climber(canvas, t, height, leaveAt, breath, _at(step, camera, height),
        end, item, leaves, land);
    // The words, on the bank: dark or light to suit it.
    final tone = RecapTone.on(body);
    _show!.paintStat(canvas, t - arrives, height, leaveAt - arrives, tone);
    _show!.paintOver(canvas, t - arrives, height, leaveAt - arrives,
        head: end.dx);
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

  /// The one jump, the pickup and what he makes of the thing.
  void _climber(
      Canvas canvas,
      double t,
      double height,
      double leaveAt,
      double breath,
      Offset start,
      Offset end,
      RecapItem item,
      double leaves,
      double land) {
    // Which way the jump goes.
    final way = end.dx > start.dx ? 1.0 : -1.0;
    final s = t - land;
    final g = s - _react - RecapItemShow.lifts;
    final jump = RecapJump.at(t - leaves,
        air: _air, from: start, to: end, high: 40);
    var at = jump.at + Offset(0, RecapJump.dip(s));
    var pose = _stand();
    var flip = start.dx > _w / 2;
    var lean = 0.0;
    var walking = false;

    if (step == 0 && t < _from(0)) {
      // Out of the tunnel onto the first cloud.
      final p = recapSpan(t, _through, _from(0));
      at = Offset(20 + (start.dx - 20) * p, start.dy);
      walking = true;
      pose = _stride(t);
      flip = false;
      RecapTunnel.shaded(canvas, 1 - recapSpan(p, 0, 0.6),
          () => _torty(canvas, height, at, pose, shadow: true));
    } else {
      if (t < leaves) pose = RecapPose.curious;
      if (jump.turned) {
        pose = jump.pose;
        flip = way < 0;
      }
      // Landed, he faces what he came for.
      if (s >= 0) flip = end.dx > _w / 2;
      var shift = Offset.zero;
      if (s >= 0 && g >= 0) {
        final since = g - RecapPlay.done(item);
        pose = RecapPlay.pose(item, g) ??
            (since > 1.2 ? _stand() : RecapPose.cheer);
        final (across, up, tip) = RecapPlay.body(item, g);
        shift = Offset(across, -up);
        lean = tip;
      }
      _torty(canvas, height, at + shift - Offset(0, s >= 0 ? breath : 0),
          pose,
          sx: jump.sx, sy: jump.sy, lean: lean, flip: flip);
    }
    if (walking) {
      // Eyes adjusting.
      final adjusting = 1 - recapSpan(t - _through, 0, 0.4);
      if (adjusting > 0) {
        canvas.drawRect(RecapDimens.screen(height),
            Paint()..color = RecapTunnel.dark.withValues(alpha: adjusting));
      }
      return;
    }
    RecapJump.puff(canvas, end, s);
    if (s >= 0) {
      final face = end.dx > _w / 2 ? -1.0 : 1.0;
      _show!.paintItem(canvas, s - _react,
          lies: end + Offset(_beside * face, -26), at: end, face: face);
    }
  }

  // The way down.

  /// A small pixel parachute, its canopy's foot middle at [foot], strung to
  /// [hand]. [open] squashes it flat as it folds.
  void _chute(Canvas canvas, Offset foot, Offset hand,
      {double open = 1, double alpha = 1}) {
    if (alpha <= 0) return;
    final paint = Paint()..isAntiAlias = false;
    void block(double x, double y, double w, double h, Color colour) =>
        canvas.drawRect(Rect.fromLTWH(x, y, w, h),
            paint..color = colour.withValues(alpha: alpha));
    final x = (foot.dx / 2).round() * 2.0, y = (foot.dy / 2).round() * 2.0;
    // Strings in 2px steps.
    for (final end in const [-38.0, -14.0, 14.0, 38.0]) {
      final from = Offset(x + end * (0.5 + 0.5 * open), y);
      for (var i = 0; i <= 24; i++) {
        final at = Offset.lerp(from, hand, i / 24)!;
        block((at.dx / 2).round() * 2.0, (at.dy / 2).round() * 2.0, 2, 2,
            RecapTone.plum);
      }
    }
    // The canopy, striped, in rows from its crown.
    const rows = [16.0, 28.0, 36.0, 40.0, 44.0, 44.0];
    final tall = 6 * open + 2;
    final wide = 0.4 + 0.6 * open;
    for (var r = 0; r < rows.length; r++) {
      final top = y - (rows.length - r) * tall;
      final half = rows[r] * wide;
      for (var i = 0; i < 4; i++) {
        block(x - half + i * half / 2, top, half / 2 + 0.5, tall,
            i.isEven ? RecapTone.crimson : RecapTone.gold);
      }
    }
    for (var i = 0; i < 4; i++) {
      block(x - 44 * wide + i * 22 * wide + 2, y, 18 * wide, 4,
          i.isEven ? RecapTone.crimson : RecapTone.gold);
    }
  }

  void _wayDown(Canvas canvas, double t, double height, double breath) {
    final feet = RecapStage.feet(height);
    final count = items.length;
    // How far down he has floated.
    final p = _ease(t, _floats, _touch);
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
    // The bank thins and lifts away.
    final body = _bankAt(count.toDouble());
    final thin = 1 - p;
    _bank(canvas, height * _edge * (1 - 0.7 * p), body, thin);
    _hanging(canvas, height, count + 1, min(1, p * 3), body);

    // The clouds go by as the view sinks.
    final camera = count - 4.5 * p;
    for (var k = max(0, count - 4); k <= count; k++) {
      final at = _at(k, camera, height);
      if (at.dy > height + 80 || p >= 1) continue;
      final alpha = 1 - recapSpan(p, 0.5, 0.9);
      if (k == 0) {
        if (p < 0.5) _pinkCloud(canvas, at.dx, at.dy - 2);
        continue;
      }
      final inward = k.isOdd ? -1.0 : 1.0;
      _cloud(canvas, at.dx + inward * 20, at.dy,
          _widths[k % _widths.length], alpha);
    }

    final perch = _at(count, count.toDouble(), height);
    const landing = _w * 0.27;
    // Spring land comes up to meet him, the tunnel already standing on it.
    final rise =
        (1 - _ease(t, _floats + 0.4, _touch)) * (height - feet + 340);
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

    if (t >= _walks) {
      _entering(canvas, height,
          door: door,
          from: landing,
          p: recapSpan(t, _walks, _inside),
          push: recapSpan(t, _inside, _down),
          t: t,
          standing: RecapPose.happy,
          scene: () {
            _fill(canvas, height, lower);
            land();
          });
      return;
    }

    land();
    canvas.save();
    canvas.translate(0, rise);
    RecapTunnel.back(canvas, stage, door, feet);
    canvas.restore();

    // Off the cloud, then down with a slow drift from side to side.
    final lift = _ease(t, _grab, _floats);
    final sway = 22 * sin(2 * pi * p * 1.5) * (1 - p);
    final float = Offset(
        perch.dx + (landing - perch.dx) * p + sway,
        perch.dy + (feet - perch.dy) * p - 28 * lift * (1 - p) -
            110 * sin(pi * p));
    final at = t < _touch ? float : Offset(landing, feet);
    final held = t >= _grab && t < _touch;
    // His raised hand in that pose.
    Offset hand(Offset at) => at + const Offset(-38, -88);
    Offset over(Offset at) => at + const Offset(-18, -156);

    if (t < _grab) {
      // Down from the sky to him.
      final coming =
          Curves.easeOutCubic.transform(recapSpan(t, 0, _grab));
      final from = Offset(
          12 * sin(t * 6) * (1 - coming),
          -(over(perch).dy + 40) * (1 - coming));
      _chute(canvas, over(perch) + from, hand(perch) + from);
    } else if (held) {
      _chute(canvas, over(at), hand(at));
    } else {
      // It folds, drops behind him and fades.
      final fold = Curves.easeIn.transform(recapSpan(t, _touch, _touch + 0.5));
      final drop =
          Offset.lerp(over(at), Offset(at.dx - 56, feet - 6), fold)!;
      _chute(canvas, drop, Offset.lerp(hand(at), drop, fold)!,
          open: 1 - fold,
          alpha: 1 - recapSpan(t, _touch + 0.4, _walks));
    }

    final face = _xOf(count) > _w / 2;
    final landed = t - _touch;
    final squash = landed >= 0 && landed < 0.15;
    _torty(
        canvas,
        height,
        at - Offset(0, t < _grab ? breath : 0),
        held
            ? RecapPose.torchUp
            : (squash ? RecapPose.sideLand : RecapPose.happy),
        sx: squash ? 1.04 : 1,
        sy: squash ? 0.95 : 1,
        flip: t < _grab && face);
    RecapJump.puff(canvas, Offset(landing, feet), landed);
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
