import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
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
import 'package:koshiqa/recap/presentation/scenes/recap_find.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_hill_view.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_item_card.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_pickup.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_sky_group.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_tunnel.dart';
import 'package:koshiqa/recap/presentation/world/recap_world.dart';

/// Community: one screen to a tap, resting at [rest].
enum RecapVillageBeat {
  /// Its tail walks him on to where the torches stand.
  team(7),

  /// The torch's card. After the tap he raises it, the street lights and he
  /// walks on to where the park begins.
  torch(4.6),

  /// The watering can's card. After the tap he waters the trees with it and
  /// walks to the foot of the next chapter's hill.
  can(4.2);

  const RecapVillageBeat(this.rest);
  final double rest;

  /// How long it goes on after the tap.
  double tailFor(RecapDataEntity data) => switch (this) {
        RecapVillageBeat.team => 1.6,
        RecapVillageBeat.torch => 3.3,
        RecapVillageBeat.can => RecapVillageView.watered(data) + 1.6,
      };
}

/// One walk along the street at dusk: the stars, the torches, then the park.
/// Each screen ends on the first frame of the next.
class RecapVillageView {
  RecapVillageView(this.beat, this.data, this.stage, double textScale) {
    final type = RecapType.of(4);
    final lead = type.bodyAt(RecapLayout.support).copyWith(
        color: RecapType.light);
    final number = type.displayAt(RecapLayout.number).copyWith(
        color: const Color(0xFF2B1B57));
    _groups = [
      if (beat == RecapVillageBeat.team)
        RecapSkyGroup([
          RecapSkyRow([
            (
              '${RecapStrings.started} ${RecapStrings.alone}',
              lead.copyWith(fontSize: 15)
            )
          ], at: 0.4),
          RecapSkyRow([(RecapStrings.hadTeam, lead)],
              at: 3.1, gap: RecapLayout.punch),
          RecapSkyRow([(RecapStrings.teamOf, lead)], at: 3.15),
          RecapSkyRow([('${data.teamSize}', number)],
              at: 3.3, block: const Color(0xFFFFD23F)),
        ], textScale),
    ];
    if (beat != RecapVillageBeat.team) {
      _card = RecapItemCard(
          RecapCard.of(
              beat == RecapVillageBeat.torch
                  ? RecapItem.torch
                  : RecapItem.wateringCan,
              data),
          stage);
    }
    label = [
      for (final group in _groups) group.label,
      if (_card case final card?) card.card.label,
    ].join(' ');
  }

  final RecapVillageBeat beat;
  final RecapDataEntity data;
  final RecapStage stage;
  late final List<RecapSkyGroup> _groups;
  RecapItemCard? _card;
  late final String label;

  static const double _x = RecapDimens.tortyX;

  /// The stars: one each, from two to twelve.
  int get _stars => data.teamSize.clamp(2, 8);
  int get _trees => data.treesPlanted.clamp(0, 5);

  static double _starAt(int i) => i == 0 ? 1.4 : 3.4 + (i - 1) * 0.07;

  /// When each card appears.
  static const double _torchCard = 1.1, _canCard = 0.7;

  /// After the tap: he lifts the torch and the street lights in one sweep.
  static const double _lifts = 0.5, _lights = 0.9, _sweep = 0.75;

  static double _ease(double t, double from, double to) =>
      Curves.easeInOut.transform(recapSpan(t, from, to));

  static const double _w = RecapDimens.designWidth;

  /// How far each screen's after-walk goes, and the one before the tap.
  static const double _teamOn = 170, _torchOn = 220, _onward = 140;
  static const double _toTorch = 60, _toCan = 20;

  /// Where the saplings are watered from, past him.
  static const double _pourAt = 78;

  /// After the tap, the pouring starts at [_pours] and takes [_each] a
  /// sapling.
  static const double _pours = 0.6;
  double get _each => min(1.5, 4.2 / max(1, _trees));
  double get _apart => min(18.0, 60.0 / max(1, _trees));

  /// Seconds after the tap when the last tree has had its water.
  static double watered(RecapDataEntity data) {
    final trees = max(1, data.treesPlanted.clamp(0, 5));
    return _pours + trees * min(1.5, 4.2 / trees) + 0.2;
  }

  /// The garden bed's left end as the watering screen opens.
  static const double _bedAt = 182;

  /// Where sapling [i] stands then.
  double _sapling(int i) => _bedAt + (i + 0.5) * _apart;

  /// The soil, at the back edge of the footpath.
  static double _soil(double height) =>
      RecapStage.feet(height) - RecapDimens.pathAboveFeet;

  double _treeWalk(double t) {
    var walked = 0.0;
    for (var i = 0; i < _trees; i++) {
      final far = i == 0 ? _sapling(0) - _toCan - (_x + _pourAt) : _apart;
      walked += far *
          _ease(t, _pours + i * _each, _pours + (i + 0.3) * _each);
    }
    return walked;
  }

  double _walked(double t, double away) => switch (beat) {
        RecapVillageBeat.team =>
          150 * _ease(t, 0, 1.6) + _teamOn * _ease(away, 0.3, 1.5),
        RecapVillageBeat.torch =>
          _toTorch * _ease(t, 0, 1) + _torchOn * _ease(away, 2, 3.3),
        RecapVillageBeat.can => _toCan * _ease(t, 0, 0.6) +
            _treeWalk(away) +
            _onward * _ease(away, watered(data), watered(data) + 1.6),
      };

  double _previous = 0;
  double _covered = 0;

  void advance(double time, double leaveAt, double dt, RecapKeys keys) {
    stage.world.advance(dt,
        sky: RecapSeason.dusk,
        falling: RecapSeason.openSky,
        targetSpeed: 0,
        ground: RecapLandSet.hood);
    stage.world.lit = switch (beat) {
      RecapVillageBeat.team => 0,
      RecapVillageBeat.torch =>
        _ease(time - leaveAt, _lights, _lights + _sweep),
      RecapVillageBeat.can => 1,
    };
    final covered = _walked(time, max(0.0, time - leaveAt));
    if (time >= _previous) stage.world.scroll += covered - _covered;
    _covered = covered;
    bool crossed(double at) => _previous < at && time >= at && at < leaveAt;
    switch (beat) {
      case RecapVillageBeat.team:
        for (var i = 0; i < _stars; i++) {
          if (crossed(_starAt(i))) keys.buzz();
        }
      case RecapVillageBeat.torch:
        if (crossed(_torchCard + RecapCard.grab)) keys.cue(RecapKey.o);
        if (crossed(_torchCard + RecapCard.lands)) keys.buzz();
        final away = time - leaveAt;
        if (away >= _lights && away - dt < _lights) keys.buzz();
      case RecapVillageBeat.can:
        if (crossed(_canCard + RecapCard.grab)) keys.cue(RecapKey.o);
        if (crossed(_canCard + RecapCard.lands)) keys.buzz();
        final away = time - leaveAt;
        for (var i = 0; i < _trees; i++) {
          final at = _pours + (i + 0.35) * _each;
          if (away >= at && away - dt < at) keys.cue(RecapKey.o);
        }
    }
    _previous = time;
  }

  void paint(Canvas canvas, double t, double height, double leaveAt,
      {required double breath}) {
    final away = max(0.0, t - leaveAt);
    final walked = _walked(t, away);
    stage.paint(canvas, height, ground: false);
    // The camera tilts up off the street into the night.
    final up = beat == RecapVillageBeat.can
        ? _ease(away, watered(data), watered(data) + 1.2)
        : 0.0;
    if (up > 0) RecapHillView.lookUp(canvas, stage, height, up);
    canvas.save();
    canvas.translate(0, up * height);
    stage.land(canvas, height);

    if (beat == RecapVillageBeat.team) {
      // The doorway he steps out of.
      final door = _x - RecapTunnel.offset - walked;
      if (door > -170) {
        RecapTunnel.back(canvas, stage, door, RecapStage.feet(height));
      }
      // The torch lies ahead, waiting.
      final off = _toTorch + _teamOn * (1 - _ease(away, 0.3, 1.5));
      _lying(canvas, height, _x + 50 + off);
    }
    if (beat == RecapVillageBeat.can) {
      _saplings(canvas, away, height, walked);
    }
    // The light behind what waits to be picked up.
    if (beat == RecapVillageBeat.torch) {
      recapFindRays(canvas, stage,
          s: t - _torchCard, lies: _torchLies(height, t), since: t);
    } else if (beat == RecapVillageBeat.can) {
      recapFindRays(canvas, stage,
          s: t - _canCard, lies: _canLies(height, t), since: t);
    }

    RecapTunnel.shaded(
        canvas,
        beat == RecapVillageBeat.team ? 1 - recapSpan(t, 0.1, 0.9) : 0,
        () => _torty(canvas, t, height, away, breath));
    switch (beat) {
      case RecapVillageBeat.team:
        _constellation(canvas, t, height, leaveAt);
      case RecapVillageBeat.torch:
        _torch(canvas, t, height, away);
        // The park and what waits in it come into view.
        final ahead = _torchOn * (1 - _ease(away, 2, 3.3));
        _saplings(canvas, 0, height, -ahead);
        if (away > 2) _canLying(canvas, height, _x + 56 + ahead);
      case RecapVillageBeat.can:
        _can(canvas, t, height, away);
    }
    canvas.restore();
    _words(canvas, t, height, leaveAt);
    _card?.paint(canvas, height,
        s: t - (beat == RecapVillageBeat.torch ? _torchCard : _canCard),
        exit: t - leaveAt,
        from: RecapPickup.hands(_x, RecapStage.feet(height)));
  }

  void _tree(Canvas canvas, double x, double foot, double tall) =>
      stage.vector(canvas, 'round_tree',
          Rect.fromLTWH(x - tall * 0.395, foot - tall, tall * 0.79, tall));

  /// Nothing comes nearer the words than this.
  double _floor(double height) => RecapStage.feet(height) - 236;

  /// Room over a group for what hangs above it.
  double get _over => switch (beat) {
        RecapVillageBeat.team => 112,
        RecapVillageBeat.torch => 0,
        RecapVillageBeat.can => 0,
      };

  double _textTop(RecapSkyGroup group, double height) => max(
      _over + 12,
      min(group.top(height, _floor(height)) + _over,
          _floor(height) - 24 - (group.bottom(height, _floor(height)) -
              group.top(height, _floor(height)))));

  void _words(Canvas canvas, double t, double height, double leaveAt) {
    for (final group in _groups) {
      group.paint(canvas, t, _textTop(group, height), t - leaveAt);
    }
  }

  /// A small turtle: head, feet, tail, shell, then the finer points.
  static const List<Offset> _turtle = [
    Offset(65, 0), Offset(112, 20), Offset(22, 76), Offset(18, 20), //
    Offset(108, 76), Offset(65, 92), Offset(96, 46), Offset(34, 46),
    Offset(50, 18), Offset(80, 18), Offset(52, 76), Offset(78, 76),
  ];

  void _constellation(Canvas canvas, double t, double height, double leaveAt) {
    final alpha = 1 - recapSpan(t - leaveAt, 0, RecapLayout.leave);
    if (alpha <= 0) return;
    final top = _textTop(_groups.last, height) - 108;
    final corner = Offset(RecapDimens.designWidth / 2 - 65, top);
    final points = [for (var i = 0; i < _stars; i++) corner + _turtle[i]];
    // Joined round the middle, once all are lit.
    final middle = corner + const Offset(65, 46);
    final ring = [...points]..sort((a, b) =>
        (a - middle).direction.compareTo((b - middle).direction));
    final drawn = _ease(t, _starAt(_stars - 1) + 0.1, _starAt(_stars - 1) + 0.7);
    if (drawn > 0) {
      final line = Paint()
        ..strokeWidth = 1
        ..color = RecapType.light.withValues(alpha: 0.55 * alpha);
      for (var i = 0; i < ring.length; i++) {
        final to = ring[(i + 1) % ring.length];
        canvas.drawLine(ring[i], Offset.lerp(ring[i], to, drawn)!, line);
      }
    }
    for (var i = 0; i < points.length; i++) {
      final lit = Curves.easeOutBack
          .transform(recapSpan(t, _starAt(i), _starAt(i) + 0.25));
      if (lit <= 0) continue;
      final r = (i == 0 ? 7.0 : 4.5) * lit;
      final at = points[i];
      canvas.drawCircle(
          at,
          r * 2.4,
          Paint()
            ..shader = ui.Gradient.radial(at, r * 2.4, [
              RecapType.accent.withValues(alpha: 0.5 * alpha),
              RecapType.accent.withValues(alpha: 0),
            ]));
      final star = Paint()
        ..color = RecapType.light.withValues(alpha: alpha);
      canvas.drawRect(
          Rect.fromCenter(center: at, width: r * 2, height: r * 0.6), star);
      canvas.drawRect(
          Rect.fromCenter(center: at, width: r * 0.6, height: r * 2), star);
      canvas.drawRect(
          Rect.fromCenter(center: at, width: r, height: r), star);
    }
  }

  static const double _handSide = 60;

  /// From the burning art's middle to the heart of its flame.
  static const double _flame = 0.25;

  /// The burning torch on the path.
  void _lying(Canvas canvas, double height, double x) {
    final at = Offset(x, RecapStage.feet(height) - 26);
    _item(canvas, RecapItem.torch, at, _handSide, 1);
  }

  Offset _torchLies(double height, double t) => Offset(
      _x + 50 + _toTorch * (1 - _ease(t, 0, 1)),
      RecapStage.feet(height) - 26);

  /// Picked off the path and sent to its card; after the tap, raised high in
  /// the fist of the torch pose.
  void _torch(Canvas canvas, double t, double height, double away) {
    final feet = RecapStage.feet(height);
    final head = RecapStage.headTop(height);
    if (away <= 0) {
      recapFindItem(canvas, stage, RecapItem.torch,
          s: t - _torchCard,
          lies: _torchLies(height, t),
          hands: RecapPickup.hands(_x, feet));
      return;
    }
    if (away < 0.4 || away >= 2.3) return;
    var at = Offset.lerp(Offset(_x, feet - 36), Offset(_x - 40, head + 16),
        _ease(away, _lifts, _lights))!;
    var side = _handSide;
    final gone = Curves.easeInCubic.transform(recapSpan(away, 1.8, 2.3));
    at = Offset.lerp(
        at, Offset(_x - 12, head + RecapDimens.shellDepth), gone)!;
    side += (20 - side) * gone;
    final flame = at - Offset(0, side * _flame);
    canvas.drawCircle(
        flame,
        30,
        Paint()
          ..shader = ui.Gradient.radial(flame, 30, [
            RecapColors.torchAmber.withValues(alpha: 0.5),
            RecapColors.torchAmber.withValues(alpha: 0),
          ]));
    _item(canvas, RecapItem.torch, at, side, 1);
  }

  /// One planter with a sapling for each tree, each growing where the water
  /// fell.
  void _saplings(Canvas canvas, double t, double height, double walked) {
    final soil = _soil(height);
    final left = _bedAt - walked, wide = _apart * _trees;
    if (_trees == 0 || left > _w || left + wide < -60) return;
    final paint = Paint()..isAntiAlias = false;
    void block(double x, double y, double w, double h, Color colour) =>
        canvas.drawRect(
            Rect.fromLTWH(x.roundToDouble(), y, w, h), paint..color = colour);
    // One small patch of soil on the ground as it is.
    block(left - 2, soil - 2, wide + 4, 4, const Color(0xFF52343C));
    block(left - 8, soil + 2, wide + 16, 6, const Color(0xFF3A2430));
    for (var x = 2.0; x < wide - 2; x += 10) {
      block(left + x, soil + 2, 4, 2, const Color(0xFF52343C));
    }
    for (var i = 0; i < _trees; i++) {
      final x = _sapling(i) - walked;
      final from = _pours + (i + 0.35) * _each + 0.2;
      final grown = beat == RecapVillageBeat.can
          ? Curves.easeOutCubic.transform(recapSpan(t, from, from + 0.8))
          : 0.0;
      if (grown > 0) {
        final full = i.isEven ? 112.0 : 96.0;
        _tree(canvas, x, soil + 4, 24 + (full - 24) * grown);
        continue;
      }
      block(x - 2, soil - 18, 4, 20, const Color(0xFF4E8A34));
      block(x - 10, soil - 20, 8, 6, const Color(0xFF8FD05A));
      block(x + 2, soil - 24, 8, 6, const Color(0xFF8FD05A));
    }
  }

  static const double _canSide = 60;

  void _canLying(Canvas canvas, double height, double x) => _item(
      canvas,
      RecapItem.wateringCan,
      Offset(x, RecapStage.feet(height) - 22),
      _canSide,
      1);

  Offset _canLies(double height, double t) => Offset(
      _x + 56 - _toCan * _ease(t, 0, 0.6), RecapStage.feet(height) - 22);

  /// Found on the grass and sent to its card; after the tap, the same can is
  /// tipped over each sapling.
  void _can(Canvas canvas, double t, double height, double away) {
    final feet = RecapStage.feet(height);
    if (away <= 0) {
      recapFindItem(canvas, stage, RecapItem.wateringCan,
          s: t - _canCard,
          lies: _canLies(height, t),
          hands: RecapPickup.hands(_x, feet));
      return;
    }
    final end = watered(data);
    if (away < 0.35 || away >= end + 0.6) return;
    var at = Offset(_x + 8, feet - 36);
    var side = _canSide;
    var tilt = 0.0, pour = 0.0;
    var sapling = 0;
    for (var i = 0; i < _trees; i++) {
      final from = _pours + (i + 0.3) * _each, to = _pours + (i + 0.85) * _each;
      if (away < from || away > to + 0.15) continue;
      sapling = i;
      tilt = 0.55 *
          (_ease(away, from, from + 0.15) - _ease(away, to, to + 0.15));
      pour = _ease(away, from + 0.1, from + 0.2) *
          (1 - _ease(away, to - 0.1, to));
    }
    final gone = Curves.easeInCubic.transform(recapSpan(away, end, end + 0.6));
    at = Offset.lerp(at,
        Offset(_x - 12, RecapStage.headTop(height) + RecapDimens.shellDepth),
        gone)!;
    side += (20 - side) * gone;
    canvas.save();
    canvas.translate(at.dx, at.dy);
    canvas.rotate(tilt);
    _item(canvas, RecapItem.wateringCan, Offset.zero, side, 1);
    canvas.restore();

    if (pour <= 0) return;
    final rose = at +
        Offset(side * (0.33 * cos(tilt) + 0.22 * sin(tilt)),
            side * (0.33 * sin(tilt) - 0.22 * cos(tilt)));
    // It falls on the soil by its sapling and nowhere else.
    final onto =
        Offset(_sapling(sapling) - _walked(t, away), _soil(height));
    for (var i = 0; i < 30; i++) {
      final p = (t * 1.8 + i / 30) % 1;
      final spread = ((i * 7) % 11 - 5) * 1.2 * p;
      final drop = Offset(ui.lerpDouble(rose.dx, onto.dx, p)! + spread,
          rose.dy + (onto.dy - rose.dy) * p * p);
      canvas.drawOval(
          Rect.fromCenter(center: drop, width: 3.5, height: 5.5),
          Paint()
            ..color = const Color(0xFF9FD8FF).withValues(alpha: 0.9 * pour));
    }
  }

  void _item(Canvas canvas, RecapItem item, Offset centre, double side,
          double alpha) =>
      stage.item(canvas, item, centre, side, alpha);

  void _torty(
      Canvas canvas, double t, double height, double away, double breath) {
    final feet = RecapStage.feet(height);
    RecapPose step(double time) => RecapPose
        .values[RecapPose.walk0.index + (time * 14).floor() % 8];
    final stand =
        stage.world.clock % RecapTimings.blinkEvery < RecapTimings.blink
            ? RecapPose.blink
            : RecapPose.happy;
    var pose = stand;
    var lean = 0.0, size = 1.0;
    // On to what comes next, in step with the ground.
    final on = switch (beat) {
      RecapVillageBeat.team => away > 0.3 && away < 1.5,
      RecapVillageBeat.torch => away > 2 && away < 3.3,
      RecapVillageBeat.can => away > watered(data),
    };
    // Picking a card's item up: seconds since it began.
    double picked(double card) => t - card - RecapCard.grab;
    double bend(double g) =>
        sin(pi * recapSpan(g, -0.2, 0.25)).clamp(0.0, 1.0);
    bool holding(double g) => g >= 0 && g < RecapCard.takes - RecapCard.grab + 0.15;
    switch (beat) {
      case RecapVillageBeat.team:
        size = 0.85 + 0.15 * recapSpan(t, 0.1, 0.9);
        if (t < 1.6) {
          pose = step(t);
        } else if (t >= 3.5 && away <= 0) {
          // Looking up at it.
          pose = RecapPose.starstruck;
          lean = -0.08 * _ease(t, 3.5, 3.9);
        }
      case RecapVillageBeat.torch:
        final g = picked(_torchCard);
        if (t < 1) {
          pose = step(t);
        } else if (holding(g)) {
          pose = RecapPose.hold;
        } else if (away >= _lifts && away < 2) {
          pose = RecapPose.torchUp;
        } else if (away > 0.4 && away < _lifts) {
          pose = RecapPose.hold;
        }
        lean = 0.2 * bend(g) -
            0.12 * sin(pi * recapSpan(away, _lifts - 0.2, _lifts + 0.2));
      case RecapVillageBeat.can:
        final g = picked(_canCard);
        final walking = away > _pours - 0.05 &&
            [
              for (var i = 0; i < _trees; i++) i
            ].any((i) =>
                away >= _pours + i * _each &&
                away < _pours + (i + 0.3) * _each);
        if (t < 0.6 || walking) {
          pose = step(walking ? away : t);
        } else if (holding(g) || (away > 0.35 && away < watered(data))) {
          pose = RecapPose.hold;
        }
        lean = 0.2 * bend(g);
    }
    if (on) {
      // Ends on the next screen's first frame.
      final end = beat.tailFor(data) + RecapTimings.textLeave;
      pose = RecapPose.values[
          RecapPose.walk0.index + ((away - end) * 10).floor() % 8];
    }
    canvas.save();
    canvas.translate(_x, feet);
    canvas.rotate(lean);
    canvas.scale(size);
    canvas.translate(-_x, -feet);
    stage.torty(canvas, height, pose, lift: away > 0 ? 0 : breath);
    canvas.restore();
  }

  void dispose() {
    for (final group in _groups) {
      group.dispose();
    }
    _card?.dispose();
  }
}
