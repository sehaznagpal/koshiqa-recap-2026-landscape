import 'package:flutter/painting.dart';
import 'package:intl/intl.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/constants/recap_strings.dart';
import 'package:koshiqa/recap/constants/recap_timings.dart';
import 'package:koshiqa/recap/domain/entities/recap_data_entity.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/world/recap_world.dart';

enum RecapLineKind { large, small, header, title, button }

/// One line of a text block, entering at [at].
class RecapLine {
  const RecapLine(this.text, this.kind,
      {required this.at, this.suffix = '', this.count, this.slide = false});
  final String text, suffix;
  final RecapLineKind kind;
  final double at;

  /// Set on the one number that counts up: (start, end).
  final (double, double)? count;

  /// Comes in sideways with the world instead of rising.
  final bool slide;
}

/// Lines laid out together, centred between the top bar and Torty.
class RecapBlock {
  const RecapBlock(this.lines, {this.until});
  final List<RecapLine> lines;
  final double? until;
}

/// Torty talking. It holds for [RecapTimings.dialogHold].
class RecapDialogSpec {
  const RecapDialogSpec(this.text, {required this.at});
  final String text;
  final double at;
  double get until =>
      at + RecapTimings.dialogOpen + RecapTimings.dialogHold;
}

/// How a found item turns up.
enum RecapArrival { ahead, fall, boomerang, crown }

/// Finding an item, the same for every item but for how it arrives. He notices
/// it at [notice] and has it at [grab]; the rest follows from there.
class RecapMoment {
  const RecapMoment(this.item, this.arrival,
      {required this.notice,
      required this.grab,
      required this.name,
      required this.stat,
      required this.message,
      required this.color,
      this.pass,
      this.wave = false});
  final RecapItem item;
  final RecapArrival arrival;
  final double notice, grab;
  final String name, stat, message;
  final Color color;

  /// When the boomerang first whips past.
  final double? pass;

  /// Waves instead of cheering while the item is shown.
  final bool wave;

  double get open => grab + RecapTimings.lift;
  double beat(int i) => open + RecapTimings.beatAfter + i * RecapTimings.beat;
  double get close => beat(3) + RecapTimings.itemHold;
  double get fly => close + RecapTimings.modalClose - 0.05;
  double get land => fly + RecapTimings.itemFly;
  double get end => land + RecapTimings.shellPulse;

  /// He walks on as the item leaves.
  double get walkOn => close + RecapTimings.modalClose;
}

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
    this.blocks = const [],
    this.dialogs = const [],
    this.pressAt,
    this.moment,
  });

  final int chapter;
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
  final List<RecapBlock> blocks;
  final List<RecapDialogSpec> dialogs;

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

/// A screen built around a found item. It ends as the item reaches the shell,
/// unless [talk] follows.
RecapScreenSpec _find(
  RecapMoment moment, {
  required int chapter,
  required double stopAt,
  List<(double, RecapSeason)> seasons = const [(0, RecapSeason.openSky)],
  List<(double, double, RecapPose)> emotes = const [],
  List<RecapBlock> blocks = const [],
  String? talk,
}) {
  final dialog = talk == null
      ? null
      : RecapDialogSpec(talk, at: moment.walkOn + 0.5);
  return RecapScreenSpec(
    chapter: chapter,
    duration: dialog == null ? moment.end : dialog.until,
    seasons: seasons,
    speeds: [
      (0, RecapTimings.walkSpeed),
      (stopAt, 0),
      (moment.walkOn, RecapTimings.walkSpeed),
    ],
    emotes: emotes,
    blocks: blocks,
    dialogs: [if (dialog != null) dialog],
    moment: moment,
  );
}

List<RecapScreenSpec> recapScript(RecapDataEntity data) {
  final number = NumberFormat.decimalPattern('en_IN');
  final best = data.bestDay;
  const walk = RecapTimings.walkSpeed;
  return [
    // 1. Opening
    RecapScreenSpec(
      chapter: 0,
      duration: 6.4,
      speeds: const [(0, 0), (6.1, walk)],
      poses: const [(0, RecapPose.wave), (2.2, RecapPose.happy)],
      dialogs: [
        RecapDialogSpec(RecapStrings.hello(data.userName), at: 0.2),
        const RecapDialogSpec(RecapStrings.comeAlong, at: 2.2),
      ],
      blocks: const [
        RecapBlock([
          RecapLine(RecapStrings.presents, RecapLineKind.large, at: 4.3),
          RecapLine(RecapStrings.titleTop, RecapLineKind.title, at: 4.4),
          RecapLine(RecapStrings.titleBottom, RecapLineKind.title, at: 4.5),
          RecapLine(RecapStrings.start, RecapLineKind.button, at: 4.8),
        ]),
      ],
      pressAt: 5.9,
    ),
    // 2. Total steps
    RecapScreenSpec(
      chapter: 0,
      duration: 3.6,
      speeds: const [(0, walk)],
      blocks: [
        RecapBlock([
          const RecapLine(RecapStrings.stepsLead, RecapLineKind.large, at: 0),
          RecapLine(number.format(data.totalSteps), RecapLineKind.header,
              at: 0.15, count: (0.2, 1.1)),
          const RecapLine(RecapStrings.stepsMore, RecapLineKind.large,
              at: 0.55),
        ]),
      ],
    ),
    // 3. Active days
    RecapScreenSpec(
      chapter: 0,
      duration: 3.6,
      speeds: const [(0, walk)],
      blend: 0.4,
      seasons: const [
        (0, RecapSeason.openSky),
        (0.4, RecapSeason.monsoon),
        (1.0, RecapSeason.autumn),
        (1.6, RecapSeason.winter),
      ],
      blocks: [
        RecapBlock([
          const RecapLine(RecapStrings.daysLead, RecapLineKind.large, at: 0),
          RecapLine(number.format(data.activeDays), RecapLineKind.header,
              suffix: RecapStrings.daysSuffix, at: 0.15),
          const RecapLine(RecapStrings.daysAside, RecapLineKind.small,
              at: 0.5),
        ]),
      ],
    ),
    // 4. Best day
    if (best != null)
      RecapScreenSpec(
        chapter: 0,
        duration: 3.8,
        seasons: const [(0, RecapSeason.winter)],
        speeds: const [(0, RecapTimings.stormSpeed), (0.6, 0)],
        poses: const [(0, RecapPose.worried)],
        blocks: [
          RecapBlock([
            RecapLine(
                RecapStrings.bestLead(DateFormat('d MMMM').format(best.date)),
                RecapLineKind.large,
                at: 0),
            RecapLine(number.format(best.steps), RecapLineKind.header,
                suffix: RecapStrings.bestSuffix, at: 0.6, slide: true),
            const RecapLine(RecapStrings.bestAside, RecapLineKind.small,
                at: 0.9),
          ]),
        ],
      ),
    // 5. The streak trophy
    _find(
      RecapMoment(RecapItem.trophy, RecapArrival.ahead,
          notice: 1.2,
          grab: 2.0,
          name: RecapStrings.trophy,
          stat: RecapStrings.streakStat(data.streakDays),
          message: RecapStrings.streakMessage(data.streakRank),
          color: RecapColors.trophyGold),
      chapter: 0,
      stopAt: 1.6,
      talk: RecapStrings.intoShell,
    ),
    ..._contests(data),
  ];
}

/// Chapter 2.
List<RecapScreenSpec> _contests(RecapDataEntity data) {
  const walk = RecapTimings.walkSpeed;
  return [
    // 6. Medals
    RecapScreenSpec(
      chapter: 1,
      duration: 4.6,
      blend: 1,
      seasons: const [(0, RecapSeason.spring)],
      speeds: const [(0, walk)],
      emotes: const [(1.8, 2.6, RecapPose.cheer)],
      blocks: [
        const RecapBlock([
          RecapLine(RecapStrings.bigOnes, RecapLineKind.large, at: 0),
        ], until: 1.1),
        RecapBlock([
          const RecapLine(RecapStrings.hyderabad, RecapLineKind.large,
              at: 1.1),
          const RecapLine(RecapStrings.madhya, RecapLineKind.large, at: 1.4),
          RecapLine('${data.medals}', RecapLineKind.header,
              suffix: RecapStrings.medalsSuffix, at: 1.7),
          const RecapLine(RecapStrings.medalsAside, RecapLineKind.small,
              at: 2.0),
        ]),
      ],
    ),
    // 7. The star
    _find(
      RecapMoment(RecapItem.star, RecapArrival.fall,
          notice: 0.5,
          grab: 1.7,
          name: RecapStrings.star,
          stat: RecapStrings.firstStat(
              data.firstContestDays, data.firstContestLength),
          message: RecapStrings.firstMessage,
          color: RecapColors.starYellow),
      chapter: 1,
      stopAt: 0.7,
      seasons: const [(0, RecapSeason.spring)],
    ),
    // 8. The boomerang
    _find(
      const RecapMoment(RecapItem.boomerang, RecapArrival.boomerang,
          pass: 1.0,
          notice: 2.3,
          grab: 3.2,
          name: RecapStrings.boomerang,
          stat: RecapStrings.cameBack,
          message: RecapStrings.cameBackMessage,
          color: RecapColors.boomerangOrange),
      chapter: 1,
      stopAt: 2.7,
      seasons: const [(0, RecapSeason.monsoon), (1.5, RecapSeason.autumn)],
      emotes: const [(0, 2.3, RecapPose.worried)],
      blocks: const [
        RecapBlock([
          RecapLine(RecapStrings.missed, RecapLineKind.large, at: 0),
        ], until: 2.2),
      ],
    ),
    // 9. Contest days
    RecapScreenSpec(
      chapter: 1,
      duration: 4.8,
      seasons: const [(0, RecapSeason.autumn)],
      speeds: const [(0, walk), (2.0, RecapTimings.sprintSpeed)],
      blocks: [
        RecapBlock([
          const RecapLine(RecapStrings.otherLead, RecapLineKind.large, at: 0),
          RecapLine('${data.otherHitRate}', RecapLineKind.header,
              suffix: RecapStrings.percent, at: 0.15),
          const RecapLine(RecapStrings.ofTime, RecapLineKind.large, at: 0.45),
        ], until: 2.0),
        RecapBlock([
          const RecapLine(RecapStrings.contestLead, RecapLineKind.large,
              at: 2.0),
          RecapLine('${data.contestHitRate}', RecapLineKind.header,
              suffix: RecapStrings.percent, at: 2.0),
          const RecapLine(RecapStrings.contests, RecapLineKind.large,
              at: 2.2),
        ]),
      ],
    ),
    // 10. The crown
    _find(
      RecapMoment(RecapItem.crown, RecapArrival.crown,
          notice: 1.4,
          grab: 2.3,
          name: RecapStrings.crown,
          stat: RecapStrings.stateStat(data.stateRank),
          message: RecapStrings.pleaseWave,
          color: RecapColors.crownPink,
          wave: true),
      chapter: 1,
      stopAt: 1.2,
    ),
  ];
}
