import 'package:intl/intl.dart';
import 'package:koshiqa/recap/constants/recap_strings.dart';
import 'package:koshiqa/recap/constants/recap_timings.dart';
import 'package:koshiqa/recap/domain/entities/recap_data_entity.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_keys.dart';
import 'package:koshiqa/recap/presentation/world/recap_world.dart';

enum RecapCopyStyle { large, small }

/// A line of body text. [top] is in design units.
class RecapCopy {
  const RecapCopy(this.text, this.style,
      {required this.top, required this.at, this.until});
  final String text;
  final RecapCopyStyle style;
  final double top, at;

  /// Leaves early, to make room.
  final double? until;
}

/// A header. With [countFrom] it starts there and counts through [counts],
/// each (start, end, value), resting in between.
class RecapHeader {
  const RecapHeader(this.text,
      {required this.top,
      required this.at,
      this.suffix = '',
      this.big = false,
      this.countFrom,
      this.counts = const []});
  final String text, suffix;
  final double top, at;
  final bool big;
  final double? countFrom;
  final List<(double, double, double)> counts;
}

class RecapDialogSpec {
  const RecapDialogSpec(this.text, {required this.at, this.until, this.item});
  final String text;
  final double at;
  final double? until;

  /// Set for a "NEW ITEM" box.
  final RecapItem? item;
}

/// How a found item turns up.
enum RecapArrival { ahead, fall, boomerang, crown }

/// An item arrives at [arriveAt], rises to the centre at [riseAt] unless it is
/// worn, then flies into the shell.
class RecapItemSpec {
  const RecapItemSpec(this.item, this.arrival,
      {this.arriveAt = 0,
      this.passAt,
      this.riseAt,
      this.riseY = 285,
      this.riseSize = 120,
      required this.flyAt,
      required this.landAt});
  final RecapItem item;
  final RecapArrival arrival;
  final double arriveAt, riseY, riseSize, flyAt, landAt;
  final double? passAt, riseAt;
}

/// One screen. Later chapters only add entries to [recapScript].
class RecapScreenSpec {
  const RecapScreenSpec({
    required this.chapter,
    required this.intro,
    this.hold = 2,
    this.seasons = const [(0, RecapSeason.openSky)],
    this.speeds = const [(0, 0)],
    this.poses = const [],
    this.headers = const [],
    this.copy = const [],
    this.dialogs = const [],
    this.cues = const [],
    this.button,
    this.pressAt,
    this.jumpAt,
    this.item,
    this.emotes = const [],
  });

  final int chapter;
  final double intro, hold;

  /// Each entry holds from its time onwards.
  final List<(double, RecapSeason)> seasons;
  final List<(double, double)> speeds;

  /// How Torty stands, when not walking.
  final List<(double, RecapPose)> poses;
  final List<RecapHeader> headers;
  final List<RecapCopy> copy;
  final List<RecapDialogSpec> dialogs;
  final List<(double, RecapKey)> cues;

  /// The on-screen button appears at this time and presses itself at [pressAt].
  final (String, double)? button;
  final double? pressAt, jumpAt;
  final RecapItemSpec? item;

  /// (from, to, pose) shown even while he is walking.
  final List<(double, double, RecapPose)> emotes;

  static T at<T>(List<(double, T)> keys, double time) {
    var value = keys.first.$2;
    for (final (from, next) in keys) {
      if (time >= from) value = next;
    }
    return value;
  }
}

List<RecapScreenSpec> recapScript(RecapDataEntity data) {
  final number = NumberFormat.decimalPattern('en_IN');
  final best = data.bestDay;
  const walk = RecapTimings.walkSpeed;
  return [
    // 1. Opening
    RecapScreenSpec(
      chapter: 0,
      intro: 12.4,
      hold: 0.2,
      speeds: const [(0, 0), (11.9, walk)],
      poses: const [(0, RecapPose.wave), (2.6, RecapPose.happy)],
      dialogs: [
        RecapDialogSpec(RecapStrings.hello(data.userName), at: 0.5, until: 3.8),
        const RecapDialogSpec(RecapStrings.comeAlong, at: 4.2, until: 8.4),
      ],
      copy: const [
        RecapCopy(RecapStrings.presents, RecapCopyStyle.large,
            top: 90, at: 8.8),
      ],
      headers: const [
        RecapHeader(RecapStrings.titleTop, top: 96, at: 9.0, big: true),
        RecapHeader(RecapStrings.titleBottom, top: 190, at: 9.2, big: true),
      ],
      button: (RecapStrings.start, 10),
      pressAt: 11.5,
      cues: const [(11.5, RecapKey.a)],
    ),
    // 2. Total steps
    RecapScreenSpec(
      chapter: 0,
      intro: 6,
      speeds: const [(0, walk)],
      copy: const [
        RecapCopy(RecapStrings.stepsLead, RecapCopyStyle.large,
            top: 64, at: 0.3),
        RecapCopy(RecapStrings.stepsMore, RecapCopyStyle.large,
            top: 232, at: 5.2),
      ],
      headers: [
        RecapHeader(number.format(data.totalSteps),
            top: 128,
            at: 1.0,
            countFrom: 1,
            counts: [(2.2, 5.0, data.totalSteps.toDouble())]),
      ],
    ),
    // 3. Active days
    RecapScreenSpec(
      chapter: 0,
      intro: 9.2,
      speeds: const [(0, walk)],
      seasons: const [
        (0, RecapSeason.openSky),
        (2.4, RecapSeason.monsoon),
        (4.6, RecapSeason.autumn),
        (6.8, RecapSeason.winter),
      ],
      copy: const [
        RecapCopy(RecapStrings.daysLead, RecapCopyStyle.large,
            top: 64, at: 0.3),
        RecapCopy(RecapStrings.daysAside, RecapCopyStyle.small,
            top: 210, at: 8.4),
      ],
      headers: [
        RecapHeader(number.format(data.activeDays),
            suffix: RecapStrings.daysSuffix,
            top: 84,
            at: 0.8,
            countFrom: 1,
            counts: [(1.4, 8.2, data.activeDays.toDouble())]),
      ],
    ),
    // 4. Best day
    if (best != null)
      RecapScreenSpec(
        chapter: 0,
        intro: 6,
        seasons: const [(0, RecapSeason.winter)],
        speeds: const [(0, walk), (1.2, RecapTimings.sprintSpeed), (3.9, 0)],
        poses: const [(0, RecapPose.worried)],
        copy: [
          RecapCopy(
              RecapStrings.bestLead(DateFormat('d MMMM').format(best.date)),
              RecapCopyStyle.large,
              top: 64,
              at: 0.3),
          const RecapCopy(RecapStrings.bestAside, RecapCopyStyle.small,
              top: 238, at: 4.8),
        ],
        headers: [
          RecapHeader(number.format(best.steps),
              suffix: RecapStrings.bestSuffix,
              top: 130,
              at: 0.9,
              countFrom: 1,
              counts: [(1.2, 4.2, best.steps.toDouble())]),
        ],
      ),
    // 5. The streak trophy
    RecapScreenSpec(
      chapter: 0,
      intro: 13,
      hold: 3,
      speeds: const [(0, 68), (3.4, 0)],
      poses: const [
        (0, RecapPose.happy),
        (9.6, RecapPose.cheer),
        (11.4, RecapPose.happy),
      ],
      jumpAt: 3.5,
      item: const RecapItemSpec(RecapItem.trophy, RecapArrival.ahead,
          arriveAt: 3.4, riseAt: 3.9, flyAt: 8.6, landAt: 9.6),
      headers: [
        RecapHeader(number.format(data.streakDays),
            suffix: RecapStrings.streakSuffix, top: 76, at: 4.6),
      ],
      copy: [
        RecapCopy(RecapStrings.streakAside(data.streakRank),
            RecapCopyStyle.small,
            top: 188, at: 5.0),
      ],
      dialogs: const [
        RecapDialogSpec(RecapStrings.foundTrophy,
            at: 5.6, until: 8.6, item: RecapItem.trophy),
        RecapDialogSpec(RecapStrings.intoShell, at: 10.2),
      ],
      cues: const [(3.5, RecapKey.up), (4.1, RecapKey.a), (9.6, RecapKey.a)],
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
      intro: 9,
      seasons: const [(0, RecapSeason.openSky), (2.0, RecapSeason.spring)],
      speeds: const [(0, walk)],
      emotes: const [(6.2, 7.4, RecapPose.cheer)],
      jumpAt: 6.2,
      cues: const [(6.2, RecapKey.up)],
      copy: const [
        RecapCopy(RecapStrings.bigOnes, RecapCopyStyle.large,
            top: 120, at: 0.3, until: 2.4),
        RecapCopy(RecapStrings.medalsLead, RecapCopyStyle.large,
            top: 64, at: 3.2),
        RecapCopy(RecapStrings.medalsAside, RecapCopyStyle.small,
            top: 232, at: 5.4),
      ],
      headers: [
        RecapHeader('${data.medals}',
            suffix: RecapStrings.medalsSuffix, top: 128, at: 4.4),
      ],
    ),
    // 7. The star
    RecapScreenSpec(
      chapter: 1,
      intro: 12,
      seasons: const [(0, RecapSeason.spring)],
      speeds: const [(0, walk), (6.6, 0)],
      jumpAt: 5.8,
      item: const RecapItemSpec(RecapItem.star, RecapArrival.fall,
          arriveAt: 4.2,
          riseAt: 6.5,
          riseY: 310,
          riseSize: 88,
          flyAt: 10.4,
          landAt: 11.4),
      cues: const [
        (5.8, RecapKey.up),
        (6.15, RecapKey.a),
        (11.4, RecapKey.a),
      ],
      copy: const [
        RecapCopy(RecapStrings.firstLead, RecapCopyStyle.large,
            top: 64, at: 0.4),
        RecapCopy(RecapStrings.firstAside, RecapCopyStyle.large,
            top: 232, at: 3.8),
      ],
      headers: [
        RecapHeader('${data.firstContestDays}',
            suffix: RecapStrings.ofDays(data.firstContestLength),
            top: 128,
            at: 1.2,
            countFrom: 1,
            counts: [(1.6, 3.6, data.firstContestDays.toDouble())]),
      ],
      dialogs: const [
        RecapDialogSpec(RecapStrings.foundStar,
            at: 7.6, until: 10.4, item: RecapItem.star),
      ],
    ),
    // 8. The boomerang
    RecapScreenSpec(
      chapter: 1,
      intro: 15,
      seasons: const [
        (0, RecapSeason.spring),
        (0.8, RecapSeason.monsoon),
        (6.6, RecapSeason.autumn),
      ],
      speeds: const [(0, walk), (8.6, 0)],
      emotes: const [(0.4, 8.4, RecapPose.worried)],
      item: const RecapItemSpec(RecapItem.boomerang, RecapArrival.boomerang,
          passAt: 3.2,
          arriveAt: 7.2,
          riseAt: 9,
          riseY: 305,
          riseSize: 100,
          flyAt: 13.4,
          landAt: 14.4),
      cues: const [(8.6, RecapKey.a), (14.4, RecapKey.a)],
      copy: const [
        RecapCopy(RecapStrings.missed, RecapCopyStyle.large,
            top: 120, at: 1.8, until: 7.0),
        RecapCopy(RecapStrings.butYou, RecapCopyStyle.large,
            top: 80, at: 9.2),
        RecapCopy(RecapStrings.nextOne, RecapCopyStyle.large,
            top: 214, at: 10.0),
      ],
      headers: const [
        RecapHeader(RecapStrings.cameBack, top: 112, at: 9.5),
      ],
      dialogs: const [
        RecapDialogSpec(RecapStrings.foundBoomerang,
            at: 10.8, until: 13.4, item: RecapItem.boomerang),
      ],
    ),
    // 9. Contest days
    RecapScreenSpec(
      chapter: 1,
      intro: 11.5,
      seasons: const [(0, RecapSeason.autumn)],
      speeds: const [(0, walk), (4.8, RecapTimings.sprintSpeed), (8.0, 0)],
      copy: [
        const RecapCopy(RecapStrings.contestLead, RecapCopyStyle.large,
            top: 72, at: 8.2),
        RecapCopy(RecapStrings.contestAside(data.otherHitRate),
            RecapCopyStyle.small,
            top: 270, at: 8.6),
      ],
      headers: [
        RecapHeader('${data.contestHitRate}',
            suffix: RecapStrings.percent,
            big: true,
            top: 108,
            at: 0.6,
            countFrom: 1,
            counts: [
              (1.0, 3.0, data.otherHitRate.toDouble()),
              (5.0, 7.8, data.contestHitRate.toDouble()),
            ]),
      ],
      dialogs: const [RecapDialogSpec(RecapStrings.contests, at: 9.4)],
    ),
    // 10. The crown
    RecapScreenSpec(
      chapter: 1,
      intro: 14,
      hold: 3,
      seasons: const [(0, RecapSeason.autumn), (0.6, RecapSeason.openSky)],
      speeds: const [(0, walk), (3.2, 0)],
      poses: const [
        (0, RecapPose.happy),
        (9.4, RecapPose.wave),
        (11.8, RecapPose.happy),
      ],
      item: const RecapItemSpec(RecapItem.crown, RecapArrival.crown,
          arriveAt: 1.0, flyAt: 12.0, landAt: 13.0),
      cues: const [(3.4, RecapKey.a), (13.0, RecapKey.a)],
      headers: [
        RecapHeader(RecapStrings.rank(data.stateRank), top: 84, at: 4.0),
      ],
      copy: const [
        RecapCopy(RecapStrings.stateAside, RecapCopyStyle.large,
            top: 188, at: 4.5),
      ],
      dialogs: const [
        RecapDialogSpec(RecapStrings.foundCrown,
            at: 5.4, until: 8.4, item: RecapItem.crown),
        RecapDialogSpec(RecapStrings.pleaseWave, at: 8.8, until: 11.8),
      ],
    ),
  ];
}
