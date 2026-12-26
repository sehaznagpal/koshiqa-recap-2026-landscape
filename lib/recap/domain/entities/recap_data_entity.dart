import 'package:koshiqa/recap/domain/entities/recap_sticker_type.dart';

class RecapBestDayEntity {
  const RecapBestDayEntity({
    required this.date,
    required this.steps,
    this.contest,
    this.contestDay,
  });

  final DateTime date;
  final int steps;
  final String? contest;
  final int? contestDay;
}

class RecapEarnedStickerEntity {
  const RecapEarnedStickerEntity({
    required this.type,
    this.count,
    this.missedContest,
    this.returnedContest,
  });

  final RecapStickerType type;
  final int? count;
  final String? missedContest;
  final String? returnedContest;
}

class RecapContestEntity {
  const RecapContestEntity(
      {required this.name,
      required this.joined,
      this.month = 1,
      this.days = 0,
      this.hitDays = 0});

  final String name;
  final bool joined;

  /// The month it began, its length and the days they hit 10K in it.
  final int month, days, hitDays;
}

class RecapDataEntity {
  const RecapDataEntity({
    required this.totalSteps,
    required this.activeDays,
    required this.dailySteps,
    required this.bestDay,
    required this.stickers,
    this.userName = '',
    this.percentile = 0,
    this.streakDays = 0,
    this.streakRank = 0,
    this.medals = 0,
    this.contests = const [],
    this.homeState = '',
    this.firstContestDays = 0,
    this.firstContestLength = 0,
    this.contestHitRate = 0,
    this.otherHitRate = 0,
    this.stateRank = 0,
    this.peakHour = 18,
    this.bigHourSteps = 0,
    this.bigHourDays = 0,
    this.tenKRunDays = 0,
    this.tenKRunFrom,
    this.tenKRunTo,
    this.brokenStreaks = 0,
    this.comebacks = 0,
    this.sunMornings = 0,
    this.bingoCards = 0,
    this.matchesWon = 0,
    this.matchesPlayed = 0,
    this.tortyHours = 0,
    this.triedEverything = false,
    this.teamSize = 0,
    this.referrals = 0,
    this.treesPlanted = 0,
    this.communitySteps = 0,
    this.communityTrees = 0,
    this.communityReferrals = 0,
    this.communityMedals = 0,
    this.communityFinishers = 0,
  });

  final int teamSize, referrals, treesPlanted;

  /// Everyone's totals.
  final int communitySteps, communityTrees;
  final int communityReferrals, communityMedals, communityFinishers;

  final int sunMornings, bingoCards, matchesWon, matchesPlayed, tortyHours;
  final bool triedEverything;

  /// The hour of the day they move most, 0 to 23.
  final int peakHour;

  /// Days with at least [bigHourSteps] in one hour.
  final int bigHourSteps, bigHourDays;

  /// The longest run of 10K days.
  final int tenKRunDays;
  final DateTime? tenKRunFrom, tenKRunTo;
  final int brokenStreaks, comebacks;

  /// In the order they were run.
  final List<RecapContestEntity> contests;
  final String homeState;

  final int medals, firstContestDays, firstContestLength;

  /// Percent of days with 10K, in contests and outside them.
  final int contestHitRate, otherHitRate;
  final int stateRank;

  final String userName;

  /// The share of people on Koshiqa whose step count they are ahead of.
  final int percentile;

  /// Longest run of active days, and its place on the streak board.
  final int streakDays, streakRank;

  final int totalSteps;
  final int activeDays;

  /// One entry per day from 1 January.
  final List<int> dailySteps;
  final RecapBestDayEntity? bestDay;
  final List<RecapEarnedStickerEntity> stickers;

  bool get isEmpty => totalSteps <= 0;
}
