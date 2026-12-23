import 'package:flutter/painting.dart';
import 'package:intl/intl.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/constants/recap_strings.dart';
import 'package:koshiqa/recap/constants/recap_timings.dart';
import 'package:koshiqa/recap/domain/entities/recap_data_entity.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_keys.dart';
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

/// One idea: a block of text, or Torty talking.
class RecapBeat {
  const RecapBeat.text(this.lines) : talk = null;
  const RecapBeat.talk(String this.talk) : lines = const [];
  final List<RecapLine> lines;
  final String? talk;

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
enum RecapArrival { ahead, fall, boomerang, crown, bolt,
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
      this.pass,
      this.wave = false,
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

  /// When the boomerang first whips past.
  final double? pass;

  /// Waves instead of cheering while the item is shown.
  final bool wave;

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

/// The two screens after the last chapter's story.
enum RecapEnding { unpack, card }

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
    this.climb,
    this.crowd,
    this.glimmer = 0,
    this.walkOff = true,
    this.tail,
    this.ending,
    this.dawn,
    this.walkIn = true,
  });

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

  static T at<T>(List<(double, T)> keys, double time) {
    var value = keys.first.$2;
    for (final (from, next) in keys) {
      if (time >= from) value = next;
    }
    return value;
  }
}

/// A screen built around a found item, after anything said in [before] and
/// ahead of anything Torty says in [talk].
RecapScreenSpec _find(
  RecapMoment moment, {
  required int chapter,
  List<(double, RecapSeason)> seasons = const [(0, RecapSeason.openSky)],
  List<RecapBeat> before = const [],
  String? talk,
  RecapCrowd? crowd,
  double glimmer = 0,
  double blend = RecapTimings.themeBlend,
  double linger = 0,
}) {
  final (said, _) = recapSequence(before);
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
    cues: [...said, ...after],
    moment: moment,
  );
}

List<RecapScreenSpec> recapScript(RecapDataEntity data) {
  final number = NumberFormat.decimalPattern('en_IN');
  final best = data.bestDay;
  const walk = RecapTimings.walkSpeed;

  final (opening, openingEnd) = recapSequence([
    RecapBeat.talk(RecapStrings.hello(data.userName)),
    const RecapBeat.talk(RecapStrings.comeAlong),
    const RecapBeat.text([
      RecapLine(RecapStrings.presents, RecapLineKind.large),
      RecapLine(RecapStrings.titleTop, RecapLineKind.title),
      RecapLine(RecapStrings.titleBottom, RecapLineKind.title),
      RecapLine(RecapStrings.start, RecapLineKind.button),
    ]),
  ]);

  final (steps, stepsEnd) = recapSequence([
    const RecapBeat.text([
      RecapLine(RecapStrings.stepsLead, RecapLineKind.large),
    ]),
    RecapBeat.text([
      const RecapLine(RecapStrings.stepsThen, RecapLineKind.large),
      RecapLine(number.format(data.totalSteps), RecapLineKind.header,
          count: true),
      const RecapLine(RecapStrings.stepsMore, RecapLineKind.small),
    ]),
  ]);

  final (days, daysEnd) = recapSequence([
    RecapBeat.text([
      const RecapLine(RecapStrings.daysLead, RecapLineKind.large),
      RecapLine(number.format(data.activeDays), RecapLineKind.header,
          suffix: RecapStrings.daysSuffix),
      const RecapLine(RecapStrings.daysAside, RecapLineKind.small),
    ]),
  ]);

  return [
    // 1. Opening
    RecapScreenSpec(
      chapter: 0,
      duration: openingEnd,
      speeds: [(0, 0), (openingEnd, walk)],
      poses: [(0, RecapPose.wave), (opening[1].at, RecapPose.happy)],
      cues: opening,
      pressAt: openingEnd - RecapTimings.pressDown,
    ),
    // 2. Total steps
    RecapScreenSpec(
      chapter: 0,
      duration: stepsEnd,
      speeds: const [(0, walk)],
      cues: steps,
    ),
    // 3. Active days
    RecapScreenSpec(
      chapter: 0,
      duration: daysEnd,
      speeds: const [(0, walk)],
      blend: 0.4,
      seasons: const [
        (0, RecapSeason.openSky),
        (0.4, RecapSeason.monsoon),
        (1.0, RecapSeason.autumn),
        (1.6, RecapSeason.winter),
      ],
      cues: days,
    ),
    // 4. Best day
    if (best != null) _best(data, number),
    // 5. The streak trophy
    _find(
      RecapMoment(RecapItem.trophy, RecapArrival.ahead,
          notice: 1.6,
          name: RecapStrings.trophy,
          stat: RecapStrings.streakStat(data.streakDays),
          message: RecapStrings.streakMessage(data.streakRank),
          color: RecapColors.trophyGold,
          depth: RecapColors.trophyDeep),
      chapter: 0,
      talk: RecapStrings.intoShell,
    ),
    ..._contests(data),
    ..._pattern(data, number),
    ..._sideStuff(data),
    ..._community(data),
    ..._koshiqa(data, number),
    ..._ending(data),
  ];
}

/// Morning again: everything comes out of the shell and onto the card.
List<RecapScreenSpec> _ending(RecapDataEntity data) {
  final (yours, yoursEnd) = recapSequence(
      const [RecapBeat.talk(RecapStrings.yours)],
      from: 5);
  // He has turned back by the time he says goodbye.
  final emptied = RecapTimings.popFrom +
      RecapItem.values.length * RecapTimings.popStagger +
      RecapTimings.popFlight;
  final (bye, byeEnd) = recapSequence(
      const [RecapBeat.talk(RecapStrings.sameTime)],
      from: emptied + 0.6);
  const sky = [(0.0, RecapSeason.openSky)];
  const risen = (-1.0, 0.0);

  return [
    RecapScreenSpec(
      chapter: 6,
      duration: yoursEnd,
      seasons: const [
        (0, RecapSeason.midnight),
        (0.6, RecapSeason.golden),
        (2.8, RecapSeason.openSky),
      ],
      blend: 2,
      dawn: const (0.8, 4.8),
      walkIn: false,
      cues: yours,
    ),
    RecapScreenSpec(
      chapter: 6,
      duration: byeEnd,
      seasons: sky,
      dawn: risen,
      cues: bye,
      ending: RecapEnding.unpack,
    ),
    const RecapScreenSpec(
      chapter: 6,
      duration: RecapTimings.forever,
      seasons: sky,
      dawn: risen,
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
      seasons: const [(0, RecapSeason.plum)],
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

/// He sprints, then the number slides in with the world and brakes with him.
RecapScreenSpec _best(RecapDataEntity data, NumberFormat number) {
  final best = data.bestDay!;
  final (cues, end) = recapSequence([
    const RecapBeat.text([
      RecapLine(RecapStrings.bestAsk, RecapLineKind.large),
    ]),
    RecapBeat.text([
      RecapLine(
          RecapStrings.bestDate(DateFormat('d MMMM').format(best.date)),
          RecapLineKind.large),
      RecapLine(number.format(best.steps), RecapLineKind.header,
          suffix: RecapStrings.bestSuffix, slide: true),
      const RecapLine(RecapStrings.bestAside, RecapLineKind.small),
    ]),
  ]);
  final reveal = cues[1].at;
  return RecapScreenSpec(
    chapter: 0,
    duration: end,
    seasons: const [(0, RecapSeason.winter)],
    speeds: [
      (0, RecapTimings.walkSpeed),
      (reveal - 0.4, RecapTimings.stormSpeed),
      (reveal + 0.4, 0),
    ],
    poses: const [(0, RecapPose.worried)],
    cues: cues,
  );
}

/// Chapter 2.
List<RecapScreenSpec> _contests(RecapDataEntity data) {
  const walk = RecapTimings.walkSpeed;

  final (medals, medalsEnd) = recapSequence([
    const RecapBeat.text([
      RecapLine(RecapStrings.bigOnes, RecapLineKind.large),
    ]),
    const RecapBeat.text([
      RecapLine(RecapStrings.hyderabad, RecapLineKind.large),
      RecapLine(RecapStrings.madhya, RecapLineKind.large),
    ]),
    RecapBeat.text([
      const RecapLine(RecapStrings.medalsLead, RecapLineKind.large),
      RecapLine('${data.medals}', RecapLineKind.header,
          suffix: RecapStrings.medalsSuffix),
      const RecapLine(RecapStrings.medalsAside, RecapLineKind.small),
    ]),
  ]);
  final landed =
      medals[2].at + RecapTimings.lineStagger + RecapTimings.headerEnter;

  final (rates, ratesEnd) = recapSequence([
    RecapBeat.text([
      const RecapLine(RecapStrings.otherLead, RecapLineKind.large),
      RecapLine('${data.otherHitRate}', RecapLineKind.header,
          suffix: RecapStrings.percent),
      const RecapLine(RecapStrings.ofTime, RecapLineKind.small),
    ]),
    RecapBeat.text([
      const RecapLine(RecapStrings.contestLead, RecapLineKind.large),
      RecapLine('${data.contestHitRate}', RecapLineKind.header,
          suffix: RecapStrings.percent),
      const RecapLine(RecapStrings.contests, RecapLineKind.small),
    ]),
  ]);

  return [
    // 6. Medals
    RecapScreenSpec(
      chapter: 1,
      duration: medalsEnd,
      blend: 1,
      seasons: const [(0, RecapSeason.spring)],
      speeds: const [(0, walk)],
      emotes: [(landed, landed + 0.8, RecapPose.cheer)],
      cues: medals,
    ),
    // 7. The star
    _find(
      RecapMoment(RecapItem.star, RecapArrival.fall,
          notice: 0.9,
          name: RecapStrings.star,
          stat: RecapStrings.firstStat(
              data.firstContestDays, data.firstContestLength),
          message: RecapStrings.firstMessage,
          color: RecapColors.starYellow,
          depth: RecapColors.starDeep),
      chapter: 1,
      seasons: const [(0, RecapSeason.spring)],
    ),
    // 8. The boomerang: past at 1.4, back 1.5s after it has gone.
    _find(
      const RecapMoment(RecapItem.boomerang, RecapArrival.boomerang,
          pass: 1.4,
          notice: 3.5,
          name: RecapStrings.boomerang,
          stat: RecapStrings.cameBack,
          message: RecapStrings.cameBackMessage,
          color: RecapColors.boomerangOrange,
          depth: RecapColors.boomerangDeep),
      chapter: 1,
      seasons: const [(0, RecapSeason.monsoon), (1.7, RecapSeason.autumn)],
      before: const [
        RecapBeat.text([
          RecapLine(RecapStrings.missed, RecapLineKind.large),
        ]),
      ],
    ),
    // 9. Contest days
    RecapScreenSpec(
      chapter: 1,
      duration: ratesEnd,
      seasons: const [(0, RecapSeason.autumn)],
      speeds: [(0, walk), (rates[0].until, RecapTimings.sprintSpeed)],
      cues: rates,
    ),
    // 10. The crown
    _find(
      RecapMoment(RecapItem.crown, RecapArrival.crown,
          notice: 1.4,
          name: RecapStrings.crown,
          stat: RecapStrings.stateStat(data.stateRank),
          message: RecapStrings.pleaseWave,
          color: RecapColors.crownPink,
          depth: RecapColors.crownDeep,
          wave: true),
      chapter: 1,
    ),
  ];
}
