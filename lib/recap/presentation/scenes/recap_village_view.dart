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
import 'package:koshiqa/recap/presentation/scenes/recap_item_card.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_script.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_stat_view.dart';
import 'package:koshiqa/recap/presentation/world/recap_world.dart';

/// Community: one screen to a tap, resting at [rest].
enum RecapVillageBeat {
  team(13.4),
  torch(10.2),
  seed(10.6);

  const RecapVillageBeat(this.rest);
  final double rest;

  /// How long the item takes into his shell after the tap.
  static const double tail = 0.6;
}

/// The neighbourhood street at dusk: windows, lamps, the torch and the seed.
class RecapVillageView {
  RecapVillageView(this.beat, this.data, this.stage, double textScale) {
    final stats = switch (beat) {
      RecapVillageBeat.team => [
          (
            const RecapStat(RecapStrings.started,
                layout: RecapStatLayout.thought,
                big: RecapStrings.alone,
                small: true,
                leadAt: 3,
                numberAt: 4.6),
            _windowAt(0) + 2.3
          ),
          (
            RecapStat(RecapStrings.hadTeam,
                layout: RecapStatLayout.highlight,
                number: '${data.teamSize}',
                leadAt: 8.4,
                numberAt: 8.8,
                from: 1,
                ticks: [for (var i = 1; i < 8; i++) _windowAt(i)]),
            beat.rest
          ),
        ],
      RecapVillageBeat.torch => [
          (
            RecapStat(RecapStrings.broughtIn,
                layout: RecapStatLayout.count,
                number: '${data.referrals}',
                unit: RecapStrings.people,
                closing: RecapStrings.walkingToday,
                leadAt: 4.6,
                numberAt: 4.9,
                closingAt: 8.4,
                from: 0,
                ticks: _lampAt),
            beat.rest
          ),
        ],
      RecapVillageBeat.seed => const <(RecapStat, double)>[],
    };
    _texts = [
      for (final (stat, until) in stats)
        RecapStatView(
            RecapCue(RecapBeat.stat(stat), 0, until),
            stage,
            textScale,
            chapter: 4),
    ];
    if (beat == RecapVillageBeat.seed) {
      _card = RecapItemCard(
          RecapCard.side(RecapCardKind.sapling,
              lead: RecapStrings.youPlanted,
              total: data.treesPlanted,
              tail: RecapStrings.bigShade),
          stage);
    }
    label = [
      for (final (stat, _) in stats) stat.label,
      if (_card case final card?) card.card.label,
    ].join(' ');
  }

  final RecapVillageBeat beat;
  final RecapDataEntity data;
  final RecapStage stage;
  late final List<RecapStatView> _texts;
  RecapItemCard? _card;
  late final String label;

  static double _windowAt(int i) => i == 0 ? 3.9 : 9.4 + (i - 1) * 0.45;
  static const List<double> _lampAt = [5.6, 6.8, 8];
  static const double _opens = 6.4;

  static double _ease(double t, double from, double to) =>
      Curves.easeInOut.transform(recapSpan(t, from, to));

  /// Up to an item: it scrolls in, he stops, then walks over.
  static double _approach(double t) =>
      80 * recapSpan(t, 0, 0.9) + 167 * _ease(t, 1.2, 2.4);

  static double _walkedOn(RecapVillageBeat beat, double t) => switch (beat) {
        RecapVillageBeat.team =>
          260 * _ease(t, 0, 3) + 120 * _ease(t, 6.4, 8.4),
        RecapVillageBeat.torch => _approach(t) + 250 * recapSpan(t, 4.8, 9),
        RecapVillageBeat.seed => _approach(t),
      };

  static const double _torchWalk = 80 + 167 + 250;

  double _previous = 0;
  double _covered = 0;

  void advance(double time, double leaveAt, double dt, RecapKeys keys) {
    stage.world.advance(dt,
        sky: RecapSeason.dusk,
        falling: RecapSeason.openSky,
        targetSpeed: 0,
        ground: RecapLandSet.hood);
    stage.world.windows = 0;
    final covered = _walkedOn(beat, time);
    if (time >= _previous) stage.world.scroll += covered - _covered;
    _covered = covered;
    bool crossed(double at) => _previous < at && time >= at && at < leaveAt;
    switch (beat) {
      case RecapVillageBeat.team:
        for (var i = 0; i < 8; i++) {
          if (crossed(_windowAt(i))) keys.buzz();
        }
      case RecapVillageBeat.torch:
        if (crossed(3.4)) keys.cue(RecapKey.o);
        for (final at in _lampAt) {
          if (crossed(at)) keys.buzz();
        }
      case RecapVillageBeat.seed:
        if (crossed(3) || crossed(_opens)) keys.cue(RecapKey.o);
    }
    _previous = time;
  }

  static const List<Color> _glows = [
    Color(0xFFFFC83D), // amber
    Color(0xFFFF8FB8), // pink
    Color(0xFF4FD6C9), // teal
    Color(0xFFC3A6FF), // lilac
    Color(0xFFFFB38A), // peach
    Color(0xFF9CF0B8), // mint
    Color(0xFF8FD0FF), // sky blue
    Color(0xFFFFC83D),
  ];

  /// The houses of the street, their windows lit where [lit] says, [shift] to
  /// the right of where they stand at rest.
  static void houses(Canvas canvas, RecapStage stage, double height,
      double shift, double Function(int) lit) {
    const scale = 0.6;
    final foot = RecapStage.feet(height) - 30;
    const street = [
      // name, size, left, windows in the art's own units
      ('house_small', Size(104, 104), 130.0, [Offset(20, 52), Offset(64, 52)]),
      (
        'house_tall',
        Size(96, 160),
        190.0,
        [Offset(20, 72), Offset(56, 72), Offset(20, 108), Offset(56, 108)]
      ),
      ('house_wide', Size(160, 120), 248.0, [Offset(28, 60), Offset(112, 60)]),
    ];
    var window = 0;
    for (final (name, size, left, panes) in street) {
      var x = left + shift;
      if (x < -110) x += 460;
      final top = foot - size.height * scale;
      stage.vector(canvas, '${name}_off',
          Rect.fromLTWH(x, top, size.width * scale, size.height * scale));
      for (final pane in panes) {
        final on = lit(window);
        final colour = _glows[window % _glows.length];
        window++;
        if (on <= 0) continue;
        final at = Offset(x + pane.dx * scale, top + pane.dy * scale);
        final paint = Paint()..color = colour.withValues(alpha: on);
        canvas.drawRect(at & const Size(4.8, 12), paint);
        canvas.drawRect(
            (at + const Offset(7.2, 0)) & const Size(2.4, 12), paint);
        final middle = at + const Offset(5, 6);
        canvas.drawCircle(
            middle,
            18,
            Paint()
              ..shader = ui.Gradient.radial(middle, 18, [
                colour.withValues(alpha: 0.45 * on),
                colour.withValues(alpha: 0),
              ]));
        // And down on to the path.
        canvas.drawOval(
            Rect.fromCenter(
                center: Offset(middle.dx, RecapStage.feet(height) + 8),
                width: 44,
                height: 12),
            Paint()..color = colour.withValues(alpha: 0.2 * on));
      }
    }
  }

  /// Where the houses stand once the torch has been carried by.
  static double get endShift => -0.3 * (_torchWalk + 80 + 167);

  void paint(Canvas canvas, double t, double height, double leaveAt,
      {required double breath}) {
    const x = RecapDimens.tortyX;
    final feet = RecapStage.feet(height);
    final walked = _walkedOn(beat, t);
    stage.paint(canvas, height);

    final shift = switch (beat) {
      RecapVillageBeat.team =>
        380 - 260 * _ease(t, 0, 3) - 120 * _ease(t, 6.4, 8.4),
      RecapVillageBeat.torch => -0.3 * walked,
      RecapVillageBeat.seed => -0.3 * (_torchWalk + walked),
    };
    houses(canvas, stage, height, shift, (i) {
      return beat == RecapVillageBeat.team
          ? recapSpan(t, _windowAt(i), _windowAt(i) + 0.3)
          : 1;
    });

    final dim = beat == RecapVillageBeat.torch
        ? 0.35 * recapSpan(t, 4.2, 5)
        : 0.0;
    if (dim > 0) {
      canvas.drawRect(Rect.fromLTWH(0, 0, RecapDimens.designWidth, height),
          Paint()..color = const Color(0xFF12092E).withValues(alpha: dim));
    }
    _lamps(canvas, t, height, walked);

    if (beat == RecapVillageBeat.team) {
      // The doorway he steps out of.
      final door = x + 40 - walked;
      if (door > -170) {
        stage.vector(canvas, 'tunnel_entrance',
            Rect.fromLTWH(door - 166, feet + 8 - 248, 331, 248));
      }
    }
    if (beat == RecapVillageBeat.seed) _soil(canvas, t, height, walked);
    _torty(canvas, t, height, leaveAt, breath);
    if (beat == RecapVillageBeat.torch) _torch(canvas, t, height, leaveAt);
    for (final text in _texts) {
      text.paint(canvas, t, height, leaveAt);
    }
    _card?.paint(canvas, height,
        s: t - _opens,
        fallen: t - leaveAt,
        from: Offset(x + 40, feet - 30),
        shell:
            Offset(x - 12, RecapStage.headTop(height) + RecapDimens.shellDepth));
  }

  /// Three street lamps, dark until the torch reaches them.
  void _lamps(Canvas canvas, double t, double height, double walked) {
    if (beat == RecapVillageBeat.team) return;
    final feet = RecapStage.feet(height);
    final torch = beat == RecapVillageBeat.torch;
    for (final at in _lampAt) {
      final x = RecapDimens.tortyX +
          30 +
          _walkedOn(RecapVillageBeat.torch, at) -
          (torch ? walked : _torchWalk + walked);
      if (x < -60 || x > RecapDimens.designWidth + 40) continue;
      final on = torch ? recapSpan(t, at, at + 0.35) : 1.0;
      final post = Paint()..color = const Color(0xFF241B45);
      canvas.drawRect(Rect.fromLTWH(x - 2, feet - 130, 5, 130), post);
      canvas.drawRect(Rect.fromLTWH(x - 10, feet - 148, 21, 4), post);
      final glass = Rect.fromLTWH(x - 7, feet - 144, 15, 16);
      canvas.drawRect(
          glass,
          Paint()
            ..color = Color.lerp(
                const Color(0xFF4A3F75), const Color(0xFFFFE27A), on)!);
      if (on <= 0) continue;
      final centre = glass.center;
      canvas.drawCircle(
          centre,
          56,
          Paint()
            ..shader = ui.Gradient.radial(centre, 56, [
              const Color(0xFFFFC83D).withValues(alpha: 0.55 * on),
              const Color(0x00FFC83D),
            ]));
    }
  }

  void _soil(Canvas canvas, double t, double height, double walked) {
    final feet = RecapStage.feet(height);
    final x = RecapDimens.tortyX + 50 + 247 - walked;
    canvas.drawOval(
        Rect.fromCenter(center: Offset(x, feet + 1), width: 46, height: 10),
        Paint()..color = const Color(0xFF5B3A24));
    // The seed, patted down into it.
    final sunk = recapSpan(t, 3, 3.6);
    if (sunk < 1) {
      _item(canvas, RecapItem.seed,
          Offset(x, feet - 20 + 20 * sunk), 40 * (1 - 0.6 * sunk));
    }
    // Watered.
    if (t > 3.6 && t < 4.6) {
      final water = Paint()..color = const Color(0xFF8FD0FF);
      canvas.drawRect(Rect.fromLTWH(x - 34, feet - 44, 16, 11), water);
      canvas.drawRect(Rect.fromLTWH(x - 20, feet - 42, 8, 3), water);
      for (var i = 0; i < 4; i++) {
        final p = (t * 2.4 + i * 0.25) % 1;
        canvas.drawRect(
            Rect.fromLTWH(x - 12 + i * 5, feet - 38 + 34 * p, 3, 5), water);
      }
    }
    final shoot = Curves.easeOutBack.transform(recapSpan(t, 5.4, 5.8));
    if (shoot <= 0) return;
    final green = Paint()..color = const Color(0xFF6FBF4A);
    canvas.drawRect(
        Rect.fromLTWH(x - 2, feet - 20 * shoot, 4, 20 * shoot), green);
    for (final way in const [-1.0, 1.0]) {
      canvas.drawOval(
          Rect.fromCenter(
              center: Offset(x + way * 8 * shoot, feet - 20 * shoot),
              width: 14 * shoot,
              height: 7 * shoot),
          green);
    }
  }

  void _item(Canvas canvas, RecapItem item, Offset centre, double side) =>
      stage.image(canvas, stage.art.items[item]!,
          Rect.fromCenter(center: centre, width: side, height: side));

  void _torty(
      Canvas canvas, double t, double height, double leaveAt, double breath) {
    final feet = RecapStage.feet(height);
    const x = RecapDimens.tortyX;
    final walk = RecapPose.values[RecapPose.walk0.index +
        (stage.world.scroll ~/ RecapDimens.stride) % 8];
    final stand =
        stage.world.clock % RecapTimings.blinkEvery < RecapTimings.blink
            ? RecapPose.blink
            : RecapPose.happy;
    var pose = stand;
    var lean = 0.0, squash = 0.0, size = 1.0;
    switch (beat) {
      case RecapVillageBeat.team:
        size = 0.75 + 0.25 * recapSpan(t, 0, 0.8);
        if (t < 3 || (t >= 6.4 && t < 8.4)) {
          pose = walk;
        } else if (t >= 9.4 && t < 12.6) {
          // Looking all round him.
          pose = const [
            RecapPose.starstruck,
            RecapPose.side,
            RecapPose.starstruck,
            RecapPose.frontQuarter,
          ][((t - 9.4) / 0.8).floor() % 4];
        }
      case RecapVillageBeat.torch:
        if (t < 0.9 || (t >= 1.2 && t < 2.4) || (t >= 4.8 && t < 9)) {
          pose = walk;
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
        if (t < 0.9 || (t >= 1.2 && t < 2.4)) {
          pose = walk;
        } else if (t < 1.2) {
          pose = RecapPose.thinking;
        } else if (t < 3.6) {
          pose = RecapPose.curious;
        } else if (t >= 5.4 && t < 6) {
          pose = RecapPose.zapped;
        }
        lean = 0.2 * sin(pi * recapSpan(t, 2.8, 3.6));
        // Crouched, waiting.
        squash = _ease(t, 4.5, 4.9) - _ease(t, 5.4, 5.6);
    }
    canvas.save();
    canvas.translate(x, feet);
    canvas.rotate(lean);
    canvas.scale(size * (1 + 0.08 * squash), size * (1 - 0.16 * squash));
    canvas.translate(-x, -feet);
    stage.torty(canvas, height, pose, lift: breath);
    canvas.restore();
  }

  /// Lying on the path, then held high, then into his shell.
  void _torch(Canvas canvas, double t, double height, double leaveAt) {
    final feet = RecapStage.feet(height);
    final head = RecapStage.headTop(height);
    const x = RecapDimens.tortyX;
    final away = t - leaveAt;
    if (away >= RecapVillageBeat.tail) return;
    final lying =
        Offset(x + 50 + 247 - min(247.0, _approach(t)), feet - 26);
    final high = Offset(x + 34, head + 6);
    var at = Offset.lerp(lying, high, _ease(t, 3.4, 4.4))!;
    var side = 56.0;
    // Its heat, then its light.
    final flicker = 0.9 + 0.1 * sin(stage.world.clock * 13);
    final flame = at + const Offset(8, -22);
    canvas.drawCircle(
        flame,
        44 * flicker,
        Paint()
          ..shader = ui.Gradient.radial(flame, 44 * flicker, [
            RecapColors.torchAmber.withValues(alpha: 0.55),
            RecapColors.torchAmber.withValues(alpha: 0),
          ]));
    if (away > 0) {
      final p = Curves.easeInCubic
          .transform(recapSpan(away, 0, RecapVillageBeat.tail));
      at = Offset.lerp(
          at, Offset(x - 12, head + RecapDimens.shellDepth), p)!;
      side += (20 - side) * p;
    }
    _item(canvas, RecapItem.torch, at, side);
  }

  void dispose() {
    for (final text in _texts) {
      text.dispose();
    }
    _card?.dispose();
  }
}
