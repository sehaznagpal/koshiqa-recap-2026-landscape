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

RecapCard _cardFor(RecapItem item, RecapDataEntity data) => switch (item) {
      RecapItem.whistle => RecapCard.side(RecapCardKind.whistle,
          lead: RecapStrings.cameToHour,
          total: data.tortyHours,
          tail: ''),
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
          hero: RecapStrings.sunByName,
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
              _door),
          stage,
          textScale,
          chapter: 3,
          waits: false);
    }
    if (step < items.length && items[step] == RecapItem.whistle) {
      // What he says of it comes from him, once the number has landed.
      final at = _landAt(step, items[step]) + _react + 0.95;
      _noticed = RecapDialog(
          RecapCue(
              const RecapBeat.talk(RecapStrings.noticed), at, double.infinity),
          stage,
          textScale,
          chapter: 3,
          waits: false);
    }
    if (step < items.length) {
      _card = RecapItemCard(_cardFor(items[step], data), stage,
          // The dawn turns the clock's sky gold, so it is set in navy.
          ink: _boxed(items[step])
              ? null
              : (items[step] == RecapItem.clock
                  ? const Color(0xFF14235C)
                  : _inkAt((step + 1).toDouble())));
    }
  }

  final int step;
  final RecapDataEntity data;
  final RecapStage stage;
  final List<RecapItem> items;
  RecapDialog? _dialog, _noticed;
  RecapItemCard? _card;

  String get label => [
        if (step == 0) RecapStrings.hiddenGems,
        if (step < items.length) _card!.card.label,
        if (_noticed != null) RecapStrings.noticed,
      ].join(' ');

  static bool _boxed(RecapItem item) =>
      item == RecapItem.gloves || item == RecapItem.backpack;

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
  static const double _crouch = 2.0, _leap = 2.2, _lands = 2.65;
  static const double _boards = _lands + 0.4, _up = _boards + 1.85;

  /// When the dark of the doorway fills the screen.
  static final double _through = _door + _enter + _push;

  /// The way in, before the first jump.
  static final double _intro = _through + _up + 0.1;
  static const double _react = 2.5;
  static const double _drop = 0.6;
  static const double _down = 7;

  static double _from(int step) => step == 0 ? _intro : 0;
  static double _lookFor(int step) => step == 0 ? 0.3 : 0.9;
  static double _jumpTime(RecapItem item) =>
      item == RecapItem.clock ? 2.2 : 1.5;

  static double _landAt(int step, RecapItem item) =>
      _from(step) + _lookFor(step) + _jumpTime(item);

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

  // The zigzag: platform k holds item k, right then left. The pink cloud is
  // where he jumps from to the first.

  static const double _rise = 165;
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
          (k - camera) * _rise +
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

  Color _inkAt(double level) => _skyAt(level).first.computeLuminance() > 0.22
      ? const Color(0xFF14235C)
      : RecapColors.opaque;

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
    _noticed?.sound(_previous, time, leaveAt, keys);
    if (step < items.length) {
      final land = _landAt(step, items[step]);
      if (crossed(_from(step) + _lookFor(step))) keys.cue(RecapKey.up);
      if (crossed(land + 0.9)) keys.cue(RecapKey.o);
      if (crossed(land + _react)) keys.buzz();
    }
    _previous = time;
  }

  void paint(Canvas canvas, double t, double height, double leaveAt,
      {required double breath, VoidCallback? behind}) {
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, _w, height));
    if (step >= items.length) {
      _wayDown(canvas, t, height, breath);
    } else if (step == 0 && t < _intro) {
      _wayIn(canvas, t, height, breath, behind);
    } else {
      _clouds(canvas, t, height, leaveAt, breath);
    }
    canvas.restore();
    _dialog?.paint(canvas, t, height, leaveAt);
  }

  // Shared pieces.

  void _fill(Canvas canvas, double height, List<Color> sky) {
    canvas.drawRect(
        Rect.fromLTWH(0, 0, _w, height),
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

  RecapPose _walk() => RecapPose.values[RecapPose.walk0.index +
      (stage.world.scroll ~/ RecapDimens.stride) % 8];

  RecapPose _stand() =>
      stage.world.clock % RecapTimings.blinkEvery < RecapTimings.blink
          ? RecapPose.blink
          : RecapPose.happy;

  /// Torty with his feet at [at], facing left if [flip].
  void _torty(Canvas canvas, double height, Offset at, RecapPose pose,
      {double lean = 0,
      double squash = 0,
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
    canvas.scale(way * (1 + 0.1 * squash), 1 - 0.18 * squash);
    canvas.translate(-RecapDimens.tortyX, -feet);
    stage.torty(canvas, height, pose, shadow: shadow);
    canvas.restore();
  }

  // The way in: along the path, into the tunnel, through a passage and up.

  RecapPose _stride(double t) => RecapPose
      .values[RecapPose.walk0.index + (t * 12).floor() % 8];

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
      _torty(canvas, height, Offset(x, feet),
          p > 0 && p < 1 ? _stride(t) : standing,
          shadow: true);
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
      // The tunnel comes up with the path, then neither moves again.
      final door = 177 + 300 * (1 - _ease(t, 0, _door));
      _entering(canvas, height,
          door: door,
          from: x,
          p: recapSpan(t, _door, _door + _enter),
          push: recapSpan(t, _door + _enter, _through),
          t: t,
          standing: t < _door ? _walk() : _stand(),
          scene: () => stage.paint(canvas, height, sunk: 1, behind: behind));
      return;
    }

    final since = t - _through;
    final rise = _ease(since, _boards, _up);
    // The same sky and stars the climb starts under.
    _fill(canvas, height, _skyAt(1));
    _stars(canvas, height,
        (1 - 1 / max(1, items.length) * 2.4).clamp(0.0, 1.0), 200);
    if (rise > 0) {
      canvas.save();
      canvas.translate(0, -(1 - rise) * height);
      _platforms(canvas, height, 1);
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
    final dip = 9 * sin(pi * recapSpan(since, _lands, _boards));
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
    final hop = recapSpan(since, _leap, _lands);
    final at = since < _leap
        ? Offset(x, feet)
        : (since < _lands
            ? Offset.lerp(Offset(x, feet), Offset(meet, cloudTop + 2), hop)! -
                Offset(0, 48 * sin(pi * hop))
            : Offset(cloudX, cloudTop + 2 - breath * rise));
    _torty(
        canvas,
        height,
        at,
        since < 1.5
            ? _stride(since)
            : (since < _stops
                ? _stand()
                : (since < _leap
                    ? RecapPose.curious
                    : (since < _lands ? RecapPose.laugh : RecapPose.happy))),
        squash: since < _leap ? recapSpan(since, _crouch, _leap) : 0,
        shadow: since < _leap);

    // Eyes adjusting.
    final adjusting = 1 - recapSpan(since, 0, 0.4);
    if (adjusting > 0) {
      canvas.drawRect(Rect.fromLTWH(0, 0, _w, height),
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

  /// The platforms above [step], with what waits on them. Those beyond the
  /// next fade back by [fade].
  void _platforms(Canvas canvas, double height, double camera,
      {double t = 0, double land = double.infinity, double fade = 0}) {
    for (var k = max(1, step - 2); k <= items.length; k++) {
      final at = _at(k, camera, height);
      if (at.dy < -80 || at.dy > height + 80) continue;
      // Toward the middle of the screen.
      final inward = k.isOdd ? -1.0 : 1.0;
      final since = t - land;
      final sink = k == step + 1 && since >= 0
          ? 9 * exp(-since * 3) * sin(since * 9)
          : 0.0;
      final alpha = k > step + 1 ? 1 - 0.75 * fade : 1.0;
      _cloud(canvas, at.dx + inward * 20, at.dy + sink,
          _widths[k % _widths.length], alpha);
      // Waiting on it, part hidden by a puff.
      if (k > step && !(k == step + 1 && t >= land + 0.9)) {
        _image(canvas, items[k - 1],
            Offset(at.dx + inward * 62, at.dy - 26 + sink), 56,
            flip: inward < 0, alpha: alpha);
        _cloud(canvas, at.dx + inward * 68, at.dy - 6 + sink, 56, alpha);
      }
    }
  }

  void _clouds(Canvas canvas, double t, double height, double leaveAt,
      double breath) {
    final feet = RecapStage.feet(height);
    final item = items[step];
    final from = _from(step) + _lookFor(step);
    final land = from + _jumpTime(item);

    // The camera only ever moves up.
    final camera =
        step == 0 ? 1.0 : step + _ease(t, from + 0.4, land + 0.5);
    final start = step == 0
        ? Offset(RecapDimens.tortyX, _at(1, camera, height).dy)
        : _at(step, camera, height);
    final end = _at(step + 1, camera, height);

    final sky = _skyAt(camera);
    final opens = land + _react;
    final shown = _ease(t, opens, opens + 0.5) *
        (1 - (t > leaveAt ? recapSpan(t, leaveAt, leaveAt + _drop) : 0));
    final dawn =
        item == RecapItem.clock ? _ease(t, opens, opens + 1.5) : 0.0;
    canvas.save();
    if (shown > 0.01) {
      canvas.saveLayer(
          Rect.fromLTWH(0, 0, _w, height),
          Paint()
            ..imageFilter = ui.ImageFilter.blur(
                sigmaX: 4 * shown, sigmaY: 4 * shown, tileMode: TileMode.clamp));
    }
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
    _platforms(canvas, height, camera, t: t, land: land, fade: shown);
    if (item == RecapItem.backpack) {
      // A small cloud to bounce off.
      final mid = Offset.lerp(start, end, 0.55)!;
      _cloud(canvas, mid.dx, mid.dy + 26, 70);
    }
    if (shown > 0.01) canvas.restore();
    canvas.restore();

    if (step == 0) {
      // It drifts away once he has left it.
      final gone = _ease(t, from + 0.4, from + 2.4);
      if (gone < 1) {
        _pinkCloud(canvas, start.dx - 200 * gone, start.dy - 2);
      }
    }
    _climber(canvas, t, height, leaveAt, breath, start, end, item, from, land);
    final face = end.dx > _w / 2 ? -1.0 : 1.0;
    _card!.paint(canvas, height,
        s: t - opens,
        fallen: t - leaveAt,
        from: Offset(end.dx + face * 26, end.dy - 58),
        shell: _shell(height, end));
    _noticed?.paint(canvas, t, height, leaveAt,
        head: end.dx,
        foot: end.dy - RecapDimens.torty.height - RecapDimens.dialogGap);
  }

  Offset _shell(double height, Offset feet) => Offset(
      feet.dx - (feet.dx > _w / 2 ? -12 : 12),
      feet.dy -
          RecapStage.feet(height) +
          RecapStage.headTop(height) +
          RecapDimens.shellDepth);

  void _image(Canvas canvas, RecapItem item, Offset centre, double side,
      {double turn = 0, bool flip = false, double alpha = 1}) {
    canvas.save();
    canvas.translate(centre.dx, centre.dy);
    canvas.rotate(turn);
    if (flip) canvas.scale(-1, 1);
    stage.image(canvas, stage.art.items[item]!,
        Rect.fromCenter(center: Offset.zero, width: side, height: side), alpha);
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
    final p = recapSpan(t, from, land);
    // Which way the jump goes.
    final way = end.dx > start.dx ? 1.0 : -1.0;
    var at = start;
    var pose = _stand();
    var squash = 0.0, turn = 0.0, lean = 0.0;

    if (t < from) {
      // He looks up, sees it and wants it.
      final since = t - _from(step);
      final look = _lookFor(step);
      pose = since < 0.3 ? RecapPose.curious : RecapPose.starstruck;
      if (item == RecapItem.gloves) squash = recapSpan(since, 0, look) * 1.4;
      if (item == RecapItem.clock) pose = RecapPose.yawn;
      if (item == RecapItem.bingo) {
        // On tiptoe at the edge, one eye shut.
        at += Offset(18 * way * recapSpan(since, 0, look), 0);
        pose = RecapPose.wink;
        squash = -0.4 * recapSpan(since, 0, look);
      }
    } else if (p < 1) {
      Offset arc(Offset a, Offset b, double q, double high) =>
          Offset.lerp(a, b, q)! - Offset(0, high * sin(pi * q));
      pose = RecapPose.laugh;
      switch (item) {
        case RecapItem.gloves:
          // Out of a deep crouch.
          squash = 1.4 * (1 - recapSpan(p, 0, 0.15));
          at = arc(start, end, recapSpan(p, 0.1, 1), 130);
        case RecapItem.bingo:
          at = arc(start + Offset(18 * way, 0), end,
              Curves.easeInOut.transform(p), 70);
          pose = RecapPose.wink;
        case RecapItem.clock:
          // Short of it: he hangs, then pulls himself up.
          final short = end + Offset(-52 * way, 66);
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
          final mid = Offset.lerp(start, end, 0.55)! + const Offset(0, 26);
          if (p < 0.45) {
            at = arc(start, mid, p / 0.45, 60);
          } else {
            final q = (p - 0.45) / 0.55;
            at = arc(mid, end, q, 95);
            turn = q * 2 * pi;
          }
        default:
          squash = 1 - recapSpan(p, 0, 0.15);
          at = arc(start, end, recapSpan(p, 0.1, 1), 90);
      }
    } else {
      at = end;
      final s = t - land;
      squash = 0.8 * sin(pi * recapSpan(s, 0, 0.3));
      lean = 0.22 * sin(pi * recapSpan(s, 0.4, 0.9));
    }

    // He faces the way he jumps, then in toward the middle.
    final flip = p > 0 && p < 1 ? way < 0 : at.dx > _w / 2;
    final s = t - land;
    final away = t - leaveAt;
    if (p >= 1 && s >= 0.9) {
      final since = s - 0.9;
      pose = switch (item) {
        RecapItem.whistle => since < 0.3
            ? RecapPose.curious
            : (since < 0.8 ? RecapPose.zapped : RecapPose.laugh),
        RecapItem.gloves =>
          since < 0.3 ? RecapPose.happy : RecapPose.proud,
        RecapItem.bingo => since < 0.45
            ? RecapPose.wink
            : (since < 1
                ? RecapPose.curious
                : (since < 2.2 ? RecapPose.dizzy : RecapPose.laugh)),
        RecapItem.clock => since < 0.4
            ? RecapPose.yawn
            : (since < 1 ? RecapPose.zapped : RecapPose.happy),
        _ => since < 0.8 ? RecapPose.hug : RecapPose.proud,
      };
      // The whistle makes him jump.
      if (item == RecapItem.whistle) {
        at -= Offset(0, 16 * sin(pi * recapSpan(since, 0.3, 0.7)));
      }
      if (since > 2.4) pose = _stand();
    }
    _torty(canvas, height, at - Offset(0, p >= 1 ? breath : 0), pose,
        lean: lean, squash: squash, turn: turn, flip: flip);
    if (p >= 1 && s >= 0.6) _holding(canvas, item, at, s, away, height);
  }

  /// The item once it is off the cloud.
  void _holding(Canvas canvas, RecapItem item, Offset feet, double s,
      double away, double height) {
    // A boxed card carries the one there is on its own top edge.
    if (_boxed(item) && s >= _react) return;
    if (away >= _drop) return;
    final since = s - 0.9;
    final face = feet.dx > _w / 2 ? -1.0 : 1.0;
    Offset beside(double dx, double dy) => feet + Offset(dx * face, dy);
    var at = Offset.lerp(
        beside(62, -26), beside(26, -46), _ease(s, 0.6, 0.9))!;
    var side = 56.0;
    var turn = 0.0;

    switch (item) {
      case RecapItem.whistle:
        at = Offset.lerp(at, beside(12, -66),
            _ease(since, 0, 0.2) - _ease(since, 0.8, 1.1))!;
      case RecapItem.gloves:
        if (since >= 0.2) {
          // The left one on his left hand, the right on his right, jabbing.
          const side = 56.0;
          final wrists = <Offset>[];
          for (final left in const [true, false]) {
            final jab = since < 1.6
                ? max(0.0, sin(since * 11 + (left ? 0 : pi))) * 16
                : 0.0;
            final middle = feet +
                Offset((left ? -38 : 38) + jab, -52 - jab * 0.3) +
                Offset(left ? side / 4 : -side / 4, 0);
            recapGlove(canvas, stage.art.items[RecapItem.gloves]!, middle,
                side, left);
            wrists.add(recapWrist(middle, side, left));
          }
          // Over each shoulder, and away behind his neck.
          for (final (i, way) in const [(0, -1.0), (1, 1.0)]) {
            recapCord(canvas, wrists[i], feet + Offset(34 * way, -82),
                feet + Offset(13 * way, -64), side / 54);
          }
          return;
        }
      case RecapItem.bingo:
        _dart(canvas, feet, face, since);
      case RecapItem.clock:
        if (since > 0.4 && since < 1) {
          at += Offset(sin(since * 60) * 4, 0);
          final stroke = Paint()
            ..strokeWidth = 3
            ..color = const Color(0xFFFFD562);
          for (var i = 0; i < 5; i++) {
            final a = -pi * (0.1 + i * 0.2);
            final dir = Offset(cos(a), sin(a));
            canvas.drawLine(at + dir * 34, at + dir * 46, stroke);
          }
        }
      case RecapItem.backpack:
        final hug = _ease(since, 0, 0.3);
        at = Offset.lerp(at, beside(0, -40), hug)!;
        side = 56 + 10 * hug;
        // Then onto his back, behind him.
        if (since >= 0.9) {
          at = beside(-36, -50);
          side = 44;
        }
      default:
    }
    if (away > 0) {
      final p = Curves.easeInCubic.transform(recapSpan(away, 0, _drop));
      at = Offset.lerp(at, _shell(height, feet), p)!;
      side += (20 - side) * p;
    }
    _image(canvas, item, at, side, turn: turn, flip: face < 0);
  }

  /// A toy dart: thrown up out of sight, it drops back, sticks to his head by
  /// its rubber tip, wobbles and falls off.
  void _dart(Canvas canvas, Offset feet, double face, double since) {
    if (since < 0 || since > 2.3) return;
    final head = feet + const Offset(0, -112);
    final hand = feet + Offset(26 * face, -60);
    Offset tip;
    var turn = 0.0;
    if (since < 0.45) {
      if (since < 0.1) {
        tip = hand;
      } else {
        final p = Curves.easeOut.transform(recapSpan(since, 0.1, 0.45));
        tip = hand - Offset(0, (feet.dy + 80) * p);
      }
      turn = pi;
    } else if (since < 0.7) {
      return;
    } else if (since < 1) {
      final p = Curves.easeIn.transform(recapSpan(since, 0.7, 1));
      tip = Offset(head.dx, -40 + (head.dy + 40) * p);
    } else if (since < 2) {
      tip = head;
      turn = 0.35 * sin((since - 1) * 18) * exp(-(since - 1) * 3);
    } else {
      final p = Curves.easeIn.transform(recapSpan(since, 2, 2.3));
      tip = head + Offset(40 * face * p, 60 * p);
      turn = face * p * 2;
    }
    canvas.save();
    canvas.translate(tip.dx, tip.dy);
    canvas.rotate(turn);
    final paint = Paint()..color = const Color(0xFFE5484D);
    // The cup, the shaft and two flights.
    canvas.drawArc(
        const Rect.fromLTWH(-9, -7, 18, 14), pi, pi, true, paint);
    canvas.drawRect(const Rect.fromLTWH(-2, -28, 4, 22),
        paint..color = const Color(0xFFFFF4DF));
    paint.color = const Color(0xFF1668E3);
    canvas.drawRect(const Rect.fromLTWH(-8, -32, 6, 10), paint);
    canvas.drawRect(const Rect.fromLTWH(2, -32, 6, 10), paint);
    canvas.restore();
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
          1 - recapSpan(p, 0.6, 1));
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
    final hop = recapSpan(t, 0.7, 1.1);
    final off = recapSpan(t, 4.1, 4.5);
    final at = t < 1.1
        ? Offset(perch.dx + (meet - perch.dx) * hop,
            perch.dy - 30 * sin(pi * hop))
        : Offset(ride, cloudY - 14 * sin(pi * off));
    _torty(
        canvas,
        height,
        at - Offset(0, t < 4.1 ? breath : 0),
        hop > 0 && hop < 1 ? RecapPose.laugh : RecapPose.happy,
        flip: t < 1.1 && face < 0);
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
    _noticed?.dispose();
    _card?.dispose();
  }
}
