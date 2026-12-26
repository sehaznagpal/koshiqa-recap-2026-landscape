import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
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
import 'package:koshiqa/recap/presentation/scenes/recap_highlight.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_hill_view.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_item_card.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_pickup.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_tunnel.dart';
import 'package:koshiqa/recap/presentation/type/recap_block.dart';
import 'package:koshiqa/recap/presentation/type/recap_line.dart';
import 'package:koshiqa/recap/presentation/type/recap_part.dart';
import 'package:koshiqa/recap/presentation/world/recap_world.dart';

/// Community: one screen to a tap, resting at [rest].
enum RecapVillageBeat {
  /// Its tail walks him on to where the torches stand.
  team,

  /// He raises the torch, the street lights and its card opens. After the tap
  /// he walks on to where the park begins.
  torch,

  /// He waters the saplings and the can's card opens. After the tap he walks
  /// to the foot of the next chapter's hill.
  can;

  double restFor(RecapDataEntity data) {
    double card(RecapItem item) =>
        RecapPickup.grab +
        RecapPlay.card(item, plants: _plants(data)) +
        RecapCard.of(item, data).settled +
        0.5;
    return switch (this) {
      RecapVillageBeat.team => 5.2,
      RecapVillageBeat.torch => card(RecapItem.torch),
      RecapVillageBeat.can => card(RecapItem.wateringCan),
    };
  }

  static int _plants(RecapDataEntity data) => data.treesPlanted.clamp(0, 5);

  /// How long it goes on after the tap.
  double tailFor(RecapDataEntity data) => switch (this) {
        RecapVillageBeat.team => 1.6,
        RecapVillageBeat.torch => 1.6,
        RecapVillageBeat.can => 1.9,
      };
}

/// One walk along the street at dusk: the stars, the torches, then the park.
/// Each screen ends on the first frame of the next.
class RecapVillageView {
  RecapVillageView(this.beat, this.data, this.stage, double textScale) {
    _words = beat != RecapVillageBeat.team
        ? null
        : RecapBlock([
            const RecapPart(RecapStrings.startedAlone, RecapRole.lead,
                at: 0.2, enter: RecapEnter.glide),
            _state(),
            const RecapPart(RecapStrings.teamOf, RecapRole.lead, at: 1.1),
            RecapPart('${data.teamSize}', RecapRole.number,
                at: 1.35, fill: RecapFill.colour, enter: RecapEnter.spring),
          ]);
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
      if (_words != null) ...[
        RecapStrings.startedAlone,
        RecapStrings.teamBy,
        '${RecapStrings.teamState}${RecapStrings.teamComma}',
        RecapStrings.teamOf,
        '${data.teamSize}',
      ],
      if (_card case final card?) card.card.label,
    ].join(' ');
  }

  final List<RecapSet> _sets = [];

  /// "By" and the state in its white box, on one line where they fit.
  RecapPart _state() {
    RecapSet set(String text, RecapRole role, Color colour) {
      final made = RecapSet(text, role, colour: colour);
      _sets.add(made);
      return made;
    }

    final by = set(RecapStrings.teamBy, RecapRole.lead, RecapTone.night.text);
    final comma =
        set(RecapStrings.teamComma, RecapRole.lead, RecapTone.night.text);
    final name = set(RecapStrings.teamState, RecapRole.phrase,
        RecapTone.night.onWhite);
    final ink = name.height + (name.hangs ? RecapRole.phrase.drop : 0);
    final box = Size(name.width + RecapSpace.x12 * 2,
        RecapSpace.snap(ink) + RecapSpace.x8 * 2);
    final row = by.width + RecapSpace.x8 + box.width + comma.width;
    final fits = row <= RecapSpace.boxWide;
    final over = fits ? 0.0 : RecapRole.lead.line;
    return RecapPart.art((canvas, since) {
      final left = fits ? -row / 2 + by.width + RecapSpace.x8 : -box.width / 2;
      final words = over + (box.height - ink) / 2;
      final baseline = words + RecapRole.phrase.cap - RecapRole.lead.cap;
      recapBlock(canvas, Offset(left, over) & box, RecapTone.white);
      name.paint(canvas, left + box.width / 2, words);
      by.paint(canvas, fits ? -row / 2 + by.width / 2 : 0,
          fits ? baseline : 0);
      comma.paint(canvas, left + box.width + comma.width / 2, baseline);
    }, Size(fits ? row : box.width, over + box.height),
        at: 1.1, thought: true);
  }

  final RecapVillageBeat beat;
  final RecapDataEntity data;
  final RecapStage stage;
  late final RecapBlock? _words;
  RecapItemCard? _card;
  late final String label;

  static const double _x = RecapDimens.tortyX;

  static const double _middle = RecapDimens.designWidth / 2;

  /// The walk on after a tap, eased at both ends: 0 to 1.
  static double _on(double away) => recapSteady(away - 0.3, 1.5);

  /// Where he is. After a tap it changes only as he walks.
  double _heroX(double t, double away) => switch (beat) {
        RecapVillageBeat.team =>
          _middle + (RecapPickup.from - _middle) * _on(away),
        RecapVillageBeat.torch => away > 0.3
            ? RecapPickup.stop +
                (RecapPickup.from - RecapPickup.stop) * _on(away)
            : RecapPickup.x(t),
        RecapVillageBeat.can => away > 0.3
            ? RecapPickup.stop + (_middle - RecapPickup.stop) * _on(away)
            : RecapPickup.x(t),
      };

  /// The stars: one each, from two to twelve.
  int get _stars => data.teamSize.clamp(2, 8);
  int get _trees => data.treesPlanted.clamp(0, 5);

  static double _starAt(int i) => i == 0 ? 1.4 : 3.4 + (i - 1) * 0.07;

  /// When he takes hold of each, and when its card appears.
  static const double _torchGrab = RecapPickup.grab,
      _canGrab = RecapPickup.grab;
  static final double _torchCard =
      _torchGrab + RecapPlay.card(RecapItem.torch);
  late final double _canCard =
      _canGrab + RecapPlay.card(RecapItem.wateringCan, plants: _trees);

  /// Once the torch is up, the light spreads from its flame.
  static final double _lights = _torchGrab + RecapPlay.lift + 0.35;
  static const double _spread = 1.5;

  static double _ease(double t, double from, double to) =>
      Curves.easeInOut.transform(recapSpan(t, from, to));

  static const double _w = RecapDimens.designWidth;

  /// How far each screen's after-walk goes.
  static const double _teamOn = 170, _torchOn = 220, _onward = 140;

  /// The garden bed's left end as the watering screen opens, where the water
  /// falls, and the room each sapling has in it.
  static const double _bedAt = RecapPickup.stop + 48;
  double get _apart => min(30, 100 / max(1, _trees));

  /// Where sapling [i] stands then.
  double _sapling(int i) => _bedAt + (i + 0.5) * _apart;

  /// The soil, at the back edge of the footpath.
  static double _soil(double height) =>
      RecapStage.feet(height) - RecapDimens.pathAboveFeet;

  double _walked(double t, double away) => switch (beat) {
        RecapVillageBeat.team =>
          150 * _ease(t, 0, 1.6) + _teamOn * _on(away),
        RecapVillageBeat.torch => _torchOn * _on(away),
        RecapVillageBeat.can => _onward * _on(away),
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
      RecapVillageBeat.torch => _ease(time, _lights, _lights + _spread),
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
        if (crossed(_torchGrab)) keys.cue(RecapKey.o);
        if (crossed(_lights)) keys.buzz();
        if (crossed(_torchCard + RecapCard.lands)) keys.buzz();
      case RecapVillageBeat.can:
        if (crossed(_canGrab)) keys.cue(RecapKey.o);
        if (crossed(_canCard + RecapCard.lands)) keys.buzz();
    }
    _previous = time;
  }

  void paint(Canvas canvas, double t, double height, double leaveAt,
      {required double breath}) {
    final away = max(0.0, t - leaveAt);
    final walked = _walked(t, away);
    stage.world.litFrom = beat == RecapVillageBeat.torch
        ? RecapPlay.flame(Offset(RecapPickup.stop, RecapStage.feet(height)))
        : null;
    stage.clear = [
      if (_words case final words? when t < leaveAt)
        words.area(height).inflate(8),
    ];
    stage.paint(canvas, height, ground: false);
    // The camera tilts up off the street into the night.
    final up = beat == RecapVillageBeat.can
        ? _ease(away, 0.3, 1.5)
        : 0.0;
    if (up > 0) RecapHillView.lookUp(canvas, stage, height, up);
    canvas.save();
    canvas.translate(0, up * height);
    stage.land(canvas, height);

    if (beat == RecapVillageBeat.team) {
      // The doorway he steps out of.
      final door =
          _x + RecapDimens.centreShift - RecapTunnel.offset - walked;
      if (door > -170) {
        RecapTunnel.back(canvas, stage, door, RecapStage.feet(height));
      }
      // The torch lies ahead, waiting.
      _lying(canvas, height, RecapPickup.lies + _teamOn * (1 - _on(away)));
    }
    if (beat == RecapVillageBeat.can) {
      _saplings(canvas, t - _canGrab - RecapPlay.lift, height, walked);
    }
    // The light behind what waits to be picked up.
    if (beat == RecapVillageBeat.torch) {
      recapFindRays(canvas, stage, RecapItem.torch,
          g: t - _torchGrab, lies: _torchLies(height));
      // The can waiting ahead, lit before he is drawn.
      if (away > 0.3) {
        recapFindRays(canvas, stage, RecapItem.wateringCan,
            lies: _canLies(height) + Offset(_torchOn * (1 - _on(away)), 0));
      }
    } else if (beat == RecapVillageBeat.can) {
      recapFindRays(canvas, stage, RecapItem.wateringCan,
          g: t - _canGrab, lies: _canLies(height));
    }

    stage.inTunnel = beat == RecapVillageBeat.team && t < 0.6;
    RecapTunnel.shaded(
        canvas,
        beat == RecapVillageBeat.team ? 1 - recapSpan(t, 0.1, 0.9) : 0,
        () => _torty(canvas, t, height, away, breath));
    stage.inTunnel = false;
    switch (beat) {
      case RecapVillageBeat.team:
        _constellation(canvas, t, height, leaveAt);
      case RecapVillageBeat.torch:
        _held(canvas, height, RecapItem.torch, t - _torchGrab,
            _torchLies(height), _heroX(t, away));
        // The park and what waits in it come into view.
        final ahead = _torchOn * (1 - _on(away));
        _saplings(canvas, 0, height, -ahead);
        if (away > 0.3) {
          _canLying(canvas, height, RecapPickup.lies + ahead);
        }
      case RecapVillageBeat.can:
        _held(canvas, height, RecapItem.wateringCan, t - _canGrab,
            _canLies(height), _heroX(t, away));
    }
    canvas.restore();
    _words?.paint(canvas, t, height, RecapTone.night, leaveAt: leaveAt);
    _card?.paint(canvas, height,
        s: t - (beat == RecapVillageBeat.torch ? _torchCard : _canCard),
        exit: t - leaveAt,
        from: Offset(RecapPickup.stop + 30, RecapStage.feet(height) - 44));
  }

  void _tree(Canvas canvas, double x, double foot, double tall) =>
      stage.vector(canvas, 'round_tree',
          Rect.fromLTWH(x - tall * 0.395, foot - tall, tall * 0.79, tall));

  /// A small turtle: head, feet, tail, shell, then the finer points.
  static const List<Offset> _turtle = [
    Offset(65, 0), Offset(112, 20), Offset(22, 76), Offset(18, 20), //
    Offset(108, 76), Offset(65, 92), Offset(96, 46), Offset(34, 46),
    Offset(50, 18), Offset(80, 18), Offset(52, 76), Offset(78, 76),
  ];

  void _constellation(Canvas canvas, double t, double height, double leaveAt) {
    final alpha = 1 - recapSpan(t - leaveAt, 0, RecapMotion.leave);
    if (alpha <= 0) return;
    // Under the words, shrunk evenly where it would reach him.
    final top = _words!.area(height).bottom + RecapSpace.x32 * recapUnit;
    final fit = ((RecapStage.headTop(height) - 8 - top) / 92).clamp(0.0, 1.0);
    canvas.save();
    canvas.translate(RecapDimens.designWidth / 2, top);
    canvas.scale(fit);
    canvas.translate(-RecapDimens.designWidth / 2, -top);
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
        ..color = RecapTone.white.withValues(alpha: 0.55 * alpha);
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
              RecapTone.gold.withValues(alpha: 0.5 * alpha),
              RecapTone.gold.withValues(alpha: 0),
            ]));
      final star = Paint()
        ..color = RecapTone.white.withValues(alpha: alpha);
      canvas.drawRect(
          Rect.fromCenter(center: at, width: r * 2, height: r * 0.6), star);
      canvas.drawRect(
          Rect.fromCenter(center: at, width: r * 0.6, height: r * 2), star);
      canvas.drawRect(
          Rect.fromCenter(center: at, width: r, height: r), star);
    }
    canvas.restore();
  }

  static const double _handSide = 60;

  void _held(Canvas canvas, double height, RecapItem item, double g,
          Offset lies, double x) =>
      RecapPlay.paint(canvas, stage, item,
          g: g,
          lies: lies,
          at: Offset(x, RecapStage.feet(height)),
          plants: _trees,
          pourAt: [
            for (var i = 0; i < _trees; i++)
              Offset(_sapling(i), _soil(height) - 14)
          ]);

  /// The burning torch on the path.
  void _lying(Canvas canvas, double height, double x) {
    final at = Offset(x, RecapStage.feet(height) - 26);
    recapFindRays(canvas, stage, RecapItem.torch, lies: at);
    _item(canvas, RecapItem.torch, at, _handSide, 1);
  }

  Offset _torchLies(double height) =>
      Offset(RecapPickup.lies, RecapStage.feet(height) - 26);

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
      final from = RecapPlay.plantAt(i, _trees);
      final p = beat == RecapVillageBeat.can ? recapSpan(t, from, from + 1.2) : 0.0;
      // A seedling, then a sprout, a small plant and a tree, each swelling
      // into place from the soil.
      final stage = p <= 0 ? 0 : 1 + min(2, (p * 3).floor());
      final within = p <= 0 ? 1.0 : (p >= 1 ? 1.0 : (p * 3) % 1);
      final size = 0.7 + 0.3 * Curves.easeOut.transform(within);
      canvas.save();
      canvas.translate(x, soil + 4);
      canvas.scale(size);
      void leaf(double dx, double up, double w, double h, Color colour) =>
          block(dx, -up, w, h, colour);
      const stem = Color(0xFF4E8A34), green = Color(0xFF8FD05A);
      switch (stage) {
        case 0:
          leaf(-2, 8, 4, 6, stem);
          leaf(-4, 10, 8, 4, green);
        case 1:
          leaf(-2, 22, 4, 20, stem);
          leaf(-10, 24, 8, 6, green);
          leaf(2, 28, 8, 6, green);
        case 2:
          leaf(-2, 34, 4, 32, stem);
          leaf(-12, 24, 10, 8, green);
          leaf(2, 30, 10, 8, green);
          leaf(-10, 40, 20, 10, green);
          leaf(-6, 44, 12, 4, green);
        default:
          _tree(canvas, 0, 0, i.isEven ? 56 : 46);
      }
      canvas.restore();
    }
  }

  static const double _canSide = 60;

  void _canLying(Canvas canvas, double height, double x) => _item(
      canvas,
      RecapItem.wateringCan,
      Offset(x, RecapStage.feet(height) - 22),
      _canSide,
      1);

  Offset _canLies(double height) =>
      Offset(RecapPickup.lies, RecapStage.feet(height) - 22);

  void _item(Canvas canvas, RecapItem item, Offset centre, double side,
          double alpha) =>
      stage.item(canvas, item, centre, side, alpha);

  void _torty(
      Canvas canvas, double t, double height, double away, double breath) {
    final feet = RecapStage.feet(height);
    final x = _heroX(t, away);
    // His feet follow the ground he covers.
    final walk =
        recapStride(stage.world.scroll + x - RecapDimens.tortyX);
    final stand =
        stage.world.clock % RecapTimings.blinkEvery < RecapTimings.blink
            ? RecapPose.blink
            : RecapPose.happy;
    var pose = stand;
    var lean = 0.0, size = 1.0;
    var walking = away > 0.3 && _on(away) < 1;
    switch (beat) {
      case RecapVillageBeat.team:
        size = 0.85 + 0.15 * recapSpan(t, 0.1, 0.9);
        if (t < 1.6) {
          walking = true;
        } else if (t >= 3.5 && away <= 0) {
          // Looking up at it.
          pose = RecapPose.starstruck;
          lean = -0.08 * _ease(t, 3.5, 3.9);
        }
      case RecapVillageBeat.torch || RecapVillageBeat.can:
        final item = beat == RecapVillageBeat.torch
            ? RecapItem.torch
            : RecapItem.wateringCan;
        if (away <= 0.3) {
          final found = RecapPickup.pose(item, t,
              noticed: RecapPose.thinking, reacts: stand);
          walking = found == null;
          final g = t - RecapPickup.grab;
          final holds = beat == RecapVillageBeat.can &&
              g >= 0 &&
              g < _canCard - _canGrab + RecapCard.takes + 0.15;
          pose = holds ? RecapPose.hold : (found ?? stand);
          lean = 0.2 * RecapPickup.bend(t - RecapPickup.grab);
        }
    }
    if (walking) pose = walk;
    canvas.save();
    canvas.translate(x, feet);
    canvas.rotate(lean);
    canvas.scale(size);
    canvas.translate(-x, -feet);
    stage.torty(canvas, height, pose,
        lift: away > 0 || walking ? 0 : breath, shift: x - _x);
    canvas.restore();
  }

  void dispose() {
    for (final set in _sets) {
      set.dispose();
    }
    _words?.dispose();
    _card?.dispose();
  }
}
