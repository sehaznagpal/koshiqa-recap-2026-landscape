import 'package:flutter/painting.dart';
import 'package:intl/intl.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/constants/recap_strings.dart';
import 'package:koshiqa/recap/constants/recap_timings.dart';
import 'package:koshiqa/recap/domain/entities/recap_data_entity.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_keys.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_item_card.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_scene.dart';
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

/// What a stat block says, with each line's time after the block begins.
class RecapStat {
  const RecapStat(this.lead,
      {this.number,
      this.closing,
      this.after,
      this.leadAt = 0,
      this.numberAt = 0,
      this.closingAt = 0,
      this.afterAt = 0,
      this.count = false,
      this.lifts = false,
      this.big,
      this.bigLater,
      this.laterLead,
      this.laterClosing,
      this.suffix = '',
      this.from,
      this.swapAt,
      this.medals = const [],
      this.medalsAt = 0});
  final String lead;
  final String? number, closing, after;
  final double leadAt, numberAt, closingAt, afterAt;

  /// The number counts up; the block rises as it leaves.
  final bool count, lifts;

  /// Places whose medals hang between the hero and the closing line.
  final List<String> medals;
  final double medalsAt;

  /// A statement set where the number would be.
  final String? big;

  /// At [swapAt] these take over, and the number climbs from [from].
  final String? bigLater, laterLead, laterClosing;
  final double? swapAt;
  final int? from;
  final String suffix;


  String get label => [
        lead,
        laterLead,
        big,
        bigLater,
        number,
        closing,
        laterClosing,
        after
      ].whereType<String>().join(' ');
}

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
    if (talk != null) return RecapTimings.dialogOpen + RecapTimings.wordEnter;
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

/// How a found item turns up.
enum RecapArrival { ahead, bolt,
  flame,
  bandage,
  clock,
  bingo,
  gloves,
  whistle,
  backpack,
  torch
}

/// Finding an item, the same for every item but for how it arrives. He notices
/// it at [notice] and has it at [grab]; the rest follows from there.
class RecapMoment {
  const RecapMoment(this.item, this.arrival,
      {required this.notice,
      required this.name,
      required this.stat,
      required this.message,
      required this.color,
      required this.depth,
      this.startle = 0,
      this.curious = RecapTimings.curious,
      this.lift = RecapTimings.lift});

  /// How long he holds it overhead before the panel opens.
  final double lift;
  final RecapItem item;
  final RecapArrival arrival;
  final double notice;
  final String name, stat, message;
  final Color color, depth;

  /// How long he is taken aback before wondering, and how long he wonders.
  final double startle, curious;

  double get grab => notice + startle + curious + RecapTimings.delight;
  double get open => grab + lift;
  double beat(int i) => open + RecapTimings.modalOpen + i * RecapTimings.beat;
  double get close =>
      beat(3) +
      RecapTimings.beatEnter +
      RecapTimings.hold(_words('${RecapStrings.newItem} $name $stat $message'));
  double get fly => close + RecapTimings.modalClose - 0.05;
  double get land => fly + RecapTimings.itemFly;
  double get end => land + RecapTimings.shellPulse;

  /// He walks on as the item leaves.
  double get walkOn => close + RecapTimings.modalClose;
}

enum RecapClimbPart { rise, bar, descend }

/// A screen on the cloud bars instead of the land.
class RecapClimb {
  const RecapClimb(this.part,
      {required this.bars,
      this.bar = 0,
      this.bingoBar,
      this.jumpAt,
      this.itemFrom = 0,
      this.rideFrom = 0,
      this.afterToot = false,
      this.moment,
      this.keys = const []});
  final RecapClimbPart part;

  /// One bar per item; [bar] is the one this screen is on.
  final int bars, bar;
  final int? bingoBar;

  /// When he leaps up from the bar below, if he does.
  final double? jumpAt;
  final double itemFrom, rideFrom;

  /// The clouds were just blown away.
  final bool afterToot;
  final RecapMoment? moment;

  /// Keys that light as he hops.
  final List<(double, RecapKey)> keys;
}

enum RecapCrowdKind { join, trio, grove, release, rise, drift, forest }

/// What keeps him company, from [from] on.
class RecapCrowd {
  const RecapCrowd(this.kind,
      {this.from = 0, this.growAt = 0, this.riseAt = 0});
  final RecapCrowdKind kind;
  final double from, growAt;

  /// Chapter time at which the sky lanterns begin to rise; [from] is the
  /// chapter time this screen starts.
  final double riseAt;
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
    this.moment,
    this.leg,
    this.climb,
    this.crowd,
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
  });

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

  final RecapCrowd? crowd;

  /// How many fireflies are out, 0 to 1.
  final double glimmer;

  /// Whether he leaves the screen when this one ends a chapter, and how long
  /// the walk goes on after the text if not the usual.
  final bool walkOff;
  final double? tail;

  final RecapClimb? climb;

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
  final RecapMoment? moment;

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

/// A screen built around a found item, ahead of anything Torty says in [talk].
RecapScreenSpec _find(
  RecapMoment moment, {
  required int chapter,
  List<(double, RecapSeason)> seasons = const [(0, RecapSeason.openSky)],
  String? talk,
  RecapCrowd? crowd,
  double glimmer = 0,
  double blend = RecapTimings.themeBlend,
  double linger = 0,
}) {
  final (after, end) = recapSequence(
    [if (talk != null) RecapBeat.talk(talk)],
    from: moment.land + RecapTimings.quiet,
  );
  return RecapScreenSpec(
    chapter: chapter,
    duration: (talk == null ? moment.end : end) + linger,
    crowd: crowd,
    glimmer: glimmer,
    blend: blend,
    seasons: seasons,
    speeds: [
      (0, RecapTimings.walkSpeed),
      (moment.notice, 0),
      (moment.walkOn, RecapTimings.walkSpeed),
    ],
    cues: after,
    moment: moment,
  );
}

List<RecapScreenSpec> recapScript(RecapDataEntity data) {
  final journey = RecapJourney.from(data);
  return [
    ..._totals(data, journey.lands.isEmpty ? null : (journey, 0)),
    ..._contests(journey),
    ..._pattern(data, NumberFormat.decimalPattern('en_IN')),
    ..._sideStuff(data),
    ..._community(data),
    ..._koshiqa(data, NumberFormat.decimalPattern('en_IN')),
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
  final helloOut = RecapTimings.dialogOpen +
      RecapTimings.wordEnter +
      (_words(hello) - 1) * RecapTimings.typeWord +
      RecapTimings.greetingHold;
  final titleAt = helloOut + RecapTimings.textLeave;
  final titleRest = titleAt +
      3 * RecapTimings.lineStagger +
      RecapTimings.wordEnter +
      RecapTimings.settled;

  final one = _wordsIn(RecapStrings.stepsLead) + RecapTimings.stepsHold;
  final then = one + RecapTimings.liftAway;

  // The trophy screen.
  final card = RecapCard.trophy(
      lead: RecapStrings.streakLead,
      hero: number.format(data.streakDays),
      tail: RecapStrings.streakAfter,
      after: RecapStrings.streakBoard(data.streakRank));
  final drop = RecapTrophy.opens + card.settles + RecapTimings.settled;
  final talkAt = drop + RecapCard.fall + 0.1;
  final talkRest = talkAt +
      RecapTimings.dialogOpen +
      RecapTimings.wordEnter +
      RecapTimings.settled;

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
    // 2. Steps
    _stat([
      (const RecapStat(RecapStrings.stepsLead, lifts: true), 0, one),
      (
        RecapStat(RecapStrings.stepsThen,
            number: number.format(data.totalSteps),
            closing: RecapStrings.stepsMore,
            numberAt: 0.4,
            closingAt: 1.6,
            count: true),
        then,
        null,
      ),
    ], RecapStrings.stepsMore, then + 1.6, seasons: winter),
    // 3. Active days
    _stat([
      (
        RecapStat(RecapStrings.daysLead,
            number: number.format(data.activeDays),
            closing: RecapStrings.daysAside,
            numberAt: 0.6,
            closingAt: 1.4),
        0,
        null,
      ),
    ], RecapStrings.daysAside, 1.4, seasons: winter),
    // 4. Biggest day: the one change of season, with the trophy ahead
    if (best != null)
      _stat([
        (
          RecapStat(
              RecapStrings.bestDate(DateFormat('d MMMM').format(best.date)),
              number: number.format(best.steps),
              closing: RecapStrings.bestAside,
              leadAt: 0.3,
              numberAt: 1.4,
              closingAt: 2.4),
          0,
          null,
        ),
      ], RecapStrings.bestAside, 2.4,
          seasons: dated,
          blend: RecapTimings.seasonTurn,
          walking: false,
          lying: 0),
    // 5. The streak trophy, then 6. into Contests
    RecapScreenSpec(
      chapter: 0,
      duration: talkRest,
      seasons: dated,
      trophy: RecapTrophy(drop: drop, card: card),
      speeds: const [
        (0, 0),
        (RecapTrophy.walk, RecapTrophy.ground / 1.4),
        (RecapTrophy.arrive, 0),
      ],
      cues: [
        RecapCue(
            const RecapBeat.talk(RecapStrings.intoShell), talkAt, talkRest),
      ],
      stops: [RecapStop(drop, drop), RecapStop(talkRest, talkRest)],
      handoff: onward,
      walkOff: onward == null,
      tail: onward == null ? null : RecapTimings.handOff,
    ),
  ];
}

/// Morning again, then everything goes into the album.
List<RecapScreenSpec> _ending(RecapDataEntity data) {
  final (goodbye, end) = recapSequence(const [
    RecapBeat.talk(RecapStrings.sameTime),
    RecapBeat.talk(RecapStrings.yours),
  ], from: 5);

  return [
    RecapScreenSpec(
      chapter: 6,
      duration: end,
      seasons: const [
        (0, RecapSeason.midnight),
        (0.6, RecapSeason.golden),
        (2.8, RecapSeason.openSky),
      ],
      blend: 2,
      dawn: const (0.8, 4.8),
      walkIn: false,
      // He walks off on the card's screen.
      walkOff: false,
      cues: goodbye,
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
  const walk = RecapTimings.walkSpeed;
  final (cues, end) = recapSequence([
    const RecapBeat.text([
      RecapLine(RecapStrings.started, RecapLineKind.large),
      RecapLine(RecapStrings.alone, RecapLineKind.header),
    ]),
    RecapBeat.text([
      const RecapLine(RecapStrings.hadTeam, RecapLineKind.large),
      RecapLine(RecapStrings.team(data.teamSize), RecapLineKind.header),
    ]),
  ]);
  final join = cues[0].until + RecapTimings.textLeave;
  final cheer =
      cues[1].at + RecapTimings.lineStagger + RecapTimings.headerEnter;

  RecapMoment torch() => RecapMoment(RecapItem.torch, RecapArrival.torch,
      notice: 2.8,
      name: RecapStrings.torch,
      stat: RecapStrings.torchStat(data.referrals),
      message: RecapStrings.torchMessage,
      color: RecapColors.torchAmber,
      depth: RecapColors.torchDeep);
  RecapMoment seed() => RecapMoment(RecapItem.seed, RecapArrival.ahead,
      notice: 1.6,
      name: RecapStrings.seed,
      stat: RecapStrings.seedStat(data.treesPlanted),
      message: RecapStrings.seedMessage,
      color: RecapColors.seedGreen,
      depth: RecapColors.seedDeep);
  final lit = torch().walkOn;
  final grow = seed().walkOn + 0.2;

  return [
    // Alone, then a team
    RecapScreenSpec(
      chapter: 4,
      duration: end,
      seasons: const [(0, RecapSeason.dusk)],
      speeds: const [(0, walk)],
      glimmer: 0.25,
      emotes: [(cheer, cheer + 1, RecapPose.cheer)],
      cues: cues,
      crowd: RecapCrowd(RecapCrowdKind.join, from: join),
    ),
    // The torch
    _find(
      torch(),
      chapter: 4,
      seasons: const [(0, RecapSeason.dusk)],
      blend: 5,
      glimmer: 0.6,
      crowd: RecapCrowd(RecapCrowdKind.trio, from: lit),
      linger: 2.2,
    ),
    // The seed
    _find(
      seed(),
      chapter: 4,
      seasons: const [(0, RecapSeason.dusk)],
      glimmer: 1,
      crowd: RecapCrowd(RecapCrowdKind.grove, from: -2, growAt: grow),
      linger: 3.2,
    ),
  ];
}

/// Chapter 6: midnight and slower. One lantern is let go, then the sky fills.
List<RecapScreenSpec> _koshiqa(RecapDataEntity data, NumberFormat number) {
  const walk = RecapTimings.calmSpeed;
  const sky = [(0.0, RecapSeason.midnight)];
  // What each screen runs on to after it is left.
  const after = RecapTimings.textLeave + RecapTimings.quiet;

  final (look, lookEnd) = recapSequence(
      [RecapBeat.talk(RecapStrings.lookUp(data.userName))],
      from: RecapTimings.release + 2.8);
  final (alone, aloneEnd) = recapSequence(
      const [RecapBeat.talk(RecapStrings.neverAlone)],
      from: 4.6);
  final (steps, stepsEnd) = recapSequence([
    RecapBeat.text([
      const RecapLine(RecapStrings.together, RecapLineKind.large),
      RecapLine(
          RecapStrings.billions(data.communitySteps), RecapLineKind.header),
      const RecapLine(RecapStrings.stepsWord, RecapLineKind.small),
    ]),
  ], from: 0.6);
  final (trees, treesEnd) = recapSequence([
    RecapBeat.text([
      const RecapLine(RecapStrings.planted, RecapLineKind.large),
      RecapLine(number.format(data.communityTrees), RecapLineKind.header),
      const RecapLine(RecapStrings.treesWord, RecapLineKind.small),
    ]),
  ], from: 0.6);

  // A second of quiet with only his lantern, once the box has gone.
  final first = lookEnd + RecapTimings.textLeave + 1;
  final rise = first + after;
  final drift = rise + aloneEnd + after;
  final forest = drift + stepsEnd + after;

  return [
    RecapScreenSpec(
      chapter: 5,
      duration: first,
      seasons: sky,
      speeds: const [(0, walk), (1.2, 0)],
      poses: const [
        (0, RecapPose.cheer),
        (RecapTimings.release, RecapPose.thinking),
      ],
      cues: look,
      crowd: RecapCrowd(RecapCrowdKind.release, riseAt: rise),
    ),
    RecapScreenSpec(
      chapter: 5,
      duration: aloneEnd,
      seasons: sky,
      poses: const [(0, RecapPose.thinking)],
      cues: alone,
      crowd: RecapCrowd(RecapCrowdKind.rise, from: rise, riseAt: rise),
    ),
    RecapScreenSpec(
      chapter: 5,
      duration: stepsEnd,
      seasons: sky,
      speeds: const [(0, walk)],
      cues: steps,
      crowd: RecapCrowd(RecapCrowdKind.drift, from: drift, riseAt: rise),
    ),
    // Held a second longer, then he walks on.
    RecapScreenSpec(
      chapter: 5,
      duration: treesEnd + RecapTimings.lingerLast,
      seasons: sky,
      speeds: const [(0, walk)],
      cues: trees,
      crowd: RecapCrowd(RecapCrowdKind.forest, from: forest, riseAt: rise),
      walkOff: false,
      tail: RecapTimings.walkOnLast,
    ),
  ];
}

/// Chapter 4: a climb, one cloud bar per item found along the way.
List<RecapScreenSpec> _sideStuff(RecapDataEntity data) {
  // (item, arrival, how long it takes to arrive, name, stat, message, colours)
  final found = [
    if (data.sunMornings > 0)
      (
        RecapItem.clock,
        RecapArrival.clock,
        1.4,
        RecapStrings.clock,
        RecapStrings.clockStat(data.sunMornings),
        RecapStrings.clockMessage,
        RecapColors.clockCoral,
        RecapColors.clockDeep,
      ),
    if (data.bingoCards > 0)
      (
        RecapItem.bingo,
        RecapArrival.bingo,
        1.4,
        RecapStrings.bingo,
        RecapStrings.bingoStat(data.bingoCards),
        RecapStrings.bingoMessage,
        RecapColors.bingoTeal,
        RecapColors.bingoDeep,
      ),
    if (data.matchesWon > 0)
      (
        RecapItem.gloves,
        RecapArrival.gloves,
        0.9,
        RecapStrings.gloves,
        RecapStrings.glovesStat(data.matchesWon, data.matchesPlayed),
        RecapStrings.glovesMessage,
        RecapColors.gloveRed,
        RecapColors.gloveDeep,
      ),
    if (data.tortyHours > 0)
      (
        RecapItem.whistle,
        RecapArrival.whistle,
        1.6,
        RecapStrings.whistle,
        RecapStrings.whistleStat(data.tortyHours),
        RecapStrings.whistleMessage,
        RecapColors.whistleBlue,
        RecapColors.whistleDeep,
      ),
    if (data.triedEverything)
      (
        RecapItem.backpack,
        RecapArrival.backpack,
        1.6,
        RecapStrings.backpack,
        RecapStrings.backpackStat,
        RecapStrings.backpackMessage,
        RecapColors.packGreen,
        RecapColors.packDeep,
      ),
  ];
  if (found.isEmpty) return const [];
  final bars = found.length;
  final bingo = found.indexWhere((f) => f.$2 == RecapArrival.bingo);
  final bingoBar = bingo < 0 ? null : bingo;
  const chapter = 3;

  final (asked, askedEnd) =
      recapSequence(const [RecapBeat.talk(RecapStrings.hiddenGems)]);
  final ride = askedEnd;

  RecapScreenSpec onBar(int bar) {
    final (item, arrival, takes, name, stat, message, color, depth) =
        found[bar];
    // The first is under his feet already; the rest he has to jump to.
    final jump = bar == 0
        ? null
        : (arrival == RecapArrival.gloves
            ? RecapTimings.swing
            : RecapTimings.climbJumpAt);
    final from = jump == null
        ? 0.3
        : jump + RecapTimings.climbJump + RecapTimings.climbFollow;
    final moment = RecapMoment(item, arrival,
        notice: from + takes,
        curious: 0,
        lift: RecapTimings.climbLift,
        name: name,
        stat: stat,
        message: message,
        color: color,
        depth: depth);
    final way = bar.isEven ? RecapKey.left : RecapKey.right;
    return RecapScreenSpec(
      chapter: chapter,
      duration: moment.end,
      seasons: const [(0, RecapSeason.lilac)],
      moment: moment,
      climb: RecapClimb(RecapClimbPart.bar,
          bars: bars,
          bar: bar,
          bingoBar: bingoBar,
          jumpAt: jump,
          itemFrom: from,
          afterToot:
              bar > 0 && found[bar - 1].$2 == RecapArrival.whistle,
          moment: moment,
          keys: [
            if (jump != null) ...[(jump, RecapKey.up), (jump, way)],
          ]),
    );
  }

  return [
    // Up into the clouds
    RecapScreenSpec(
      chapter: chapter,
      duration: ride + 5.3,
      seasons: [(0, RecapSeason.golden), (ride + 2.2, RecapSeason.lilac)],
      cues: asked,
      climb: RecapClimb(RecapClimbPart.rise,
          bars: bars,
          bingoBar: bingoBar,
          rideFrom: ride,
          keys: [(ride + 1, RecapKey.up), (ride + 4.2, RecapKey.up)]),
    ),
    for (var bar = 0; bar < bars; bar++) onBar(bar),
    // And back down
    RecapScreenSpec(
      chapter: chapter,
      duration: 5,
      seasons: const [(0, RecapSeason.lilac), (2, RecapSeason.plum)],
      speeds: const [(0, 0), (4.6, RecapTimings.walkSpeed)],
      climb: RecapClimb(RecapClimbPart.descend,
          bars: bars,
          bar: bars - 1,
          bingoBar: bingoBar,
          keys: const [(0.8, RecapKey.up), (4, RecapKey.down)]),
    ),
  ];
}

/// Chapter 3, all in Golden hour, a little deeper each screen.
List<RecapScreenSpec> _pattern(RecapDataEntity data, NumberFormat number) {
  const walk = RecapTimings.walkSpeed;
  String day(DateTime? date) =>
      date == null ? '' : DateFormat('d MMMM').format(date);

  // The header arrives as the sun touches the land.
  final (evening, eveningEnd) = recapSequence(const [
    RecapBeat.text([
      RecapLine(RecapStrings.evenings, RecapLineKind.header),
      RecapLine(RecapStrings.yourTime, RecapLineKind.small),
    ]),
    RecapBeat.talk(RecapStrings.afternoons),
  ], from: RecapTimings.sunset);

  return [
    // 11. Evenings
    RecapScreenSpec(
      chapter: 2,
      walkIn: false,
      duration: eveningEnd,
      seasons: const [(0, RecapSeason.golden)],
      speeds: [(0, walk), (evening[1].at - RecapTimings.quiet, 0)],
      poses: const [(0, RecapPose.thinking)],
      cues: evening,
    ),
    // 12. The lightning bolt
    _find(
      RecapMoment(RecapItem.bolt, RecapArrival.bolt,
          notice: 2,
          startle: 0.7,
          name: RecapStrings.bolt,
          stat: RecapStrings.boltStat(
              number.format(data.bigHourSteps), data.bigHourDays),
          message: RecapStrings.boltMessage,
          color: RecapColors.boltGold,
          depth: RecapColors.boltDeep),
      chapter: 2,
      seasons: const [(0, RecapSeason.amber)],
    ),
    // 13. The flame: three hops, then it lets him.
    _find(
      RecapMoment(RecapItem.flame, RecapArrival.flame,
          notice: 7.6,
          name: RecapStrings.flame,
          stat: RecapStrings.flameStat(data.tenKRunDays),
          message: RecapStrings.flameMessage(
              day(data.tenKRunFrom), day(data.tenKRunTo)),
          color: RecapColors.flameOrange,
          depth: RecapColors.flameDeep),
      chapter: 2,
      seasons: const [(0, RecapSeason.rose)],
    ),
    // 14. The bandage: a stumble, then it floats to him.
    _find(
      RecapMoment(RecapItem.bandage, RecapArrival.bandage,
          notice: 1.6,
          startle: 1.8,
          curious: 0,
          name: RecapStrings.bandage,
          stat: RecapStrings.bandageStat(data.brokenStreaks, data.comebacks),
          message: RecapStrings.bandageMessage,
          color: RecapColors.bandageTan,
          depth: RecapColors.bandageDeep),
      chapter: 2,
      seasons: const [(0, RecapSeason.plum)],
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
