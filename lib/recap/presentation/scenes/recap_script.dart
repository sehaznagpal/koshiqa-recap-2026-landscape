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
  const RecapCopy(this.text, this.style, {required this.top, required this.at});
  final String text;
  final RecapCopyStyle style;
  final double top, at;
}

/// A header. With [countFrom] it starts there at [at] and counts to [text]
/// between [countAt] and [countEnd].
class RecapHeader {
  const RecapHeader(this.text,
      {required this.top,
      required this.at,
      this.suffix = '',
      this.big = false,
      this.countFrom,
      this.countAt = 0,
      this.countEnd = 0});
  final String text, suffix;
  final double top, at, countAt, countEnd;
  final bool big;
  final double? countFrom;
}

class RecapDialogSpec {
  const RecapDialogSpec(this.text,
      {required this.at, this.until, this.item = false});
  final String text;
  final double at;
  final double? until;
  final bool item;
}

/// The item Torty finds: it waits ahead on the land, rises on [jumpAt], then
/// flies into the shell.
class RecapItemSpec {
  const RecapItemSpec(
      {required this.jumpAt, required this.flyAt, required this.landAt});
  final double jumpAt, flyAt, landAt;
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
      chapter: 1,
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
            countAt: 2.2,
            countEnd: 5.0),
      ],
    ),
    // 3. Active days
    RecapScreenSpec(
      chapter: 2,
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
            countAt: 1.4,
            countEnd: 8.2),
      ],
    ),
    // 4. Best day
    if (best != null)
      RecapScreenSpec(
        chapter: 3,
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
              countAt: 1.2,
              countEnd: 4.2),
        ],
      ),
    // 5. The streak trophy
    RecapScreenSpec(
      chapter: 4,
      intro: 13,
      hold: 3,
      speeds: const [(0, 68), (3.4, 0)],
      poses: const [
        (0, RecapPose.happy),
        (9.6, RecapPose.cheer),
        (11.4, RecapPose.happy),
      ],
      jumpAt: 3.5,
      item: const RecapItemSpec(jumpAt: 3.5, flyAt: 8.6, landAt: 9.6),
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
            at: 5.6, until: 8.6, item: true),
        RecapDialogSpec(RecapStrings.intoShell, at: 10.2),
      ],
      cues: const [(3.5, RecapKey.up), (4.1, RecapKey.a), (9.6, RecapKey.a)],
    ),
  ];
}
