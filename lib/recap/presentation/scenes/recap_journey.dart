import 'dart:math';

import 'package:flutter/animation.dart';
import 'package:intl/intl.dart';
import 'package:koshiqa/recap/constants/recap_strings.dart';
import 'package:koshiqa/recap/constants/recap_timings.dart';
import 'package:koshiqa/recap/domain/entities/recap_data_entity.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_item_card.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_pickup.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_reaction.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_script.dart';
import 'package:koshiqa/recap/presentation/world/recap_world.dart';

/// One story of the walk, and one tap.
class RecapStep {
  const RecapStep(
      {required this.land,
      required this.start,
      required this.rest,
      required this.duration,
      this.cues = const [],
      this.months = const [],
      this.monthsAt = 0,
      this.monthsUntil = 0,
      this.tail = 0});

  final int land;

  /// When it begins on the journey's clock.
  final double start;

  /// When it waits for the tap, and when it is over.
  final double rest, duration;

  /// The stat blocks, timed from [start].
  final List<RecapCue> cues;

  /// The calendar rolled through on a bridge.
  final List<String> months;
  final double monthsAt, monthsUntil;

  /// How long he walks on after it, into the next chapter.
  final double tail;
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

  /// Where the camera stands for its opening scene, beside the welcome board.
  double? board;
}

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

  /// Every expression along the way.
  final List<RecapAct> acts = [];

  RecapAct? act(double time) =>
      acts.where((a) => time >= a.from && time < a.to).firstOrNull;

  static const double bridgeLength = 312, overlap = 40;

  /// The road before and after a bridge: enough that neither it nor the next
  /// land shows while he stands.
  static const double _approach = 230, _exit = 220;

  /// How far left of the middle he stands to share a scene with a board.
  static const double _left = -100;

  /// (from, to, offset before, offset after) as he moves across the screen.
  final List<(double, double, double, double)> _glides = [];

  /// How far he is from the middle of the screen.
  double aside(double time) {
    var at = 0.0;
    for (final (from, to, x0, x1) in _glides) {
      if (time < from) break;
      final p = Curves.easeInOut.transform(recapSpan(time, from, to));
      at = x0 + (x1 - x0) * p;
    }
    return at;
  }

  void _glide(double from, double seconds, double to) {
    final now = _glides.isEmpty ? 0.0 : _glides.last.$4;
    if (now != to) _glides.add((from, from + seconds, now, to));
  }
  static const double _walk = 50;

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
    if (seconds <= 1e-6) return;
    _moves.add(_Move(_time, _time + seconds, _x, _x + distance, gait, curve));
    _time += seconds;
    _x += distance;
  }

  void _stand(double until) => _go(until - _time, 0, RecapGait.stand);

  static double _wordsIn(String text) =>
      RecapTimings.wordEnter +
      (text.split(' ').length - 1) * RecapTimings.wordStagger;

  /// Closes a step that began at [start]: he stands until the tap, and through
  /// whatever the tap sets off.
  void _close(int land, double start, double rest,
      {double after = 0,
      List<RecapCue> cues = const [],
      List<String> months = const [],
      double monthsAt = 0,
      double monthsUntil = 0}) {
    final duration = rest + after;
    _stand(start + duration + RecapTimings.textLeave);
    steps.add(RecapStep(
        land: land,
        start: start,
        rest: rest,
        duration: duration,
        cues: cues,
        months: months,
        monthsAt: monthsAt,
        monthsUntil: monthsUntil));
  }

  static RecapCue _cue(RecapStat stat, double at, double until) =>
      RecapCue(RecapBeat.stat(stat), at, until);

  /// An item lying ahead, taken from [_time] on; its card then closes the step
  /// that began at [start].
  void _find(int land, double start, RecapCard card,
      {required RecapPose noticed,
      required RecapPose reacts,
      required RecapPose lifts,
      List<RecapCue> cues = const [],
      List<String> months = const [],
      double monthsAt = 0,
      double monthsUntil = 0,
      bool standing = false}) {
    final from = _time;
    final rest = from -
        start +
        RecapPickup.opens +
        card.settles +
        RecapTimings.settled;
    pickups.add(RecapPickup(card,
        start: from,
        // Across a standing scene it lies between him and the board.
        x: _x + (standing ? 7 : RecapPickup.distance + RecapPickup.reach),
        drop: start + rest,
        noticed: noticed,
        reacts: reacts,
        lifts: lifts));
    _stand(from + RecapPickup.walk);
    const walking = RecapPickup.arrive - RecapPickup.walk;
    if (standing) {
      _glide(_time, walking, 130 - 173);
      _go(walking, 0, RecapGait.walk);
    } else {
      _go(walking, RecapPickup.distance, RecapGait.walk, Curves.easeInOut);
    }
    _close(land, start, rest,
        after: RecapCard.fall,
        cues: cues,
        months: months,
        monthsAt: monthsAt,
        monthsUntil: monthsUntil);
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
        journey._open(data, contest);
      } else {
        journey._arrive(data, i, first: first, missed: missed);
      }
      if (contest.joined) first = false;
      missed = !contest.joined;
    }
    if (journey.lands.isNotEmpty) {
      // The first road begins at a ledge, where he lands.
      journey.lands.first.from = -53;
      journey._finish(data);
    }
    return journey;
  }

  RecapCard _rocket(RecapDataEntity data) => RecapCard.rocket(
      lead: RecapStrings.hitOn,
      tail: RecapStrings.firstTry(data.firstContestLength),
      count: data.firstContestDays,
      total: data.firstContestLength);

  /// The first land: what he joined, a nod, then the rocket.
  void _open(RecapDataEntity data, RecapContestEntity contest) {
    _go(1.6, _walk * 1.6, RecapGait.walk, Curves.easeInOut);
    const nod = 2.4, cleared = 4.8;
    final cue = _cue(
        RecapStat(RecapStrings.joinedIn(_month(contest.month)),
            big: RecapStrings.firstContest,
            closing: RecapStrings.noPressure(contest.days),
            leadAt: 0.3,
            numberAt: 0.9,
            closingAt: 1.9),
        0,
        cleared);
    if (!contest.joined) {
      _close(0, 0, cleared + RecapTimings.settled, cues: [cue]);
      return;
    }
    acts.add(const RecapAct(nod, nod + 0.7, RecapPose.proud, nod: true));
    _stand(cleared + 0.3);
    _find(0, 0, _rocket(data),
        noticed: RecapPose.starstruck,
        reacts: RecapPose.starstruck,
        lifts: RecapPose.cheer,
        cues: [cue]);
  }

  /// Over the bridge to land [to], the months rolling, and what happened there.
  void _arrive(RecapDataEntity data, int to,
      {required bool first, required bool missed}) {
    final start = _time;
    final leaving = lands[to - 1], land = lands[to];
    final bridge = _x + _approach;
    bridges.add(bridge);
    leaving.to = bridge + overlap;
    land.from = bridge + bridgeLength - overlap;
    const across = _approach + bridgeLength + _exit;
    halfway.add(_time +
        RecapTimings.bridgeCross *
            (_approach + bridgeLength / 2) /
            across);
    // Back to the middle as he sets off.
    _glide(_time, 1.5, 0);
    _go(RecapTimings.bridgeCross, across, RecapGait.walk);
    land.board = _x;
    final there = _time - start;
    // And to the left of the board as he arrives.
    _glide(_time - 1.2, 1.2, _left);
    final month = land.contest.month;
    final months = [
      for (var back = 2; back >= 0; back--) _month((month - back - 1) % 12 + 1),
    ];

    if (!land.contest.joined) {
      final ready = there + 0.3;
      const closing = 1.8;
      final rest = ready +
          closing +
          _wordsIn(RecapStrings.blameRain) +
          RecapTimings.settled;
      final look = start + ready + 0.7;
      // One small sad look to us.
      acts
        ..add(RecapAct(_time, look, RecapPose.side))
        ..add(RecapAct(look, look + 1.6, RecapPose.worried))
        ..add(RecapAct(
            look + 1.6, start + rest + RecapTimings.textLeave, RecapPose.side));
      _close(to, start, rest,
          months: months,
          monthsAt: 0.3,
          monthsUntil: there,
          cues: [
            _cue(
                RecapStat(RecapStrings.began(_month(month), land.contest.name),
                    big: RecapStrings.without,
                    closing: RecapStrings.blameRain,
                    numberAt: 0.7,
                    closingAt: closing),
                ready,
                rest),
          ]);
      return;
    }

    if (first || missed) {
      _stand(_time + 1.6);
      final before = lands[to - 1].contest;
      _find(
          to,
          start,
          first
              ? _rocket(data)
              : RecapCard.yoyo(
                  lead: RecapStrings.missed(before.name),
                  hero: RecapStrings.cameBack,
                  places: [
                  for (final l in lands.sublist(max(0, to - 2), to + 1))
                    l.contest.name,
                ]),
          noticed: first ? RecapPose.starstruck : RecapPose.suspicious,
          reacts: first ? RecapPose.starstruck : RecapPose.suspicious,
          lifts: first ? RecapPose.cheer : RecapPose.laugh,
          months: months,
          monthsAt: 0.3,
          monthsUntil: there,
          standing: true);
      return;
    }

    final at = there + 0.4;
    final rest = at + 1.4 + 1 + RecapTimings.settled;
    _close(to, start, rest,
        months: months,
        monthsAt: 0.3,
        monthsUntil: there,
        cues: [
          _cue(
              RecapStat(RecapStrings.rainAndAll,
                  number: '${land.contest.hitDays}',
                  closing: RecapStrings.ofDays(land.contest.days),
                  numberAt: 0.6,
                  closingAt: 1.4,
                  count: true),
              at,
              rest),
        ]);
  }

  /// The medals, the rates and the crown, all on the last land.
  void _finish(RecapDataEntity data) {
    final land = lands.length - 1;
    if (data.medals > 0) _medals(data, land);
    _rates(data, land);
    if (data.stateRank > 0) {
      final start = _time;
      _go(0.6, _walk * 0.6, RecapGait.walk, Curves.easeInOut);
      _find(
          land,
          start,
          RecapCard.crown(
              lead: RecapStrings.ranked(data.homeState),
              hero: '${RecapStrings.rankMark}${data.stateRank}',
              after: RecapStrings.pleaseWave),
          noticed: RecapPose.thinking,
          reacts: RecapPose.proud,
          lifts: RecapPose.proud);
    }
    _leave();
  }

  /// He walks on, along the same road, into the next chapter.
  void _leave() {
    const on = 1.4;
    final last = steps.removeLast();
    _go(on, _walk * on, RecapGait.walk);
    steps.add(RecapStep(
        land: last.land,
        start: last.start,
        rest: last.rest,
        duration: last.duration,
        cues: last.cues,
        months: last.months,
        monthsAt: last.monthsAt,
        monthsUntil: last.monthsUntil,
        tail: on));
  }

  void _medals(RecapDataEntity data, int land) {
    final start = _time;
    _glide(start, RecapTimings.moveBetween, 0);
    _go(RecapTimings.moveBetween, _walk * RecapTimings.moveBetween,
        RecapGait.walk, Curves.easeInOut);
    const hung = 1.4, closing = 2.8;
    final rest =
        closing + _wordsIn(RecapStrings.medalsAfter) + RecapTimings.settled;
    final places = [
      for (final l in lands)
        if (l.contest.joined) l.contest.name,
    ].take(min(2, data.medals)).toList();
    acts.add(RecapAct(
        start + hung, start + rest + RecapTimings.textLeave, RecapPose.proud));
    _close(land, start, rest, cues: [
      _cue(
          RecapStat(RecapStrings.cameHome,
              big: RecapStrings.medals(data.medals),
              closing: RecapStrings.medalsAfter,
              leadAt: 0.4,
              numberAt: 0.9,
              medals: places,
              medalsAt: hung,
              closingAt: closing),
          0,
          rest),
    ]);
  }

  /// One number in one spot: the everyday rate, then climbing to the contest
  /// one as he breaks into a run.
  void _rates(RecapDataEntity data, int land) {
    final start = _time;
    const swap = 1.9 + 1.5;
    _go(swap, _walk * swap, RecapGait.walk);
    _go(RecapTimings.statCount, 220, RecapGait.run, Curves.easeInOut);
    const rest = swap + RecapTimings.statCount + 0.4 + RecapTimings.settled;
    _close(land, start, rest, cues: [
      _cue(
          RecapStat(RecapStrings.regularLead,
              number: '${data.contestHitRate}',
              suffix: RecapStrings.percent,
              closing: RecapStrings.ofTheTime,
              from: data.otherHitRate,
              laterLead: RecapStrings.giveContest,
              laterClosing: RecapStrings.ofContestDays,
              swapAt: swap,
              leadAt: 0.4,
              numberAt: 0.8,
              closingAt: 1.2),
          0,
          rest),
    ]);
  }
}
