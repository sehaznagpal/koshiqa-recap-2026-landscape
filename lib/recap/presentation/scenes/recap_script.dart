import 'package:flutter/painting.dart';
import 'package:intl/intl.dart';
import 'package:koshiqa/recap/constants/recap_strings.dart';
import 'package:koshiqa/recap/constants/recap_timings.dart';
import 'package:koshiqa/recap/domain/entities/recap_data_entity.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_four_texts.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_hill_view.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_item_card.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_village_view.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_pattern_view.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_scene.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_side_view.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_trophy.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_journey.dart';
import 'package:koshiqa/recap/presentation/world/recap_world.dart';

/// [large] leads into a header, [small] supports it.
enum RecapLineKind { large, small, header, title, button }

int _words(String text) =>
    text.split(RegExp(r'\s+')).where((word) => word.isNotEmpty).length;

class RecapLine {
  const RecapLine(this.text, this.kind,
      {this.suffix = '', this.count = false, this.slide = false});
  final String text, suffix;
  final RecapLineKind kind;

  /// Set on the one number that counts up.
  final bool count;

  /// Comes in sideways with the world instead of rising.
  final bool slide;

  /// Seconds from starting to fully in.
  double get enter => switch (kind) {
        RecapLineKind.header => count
            ? RecapTimings.countUp
            : (slide ? RecapTimings.slideIn : RecapTimings.headerEnter),
        _ => RecapTimings.wordEnter +
            (_words(text) - 1) * RecapTimings.wordStagger,
      };
}

/// How a stat is set. See recap_layouts.dart.
enum RecapStatLayout { thought, highlight, lockup, scene, count }

/// What a stat block says, with each part's time after the block begins.
class RecapStat {
  const RecapStat(this.lead,
      {required this.layout,
      this.number,
      this.big,
      this.unit,
      this.closing,
      this.pill,
      this.together,
      this.laterLead,
      this.laterClosing,
      this.suffix = '',
      this.from,
      this.swapAt,
      this.ticks = const [],
      this.countFor,
      this.medals = const [],
      this.medalsAt = 0,
      this.leadAt = 0,
      this.numberAt = 0,
      this.closingAt = 0,
      this.mirror = false,
      this.small = false,
      this.grows = false,
      this.tight = false,
      this.accent = false,
      this.ink});
  final RecapStatLayout layout;
  final String lead;

  /// The number, or the phrase set where it would be.
  final String? number, big;

  /// The words that finish the number's sentence, and the punchline.
  final String? unit, closing;

  /// A small detail in a tilted pill.
  final String? pill;

  /// Everyone's total, small under their own.
  final String? together;



  /// At [swapAt] these take over, and the number climbs from [from].
  final String? laterLead, laterClosing;
  final double? swapAt;
  final int? from;
  final String suffix;

  /// The number steps up from [from] at each of these times.
  final List<double> ticks;

  /// How long the number counts up for.
  final double? countFor;

  /// Places whose medals hang between the key phrase and the punchline.
  final List<String> medals;
  final double medalsAt;

  final double leadAt, numberAt, closingAt;

  /// A lockup starting on the right, a quiet hero set small, and a number
  /// that grows from its baseline.
  final bool mirror, small, grows;

  /// Kept as one small group on a shared left edge, with its own exit.
  final bool tight;

  /// Whether crimson may be used: not on Hyderabad's sky.
  final bool accent;

  /// Set where the sky behind is not the world's.
  final Color? ink;

  String get label => [
        lead,
        laterLead,
        big,
        number == null ? null : '$number$suffix',
        unit,
        closing,
        pill,
        together,
        laterClosing
      ].whereType<String>().where((part) => part.isNotEmpty).join(' ');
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

/// One idea: a block of text, a stat, or Torty talking.
class RecapBeat {
  const RecapBeat.text(this.lines)
      : talk = null,
        stat = null,
        typed = false;
  const RecapBeat.talk(String this.talk, {this.typed = false})
      : lines = const [],
        stat = null;
  const RecapBeat.stat(RecapStat this.stat)
      : lines = const [],
        talk = null,
        typed = false;
  final List<RecapLine> lines;
  final String? talk;
  final RecapStat? stat;

  /// Said a word at a time.
  final bool typed;

  /// Seconds until everything is in.
  double get enter {
    if (talk case final said?) return recapTalkLength(said);
    var longest = 0.0;
    for (var i = 0; i < lines.length; i++) {
      final end = i * RecapTimings.lineStagger + lines[i].enter;
      if (end > longest) longest = end;
    }
    return longest;
  }

  int get words {
    final said = talk;
    if (said != null) return _words(said);
    if (stat case final stat?) return _words(stat.label);
    return [
      for (final line in lines) _words('${line.text}${line.suffix}'),
    ].fold(0, (a, b) => a + b);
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
    this.steps,
  });

  /// The step count, on the screen that tells it.
  final String? steps;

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

/// The season a date falls in.
RecapSeason _seasonOf(DateTime date) => switch (date.month) {
      12 || 1 || 2 => RecapSeason.winter,
      3 || 4 || 5 => RecapSeason.blossom,
      10 || 11 => RecapSeason.autumn,
      _ => RecapSeason.monsoon,
    };

/// Seconds a run of words takes to come in.
double _wordsIn(String text) =>
    RecapTimings.wordEnter + (_words(text) - 1) * RecapTimings.wordStagger;

/// A screen holding one stat, waiting for its tap once [last] has settled.
RecapScreenSpec _stat(List<(RecapStat, double, double?)> blocks, String last,
    double lastAt,
    {required List<(double, RecapSeason)> seasons,
    double blend = RecapTimings.themeBlend,
    bool walking = true,
    double? lying}) {
  final settled = lastAt + _wordsIn(last);
  final rest = settled + RecapTimings.settled;
  return RecapScreenSpec(
    chapter: 0,
    duration: rest,
    seasons: seasons,
    blend: blend,
    speeds: [
      (0, RecapTimings.walkSpeed),
      if (!walking) (settled, 0),
    ],
    cues: [
      for (final (stat, at, until) in blocks)
        RecapCue(RecapBeat.stat(stat), at, until ?? rest),
    ],
    stops: [RecapStop(rest, rest)],
    lying: lying == null ? null : settled,
  );
}

/// From his first step into the next land: as long as what he says takes to
/// type, and 1.2 to read it.
final double recapCrossing = recapTalkLength(RecapStrings.intoShell) + 1.2;

/// Chapter 1: one stat to a tap, from a winter opening into the season of the
/// biggest day.
List<RecapScreenSpec> _totals(
    RecapDataEntity data, (RecapJourney, int)? onward) {
  final number = NumberFormat.decimalPattern('en_IN');
  final best = data.bestDay;
  const winter = [(0.0, RecapSeason.winter)];
  final season = best == null ? RecapSeason.winter : _seasonOf(best.date);
  final dated = [(0.0, season)];

  final hello = RecapStrings.hello(data.userName);
  final helloOut = recapTalkLength(hello) + RecapTimings.greetingHold;
  final titleAt = helloOut + RecapTimings.textLeave;
  final titleRest = titleAt +
      3 * RecapTimings.lineStagger +
      RecapTimings.wordEnter +
      RecapTimings.settled;

  // The trophy screen.
  final card = RecapCard.trophy(
      lead: RecapStrings.streakLead,
      hero: number.format(data.streakDays),
      tail: RecapStrings.streakAfter,
      after: RecapStrings.streakBoard(data.streakRank));
  const drop = RecapTrophy.opens + RecapTrophyPlate.settles;
  const talkAt = drop + RecapTrophy.setsOff;
  final talkRest = talkAt +
      recapTalkLength(RecapStrings.intoShell) +
      RecapTimings.settled;
  // With a bridge ahead he talks as he walks, and no tap follows.
  final across = talkAt + recapCrossing;

  return [
    // 1. Greeting, flowing into the title
    RecapScreenSpec(
      chapter: 0,
      duration: titleRest + RecapTimings.pressDown,
      seasons: winter,
      speeds: [(0, 0), (titleRest, RecapTimings.walkSpeed)],
      // One wave as he appears, then his usual idle.
      poses: const [
        (0, RecapPose.happy),
        (RecapTimings.dialogOpen, RecapPose.wave),
        (1, RecapPose.happy),
      ],
      cues: [
        RecapCue(RecapBeat.talk(hello, typed: true), 0, helloOut),
        RecapCue(
            const RecapBeat.text([
              RecapLine(RecapStrings.presents, RecapLineKind.large),
              RecapLine(RecapStrings.titleTop, RecapLineKind.title),
              RecapLine(RecapStrings.titleBottom, RecapLineKind.title),
              RecapLine(RecapStrings.start, RecapLineKind.button),
            ]),
            titleAt,
            titleRest + RecapTimings.pressDown),
      ],
      pressAt: titleRest,
      stops: [RecapStop(titleRest, titleRest, own: true)],
    ),
    // 2. Steps: a single step, then the walk while the number rolls
    RecapScreenSpec(
      chapter: 0,
      duration: RecapStepsText.rest,
      seasons: winter,
      speeds: const [
        (0, 0),
        // His one step lands as "one step" comes in.
        (0.25, RecapTimings.walkSpeed),
        (0.65, 0),
        (RecapStepsText.rollAt, RecapTimings.walkSpeed),
        (RecapStepsText.rollAt + 1.4, 0),
      ],
      stops: const [
        RecapStop(RecapStepsText.rest, RecapStepsText.rest),
      ],
      steps: number.format(data.totalSteps),
    ),
    // 3. Active days
    _stat([
      (
        RecapStat(RecapStrings.daysLead,
            layout: RecapStatLayout.highlight,
            big: RecapStrings.days(number.format(data.activeDays)),
            tight: true,
            closing: RecapStrings.daysExcuses,
            unit: RecapStrings.daysManaged,
            numberAt: 0.6,
            closingAt: 1.6),
        0,
        null,
      ),
    ], RecapStrings.daysManaged, 3.3, seasons: winter),
    // 4. Biggest day: the one change of season, with the trophy ahead
    if (best != null)
      _stat([
        (
          RecapStat(RecapStrings.bestAsk,
              layout: RecapStatLayout.lockup,
              tight: true,
              pill: DateFormat('d MMMM').format(best.date),
              number: number.format(best.steps),
              unit: RecapStrings.bestUnit,
              closing: RecapStrings.bestAside,
              leadAt: 0.3,
              numberAt: 1.4,
              closingAt: 3.2),
          0,
          null,
        ),
      ], RecapStrings.bestAside, 3.2,
          seasons: dated,
          blend: RecapTimings.seasonTurn,
          walking: false,
          lying: 0),
    // 5. The streak trophy, then 6. into Contests
    RecapScreenSpec(
      chapter: 0,
      duration: onward == null ? talkRest : across - RecapTimings.textLeave,
      seasons: dated,
      trophy: RecapTrophy(drop: drop, card: card),
      speeds: const [
        (0, 0),
        (RecapTrophy.walk, RecapTrophy.ground / (RecapTrophy.arrive - RecapTrophy.walk)),
        (RecapTrophy.arrive, 0),
      ],
      cues: [
        RecapCue(
            const RecapBeat.talk(RecapStrings.intoShell),
            talkAt,
            // Closed just before he steps off.
            onward == null ? talkRest : across - 0.4),
      ],
      stops: [
        RecapStop(drop, drop),
        if (onward == null) RecapStop(talkRest, talkRest),
      ],
      handoff: onward,
      walkOff: onward == null,
      tail: onward == null ? null : 0,
    ),
  ];
}

/// Down the hill into the morning, then everything goes into the album.
List<RecapScreenSpec> _ending(RecapDataEntity data) {
  // He talks as he walks the path, then stops on it for the second.
  final walked = RecapHillView.endingGone;
  final then = walked + RecapTimings.textLeave + RecapTimings.quiet;
  final end = then +
      recapTalkLength(RecapStrings.yours) +
      RecapTimings.settled;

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
            RecapHillView.asks, walked),
        RecapCue(const RecapBeat.talk(RecapStrings.yours), then, end),
      ],
      stops: [
        RecapStop(walked, walked),
        RecapStop(end, end),
      ],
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
    for (final beat in RecapVillageBeat.values)
      RecapScreenSpec(
        chapter: 4,
        duration: beat.rest,
        seasons: const [(0, RecapSeason.dusk)],
        stops: [RecapStop(beat.rest, beat.rest)],
        tail: beat.tail,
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
                RecapSideView.restOf(step, items)),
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
        stops: [RecapStop(beat.restFor(data), beat.restFor(data))],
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
          RecapStop(journey.steps[i].rest, journey.steps[i].rest),
        ],
        leg: (journey, i),
        tail: journey.steps[i].tail,
        // He is already there, and walks on into what follows.
        walkIn: false,
        walkOff: false,
      ),
  ];
}
