import 'dart:math';

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/constants/recap_depth.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/constants/recap_timings.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/art/recap_stage.dart';
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_script.dart';

/// Draws a climbing screen: sky, cloud bars, Torty and how things reach him.
/// Everything follows from the screen's own time, so skipping never drifts.
class RecapClimbView {
  RecapClimbView(this.climb, this.stage);

  final RecapClimb climb;
  final RecapStage stage;

  static const double _w = RecapDimens.designWidth;
  static const double _gap = RecapDimens.barGap;

  static double _footLine(double height) => height * RecapDimens.barFeet;

  bool _left(int bar) => bar.isEven;
  bool _top(int bar) => bar == climb.bars - 1;
  double _width(int bar) =>
      _top(bar) ? RecapDimens.topBarWidth : RecapDimens.barWidth;
  double _centre(int bar) {
    final inset = 20 + _width(bar) / 2;
    return _left(bar) ? inset : _w - inset;
  }

  double _tortyX(int bar) => _centre(bar) + (_left(bar) ? -34 : 34);
  double _itemX(int bar) => _centre(bar) + (_left(bar) ? 40 : -40);

  double _ease(double t, double from, double to) =>
      Curves.easeInOut.transform(recapSpan(t, from, to));

  /// The bar the camera is on, in bars from the bottom.
  double _camera(double t) {
    final jump = climb.jumpAt;
    if (jump == null) return climb.bar.toDouble();
    final land = jump + RecapTimings.climbJump;
    return climb.bar - 1 + _ease(t, land, land + RecapTimings.climbFollow);
  }

  /// Where his middle and the top of his head are while he stands on his bar.
  (double, double) anchor(double height) => (
        _tortyX(climb.bar),
        _footLine(height) - RecapDimens.torty.height,
      );

  // World

  void paintWorld(Canvas canvas, double t, double height) {
    final theme = stage.world.theme;
    canvas.drawRect(
        Rect.fromLTWH(0, 0, _w, height),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: theme.sky,
            stops: RecapColors.skyStops,
          ).createShader(Rect.fromLTWH(0, 0, _w, height)));
    switch (climb.part) {
      case RecapClimbPart.rise:
        _rise(canvas, t, height);
      case RecapClimbPart.bar:
        _sea(canvas, height, theme);
        _drift(canvas, t, height, _camera(t));
        _bars(canvas, t, height, _camera(t), 0);
        _arrivalScenery(canvas, t, height);
      case RecapClimbPart.descend:
        _descend(canvas, t, height);
    }
  }

  /// Faded clouds far below, and the haze over them.
  void _sea(Canvas canvas, double height, RecapTheme theme) {
    for (var i = 0; i < 4; i++) {
      final x = (i * 130 - stage.world.clock * 3) % (_w + 180) - 90;
      _puff(canvas, 'puff_pink_large', Offset(x, height - 190 + i % 2 * 24),
          170, 0.28);
    }
    stage.depth.back(canvas, Rect.fromLTWH(0, 0, _w, height), height,
        stage.world.clock * 8, RecapLandSet.open, theme,
        own: 0, alpha: 0.35);
  }

  void _puff(Canvas canvas, String name, Offset centre, double width,
      [double alpha = 1]) {
    final image = stage.art.vector[name]!;
    final size = Size(width, width * image.height / image.width);
    stage.vector(canvas, name,
        Rect.fromCenter(center: centre, width: size.width, height: size.height),
        alpha);
  }

  /// Clouds at two depths. The whistle blows them away.
  void _drift(Canvas canvas, double t, double height, double camera,
      [double alpha = 1]) {
    var blown = 0.0;
    final moment = climb.moment;
    if (moment?.arrival == RecapArrival.whistle) {
      final toot = climb.itemFrom + RecapTimings.toot;
      blown = _ease(t, toot, toot + 0.6);
    }
    // They gather again on the screen after.
    final back = climb.afterToot ? recapSpan(t, 0, 1.2) : 1.0;
    const clouds = [
      ('puff_peach_small', 60.0, 90.0, 48.0, 0.25),
      ('puff_pink_small', 280.0, 250.0, 40.0, 0.25),
      ('puff_peach_tall', 300.0, 420.0, 80.0, 0.25),
      ('puff_pink_large', 20.0, 560.0, 120.0, 0.55),
      ('puff_peach_long', 330.0, 170.0, 130.0, 0.55),
    ];
    final span = height + 120;
    for (final (name, x, y, width, depth) in clouds) {
      final sway = (x + stage.world.clock * 10 * depth) % (_w + 140) - 70;
      final down = (y + camera * _gap * depth) % span - 60;
      final away = blown * 260 * (sway < _w / 2 ? -1 : 1);
      _puff(canvas, name, Offset(sway + away, down), width,
          (depth < 0.4 ? 0.7 : 0.95) * (1 - blown) * back * alpha);
    }
  }

  /// [drop] moves the whole set of bars down the screen.
  void _bars(
      Canvas canvas, double t, double height, double camera, double drop) {
    for (var bar = 0; bar < climb.bars; bar++) {
      final y = _footLine(height) + (camera - bar) * _gap + drop;
      if (y < -30 || y > height + 60) continue;
      final below = camera - bar;
      final alpha = (1 - max(0, below) * 0.55).clamp(0.0, 1.0);
      if (alpha <= 0) continue;
      var x = _centre(bar);
      var dip = 0.0;
      final current = climb.part == RecapClimbPart.bar && bar == climb.bar;
      if (current) {
        final jump = climb.jumpAt;
        if (jump != null) {
          final land = jump + RecapTimings.climbJump;
          dip = RecapDimens.barDip * sin(pi * recapSpan(t, land, land + 0.3));
          // One slow swing, still again by the time he leaves the ground.
          if (climb.moment?.arrival == RecapArrival.gloves && t < jump) {
            x += 34 * sin(2 * pi * t / jump);
          }
        }
      }
      _bar(canvas, t, bar, Offset(x, y + dip), alpha);
      // Cloud hides the bars ahead, all but an edge, and swallows those past.
      final parting = current && climb.jumpAt != null
          ? _ease(t, RecapTimings.partAt,
              RecapTimings.partAt + RecapTimings.part)
          : 0.0;
      final ahead = bar > climb.bar || (current && climb.jumpAt != null);
      if (ahead && parting < 1 && climb.part != RecapClimbPart.descend) {
        final inward = _left(bar) ? -1 : 1;
        final slide = parting * 130;
        _puff(canvas, 'puff_pink_large',
            Offset(x + inward * 18 - slide, y + 4), _width(bar) * 0.9,
            1 - parting);
        _puff(canvas, 'puff_peach_tall',
            Offset(x + inward * 40 + slide, y - 4), _width(bar) * 0.8,
            1 - parting);
      }
      if (below > 0.3) {
        _puff(canvas, 'puff_peach_long', Offset(x, y + 16), _width(bar) * 1.2,
            min(1, below));
      }
    }
  }

  void _bar(Canvas canvas, double t, int bar, Offset top, double alpha) {
    final width = _width(bar);
    final paint = Paint()
      ..isAntiAlias = false
      ..color = RecapColors.barPurple.withValues(alpha: alpha);
    final left = top.dx - width / 2;
    void rect(double x, double y, double w, double h) =>
        canvas.drawRect(Rect.fromLTWH(x, y, w, h), paint);
    // A stepped cloud under each, outlined like the path.
    final outline = Paint()
      ..isAntiAlias = false
      ..color = RecapColors.barPurple.withValues(alpha: alpha);
    final fill = Paint()
      ..isAntiAlias = false
      ..color = RecapColors.opaque.withValues(alpha: alpha);
    for (final (inset, y, h) in const [(10.0, 14.0, 10.0), (26.0, 24.0, 8.0)]) {
      canvas.drawRect(
          Rect.fromLTWH(left + inset - 2, top.dy + y, width - inset * 2 + 4,
              h + 2),
          outline);
      canvas.drawRect(
          Rect.fromLTWH(left + inset, top.dy + y, width - inset * 2, h), fill);
    }
    final blocks = climb.bingoBar == bar;
    if (blocks) {
      const count = 5, space = 3.0;
      final each = (width - space * (count - 1)) / count;
      final lit = climb.part == RecapClimbPart.bar && climb.bar == bar
          ? ((t - climb.itemFrom) / 0.15).floor() + 1
          : (climb.bar > bar ? count : 0);
      for (var i = 0; i < count; i++) {
        paint.color = (i < lit ? RecapColors.starYellow : RecapColors.barPurple)
            .withValues(alpha: alpha);
        rect(left + i * (each + space), top.dy, each, 14);
      }
      paint.color = RecapColors.barPurple.withValues(alpha: alpha);
    } else {
      rect(left, top.dy, width, 14);
    }
    rect(left, top.dy + 14, 8, 9);
    rect(left + width - 8, top.dy + 14, 8, 9);
    if (_top(bar)) {
      for (var i = 0; i < 4; i++) {
        final shine = 0.5 + 0.5 * sin(stage.world.clock * 2 + i * 1.7);
        _puff(canvas, 'sparkle',
            Offset(left + width * (i / 3), top.dy - 34 - (i % 2) * 40), 16,
            shine * alpha);
      }
    }
  }

  // Arrivals

  /// How the item reaches him before he picks it up, or null while unseen.
  (Offset, double, double)? arrive(double t, double height) {
    final from = climb.itemFrom;
    if (t < from) return null;
    final bar = climb.bar;
    final rest = Offset(_itemX(bar), _footLine(height) - 32);
    const size = RecapDimens.itemFound;
    switch (climb.moment!.arrival) {
      case RecapArrival.clock:
        final pop = Curves.easeOutBack.transform(recapSpan(t, from, from + 0.3));
        final ringing = t > from + 0.3 && t < from + 1.4;
        return (
          rest + Offset(0, (1 - pop) * 30),
          size * pop,
          ringing ? sin(t * 38) * 0.12 : 0,
        );
      case RecapArrival.bingo:
        if (t < from + 0.75) return null;
        return (rest, size, 0);
      case RecapArrival.gloves:
        final p =
            Curves.easeOutBack.transform(recapSpan(t, from + 0.2, from + 0.55));
        final start = Offset(_left(bar) ? _w + 40 : -40, rest.dy - 20);
        if (t < from + 0.2) return null;
        return (Offset.lerp(start, rest, p)!, size + 8, 0);
      case RecapArrival.whistle:
        final p = Curves.easeOutCubic.transform(recapSpan(t, from, from + 0.6));
        return (
          Offset.lerp(Offset(rest.dx, -40), rest, p)!,
          size,
          (1 - p) * -0.4,
        );
      case RecapArrival.backpack:
        final p =
            Curves.easeInOut.transform(recapSpan(t, from, from + 1.6));
        return (
          Offset.lerp(Offset(rest.dx, 40), rest, p)! +
              Offset(sin(p * pi * 3) * 16 * (1 - p), 0),
          size,
          0,
        );
      case RecapArrival.ahead ||
            RecapArrival.bolt ||
            RecapArrival.flame ||
            RecapArrival.bandage ||
            RecapArrival.torch:
        return null;
    }
  }

  /// The card turns up from flat.
  double flip(double t) => climb.moment?.arrival == RecapArrival.bingo
      ? max(0.05, _ease(t, climb.itemFrom + 0.75, climb.itemFrom + 1.15))
      : 1;

  void _arrivalScenery(Canvas canvas, double t, double height) {
    final moment = climb.moment;
    final from = climb.itemFrom;
    if (moment == null || t < from) return;
    final bar = climb.bar;
    final rest = Offset(_itemX(bar), _footLine(height) - 32);
    final inward = _left(bar) ? 1.0 : -1.0;
    switch (moment.arrival) {
      case RecapArrival.clock:
        final peek = _ease(t, from + 0.3, from + 1.1);
        final at = rest + Offset(inward * 92, -70);
        stage.vector(
            canvas,
            'golden_sun',
            Rect.fromCenter(
                center: at + Offset(0, 14 - 30 * peek),
                width: RecapDimens.sun.width,
                height: RecapDimens.sun.height),
            peek);
        _puff(canvas, 'puff_peach_large', at + const Offset(0, 14), 110);
      case RecapArrival.gloves:
        _puff(canvas, 'puff_pink_tall',
            Offset(_left(bar) ? _w - 20 : 20, rest.dy - 20), 110);
      case RecapArrival.whistle:
        final toot = recapSpan(t, from + RecapTimings.toot,
            from + RecapTimings.toot + 0.6);
        if (toot <= 0 || toot >= 1) return;
        final ring = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..color = RecapColors.opaque.withValues(alpha: 1 - toot);
        canvas.drawCircle(rest, 30 + 120 * toot, ring);
        canvas.drawCircle(rest, 20 + 70 * toot, ring);
      case RecapArrival.backpack:
        final ride = arrive(min(t, from + 1.6), height);
        if (ride == null) return;
        _puff(canvas, 'puff_pink_small', ride.$1 + const Offset(0, 30), 70,
            1 - recapSpan(t, moment.grab, moment.grab + 0.4));
      case RecapArrival.bingo ||
            RecapArrival.ahead ||
            RecapArrival.bolt ||
            RecapArrival.flame ||
            RecapArrival.bandage ||
            RecapArrival.torch:
        break;
    }
  }

  // Torty

  /// [feet] is where the soles rest. The side frames face right.
  void _torty(Canvas canvas, RecapPose pose, Offset feet, {bool left = false}) {
    final rect = Offset(feet.dx - RecapDimens.torty.width / 2,
            feet.dy - RecapDimens.torty.height + 3) &
        RecapDimens.torty;
    canvas.save();
    if (left) {
      canvas.translate(feet.dx * 2, 0);
      canvas.scale(-1, 1);
    }
    stage.image(canvas, stage.art.torty[pose.index], rect);
    canvas.restore();
  }

  /// A jump in one arc from [a] to [b].
  Offset _arc(Offset a, Offset b, double p) =>
      Offset.lerp(a, b, p)! + Offset(0, -sin(pi * p) * 70);

  RecapPose _stride(double distance) => RecapPose.values[
      RecapPose.walk0.index + (distance.abs() ~/ RecapDimens.stride) % 8];

  RecapPose _resting() =>
      stage.world.clock % RecapTimings.blinkEvery < RecapTimings.blink
          ? RecapPose.blink
          : RecapPose.happy;

  /// [pose] is how he takes an item; [shift] is his walk in or off.
  void paintTorty(Canvas canvas, double t, double height,
      {RecapPose? pose, double shift = 0}) {
    switch (climb.part) {
      case RecapClimbPart.rise:
        _riseTorty(canvas, t, height, shift);
      case RecapClimbPart.bar:
        _barTorty(canvas, t, height, pose);
      case RecapClimbPart.descend:
        _descendTorty(canvas, t, height, shift);
    }
  }

  void _barTorty(Canvas canvas, double t, double height, RecapPose? pose) {
    final bar = climb.bar;
    final line = _footLine(height);
    final jump = climb.jumpAt;
    if (jump == null) {
      _torty(canvas, pose ?? _resting(), Offset(_tortyX(bar), line));
      return;
    }
    final land = jump + RecapTimings.climbJump;
    final camera = _camera(t);
    final from = Offset(_tortyX(bar - 1), line + (camera - bar + 1) * _gap);
    final to = Offset(_tortyX(bar), line + (camera - bar) * _gap);
    final left = to.dx < from.dx;
    if (t < jump) {
      // He looks up the way he means to go, then crouches.
      final crouch = t > jump - 0.15 ? 4.0 : 0.0;
      _torty(canvas, RecapPose.side, from + Offset(0, crouch), left: left);
    } else if (t < land) {
      _torty(canvas, RecapPose.walk2,
          _arc(from, to, recapSpan(t, jump, land)),
          left: left);
    } else {
      final dip =
          RecapDimens.barDip * sin(pi * recapSpan(t, land, land + 0.3));
      _torty(canvas, pose ?? _resting(), to + Offset(0, dip));
      final burst = recapSpan(t, land, land + 0.4);
      if (burst < 1) {
        for (final side in const [-1.0, -0.5, 0.5, 1.0]) {
          _puff(canvas, 'puff_peach_small',
              to + Offset(side * (24 + 30 * burst), 2 - 8 * burst), 24,
              1 - burst);
        }
      }
    }
  }

  // Up into the clouds

  /// Open land, under whichever sky it is.
  void _land(Canvas canvas, double height, double drop, double alpha) {
    if (drop > 300) return;
    stage.vector(
        canvas,
        'golden_sun',
        Offset(262, RecapStage.feet(height) - 90 + drop) & RecapDimens.sun,
        alpha);
    stage.vector(canvas, 'golden_cloud',
        Rect.fromLTWH(30, 62 + drop, 96, 21), alpha);
    final view = Rect.fromLTWH(0, 0, _w, height);
    final scroll = stage.world.scroll;
    canvas.save();
    canvas.translate(0, drop);
    stage.depth.back(
        canvas, view, height, scroll, RecapLandSet.open, stage.world.theme,
        own: 0);
    stage.depth.floor(canvas, view, height, scroll, RecapLandSet.open);
    canvas.restore();
  }

  /// A band of cloud to pass through, moving down (or up) over everything.
  void _layer(Canvas canvas, double p, double height, {bool up = false}) {
    if (p <= 0 || p >= 1) return;
    final y = up
        ? height + 120 - p * (height + 300)
        : -120 + p * (height + 300);
    const band = [
      ('puff_pink_large', 40.0, 0.0),
      ('puff_peach_long', 150.0, 26.0),
      ('puff_peach_tall', 270.0, -10.0),
      ('puff_pink_tall', 100.0, 70.0),
      ('puff_peach_large', 310.0, 60.0),
    ];
    for (final (name, x, dy) in band) {
      _puff(canvas, name, Offset(x, y + dy), 190, 0.95);
    }
  }

  /// Times in the ride up, counted from when Torty has been asked along.
  double get _ask => climb.rideFrom;

  void _rise(Canvas canvas, double t, double height) {
    final gone = Curves.easeIn.transform(recapSpan(t, _ask + 1.65, _ask + 3.4));
    _drift(canvas, t, height, -1, gone);
    _land(canvas, height, gone * 320, 1);
    final arrive = _ease(t, _ask + 2.6, _ask + 4.2);
    if (arrive > 0) {
      _bars(canvas, t, height, 0, -(1 - arrive) * (_footLine(height) + 60));
    }
  }

  void _riseTorty(Canvas canvas, double t, double height, double shift) {
    final ground = Offset(RecapDimens.tortyLeft + 48 + shift,
        RecapStage.feet(height));
    final aboard = Offset(190, RecapStage.feet(height) - 26);
    final beside = Offset(230, _footLine(height) - 6);
    final end = Offset(_tortyX(0), _footLine(height));
    final ride = _ease(t, _ask + 1.65, _ask + 4.2);
    final rider = Offset.lerp(aboard, beside, ride)!;

    // The cloud floats down, carries him, then drifts off.
    final down = _ease(t, _ask + 0.2, _ask + 1);
    final away = recapSpan(t, _ask + 4.5, _ask + 5.2);
    if (t > _ask + 0.2) {
      final cloud = t < _ask + 1.65
          ? Offset.lerp(Offset(aboard.dx + 60, -40), aboard, down)!
          : rider + Offset(away * 90, 0);
      _puff(canvas, 'puff_pink_long', cloud + const Offset(0, 10), 130,
          1 - away);
    }
    if (t < _ask + 1) {
      _torty(canvas, shift != 0 ? _stride(shift) : _resting(), ground);
    } else if (t < _ask + 1.65) {
      _torty(canvas, RecapPose.walk2,
          _arc(ground, aboard, recapSpan(t, _ask + 1, _ask + 1.65)));
    } else if (t < _ask + 4.2) {
      _torty(canvas, _resting(), rider);
    } else {
      final p = recapSpan(t, _ask + 4.2, _ask + 4.85);
      _torty(
          canvas,
          p < 1 ? RecapPose.walk2 : _resting(),
          p < 1 ? _arc(beside, end, p) : end,
          left: p < 1);
    }
    _layer(canvas, recapSpan(t, _ask + 1.9, _ask + 3.5), height);
  }

  void _descend(Canvas canvas, double t, double height) {
    final sink = Curves.easeIn.transform(recapSpan(t, 1.45, 3));
    final top = climb.bars - 1;
    _drift(canvas, t, height, top.toDouble(),
        1 - recapSpan(t, 2.4, 3.6));
    if (sink < 1) {
      _bars(canvas, t, height, top.toDouble(), -sink * (height + 200));
    }
    final rising = 1 - _ease(t, 2.6, 4);
    _land(canvas, height, rising * 320, 1);
  }

  void _descendTorty(Canvas canvas, double t, double height, double shift) {
    final top = climb.bars - 1;
    final perch = Offset(_tortyX(top), _footLine(height));
    final aboard = Offset(_centre(top) + (_left(top) ? 70 : -70), perch.dy - 6);
    final low = Offset(170, RecapStage.feet(height) - 26);
    final ground = Offset(RecapDimens.tortyLeft + 48, RecapStage.feet(height));
    final rider = Offset.lerp(aboard, low, _ease(t, 1.45, 4))!;

    final come = _ease(t, 0, 0.8);
    final away = recapSpan(t, 4.3, 4.8);
    final cloud = t < 1.45
        ? Offset.lerp(Offset(_w + 80, aboard.dy), aboard, come)!
        : rider + Offset(away * 100, 0);
    _puff(canvas, 'puff_pink_long', cloud + const Offset(0, 10), 130,
        1 - away);

    if (t < 0.8) {
      _torty(canvas, _resting(), perch);
    } else if (t < 1.45) {
      _torty(canvas, RecapPose.walk2,
          _arc(perch, aboard, recapSpan(t, 0.8, 1.45)),
          left: aboard.dx < perch.dx);
    } else if (t < 4) {
      _torty(canvas, _resting(), rider);
    } else if (t < 4.6) {
      _torty(canvas, RecapPose.walk2, _arc(low, ground, recapSpan(t, 4, 4.6)),
          left: true);
    } else {
      final walking = shift != 0 || stage.world.speed > 0;
      _torty(
          canvas,
          walking ? _stride(shift + stage.world.scroll) : RecapPose.happy,
          ground + Offset(shift, 0));
    }
    _layer(canvas, recapSpan(t, 1.7, 3.2), height, up: true);
  }
}
