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
  team(7),
  torch(6.4),

  /// The watering can, kept under the seed's name. Its tail walks him to the
  /// foot of the next chapter's hill.
  seed(8.4, tail: 2.6);

  const RecapVillageBeat(this.rest, {this.tail = 0.6});
  final double rest;

  /// How long it goes on after the tap.
  final double tail;
}

/// The neighbourhood street at dusk: the stars, the torches and the trees.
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
              RecapSkyRow([(RecapStrings.hadTeam, lead)], at: 3.1),
              RecapSkyRow([
                (RecapStrings.teamOf, hero),
                ('${data.teamSize}', number),
                ('.', hero),
              ], at: 3.3),
            ],
          ],
        RecapVillageBeat.torch => [
            [
              RecapSkyRow([(RecapStrings.broughtIn, lead)], at: 4.7),
              RecapSkyRow([
                ('${data.referrals}', number),
                (
                  ' ${data.referrals == 1 ? RecapStrings.person : RecapStrings.people}',
                  hero
                ),
              ], at: 4.95),
              RecapSkyRow([(RecapStrings.walkingToday, lead)],
                  at: 5.4, gap: RecapLayout.punch),
            ],
          ],
        RecapVillageBeat.seed => [
            [
              RecapSkyRow([(RecapStrings.youPlanted, lead)], at: 6),
              RecapSkyRow([
                ('${data.treesPlanted}', number),
                (
                  ' ${data.treesPlanted == 1 ? RecapStrings.tree : RecapStrings.treesWord}',
                  hero
                ),
              ], at: 6.2),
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
  static double _sparkAt(int i) => 4.2 + i * 0.1;

  static double _ease(double t, double from, double to) =>
      Curves.easeInOut.transform(recapSpan(t, from, to));

  /// Up to an item: it scrolls in, he stops, then walks over.
  static double _approach(double t) =>
      80 * recapSpan(t, 0, 0.9) + 167 * _ease(t, 1.2, 2.4);

  double _walked(double t, double away) => switch (beat) {
        RecapVillageBeat.team => 150 * _ease(t, 0, 1.6),
        RecapVillageBeat.torch => _approach(t),
        RecapVillageBeat.seed =>
          _approach(t) + 90 * _ease(t, 4.4, 6.4) + 260 * _ease(away, 0.4, 2.6),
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
        if (crossed(3.4)) keys.cue(RecapKey.o);
        for (var i = 0; i < _torches; i++) {
          if (crossed(_sparkAt(i) + 0.35)) keys.buzz();
        }
      case RecapVillageBeat.seed:
        if (crossed(3) || crossed(4)) keys.cue(RecapKey.o);
    }
    _previous = time;
  }

  void paint(Canvas canvas, double t, double height, double leaveAt,
      {required double breath}) {
    final away = max(0.0, t - leaveAt);
    // How far the street has given way to the hill's foot.
    final out = beat == RecapVillageBeat.seed ? _ease(away, 0.8, 2.5) : 0.0;
    stage.paint(canvas, height, ground: false);
    if (out > 0) RecapHillView.dusk(canvas, height, out);
    if (out < 1) {
      canvas.saveLayer(
          null,
          Paint()
            ..color = RecapColors.opaque.withValues(
                alpha: 1 - _ease(away, 1.2, 2.4)));
      stage.land(canvas, height);
      if (beat == RecapVillageBeat.seed) _grown(canvas, t, height, away);
      canvas.restore();
    }
    if (out > 0) {
      RecapHillView.foot(
          canvas, height, (1 - out) * RecapDimens.designWidth);
    }

    if (beat == RecapVillageBeat.team) {
      // The doorway he steps out of.
      final door = _x - RecapTunnel.offset - _walked(t, away);
      if (door > -170) {
        RecapTunnel.back(canvas, stage, door, RecapStage.feet(height));
      }
    }

    RecapTunnel.shaded(
        canvas,
        beat == RecapVillageBeat.team ? 1 - recapSpan(t, 0.1, 0.9) : 0,
        () => _torty(canvas, t, height, away, breath));
    switch (beat) {
      case RecapVillageBeat.team:
        _constellation(canvas, t, height, leaveAt);
      case RecapVillageBeat.torch:
        _torch(canvas, t, height, leaveAt);
        _sparks(canvas, t, height, leaveAt);
      case RecapVillageBeat.seed:
        _can(canvas, t, height, away);
    }
    _words(canvas, t, height, leaveAt);
  }

  /// Nothing comes nearer the words than this.
  double _floor(double height) => RecapStage.feet(height) - 236;

  /// Room over a group for what hangs above it.
  double get _over => switch (beat) {
        RecapVillageBeat.team => 112,
        RecapVillageBeat.torch => 60,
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

  /// Three sparks off his flame, each lighting a torch over the words.
  void _sparks(Canvas canvas, double t, double height, double leaveAt) {
    final alpha = 1 - recapSpan(t - leaveAt, 0, RecapLayout.leave);
    if (alpha <= 0) return;
    final row = _textTop(_groups.last, height) - 32;
    final flame = Offset(_x + 42, RecapStage.headTop(height) - 16);
    for (var i = 0; i < _torches; i++) {
      final to = Offset(
          RecapDimens.designWidth / 2 + (i - (_torches - 1) / 2) * 58, row);
      final p = recapSpan(t, _sparkAt(i), _sparkAt(i) + 0.35);
      if (p <= 0) continue;
      if (p < 1) {
        final bend = Offset((flame.dx + to.dx) / 2 + 60, to.dy - 10);
        final at = Offset.lerp(Offset.lerp(flame, bend, p),
            Offset.lerp(bend, to, p), p)!;
        canvas.drawRect(Rect.fromCenter(center: at, width: 6, height: 6),
            Paint()..color = RecapColors.torchAmber);
        continue;
      }
      final lit = recapSpan(t, _sparkAt(i) + 0.35, _sparkAt(i) + 0.6);
      final glow = to - const Offset(0, 8);
      canvas.drawCircle(
          glow,
          28,
          Paint()
            ..shader = ui.Gradient.radial(glow, 28, [
              RecapColors.torchAmber.withValues(alpha: 0.5 * lit * alpha),
              RecapColors.torchAmber.withValues(alpha: 0),
            ]));
      _item(canvas, RecapItem.torch, to, 34 + 10 * lit, alpha);
    }
  }

  /// One round tree for each he planted, between the buildings.
  void _grown(Canvas canvas, double t, double height, double away) {
    final feet = RecapStage.feet(height);
    const places = [258.0, 326.0, 196.0, 40.0, 140.0];
    final moved = 0.3 * (_walked(t, away) - _approach(t));
    for (var i = 0; i < _trees; i++) {
      final from = 4.6 + i * 0.45;
      final grown = Curves.easeOutCubic.transform(recapSpan(t, from, from + 0.8));
      if (grown <= 0) continue;
      final x = places[i] + 27 - moved;
      final tall = (i.isEven ? 124.0 : 104.0) * grown;
      stage.vector(canvas, 'round_tree',
          Rect.fromLTWH(x - tall * 0.395, feet - 22 - tall, tall * 0.79, tall));
      // A few leaves shaken loose.
      final fall = recapSpan(t, from + 0.5, from + 2);
      if (fall <= 0 || fall >= 1) continue;
      for (var leaf = 0; leaf < 4; leaf++) {
        canvas.drawRect(
            Rect.fromLTWH(
                x - 30 + leaf * 18 + sin(t * 4 + leaf) * 5,
                feet - 22 - tall * 0.6 + fall * (60 + leaf * 7),
                5,
                4),
            Paint()
              ..color = const Color(0xFF6FBF4A).withValues(alpha: 1 - fall));
      }
    }
  }

  /// Found on the path, held out in both hands, then poured.
  void _can(Canvas canvas, double t, double height, double away) {
    if (away >= 0.6) return;
    final feet = RecapStage.feet(height);
    const side = 84.0;
    final lying = Offset(_x + 104 + 247 - _approach(t), feet - 30);
    final held = Offset(_x + 104, feet - 54);
    final up = _ease(t, 3, 3.8);
    var at = Offset.lerp(lying, held, up)!;
    var size = 64 + (side - 64) * up;
    final tilt = 0.5 * (_ease(t, 4, 4.4) - _ease(t, 6.6, 7));
    final gone = Curves.easeInCubic.transform(recapSpan(away, 0, 0.6));
    at = Offset.lerp(at,
        Offset(_x - 12, RecapStage.headTop(height) + RecapDimens.shellDepth), gone)!;
    size += (20 - size) * gone;

    // Grass where the water will fall, fixed to the ground.
    final green = Paint()..color = const Color(0xFF6FBF4A);
    final shift = _walked(t, away) - _approach(2.4);
    for (var i = 0; i < 16; i++) {
      final x = _x + 140 + i * 11 - shift;
      final tall = 6.0 + (i * 5) % 7;
      canvas.drawRect(Rect.fromLTWH(x, feet - tall + 2, 2, tall), green);
      canvas.drawRect(Rect.fromLTWH(x + 3, feet - tall * 0.6, 2, tall * 0.6), green);
    }

    final arms = recapSpan(t, 3, 3.4) * (1 - recapSpan(away, 0, 0.2));
    void arm(double from, double down) {
      if (arms <= 0) return;
      final a = Offset(_x + from, feet - 52 + down);
      final b = Offset.lerp(a, at + Offset(-size * 0.36, down), arms)!;
      for (final (width, colour) in const [
        (13.0, Color(0xFF2A3214)),
        (9.0, Color(0xFFB0D63C)),
      ]) {
        canvas.drawLine(
            a,
            b,
            Paint()
              ..strokeWidth = width
              ..strokeCap = StrokeCap.round
              ..color = colour);
      }
    }

    arm(30, -10);
    canvas.save();
    canvas.translate(at.dx, at.dy);
    canvas.rotate(tilt);
    _item(canvas, RecapItem.seed, Offset.zero, size, 1);
    canvas.restore();
    arm(20, 8);

    // A wide, soft shower off the rose.
    final pour = _ease(t, 4.3, 4.6) * (1 - _ease(t, 6.4, 6.8));
    if (pour <= 0) return;
    final rose = at +
        Offset(size * (0.34 * cos(tilt) + 0.1 * sin(tilt)),
            size * (0.34 * sin(tilt) - 0.1 * cos(tilt)));
    for (var i = 0; i < 46; i++) {
      final p = (t * 1.4 + i / 46 * 3) % 1;
      final reach = 8 + (i * 29) % 58;
      final drop = Offset(rose.dx + reach * p,
          rose.dy + (feet - rose.dy) * p * p - 4 * p);
      canvas.drawOval(
          Rect.fromCenter(center: drop, width: 3.5, height: 5.5),
          Paint()
            ..color = const Color(0xFF9FD8FF)
                .withValues(alpha: 0.85 * pour * (1 - 0.5 * p)));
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
    switch (beat) {
      case RecapVillageBeat.team:
        size = 0.85 + 0.15 * recapSpan(t, 0.1, 0.9);
        if (t < 1.6) {
          pose = step(t);
        } else if (t >= 3.5) {
          // Looking up at it.
          pose = RecapPose.starstruck;
          lean = -0.08 * _ease(t, 3.5, 3.9);
        }
      case RecapVillageBeat.torch:
        if (t < 0.9 || (t >= 1.2 && t < 2.4)) {
          pose = step(t);
        } else if (t < 1.2) {
          pose = RecapPose.thinking;
        } else if (t < 2.9) {
          pose = RecapPose.curious;
        } else if (t < 3.4) {
          pose = RecapPose.worried;
        } else if (t < 4.8) {
          pose = RecapPose.proud;
        }
        // In to feel the heat, back from it, then down to take it.
        lean = 0.18 * sin(pi * recapSpan(t, 2.4, 2.9)) -
            0.14 * sin(pi * recapSpan(t, 2.9, 3.4)) +
            0.2 * sin(pi * recapSpan(t, 3.4, 4));
      case RecapVillageBeat.seed:
        if (t < 0.9 || (t >= 1.2 && t < 2.4) || (t >= 4.4 && t < 6.4)) {
          pose = step(t < 4 ? t : t * 0.6);
        } else if (t < 1.2) {
          pose = RecapPose.thinking;
        } else if (t < 3) {
          pose = RecapPose.curious;
        }
        // On to the hill, ending on the next chapter's first frame.
        if (away > 0.4) {
          pose = RecapPose.values[RecapPose.walk0.index +
              ((away - beat.tail) * 8).floor() % 8];
        }
        lean = 0.2 * sin(pi * recapSpan(t, 2.6, 3.4));
    }
    canvas.save();
    canvas.translate(_x, feet);
    canvas.rotate(lean);
    canvas.scale(size);
    canvas.translate(-_x, -feet);
    stage.torty(canvas, height, pose, lift: away > 0 ? 0 : breath);
    canvas.restore();
  }

  /// Lying on the path, then held high, then into his shell.
  void _torch(Canvas canvas, double t, double height, double leaveAt) {
    final feet = RecapStage.feet(height);
    final head = RecapStage.headTop(height);
    final away = t - leaveAt;
    if (away >= beat.tail) return;
    final lying =
        Offset(_x + 50 + 247 - min(247.0, _approach(t)), feet - 26);
    final high = Offset(_x + 34, head + 6);
    var at = Offset.lerp(lying, high, _ease(t, 3.4, 4.2))!;
    var side = 56.0;
    final flicker = 0.9 + 0.1 * sin(stage.world.clock * 13);
    if (away > 0) {
      final p = Curves.easeInCubic.transform(recapSpan(away, 0, beat.tail));
      at = Offset.lerp(
          at, Offset(_x - 12, head + RecapDimens.shellDepth), p)!;
      side += (20 - side) * p;
    } else {
      final flame = at + const Offset(8, -22);
      canvas.drawCircle(
          flame,
          30 * flicker,
          Paint()
            ..shader = ui.Gradient.radial(flame, 30 * flicker, [
              RecapColors.torchAmber.withValues(alpha: 0.5),
              RecapColors.torchAmber.withValues(alpha: 0),
            ]));
    }
    _item(canvas, RecapItem.torch, at, side, 1);
  }

  void dispose() {
    for (final group in _groups) {
      group.dispose();
    }
  }
}
