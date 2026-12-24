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
import 'package:koshiqa/recap/presentation/scenes/recap_hill_view.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_sky_group.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_tunnel.dart';
import 'package:koshiqa/recap/presentation/world/recap_world.dart';

/// Community: one screen to a tap, resting at [rest].
enum RecapVillageBeat {
  /// Its tail walks him on to where the torches stand.
  team(7, tail: 1.6),

  /// Its tail walks him on to where the park begins.
  torch(6.6, tail: 1.8),

  /// The watering can, kept under the seed's name. Its tail walks him to the
  /// foot of the next chapter's hill.
  seed(8.4, tail: 1.4);

  const RecapVillageBeat(this.rest, {this.tail = 0.6});
  final double rest;

  /// How long it goes on after the tap.
  final double tail;
}

/// One walk along the street at dusk: the stars, the torches, then the park.
/// Each screen ends on the first frame of the next.
class RecapVillageView {
  RecapVillageView(this.beat, this.data, this.stage, double textScale) {
    final type = RecapType.of(4);
    final lead = type.bodyAt(RecapLayout.support).copyWith(
        color: RecapType.light);
    final hero = type.subAt(RecapLayout.statement).copyWith(
        color: RecapType.accent);
    final number = type.displayAt(RecapLayout.number).copyWith(
        color: RecapType.accent);
    _groups = [
      for (final rows in switch (beat) {
        RecapVillageBeat.team => [
            [
              RecapSkyRow([(RecapStrings.started, lead)], at: 0.4),
              RecapSkyRow([(RecapStrings.alone, hero)], at: 1.1),
            ],
            [
              RecapSkyRow(
                  [
                    (
                      '${RecapStrings.hadTeam} ${RecapStrings.teamOf.trim()}',
                      lead
                    )
                  ],
                  at: 3.1),
              RecapSkyRow([('${data.teamSize}', number)], at: 3.3),
            ],
          ],
        RecapVillageBeat.torch => [
            [
              RecapSkyRow([(RecapStrings.broughtIn, lead)], at: 4.2),
              RecapSkyRow([
                ('${data.referrals}', number),
                (
                  ' ${data.referrals == 1 ? RecapStrings.person : RecapStrings.people}',
                  hero
                ),
              ], at: 4.45, middle: true),
              RecapSkyRow([(RecapStrings.walkingToday, lead)],
                  at: 4.9, gap: RecapLayout.punch),
            ],
          ],
        RecapVillageBeat.seed => [
            [
              RecapSkyRow([(RecapStrings.youPlanted, lead)], at: 6),
              RecapSkyRow([('${data.treesPlanted}', number)], at: 6.2),
              RecapSkyRow([
                (
                  data.treesPlanted == 1
                      ? RecapStrings.tree
                      : RecapStrings.treesWord,
                  hero
                ),
              ], at: 6.3),
              RecapSkyRow([(RecapStrings.bigShade, lead)],
                  at: 6.8, gap: RecapLayout.punch),
            ],
          ],
      })
        RecapSkyGroup(rows, textScale),
    ];
    label = [for (final group in _groups) group.label].join(' ');
  }

  final RecapVillageBeat beat;
  final RecapDataEntity data;
  final RecapStage stage;
  late final List<RecapSkyGroup> _groups;
  late final String label;

  static const double _x = RecapDimens.tortyX;

  /// The stars: one each, from two to twelve.
  int get _stars => data.teamSize.clamp(2, 12);
  int get _torches => data.referrals.clamp(0, 5);
  int get _trees => data.treesPlanted.clamp(0, 5);

  static double _starAt(int i) => i == 0 ? 1.4 : 3.4 + (i - 1) * 0.07;

  static double _ease(double t, double from, double to) =>
      Curves.easeInOut.transform(recapSpan(t, from, to));

  static const double _w = RecapDimens.designWidth;

  /// How far each screen's after-walk goes, and the one before the tap.
  static const double _teamOn = 170, _torchOn = 220, _onward = 140;
  static const double _toTorch = 60, _toCan = 20;

  /// Where the saplings are watered from, past him.
  static const double _pourAt = 78;

  /// The pouring starts at [_pours] and takes [_each] a sapling.
  static const double _pours = 1.8;
  double get _each => min(1.9, 4.2 / max(1, _trees));
  double get _apart => min(60.0, 220.0 / max(1, _trees));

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
          _toTorch * _ease(t, 0, 1) + _torchOn * _ease(away, 0.6, 1.9),
        RecapVillageBeat.seed => _toCan * _ease(t, 0, 0.6) +
            _treeWalk(t) +
            _onward * _ease(away, 0, 1.6),
      };

  double _previous = 0;
  double _covered = 0;

  void advance(double time, double leaveAt, double dt, RecapKeys keys) {
    stage.world.advance(dt,
        sky: RecapSeason.dusk,
        falling: RecapSeason.openSky,
        targetSpeed: 0,
        ground: RecapLandSet.hood);
    stage.world.windows = 0;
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
        if (crossed(1.6)) keys.cue(RecapKey.o);
        for (var i = 0; i < _torches; i++) {
          if (crossed(_touched(i))) keys.buzz();
        }
      case RecapVillageBeat.seed:
        if (crossed(1.1)) keys.cue(RecapKey.o);
        for (var i = 0; i < _trees; i++) {
          if (crossed(_pours + (i + 0.35) * _each)) keys.cue(RecapKey.o);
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
    final up = beat == RecapVillageBeat.seed ? _ease(away, 0.25, 1.45) : 0.0;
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
      // The torches stand ahead, waiting.
      final off = _toTorch + _teamOn * (1 - _ease(away, 0.3, 1.5));
      _holders(canvas, height, off, 0);
      _lying(canvas, height, _x + 50 + off);
    }
    if (beat == RecapVillageBeat.seed) {
      // Left behind from the torches.
      _holders(canvas, height, -_torchOn - walked, _torches);
      _saplings(canvas, t, height, walked);
    }

    RecapTunnel.shaded(
        canvas,
        beat == RecapVillageBeat.team ? 1 - recapSpan(t, 0.1, 0.9) : 0,
        () => _torty(canvas, t, height, away, breath));
    switch (beat) {
      case RecapVillageBeat.team:
        _constellation(canvas, t, height, leaveAt);
      case RecapVillageBeat.torch:
        final off = _toTorch * (1 - _ease(t, 0, 1)) -
            _torchOn * _ease(away, 0.6, 1.9);
        var lit = 0;
        while (lit < _torches && t >= _touched(lit)) {
          lit++;
        }
        _holders(canvas, height, off, lit);
        _torch(canvas, t, height, away, off);
        // The park and what waits in it come into view.
        final ahead = _torchOn * (1 - _ease(away, 0.6, 1.9));
        _saplings(canvas, 0, height, -ahead);
        if (away > 0) _canLying(canvas, height, _x + 56 + ahead);
      case RecapVillageBeat.seed:
        _can(canvas, t, height, away);
    }
    canvas.restore();
    _words(canvas, t, height, leaveAt);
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
        RecapVillageBeat.seed => 0,
      };

  double _textTop(RecapSkyGroup group, double height) => max(
      _over + 12,
      min(group.top(height, _floor(height)) + _over,
          _floor(height) - 24 - (group.bottom(height, _floor(height)) -
              group.top(height, _floor(height)))));

  void _words(Canvas canvas, double t, double height, double leaveAt) {
    // Both team groups hang from the same place under the stars.
    final top = _textTop(_groups.last, height);
    for (var i = 0; i < _groups.length; i++) {
      final first = beat == RecapVillageBeat.team && i == 0;
      final until = first ? min(2.8, leaveAt) : leaveAt;
      _groups[i].paint(canvas, t, top, t - until);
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

  /// Where holder [i]'s torch tip is once he has reached his place.
  Offset _tip(int i, double height) => Offset(
      _torches == 1 ? 220 : 180 + i * 96 / (_torches - 1),
      RecapStage.feet(height) - 46);

  static const double _holderSide = 44, _handSide = 56;

  /// From the burning art's middle to the heart of its flame.
  static const double _flame = 0.176;

  /// A torch with its flame cut off, or burning, in a small stand.
  void _holders(Canvas canvas, double height, double off, int lit) {
    final feet = RecapStage.feet(height);
    final image = stage.art.items[RecapItem.torch]!;
    for (var i = 0; i < _torches; i++) {
      final tip = _tip(i, height) + Offset(off, 0);
      if (tip.dx < -40 || tip.dx > _w + 40) continue;
      const side = _holderSide;
      final centre = tip + const Offset(0, side * 0.04);
      final box =
          Rect.fromCenter(center: centre, width: side, height: side);
      if (i < lit) {
        final flame = centre - const Offset(0, side * _flame);
        canvas.drawCircle(
            flame,
            28,
            Paint()
              ..shader = ui.Gradient.radial(flame, 28, [
                RecapColors.torchAmber.withValues(alpha: 0.55),
                RecapColors.torchAmber.withValues(alpha: 0),
              ]));
        _item(canvas, RecapItem.torch, centre, side, 1);
      } else {
        const cut = 600 / 1296;
        canvas.drawImageRect(
            image,
            Rect.fromLTRB(0, image.height * cut, image.width.toDouble(),
                image.height.toDouble()),
            Rect.fromLTRB(box.left, box.top + side * cut, box.right, box.bottom),
            Paint()
              ..filterQuality = FilterQuality.none
              ..isAntiAlias = false);
        // The dark, unlit tip.
        canvas.drawRect(Rect.fromLTWH(tip.dx - 9, tip.dy - 6, 18, 7),
            Paint()..color = const Color(0xFF2B1A12));
      }
      final stand = Paint()..color = const Color(0xFF4A3A52);
      final low = centre.dy + side * 0.3;
      canvas.drawRect(Rect.fromLTRB(tip.dx - 3, low, tip.dx + 3, feet), stand);
      canvas.drawRect(
          Rect.fromLTRB(tip.dx - 9, low, tip.dx + 9, low + 5), stand);
      canvas.drawRect(
          Rect.fromLTRB(tip.dx - 11, feet - 5, tip.dx + 11, feet), stand);
    }
  }

  /// The burning torch on the path.
  void _lying(Canvas canvas, double height, double x) {
    final at = Offset(x, RecapStage.feet(height) - 26);
    _item(canvas, RecapItem.torch, at, _handSide, 1);
  }

  Offset _hand(double height) =>
      Offset(_x + 34, RecapStage.headTop(height) + 44);

  /// The toss: off at [_thrown], round every torch and home at [_caught].
  static const double _thrown = 2.3, _caught = 3.9;

  /// The flight's way points: up and over, down onto each tip, a small hop
  /// between, then high and round back to his hand.
  List<Offset> _route(double height) {
    final hand = _hand(height);
    const low = Offset(0, _holderSide * 0.04 + 2);
    final drop = low + const Offset(0, _handSide * _flame);
    return [
      hand,
      hand + const Offset(30, -70),
      for (var i = 0; i < _torches; i++) ...[
        _tip(i, height) + drop - const Offset(0, _holderSide * _flame),
        if (i + 1 < _torches)
          (_tip(i, height) + _tip(i + 1, height)) / 2 - const Offset(0, 40),
      ],
      Offset(_tip(max(0, _torches - 1), height).dx + 14, hand.dy - 70),
      Offset((hand.dx + 190) / 2, hand.dy - 100),
      hand,
    ];
  }

  /// When the flame touches torch [i].
  double _touched(int i) =>
      _thrown + (_caught - _thrown) * (2 + i * 2) / (2 * _torches + 3);

  /// A smooth curve through [points], [p] of the way, a leg to each.
  static Offset _along(List<Offset> points, double p) {
    final legs = points.length - 1;
    final at = (p * legs).clamp(0.0, legs - 0.0001);
    final i = at.floor();
    final u = at - i;
    final a = points[max(0, i - 1)], b = points[i], c = points[i + 1];
    final d = points[min(legs, i + 2)];
    return (b * 2 +
            (c - a) * u +
            (a * 2 - b * 5 + c * 4 - d) * (u * u) +
            (b * 3 - a - c * 3 + d) * (u * u * u)) *
        0.5;
  }

  /// Picked off the path, tossed round the others, caught, then into his
  /// shell.
  void _torch(Canvas canvas, double t, double height, double away, double off) {
    final feet = RecapStage.feet(height);
    final head = RecapStage.headTop(height);
    if (away >= 0.6) return;
    final lying =
        Offset(_x + 50 + _toTorch * (1 - _ease(t, 0, 1)), feet - 26);
    var at = Offset.lerp(lying, _hand(height), _ease(t, 1.6, 2.1))!;
    var side = _handSide, turn = 0.0;
    if (t > _thrown && t < _caught && _torches > 0) {
      final p = (t - _thrown) / (_caught - _thrown);
      at = _along(_route(height), p);
      turn = 0.25 * sin(p * 2 * pi);
    }
    if (away > 0) {
      final p = Curves.easeInCubic.transform(recapSpan(away, 0, 0.6));
      at = Offset.lerp(
          at, Offset(_x - 12, head + RecapDimens.shellDepth), p)!;
      side += (20 - side) * p;
    }
    final flame = at - Offset(0, side * _flame);
    canvas.drawCircle(
        flame,
        30,
        Paint()
          ..shader = ui.Gradient.radial(flame, 30, [
            RecapColors.torchAmber.withValues(alpha: 0.5),
            RecapColors.torchAmber.withValues(alpha: 0),
          ]));
    canvas.save();
    canvas.translate(at.dx, at.dy);
    canvas.rotate(turn);
    _item(canvas, RecapItem.torch, Offset.zero, side, 1);
    canvas.restore();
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
    // Dark soil, then the stone border in front of it.
    block(left, soil - 4, wide, 10, const Color(0xFF3A2430));
    for (var x = 6.0; x < wide - 6; x += 14) {
      block(left + x, soil - 2, 4, 4, const Color(0xFF52343C));
    }
    for (var x = 0.0; x < wide; x += 16) {
      final w = min(14.0, wide - x);
      block(left + x, soil + 6, w, 8, const Color(0xFF6E5F80));
      block(left + x, soil + 6, w, 2, const Color(0xFF9A8AAC));
      block(left + x, soil + 12, w, 2, const Color(0xFF4A3F5C));
    }
    for (final end in [left - 6, left + wide]) {
      block(end, soil - 6, 6, 20, const Color(0xFF6E5F80));
      block(end, soil - 6, 6, 2, const Color(0xFF9A8AAC));
    }
    for (var i = 0; i < _trees; i++) {
      final x = _sapling(i) - walked;
      final from = _pours + (i + 0.35) * _each + 0.2;
      final grown = beat == RecapVillageBeat.seed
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

  static const double _canSide = 56;

  void _canLying(Canvas canvas, double height, double x) => _item(
      canvas,
      RecapItem.seed,
      Offset(x, RecapStage.feet(height) - 22),
      _canSide,
      1);

  /// Found on the grass, held at his chest, tipped over each sapling.
  void _can(Canvas canvas, double t, double height, double away) {
    if (away >= 0.6) return;
    final feet = RecapStage.feet(height);
    final lying =
        Offset(_x + 56 - _toCan * _ease(t, 0, 0.6), feet - 22);
    final held = Offset(_x + 30, feet - 52);
    var at = Offset.lerp(lying, held, _ease(t, 1, 1.6))!;
    var side = _canSide;
    var tilt = 0.0, pour = 0.0;
    var sapling = 0;
    for (var i = 0; i < _trees; i++) {
      final from = _pours + (i + 0.3) * _each, to = _pours + (i + 0.85) * _each;
      if (t < from || t > to + 0.15) continue;
      sapling = i;
      tilt = 0.55 * (_ease(t, from, from + 0.15) - _ease(t, to, to + 0.15));
      pour = _ease(t, from + 0.1, from + 0.2) * (1 - _ease(t, to - 0.1, to));
    }
    final gone = Curves.easeInCubic.transform(recapSpan(away, 0, 0.6));
    at = Offset.lerp(at,
        Offset(_x - 12, RecapStage.headTop(height) + RecapDimens.shellDepth),
        gone)!;
    side += (20 - side) * gone;
    canvas.save();
    canvas.translate(at.dx, at.dy);
    canvas.rotate(tilt);
    _item(canvas, RecapItem.seed, Offset.zero, side, 1);
    canvas.restore();

    if (pour <= 0) return;
    final rose = at +
        Offset(side * (0.34 * cos(tilt) + 0.1 * sin(tilt)),
            side * (0.34 * sin(tilt) - 0.1 * cos(tilt)));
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
      stage.image(canvas, stage.art.items[item]!,
          Rect.fromCenter(center: centre, width: side, height: side), alpha);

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
      RecapVillageBeat.torch => away > 0.6 && away < 1.9,
      RecapVillageBeat.seed => away > 0.05,
    };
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
        if (t < 1) {
          pose = step(t);
        } else if (t < 1.4) {
          pose = RecapPose.curious;
        } else if (t >= _thrown && t < _caught) {
          pose = RecapPose.starstruck;
        } else if (t >= _caught && t < 5) {
          pose = RecapPose.proud;
        }
        // Down to take it, then a heave as it goes.
        lean = 0.2 * sin(pi * recapSpan(t, 1.3, 1.9)) -
            0.12 * sin(pi * recapSpan(t, _thrown - 0.2, _thrown + 0.2));
      case RecapVillageBeat.seed:
        final walking = t < 0.6 ||
            [
              for (var i = 0; i < _trees; i++) i
            ].any((i) =>
                t >= _pours + i * _each && t < _pours + (i + 0.3) * _each);
        if (walking) pose = step(t);
        lean = 0.2 * sin(pi * recapSpan(t, 0.7, 1.3));
    }
    if (on) {
      // Ends on the next screen's first frame.
      final end = beat.tail + RecapTimings.textLeave;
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
  }
}
