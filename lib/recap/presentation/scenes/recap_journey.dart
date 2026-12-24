import 'dart:math';

import 'package:flutter/animation.dart';
import 'package:koshiqa/recap/constants/recap_strings.dart';
import 'package:koshiqa/recap/constants/recap_timings.dart';
import 'package:koshiqa/recap/domain/entities/recap_data_entity.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_celebrations.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_pickup.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_script.dart';
import 'package:koshiqa/recap/presentation/world/recap_world.dart';

/// One dominant element to a screen; [small] lines stay clearly second.
enum RecapStyle { small, big, number, compare }

class RecapContestLine {
  const RecapContestLine(this.style, this.text,
      {this.at = 0,
      this.suffix = '',
      this.other = '',
      this.count = false,
      this.pop = false});
  final RecapStyle style;
  final String text, suffix;

  /// The smaller, faded number of a comparison.
  final String other;

  /// Seconds into the screen.
  final double at;

  /// A number that counts up, or one that scales in.
  final bool count, pop;

  double get landed =>
      at + (count ? RecapTimings.countUp : RecapTimings.wordEnter);

  RecapContestLine after(double time) => RecapContestLine(style, text,
      at: at + time, suffix: suffix, other: other, count: count, pop: pop);
}

/// What one screen of the walk says.
class RecapStep {
  const RecapStep(
      {required this.land,
      required this.start,
      required this.duration,
      required this.lines,
      required this.textUntil,
      this.cues = const []});

  final int land;

  /// When it begins on the journey's clock.
  final double start;
  final double duration, textUntil;
  final List<RecapContestLine> lines;

  /// Anything Torty says.
  final List<RecapCue> cues;
}

/// One contest's stretch of the world.
class RecapLand {
  RecapLand(this.contest, this.season);

  final RecapContestEntity contest;
  final RecapSeason season;

  /// Where its ground starts and ends.
  double from = -1e6, to = 1e6;

  /// Where he stops to look or celebrate, which its landmarks stand by.
  final List<double> stands = [];
}

enum RecapGait { walk, run, stand, look }

class _Move {
  const _Move(this.from, this.to, this.x0, this.x1, this.gait, this.curve);
  final double from, to, x0, x1;
  final RecapGait gait;
  final Curve curve;
}

/// The walk across every land, planned ahead so that any moment of it can be
/// drawn. The camera is wherever Torty is.
class RecapJourney {
  RecapJourney._();

  final List<RecapLand> lands = [];
  final List<RecapStep> steps = [];
  final List<RecapPickup> pickups = [];

  /// Where each bridge starts; bridge i leads out of land i.
  final List<double> bridges = [];
  final List<_Move> _moves = [];

  static const double bridgeLength = 312, overlap = 40;
  static const double _walk = RecapTimings.walkSpeed, _crossing = 80;
  static const double _hold = 1.5, _stagger = 0.2;

  double _time = 0, _x = 0;

  /// How far the camera trails after a skip, so it never cuts.
  double lag = 0;
  double? _target;

  /// Takes up any sudden jump in [time] as lag, to be closed gently.
  double camera(double time) {
    final target = _at(time);
    final jump = (_target ?? target) - target;
    _target = target;
    // A replay from far off simply starts there.
    if (jump.abs() > 900) {
      lag = 0;
    } else if (jump.abs() > 30) {
      lag += jump;
    }
    return target + lag;
  }

  void follow(double dt) => lag *= exp(-dt * 4);

  _Move _move(double time) =>
      _moves.firstWhere((m) => time < m.to, orElse: () => _moves.last);

  double _at(double time) {
    final m = _move(time);
    final p = m.curve.transform(recapSpan(time, m.from, m.to));
    return m.x0 + (m.x1 - m.x0) * p;
  }

  RecapGait gait(double time) =>
      time >= _moves.last.to ? RecapGait.stand : _move(time).gait;

  void _go(double seconds, double distance, RecapGait gait,
      [Curve curve = Curves.linear]) {
    if (seconds <= 0) return;
    _moves.add(_Move(_time, _time + seconds, _x, _x + distance, gait, curve));
    _time += seconds;
    _x += distance;
  }

  /// Ends a screen: [lines] stay [_hold] after the last has landed, and he
  /// keeps [then] until the screen is over.
  void _step(int land, double start, List<RecapContestLine> lines,
      {RecapGait then = RecapGait.walk, double atLeast = 0, String? talk}) {
    var landed = 0.0;
    for (final line in lines) {
      landed = max(landed, line.landed);
    }
    var until = landed + _hold;
    final cues = <RecapCue>[];
    if (talk != null) {
      final beat = RecapBeat.talk(talk);
      final at = max(landed, atLeast) + RecapTimings.quiet;
      until = at + beat.enter + RecapTimings.hold(beat.words);
      cues.add(RecapCue(beat, at, until));
    }
    // The words stay while the celebration plays.
    until = max(until, atLeast);
    final duration = max(until, _time - start);
    final left = start + duration + RecapTimings.textLeave - _time;
    _go(left, then == RecapGait.walk ? _walk * left : 0, then);
    steps.add(RecapStep(
        land: land,
        start: start,
        duration: duration,
        lines: lines,
        textUntil: until,
        cues: cues));
  }

  static List<RecapContestLine> _staggered(List<RecapContestLine> lines) => [
        for (var i = 0; i < lines.length; i++) lines[i].after(i * _stagger),
      ];

  /// A screen around a found item. Its [lines] are timed from when he holds it.
  void _find(int land, RecapItem item, RecapCelebration celebration,
      List<RecapContestLine> lines,
      {String? talk}) {
    final start = _time;
    const approach = RecapPickup.approach;
    pickups.add(RecapPickup(item, celebration,
        start: start,
        x: _x + _walk * approach + RecapPickup.runFor + RecapPickup.reach));
    _go(approach, _walk * approach, RecapGait.walk);
    _go(RecapPickup.curious, 0, RecapGait.stand);
    _go(RecapPickup.run, RecapPickup.runFor, RecapGait.run, Curves.easeInOut);
    lands[land].stands.add(_x);
    _step(land, start, [for (final l in lines) l.after(RecapPickup.held)],
        then: RecapGait.stand,
        atLeast: RecapPickup.held + celebration.length,
        talk: talk);
  }

  static const Map<String, RecapSeason> _skies = {
    'Hyderabad': RecapSeason.openSky,
    'Assam': RecapSeason.monsoon,
    'Madhya Pradesh': RecapSeason.autumn,
  };

  factory RecapJourney.from(RecapDataEntity data) {
    final journey = RecapJourney._();
    // A missed contest has a land only if they came back for a later one.
    final last = data.contests.lastIndexWhere((c) => c.joined);
    for (final contest in data.contests.take(last + 1)) {
      journey.lands
          .add(RecapLand(contest, _skies[contest.name] ?? RecapSeason.openSky));
    }
    var first = true, missed = false;
    for (var i = 0; i < journey.lands.length; i++) {
      final contest = journey.lands[i].contest;
      if (i == 0) {
        journey._step(
            0,
            journey._time,
            _staggered([
              const RecapContestLine(RecapStyle.small, RecapStrings.bigOnes),
              RecapContestLine(
                  RecapStyle.big, RecapStrings.place(contest.name)),
            ]));
      } else {
        journey._cross(i, data);
      }
      if (!contest.joined) {
        journey._missed(i);
      } else if (first) {
        journey._find(i, RecapItem.rocket, const RecapLiftOff(), [
          const RecapContestLine(RecapStyle.small, RecapStrings.firstLead),
          RecapContestLine(RecapStyle.number, '${data.firstContestDays}',
              at: 0.2, count: true),
          RecapContestLine(
              RecapStyle.small, RecapStrings.ofDays(data.firstContestLength),
              at: 0.4),
        ]);
        first = false;
      } else if (missed) {
        journey._find(i, RecapItem.yoyo, const RecapYoYo(), const [
          RecapContestLine(RecapStyle.small, RecapStrings.missedOne,
              at: RecapYoYo.drop),
          RecapContestLine(RecapStyle.big, RecapStrings.cameBack,
              at: RecapYoYo.back),
        ]);
      }
      missed = !contest.joined;
    }
    if (journey.lands.isNotEmpty) journey._finish(data);
    return journey;
  }

  /// Over the river to land [to], saying where from and where next.
  void _cross(int to, RecapDataEntity data) {
    final start = _time;
    final before = lands[to - 1].contest, next = lands[to].contest;
    final bridge = _x + 60;
    bridges.add(bridge);
    lands[to - 1].to = bridge + overlap;
    lands[to].from = bridge + bridgeLength - overlap;
    const distance = 60 + bridgeLength + 30;
    _go(distance / _crossing, distance, RecapGait.walk);
    _step(
        to - 1,
        start,
        _staggered([
          RecapContestLine(
              RecapStyle.small,
              before.joined
                  ? RecapStrings.landDone(before.name)
                  : RecapStrings.notForLong),
          RecapContestLine(RecapStyle.big, RecapStrings.nextStop(next.name)),
        ]));
  }

  /// He slows, stops and looks around.
  void _missed(int land) {
    final start = _time;
    _go(1.6, _walk * 0.8, RecapGait.walk, Curves.easeOut);
    lands[land].stands.add(_x);
    _step(
        land,
        start,
        _staggered([
          RecapContestLine(
              RecapStyle.big, RecapStrings.place(lands[land].contest.name)),
          const RecapContestLine(RecapStyle.small, RecapStrings.satOut),
        ]),
        then: RecapGait.look,
        atLeast: 3.6);
  }

  /// The medals, the rates and the crown, all on the last land.
  void _finish(RecapDataEntity data) {
    final land = lands.length - 1;
    if (data.medals > 0) {
      _step(
          land,
          _time,
          _staggered([
            RecapContestLine(RecapStyle.small,
                RecapStrings.tookHome(lands[land].contest.name)),
            RecapContestLine(RecapStyle.number, '${data.medals}', count: true),
            const RecapContestLine(RecapStyle.small, RecapStrings.medalsAfter),
          ]));
    }
    _step(
        land,
        _time,
        _staggered([
          const RecapContestLine(RecapStyle.small, RecapStrings.contestLead),
          RecapContestLine(RecapStyle.compare, '${data.contestHitRate}',
              other: '${data.otherHitRate}',
              suffix: RecapStrings.percent,
              count: true),
        ]));
    if (data.stateRank > 0) {
      _find(
          land,
          RecapItem.queencrown,
          const RecapCrowning(),
          [
            const RecapContestLine(RecapStyle.small, RecapStrings.ranked,
                at: RecapCrowning.settled),
            RecapContestLine(
                RecapStyle.number, RecapStrings.rank(data.stateRank),
                at: RecapCrowning.settled + 0.2, pop: true),
            const RecapContestLine(RecapStyle.small, RecapStrings.inState,
                at: RecapCrowning.settled + 0.4),
          ],
          talk: RecapStrings.pleaseWave);
    }
  }
}
