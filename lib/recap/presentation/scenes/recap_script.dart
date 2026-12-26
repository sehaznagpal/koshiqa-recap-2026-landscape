import 'dart:math';

import 'package:intl/intl.dart';
import 'package:koshiqa/recap/constants/recap_strings.dart';
import 'package:koshiqa/recap/constants/recap_timings.dart';
import 'package:koshiqa/recap/constants/recap_type.dart';
import 'package:koshiqa/recap/domain/entities/recap_data_entity.dart';
import 'package:koshiqa/recap/presentation/type/recap_digits.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_calendar.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_hill_view.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_item_show.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_village_view.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_pattern_view.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_pickup.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_scene.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_side_view.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_trophy.dart';
import 'package:koshiqa/recap/presentation/type/recap_part.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_journey.dart';
import 'package:koshiqa/recap/presentation/world/recap_world.dart';

int _words(String text) =>
    text.split(RegExp(r'\s+')).where((word) => word.isNotEmpty).length;

/// The two heat maps: without a contest from [at], with one from [swapAt].
class RecapHeat {
  const RecapHeat(
      {required this.without,
      required this.during,
      required this.at,
      required this.swapAt});

  final int without, during;
  final double at, swapAt;
}

/// What a stat screen shows, with each part's time after it begins.
class RecapStat {
  const RecapStat(this.parts, {this.lulls = false}) : heat = null;
  const RecapStat.heatMap(RecapHeat this.heat)
      : parts = const [],
        lulls = false;

  final List<RecapPart> parts;
  final RecapHeat? heat;

  /// Whether the weather eases off while it is read.
  final bool lulls;

  String get label => heat == null
      ? parts
          .map((part) => [
                part.text.replaceAll('\n', ' '),
                if (part.unit case final unit?) unit,
              ].join(' '))
          .where((text) => text.isNotEmpty)
          .join(' ')
      : [
          RecapStrings.heatTitle,
          RecapStrings.heatBlock,
          RecapStrings.heatDays,
          RecapStrings.heatWithout,
          RecapStrings.heatRate(heat!.without),
          RecapStrings.heatWith,
          RecapStrings.heatRate(heat!.during),
        ].join(' ');
}

/// When each letter of [talk] is typed, from when he starts.
List<double> recapTalkTimes(String talk) {
  final times = [0.0];
  for (var i = 1; i < talk.length; i++) {
    final paused = '.?,'.contains(talk[i - 1]);
    times.add(times.last +
        RecapTimings.talkLetter +
        (paused ? RecapTimings.talkPause : 0));
  }
  return times;
}

/// From the box opening to its last letter being in.
double recapTalkLength(String talk) =>
    RecapTimings.dialogOpen +
    recapTalkTimes(talk).last +
    RecapTimings.talkLetter;

/// One idea: the title, a stat, or Torty talking.
class RecapBeat {
  const RecapBeat.title()
      : talk = null,
        stat = null,
        typed = false;
  const RecapBeat.talk(String this.talk, {this.typed = false}) : stat = null;
  const RecapBeat.stat(RecapStat this.stat)
      : talk = null,
        typed = false;
  final String? talk;
  final RecapStat? stat;

  /// Said a word at a time.
  final bool typed;

  bool get isTitle => talk == null && stat == null;

  /// Seconds until everything is in.
  double get enter {
    if (talk case final said?) return recapTalkLength(said);
    if (stat case final stat?) {
      return stat.parts.fold(0.0, (a, part) => max(a, part.at)) +
          RecapTimings.wordEnter;
    }
    return RecapTimings.wordEnter + 3 * RecapTimings.lineStagger;
  }

  int get words {
    if (talk case final said?) return _words(said);
    return _words(stat?.label ?? '');
  }
}

/// A beat placed in time. It stays until [until], or as long as the screen.
class RecapCue {
  const RecapCue(this.beat, this.at, this.until);
  final RecapBeat beat;
  final double at, until;
}

/// Beats one after another: each leaves fully, Torty walks alone for a moment,
/// then the next comes in. Returns them with the time the last is done.
(List<RecapCue>, double) recapSequence(List<RecapBeat> beats,
    {double from = 0}) {
  final cues = <RecapCue>[];
  var at = from, end = from;
  for (final beat in beats) {
    end = at + beat.enter + RecapTimings.hold(beat.words);
    cues.add(RecapCue(beat, at, end));
    at = end + RecapTimings.textLeave + RecapTimings.quiet;
  }
  return (cues, end);
}

/// The screen after the last chapter's story.
enum RecapEnding { card }

/// One screen. Later chapters only add entries to [recapScript].
class RecapScreenSpec {
  const RecapScreenSpec({
    required this.chapter,
    required this.duration,
    this.seasons = const [(0, RecapSeason.openSky)],
    this.blend = RecapTimings.themeBlend,
    this.speeds = const [(0, 0)],
    this.poses = const [],
    this.emotes = const [],
    this.cues = const [],
    this.pressAt,
    this.village,
    this.hill,
    this.leg,
    this.side,
    this.fromDark = false,
    this.glimmer = 0,
    this.walkOff = true,
    this.tail,
    this.ending,
    this.dawn,
    this.walkIn = true,
    this.stops,
    this.trophy,
    this.lying,
    this.handoff,
    this.pattern,
  });

  /// Which of Your pattern's screens this is.
  final RecapBeatOfDay? pattern;

  /// Set where the beats are timed by hand, at their own pace.
  final List<RecapStop>? stops;
  final RecapTrophy? trophy;

  /// When the trophy waiting ahead on the path comes to rest.
  final double? lying;

  /// The walk it hands over to without a cut.
  final (RecapJourney, int)? handoff;

  final RecapEnding? ending;

  /// (from, to) as the sun comes up.
  final (double, double)? dawn;

  /// Whether he walks in when this one begins a chapter.
  final bool walkIn;

  /// How many fireflies are out, 0 to 1.
  final double glimmer;

  /// Whether he leaves the screen when this one ends a chapter, and how long
  /// the walk goes on after the text if not the usual.
  final bool walkOff;
  final double? tail;

  /// Which of Side stuff's screens this is.
  final int? side;

  /// Whether it opens out of the dark of the tunnel before it.
  final bool fromDark;

  final int chapter;

  /// When the screen starts to leave.
  final double duration;

  /// Each entry holds from its time onwards.
  final List<(double, RecapSeason)> seasons;

  /// Seconds one season takes to turn into the next.
  final double blend;
  final List<(double, double)> speeds;

  /// How Torty stands, when not walking.
  final List<(double, RecapPose)> poses;

  /// (from, to, pose) shown even while he is walking.
  final List<(double, double, RecapPose)> emotes;
  final List<RecapCue> cues;

  /// When the on-screen button presses itself.
  final double? pressAt;
  /// Which of Community's or Koshiqa's screens this is.
  final RecapVillageBeat? village;
  final RecapHillBeat? hill;

  /// This screen's stretch of the walk across the contest lands.
  final (RecapJourney, int)? leg;

  static T at<T>(List<(double, T)> keys, double time) {
    var value = keys.first.$2;
    for (final (from, next) in keys) {
      if (time >= from) value = next;
    }
    return value;
  }
}

List<RecapScreenSpec> recapScript(RecapDataEntity data) {
  final journey = RecapJourney.from(data);
  return [
    ..._totals(data, journey.lands.isEmpty ? null : (journey, 0)),
    ..._contests(journey),
    ..._pattern(data),
    ..._sideStuff(data),
    ..._community(data),
    ..._koshiqa(data),
    ..._ending(data),
  ];
}

/// After a stat lands, before Torty has his say.
const double _beforeSaying = 0.6;

/// The steps screen: when the walk and the number begin, and have landed.
const double _rollAt = 1.9, _landed = 3.5;

/// When the first thought of it goes, and the second comes.
const double _turn = 1.45, _thenAt = 1.7;

/// A screen holding one stat, waiting for its tap once [settled] and Torty has
/// [said] what he thinks of it.
RecapScreenSpec _stat(RecapStat stat, double settled,
    {required String said,
    bool walking = true,
    bool lying = false,
    RecapSeason season = RecapSeason.openSky,
    double blend = RecapTimings.themeBlend}) {
  final saidAt = settled + _beforeSaying;
  final rest = saidAt + recapTalkLength(said) + RecapTimings.settled;
  return RecapScreenSpec(
    chapter: 0,
    duration: rest,
    seasons: [(0, season)],
    blend: blend,
    speeds: [
      // With an item coming into view, the screen moves him itself.
      (0, lying ? 0 : RecapTimings.walkSpeed),
      if (!walking) (settled, 0),
    ],
    cues: [
      RecapCue(RecapBeat.stat(stat), 0, rest),
      RecapCue(RecapBeat.talk(said), saidAt, rest),
    ],
    stops: [RecapStop(rest, rest)],
    lying: lying ? settled : null,
  );
}

/// The ground that passes as he crosses into the next land, which begins off
/// the screen.
const double recapBridgeGround = 490;

/// From his first step to the next land: one walk at one pace, from where he
/// picked the trophy up to [to] across the screen.
double recapCrossing(double to) =>
    (recapBridgeGround + to - RecapPickup.stop) / RecapJourney.pace + 0.3;

/// The season of the month the biggest day fell in.
RecapSeason recapSeasonOf(DateTime date) => switch (date.month) {
      12 || 1 => RecapSeason.winter,
      2 || 3 => RecapSeason.blossom,
      4 || 5 || 6 => RecapSeason.openSky,
      7 || 8 || 9 => RecapSeason.monsoon,
      _ => RecapSeason.autumn,
    };

/// How long the season takes to turn as he walks to the biggest day.
const double _seasonTurn = 2;

/// Chapter 1: one stat to a tap, a winter welcome and then open, sunny land.
List<RecapScreenSpec> _totals(
    RecapDataEntity data, (RecapJourney, int)? onward) {
  final number = NumberFormat.decimalPattern('en_IN');
  final best = data.bestDay;
  const winter = [(0.0, RecapSeason.winter)];
  final ahead = data.percentile >= 99
      ? RecapStrings.topOne
      : (data.percentile >= 90
          ? RecapStrings.aheadOf(data.percentile)
          : RecapStrings.howFar(data.totalSteps));
  const stepsSaidAt = _landed + _beforeSaying;
  final season =
      best == null ? RecapSeason.openSky : recapSeasonOf(best.date);
  // The date waits for its season.
  final dated = season == RecapSeason.openSky ? 0.2 : _seasonTurn;
  final stepsRest =
      stepsSaidAt + recapTalkLength(ahead) + RecapTimings.settled;

  final hello = RecapStrings.hello(data.userName);
  final helloOut = recapTalkLength(hello) + RecapTimings.greetingHold;
  final titleAt = helloOut + RecapTimings.textLeave;
  final titleRest = titleAt +
      3 * RecapTimings.lineStagger +
      RecapTimings.wordEnter +
      RecapTimings.settled;

  // The trophy screen.
  final drop = RecapPickup.arrive + RecapItemShow.settled(RecapItem.trophy);
  final talkAt = drop + RecapTrophy.setsOff;
  final talkRest = talkAt +
      recapTalkLength(RecapStrings.crossOver) +
      RecapTimings.settled;
  // With a bridge ahead he talks as he walks, and no tap follows.
  final across = talkAt + recapCrossing(onward?.$1.startsAt ?? 0);

  return [
    // 1. Greeting, flowing into the title; the tap turns the whole screen over
    RecapScreenSpec(
      chapter: 0,
      duration: titleRest + RecapTimings.pressDown,
      seasons: winter,
      // One wave as he appears, then his usual idle.
      poses: const [
        (0, RecapPose.happy),
        (RecapTimings.dialogOpen, RecapPose.wave),
        (1, RecapPose.happy),
      ],
      cues: [
        RecapCue(RecapBeat.talk(hello, typed: true), 0, helloOut),
        RecapCue(const RecapBeat.title(), titleAt,
            titleRest + RecapTimings.pressDown),
      ],
      pressAt: titleRest,
      stops: [RecapStop(titleRest, titleRest, own: true)],
    ),
    // 2. Steps: a single step, then the walk while the number rolls
    RecapScreenSpec(
      chapter: 0,
      duration: stepsRest,
      speeds: const [
        (0, 0),
        // His one step lands as "one step" comes in.
        (0.25, RecapTimings.walkSpeed),
        (0.65, 0),
        (_rollAt, RecapTimings.walkSpeed),
        // Slowing, to stop as the number lands.
        (_rollAt + 1, RecapTimings.walkSpeed / 2),
        (_rollAt + 1.3, 0),
      ],
      cues: [
        const RecapCue(
            RecapBeat.stat(RecapStat([
              RecapPart(RecapStrings.stepsLead, RecapRole.lead,
                  at: 0.1, enter: RecapEnter.words),
              RecapPart(RecapStrings.oneStep, RecapRole.phrase,
                  at: 0.55, fill: RecapFill.white),
            ])),
            0,
            _turn),
        RecapCue(
            RecapBeat.stat(RecapStat([
              const RecapPart(RecapStrings.youWalked, RecapRole.lead),
              RecapPart(number.format(data.totalSteps), RecapRole.number,
                  at: _rollAt - _thenAt,
                  fill: RecapFill.colour,
                  enter: RecapEnter.countUp),
              const RecapPart(RecapStrings.stepsYear, RecapRole.lead,
                  at: _rollAt - _thenAt + RecapDigits.countLands,
                  enter: RecapEnter.fade),
            ])),
            _thenAt,
            stepsRest),
        RecapCue(RecapBeat.talk(ahead), stepsSaidAt, stepsRest),
      ],
      stops: [RecapStop(stepsRest, stepsRest)],
    ),
    // 3. Active days
    _stat(
        RecapStat([
          RecapPart(number.format(data.activeDays), RecapRole.number,
              at: 0.2,
              fill: RecapFill.colour,
              enter: RecapEnter.rollIn,
              unit: RecapStrings.daysWord),
          const RecapPart(RecapStrings.daysShowed, RecapRole.support,
              at: 1.9, enter: RecapEnter.fade),
        ]),
        2.25,
        walking: false,
        said: RecapStrings.daysManaged,
        lying: best == null),
    // 4. Biggest day, with the trophy ahead
    if (best != null)
      _stat(
          RecapStat([
            const RecapPart(RecapStrings.bestAsk, RecapRole.lead, at: 0.1),
            recapCalendarPart(best.date, at: dated),
            RecapPart(number.format(best.steps), RecapRole.number,
                at: dated + 0.84,
                fill: RecapFill.colour,
                enter: RecapEnter.grow,
                unit: RecapStrings.bestUnit,
                gap: RecapSpace.x20),
          ]),
          dated + 2.45,
          season: season,
          blend: _seasonTurn,
          said: RecapStrings.bestAside,
          walking: false,
          lying: true),
    // 5. The streak trophy, then 6. into Contests
    RecapScreenSpec(
      chapter: 0,
      duration: onward == null ? talkRest : across - RecapTimings.textLeave,
      trophy: RecapTrophy(drop: drop),
      seasons: [(0, season)],
      cues: [
        RecapCue(
            const RecapBeat.talk(RecapStrings.crossOver),
            talkAt,
            // Closed just before he steps off.
            onward == null ? talkRest : across - 0.4),
      ],
      stops: [
        RecapStop(drop, drop, skips: true),
        if (onward == null) RecapStop(talkRest, talkRest),
      ],
      handoff: onward,
      walkOff: false,
      // With no land to cross to, a walk back to the middle.
      tail: onward == null ? 1.6 : 0,
    ),
  ];
}

/// Down the hill into the morning, then everything goes into the album.
List<RecapScreenSpec> _ending(RecapDataEntity data) {
  // The words land, hold, and then he asks.
  final end = max(
      RecapHillView.arrives + 0.2,
      RecapHillView.asks +
          recapTalkLength(RecapStrings.sameTime) +
          RecapTimings.settled);

  return [
    RecapScreenSpec(
      chapter: 6,
      duration: end,
      walkIn: false,
      // He walks off on the card's screen.
      walkOff: false,
      hill: RecapHillBeat.down,
      cues: [
        RecapCue(const RecapBeat.talk(RecapStrings.sameTime),
            RecapHillView.asks, end),
      ],
      stops: [RecapStop(end, end)],
    ),
    const RecapScreenSpec(
      chapter: 6,
      duration: RecapTimings.forever,
      dawn: (-1, 0),
      walkOff: false,
      tail: 0,
      ending: RecapEnding.card,
    ),
  ];
}

/// Chapter 5: golden hour deepening towards midnight as others join him.
List<RecapScreenSpec> _community(RecapDataEntity data) {
  return [
    for (final (beat, rest) in [
      for (final beat in RecapVillageBeat.values) (beat, beat.restFor(data))
    ])
      RecapScreenSpec(
        chapter: 4,
        duration: rest,
        seasons: const [(0, RecapSeason.dusk)],
        stops: [
          RecapStop(rest, rest, skips: beat != RecapVillageBeat.team),
        ],
        tail: beat.tailFor(data),
        village: beat,
        fromDark: beat == RecapVillageBeat.team,
        walkIn: false,
        walkOff: false,
      ),
  ];
}

List<RecapScreenSpec> _koshiqa(RecapDataEntity data) {
  return [
    // The path belongs to the ending.
    for (final beat in [RecapHillBeat.steps, RecapHillBeat.trees])
      RecapScreenSpec(
        chapter: 5,
        duration: RecapHillView.restFor(beat, data),
        seasons: const [(0, RecapSeason.midnight)],
        stops: [
          RecapStop(RecapHillView.restFor(beat, data),
              RecapHillView.restFor(beat, data)),
        ],
        tail: beat == RecapHillBeat.trees
            ? RecapHillView.tiltTail
            : RecapHillView.tail,
        hill: beat,
        walkIn: false,
        walkOff: false,
      ),
  ];
}

/// Chapter 4: a climb, one cloud bar per item found along the way.
List<RecapScreenSpec> _sideStuff(RecapDataEntity data) {
  final items = recapSideItems(data);
  if (items.isEmpty) return const [];
  return [
    // One screen to an item, then the way down, which plays by itself.
    for (var step = 0; step <= items.length; step++)
      RecapScreenSpec(
        chapter: 3,
        duration: RecapSideView.restOf(step, items),
        seasons: [
          (0, step == 0 ? RecapSeason.golden : RecapSeason.midnight),
        ],
        stops: [
          if (step < items.length)
            RecapStop(RecapSideView.restOf(step, items),
                RecapSideView.restOf(step, items),
                skips: true),
        ],
        tail: step < items.length ? RecapSideView.tail : 0,
        side: step,
        walkIn: false,
        walkOff: false,
      ),
  ];
}

List<RecapScreenSpec> _pattern(RecapDataEntity data) {
  return [
    for (final beat in RecapBeatOfDay.values)
      RecapScreenSpec(
        chapter: 2,
        duration: beat.restFor(data),
        seasons: [(0, RecapPatternView.skyFor(beat, data))],
        stops: [
          RecapStop(beat.restFor(data), beat.restFor(data),
              skips: beat != RecapBeatOfDay.evening),
        ],
        tail: beat.tail,
        pattern: beat,
        walkIn: false,
        walkOff: false,
      ),
  ];
}

/// Chapter 2: one walk across the contest lands, a screen to each idea.
List<RecapScreenSpec> _contests(RecapJourney journey) {
  return [
    for (var i = 0; i < journey.steps.length; i++)
      RecapScreenSpec(
        chapter: 1,
        duration: journey.steps[i].duration,
        seasons: [(0, journey.lands[journey.steps[i].land].season)],
        cues: journey.steps[i].cues,
        stops: [
          RecapStop(journey.steps[i].rest, journey.steps[i].rest,
              skips: journey.steps[i].item),
        ],
        leg: (journey, i),
        tail: journey.steps[i].tail,
        // He is already there, and walks on into what follows.
        walkIn: false,
        walkOff: false,
      ),
  ];
}
