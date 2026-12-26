import 'dart:math';

import 'package:flutter/animation.dart';
import 'package:intl/intl.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/constants/recap_strings.dart';
import 'package:koshiqa/recap/constants/recap_timings.dart';
import 'package:koshiqa/recap/constants/recap_type.dart';
import 'package:koshiqa/recap/domain/entities/recap_data_entity.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_item_show.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_pickup.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_reaction.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_script.dart';
import 'package:koshiqa/recap/presentation/type/recap_part.dart';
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
      this.tail = 0,
      this.item = false});

  /// Whether an item is found on it, so a tap may hurry it along.
  final bool item;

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
  const _Move(this.from, this.to, this.x0, this.x1, this.h0, this.h1,
      this.gait, this.curve);
  final double from, to;

  /// The camera, and where he is across the screen. Their sum is where he is
  /// in the world.
  final double x0, x1, h0, h1;
  final RecapGait gait;
  final Curve curve;
}

/// One pace, eased at its ends.
class _Steady extends Curve {
  const _Steady(this.whole);
  final double whole;

  @override
  double transformInternal(double t) => recapSteady(t * whole, whole);
}

/// Sets off at full pace and comes to rest.
class _Settling extends Curve {
  const _Settling();

  @override
  double transformInternal(double t) => t * (2 - t);
}

/// An item lying in the world, noticed at [start].
class RecapFind {
  const RecapFind(this.item,
      {required this.start,
      required this.x,
      required this.drop,
      required this.noticed,
      required this.reacts});

  final RecapItem item;
  final double start, x;

  /// When the tap sends its words away.
  final double drop;

  /// His face as he notices it, and once it is his.
  final RecapPose noticed, reacts;
}

/// The walk across every land, planned ahead so that any moment of it can be
/// drawn. The camera follows him, and he only ever goes forward.
class RecapJourney {
  RecapJourney._(this.startsAt) : _h = startsAt;

  final List<RecapLand> lands = [];
  final List<RecapStep> steps = [];
  final List<RecapFind> pickups = [];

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

  /// Where the bridge he arrived by starts, ending at the first land.
  double get entry => lands.first.from + overlap - entryLength;

  /// That one bridge is shorter than those between contests.
  static const double entryLength = 200;

  /// The road before and after a bridge: enough that neither it nor the next
  /// land shows while he stands.
  static const double _approach = 230, _exit = 220;

  static const double _walk = 50;

  /// Across the screen: in the middle for a stat, and further back with an
  /// item ahead of him.
  static const double _middle = RecapDimens.designWidth / 2;
  static const double _back = RecapPickup.from;

  /// Where he is across the screen as he steps into the first land, and the
  /// pace he arrives at.
  final double startsAt;
  static const double pace = 80;

  double _time = 0, _x = 0, _h;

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

  double _progress(_Move m, double time) =>
      m.curve.transform(recapSpan(time, m.from, m.to));

  double _at(double time) {
    final m = _move(time);
    return m.x0 + (m.x1 - m.x0) * _progress(m, time);
  }

  /// Where he is across the screen.
  double across(double time) {
    final m = _move(time);
    return m.h0 + (m.h1 - m.h0) * _progress(m, time);
  }

  RecapGait gait(double time) =>
      time >= _moves.last.to ? RecapGait.stand : _move(time).gait;

  /// Moves the camera [distance], and him to [to] across the screen.
  void _go(double seconds, double distance, RecapGait gait,
      {Curve curve = Curves.linear, double? to}) {
    if (seconds <= 1e-6) return;
    final h = to ?? _h;
    assert(distance + h - _h >= 0, 'He never steps back.');
    _moves.add(_Move(_time, _time + seconds, _x, _x + distance, _h, h,
        gait, curve));
    _time += seconds;
    _x += distance;
    _h = h;
  }

  void _stand(double until) => _go(until - _time, 0, RecapGait.stand);

  /// Closes a step that began at [start]: he stands until the tap, and through
  /// whatever the tap sets off.
  void _close(int land, double start, double rest,
      {double after = 0,
      List<RecapCue> cues = const [],
      List<String> months = const [],
      double monthsAt = 0,
      double monthsUntil = 0,
      bool item = false}) {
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
        monthsUntil: monthsUntil,
        item: item));
  }

  static RecapCue _cue(RecapStat stat, double at, double until) =>
      RecapCue(RecapBeat.stat(stat), at, until);

  /// An item lying ahead, noticed from [_time] on, which closes the step that
  /// began at [start]. The camera has already stopped.
  void _find(int land, double start, RecapItem item,
      {required RecapPose noticed,
      required RecapPose reacts,
      List<RecapCue> cues = const [],
      List<String> months = const [],
      double monthsAt = 0,
      double monthsUntil = 0}) {
    assert(_h == _back);
    final from = _time;
    final rest =
        from - start + RecapPickup.arrive + RecapItemShow.settled(item);
    pickups.add(RecapFind(item,
        start: from,
        x: _x + RecapPickup.lies - RecapDimens.tortyX,
        drop: start + rest,
        noticed: noticed,
        reacts: reacts));
    _stand(from + RecapPickup.notice);
    _go(RecapPickup.walk, 0, RecapGait.walk,
        curve: const _Steady(RecapPickup.walk), to: RecapPickup.stop);
    _close(land, start, rest,
        after: 0.3,
        cues: cues,
        months: months,
        monthsAt: monthsAt,
        monthsUntil: monthsUntil,
        item: true);
  }

  static const Map<String, RecapSeason> _skies = {
    'Hyderabad': RecapSeason.spring,
    'Assam': RecapSeason.monsoon,
    'Madhya Pradesh': RecapSeason.autumn,
  };

  /// Assam's words settle, slower and softer.
  static RecapEnter _enter(RecapLand land, RecapEnter otherwise) =>
      land.season == RecapSeason.monsoon ? RecapEnter.settle : otherwise;

  static String _month(int month) =>
      DateFormat.MMMM().format(DateTime(2026, month));

  factory RecapJourney.from(RecapDataEntity data) {
    // A missed contest has a land only if they came back for a later one.
    final last = data.contests.lastIndexWhere((c) => c.joined);
    final rocket = data.contests.isNotEmpty && data.contests.first.joined;
    final journey = RecapJourney._(rocket ? _back : _middle);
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
      // The first road begins at the ledge, where the bridge in ends.
      journey.lands.first.from = -53;
      journey._finish(data);
    }
    return journey;
  }

  /// The first land: what he joined, a nod, then the rocket.
  void _open(RecapDataEntity data, RecapContestEntity contest) {
    // Straight on off the bridge, coming to rest.
    _go(2, pace, RecapGait.walk, curve: const _Settling());
    const nod = 2.4, cleared = 4.8;
    // Gone as he arrives beside the rocket.
    final cueEnds =
        contest.joined ? cleared + 0.3 + RecapPickup.arrive : cleared;
    final cue = _cue(
        RecapStat([
          RecapPart(RecapStrings.joined(_month(contest.month)), RecapRole.lead,
              at: 0.3),
          const RecapPart(RecapStrings.firstContest, RecapRole.phrase,
              at: 0.9, fill: RecapFill.white, enter: RecapEnter.sweep),
        ]),
        0,
        cueEnds);
    if (!contest.joined) {
      // What he makes of it, once it has landed.
      final said = RecapCue(
          RecapBeat.talk(RecapStrings.noPressure(contest.days)), 2.1, cleared);
      _close(0, 0, cleared + RecapTimings.settled, cues: [cue, said]);
      return;
    }
    acts.add(const RecapAct(nod, nod + 0.7, RecapPose.proud, nod: true));
    _stand(cleared + 0.3);
    _find(0, 0, RecapItem.rocket,
        noticed: RecapPose.starstruck,
        reacts: RecapPose.starstruck,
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
    final item = land.contest.joined && (first || missed);
    _go(RecapTimings.bridgeCross, across, RecapGait.walk,
        to: item ? _back : _middle);
    land.board = _x;
    final there = _time - start;
    final month = land.contest.month;
    final months = [
      for (var back = 2; back >= 0; back--) _month((month - back - 1) % 12 + 1),
    ];

    if (!land.contest.joined) {
      final ready = there + 0.3;
      const comfort = 1.7;
      // 0.6 after "It's okay." has landed.
      const saidAt = comfort + 1.1;
      final rest = ready +
          saidAt +
          recapTalkLength(RecapStrings.blameRain) +
          RecapTimings.settled;
      final look = start + ready + 0.7;
      // One small sad look to us, then a little smile.
      final smile = start + ready + comfort;
      acts
        ..add(RecapAct(_time, look, RecapPose.side))
        ..add(RecapAct(look, smile, RecapPose.worried))
        ..add(RecapAct(
            smile, start + rest + RecapTimings.textLeave, RecapPose.happy));
      _close(to, start, rest,
          months: months,
          monthsAt: 0.3,
          monthsUntil: there,
          cues: [
            _cue(
                RecapStat([
                  RecapPart(
                      RecapStrings.satOut(_month(month), land.contest.name),
                      RecapRole.lead,
                      at: 0.1,
                      enter: _enter(land, RecapEnter.rise)),
                  RecapPart(RecapStrings.itsOkay, RecapRole.phrase,
                      at: comfort,
                      fill: RecapFill.white,
                      enter: _enter(land, RecapEnter.rise)),
                ], lulls: true),
                ready,
                rest),
            RecapCue(const RecapBeat.talk(RecapStrings.blameRain),
                ready + saidAt, rest),
          ]);
      return;
    }

    if (first || missed) {
      _stand(_time + 1.6);
      _find(
          to,
          start,
          first ? RecapItem.rocket : RecapItem.yoyo,
          noticed: first ? RecapPose.starstruck : RecapPose.suspicious,
          reacts: first ? RecapPose.starstruck : RecapPose.suspicious,
          months: months,
          monthsAt: 0.3,
          monthsUntil: there);
      return;
    }

    final at = there + 0.4;
    final rest = at + 1.3 + RecapTimings.settled;
    _close(to, start, rest,
        months: months,
        monthsAt: 0.3,
        monthsUntil: there,
        cues: [
          _cue(
              RecapStat([
                RecapPart(RecapStrings.rainAndAll, RecapRole.lead,
                    at: 0.1, enter: _enter(land, RecapEnter.rise)),
                RecapPart('${land.contest.hitDays}', RecapRole.number,
                    at: 0.6,
                    fill: RecapFill.colour,
                    enter: _enter(
                        land,
                        land.contest.hitDays < 20
                            ? RecapEnter.spring
                            : RecapEnter.rise)),
                RecapPart(
                    RecapStrings.ofDays(land.contest.days), RecapRole.lead,
                    at: 0.8, enter: _enter(land, RecapEnter.rise)),
              ]),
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
      _go(2.2, 200, RecapGait.walk,
          curve: const _Steady(2.2), to: _back);
      _find(
          land,
          start,
          RecapItem.queencrown,
          noticed: RecapPose.thinking,
          reacts: RecapPose.proud);
    }
    _leave();
  }

  /// He walks on, along the same road, into the next chapter.
  void _leave() {
    const on = 1.8;
    final last = steps.removeLast();
    _go(on, _walk * on, RecapGait.walk, to: _middle);
    steps.add(RecapStep(
        land: last.land,
        start: last.start,
        rest: last.rest,
        duration: last.duration,
        cues: last.cues,
        months: last.months,
        monthsAt: last.monthsAt,
        monthsUntil: last.monthsUntil,
        tail: on,
        item: last.item));
  }

  void _medals(RecapDataEntity data, int land) {
    final start = _time;
    // The welcome board is well behind him before anything is said.
    final board = lands[land].board;
    final past =
        board == null ? 0.0 : board + RecapDimens.designWidth - _x;
    // Brisk, at no more than 18 frames a second.
    final far = max(past, _walk * 1.5);
    _go(max(1.5, far / 80), far, RecapGait.walk, to: _middle);
    final cleared = _time - start;
    final rest = cleared + 1.3 + RecapTimings.settled;
    acts.add(RecapAct(start + cleared + 1,
        start + rest + RecapTimings.textLeave, RecapPose.proud));
    _close(land, start, rest, cues: [
      _cue(
          RecapStat([
            RecapPart('${data.medals}', RecapRole.number,
                at: 0.4, fill: RecapFill.colour, enter: RecapEnter.spring),
            RecapPart(RecapStrings.medalsHome(data.medals), RecapRole.lead,
                at: 0.8),
          ]),
          cleared,
          rest),
    ]);
  }

  /// One number in one spot: the everyday rate, then climbing to the contest
  /// one as he breaks into a run.
  void _rates(RecapDataEntity data, int land) {
    final start = _time;
    // The question holds a moment before the number moves.
    const swap = 2.2;
    _go(swap, _walk * swap, RecapGait.walk, to: _middle);
    _go(RecapTimings.statCount, 220, RecapGait.run, curve: Curves.easeInOut);
    // The last line follows once the number has landed.
    const rest = swap + RecapTimings.statCount + 0.4;
    _close(land, start, rest, cues: [
      _cue(
          RecapStat.heatMap(RecapHeat(
              without: data.otherHitRate,
              during: data.contestHitRate,
              at: 0.4,
              swapAt: swap)),
          0,
          rest),
    ]);
  }
}
