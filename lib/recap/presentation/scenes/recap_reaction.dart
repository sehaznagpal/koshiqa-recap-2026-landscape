import 'package:flutter/animation.dart';
import 'package:koshiqa/recap/constants/recap_timings.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';

/// How he is moving.
enum RecapGait { walk, run, stand, look }

/// An expression held from [from] to [to] on the journey's clock.
class RecapAct {
  const RecapAct(this.from, this.to, this.pose,
      {this.flip = false,
      this.tilt = 0,
      this.lean = 0,
      this.leaf = false,
      this.cup = false});

  final double from, to;
  final RecapPose pose;

  /// Turned to look the other way.
  final bool flip;

  /// Head back (negative) or a lean forward.
  final double tilt, lean;

  /// Holding a leaf over his head, or a cup of chai.
  final bool leaf, cup;
}

/// One part of a reaction: what he does with his feet and his face. With no
/// [pose] he is simply walking or running.
class RecapMove {
  const RecapMove(this.seconds,
      {this.distance = 0,
      this.gait = RecapGait.stand,
      this.pose,
      this.flip = false,
      this.lean = 0,
      this.curve = Curves.linear});

  final double seconds, distance, lean;
  final RecapGait gait;
  final RecapPose? pose;
  final bool flip;
  final Curve curve;
}

/// How he takes one item, a setting of its pickup. [lead] runs from the moment
/// he notices it to the moment he has it; [lift] from there until it is up.
class RecapReaction {
  const RecapReaction(
      {required this.lead,
      required this.lift,
      this.bend = true,
      this.tug = false,
      this.rollAt = 0,
      this.roll = 0});

  final List<RecapMove> lead, lift;

  /// Whether he bends for it, and whether it pulls him onto his toes.
  final bool bend, tug;

  /// When, after noticing it, a poked item rolls, and how far.
  final double rollAt, roll;

  static double _sum(List<RecapMove> moves, double Function(RecapMove) of) =>
      moves.fold(0, (total, move) => total + of(move));

  double get leadSeconds => _sum(lead, (m) => m.seconds);
  double get liftSeconds => _sum(lift, (m) => m.seconds);

  /// How far he travels from noticing it to holding it.
  double get distance =>
      _sum(lead, (m) => m.distance) + _sum(lift, (m) => m.distance);

  /// Curious, a run, a bend: for any item without a reaction of its own.
  static const RecapReaction plain = RecapReaction(lead: [
    RecapMove(RecapTimings.spotIt, pose: RecapPose.thinking),
    RecapMove(RecapTimings.runToItem,
        distance: 190, gait: RecapGait.run, curve: Curves.easeInOut),
  ], lift: [
    RecapMove(RecapTimings.takeItem, pose: RecapPose.happy),
  ]);

  /// Seen from far off, and taken without stopping.
  static const RecapReaction excited = RecapReaction(
    lead: [
      RecapMove(RecapTimings.spotIt, pose: RecapPose.starstruck),
      RecapMove(RecapTimings.runToItem,
          distance: 170, gait: RecapGait.run, curve: Curves.easeInSine),
    ],
    lift: [
      RecapMove(0.4,
          distance: 40, gait: RecapGait.run, curve: Curves.easeOutSine),
      RecapMove(0.8, pose: RecapPose.cheer),
    ],
    bend: false,
    tug: true,
  );

  /// Stops short, pokes it, backs off, then dares.
  static const RecapReaction suspicious = RecapReaction(
    lead: [
      RecapMove(RecapTimings.spotIt, pose: RecapPose.thinking),
      RecapMove(RecapTimings.runToItem,
          distance: 100, gait: RecapGait.run, curve: Curves.easeInOut),
      RecapMove(0.3, pose: RecapPose.suspicious),
      RecapMove(0.3, pose: RecapPose.suspicious, lean: 0.24),
      RecapMove(0.4,
          distance: -16, pose: RecapPose.worried, curve: Curves.easeOut),
    ],
    lift: [
      RecapMove(0.2,
          distance: 16, pose: RecapPose.happy, curve: Curves.easeInOut),
    ],
    // As he pokes it.
    rollAt: RecapTimings.spotIt + RecapTimings.runToItem + 0.35,
    roll: 14,
  );

  /// Whose is that? Mine?
  static const RecapReaction disbelief = RecapReaction(
    lead: [
      RecapMove(RecapTimings.spotIt, pose: RecapPose.thinking),
      RecapMove(0.7,
          distance: 90, pose: RecapPose.thinking, curve: Curves.easeOut),
      RecapMove(0.4, pose: RecapPose.side, flip: true),
      RecapMove(0.4, pose: RecapPose.side),
      RecapMove(0.5, pose: RecapPose.happy),
    ],
    lift: [RecapMove(0.7, pose: RecapPose.blink)],
  );
}
