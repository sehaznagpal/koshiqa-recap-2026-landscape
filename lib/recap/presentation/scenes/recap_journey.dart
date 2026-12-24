import 'dart:math';

import 'package:flutter/animation.dart';
import 'package:intl/intl.dart';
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
enum RecapStyle { small, big, number, compare, months }

class RecapContestLine {
  const RecapContestLine(this.style, this.text,
      {this.at = 0,
      this.prefix = '',
      this.suffix = '',
      this.other = '',
      this.months = const [],
      this.count = false});
  final RecapStyle style;
  final String text, prefix, suffix;

  /// The smaller, faded number of a comparison.
  final String other;

  /// The months a calendar flips through.
  final List<String> months;

  /// Seconds into the screen.
  final double at;

  /// A number that rolls up.
  final bool count;

  /// Between one month and the next, and the flip itself.
  static const double monthEvery = 0.6, flip = 0.24;

  double get landed {
    if (count) return at + RecapTimings.countUp;
    if (months.isNotEmpty) return at + (months.length - 1) * monthEvery + flip;
    return at +
        RecapTimings.wordEnter +
        (text.split(' ').length - 1) * RecapTimings.wordStagger;
  }

  RecapContestLine after(double time) => RecapContestLine(style, text,
      at: at + time,
      prefix: prefix,
      suffix: suffix,
      other: other,
      months: months,
      count: count);
}

/// What one screen of the walk says.
class RecapStep {
  const RecapStep(
      {required this.land,
      required this.start,
      required this.duration,
      required this.lines,
      required this.textUntil,
      this.overview = false,
      this.cues = const []});

  final int land;

  /// When it begins on the journey's clock.
  final double start;
  final double duration, textUntil;
  final List<RecapContestLine> lines;

  /// The camera pulls back to show every land.
  final bool overview;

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

  /// Where the camera is as he steps onto it.
  double get arrival => from < -1e5 ? 0 : from;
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

  /// When he is halfway over each.
  final List<double> halfway = [];
  final List<_Move> _moves = [];

  static const double bridgeLength = 312, overlap = 40;

  /// Two and a half screens, the least a land may be.
  static const double landWidth = 900;
  static const double _walk = 60, _hold = 1.5, _stagger = 0.2;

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
      {RecapGait then = RecapGait.walk,
      double atLeast = 0,
      bool overview = false,
      String? talk}) {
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
        overview: overview,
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
    _step(land, start, [for (final l in lines) l.after(RecapPickup.held)],
        then: RecapGait.stand,
        atLeast: RecapPickup.held + celebration.length,
        talk: talk);
  }

  static const Map<String, RecapSeason> _skies = {
    'Hyderabad': RecapSeason.spring,
    'Assam': RecapSeason.monsoon,
    'Madhya Pradesh': RecapSeason.autumn,
  };

  static String _month(int month) =>
      DateFormat.MMMM().format(DateTime(2026, month));

  factory RecapJourney.from(RecapDataEntity data) {
    final journey = RecapJourney._();
    // A missed contest has a land only if they came back for a later one.
    final last = data.contests.lastIndexWhere((c) => c.joined);
    for (final contest in data.contests.take(last + 1)) {
      journey.lands
          .add(RecapLand(contest, _skies[contest.name] ?? RecapSeason.spring));
    }
    var first = true, missed = false;
    for (var i = 0; i < journey.lands.length; i++) {
      final contest = journey.lands[i].contest;
      if (i == 0) {
        journey._step(
            0,
            journey._time,
            _staggered([
              RecapContestLine(RecapStyle.small,
                  RecapStrings.firstEver(_month(contest.month))),
              RecapContestLine(
                  RecapStyle.big, RecapStrings.sureWhyNot(contest.days)),
            ]));
      } else {
        journey._cross(i);
      }
      if (!contest.joined) {
        journey._missed(i);
      } else if (first) {
        journey._find(i, RecapItem.rocket, const RecapLiftOff(), [
          const RecapContestLine(RecapStyle.small, RecapStrings.hitOn),
          RecapContestLine(RecapStyle.number, '${data.firstContestDays}',
              at: 0.2, count: true),
          RecapContestLine(
              RecapStyle.small, RecapStrings.firstTry(data.firstContestLength),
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
      } else if (i > 0) {
        journey._step(
            i,
            journey._time,
            _staggered([
              const RecapContestLine(RecapStyle.small, RecapStrings.rainAndAll),
              RecapContestLine(RecapStyle.number, '${contest.hitDays}',
                  count: true),
              RecapContestLine(
                  RecapStyle.small, RecapStrings.ofDays(contest.days)),
            ]));
      }
      missed = !contest.joined;
    }
    if (journey.lands.isNotEmpty) journey._finish(data);
    return journey;
  }

  /// To the end of the land, then over to land [to] while the months turn.
  void _cross(int to) {
    final start = _time;
    final leaving = lands[to - 1];
    final short = leaving.arrival + landWidth - (_x + 60 + overlap);
    if (short > 0) _go(short / 110, short, RecapGait.walk);
    final waited = _time - start;
    final bridge = _x + 60;
    bridges.add(bridge);
    leaving.to = bridge + overlap;
    lands[to].from = bridge + bridgeLength - overlap;
    halfway.add(_time + 1.55);
    if (to == 1) {
      // The plank goes and he hurries.
      _go(1.55, 216, RecapGait.walk);
      _go(1.1, 186, RecapGait.run);
    } else {
      _go(1.55, 216, RecapGait.walk);
      _go(1.3, 186, RecapGait.walk);
    }
    final month = lands[to].contest.month;
    _step(to - 1, start, [
      RecapContestLine(RecapStyle.months, '', at: waited + 0.1, months: [
        for (var back = 2; back >= 0; back--)
          _month((month - back - 1) % 12 + 1),
      ]),
      RecapContestLine(RecapStyle.small,
          to == 1 ? RecapStrings.newRoad : RecapStrings.neverAway,
          at: waited + 0.4),
    ]);
  }

  /// He slows, stops and looks around.
  void _missed(int land) {
    final start = _time;
    _go(1.4, _walk * 0.7, RecapGait.walk, Curves.easeOut);
    _step(
        land,
        start,
        _staggered(const [
          RecapContestLine(RecapStyle.small, RecapStrings.chaiReady),
          RecapContestLine(RecapStyle.big, RecapStrings.youWerent),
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
            const RecapContestLine(RecapStyle.small, RecapStrings.tookHome),
            RecapContestLine(RecapStyle.number, '${data.medals}', count: true),
            const RecapContestLine(RecapStyle.small, RecapStrings.medalsAfter),
          ]),
          then: RecapGait.stand,
          overview: true);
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
            RecapContestLine(
                RecapStyle.small, RecapStrings.ranked(data.homeState),
                at: RecapCrowning.settled),
            RecapContestLine(RecapStyle.number, '${data.stateRank}',
                prefix: RecapStrings.rankMark,
                at: RecapCrowning.settled + 0.2,
                count: true),
          ],
          talk: RecapStrings.pleaseWave);
    }
  }
}
