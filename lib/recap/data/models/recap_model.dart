import 'package:koshiqa/recap/domain/entities/recap_data_entity.dart';
import 'package:koshiqa/recap/domain/entities/recap_sticker_type.dart';

int _int(Object? value) => value is num ? value.toInt() : 0;
String? _string(Object? value) => value is String ? value : null;

class RecapModel {
  const RecapModel({required this.entity});

  final RecapDataEntity entity;

  factory RecapModel.fromJson(dynamic json) {
    final data = json is Map && json['data'] is Map ? json['data'] as Map : {};
    final best = data['bestDay'];
    final daily = data['dailySteps'];
    final stickers = data['stickers'];
    final contests = data['contests'];
    final date =
        best is Map ? DateTime.tryParse(_string(best['date']) ?? '') : null;

    return RecapModel(
      entity: RecapDataEntity(
        userName: _string(data['userName']) ?? '',
        percentile: _int(data['percentile']),
        streakDays: _int(data['streakDays']),
        streakRank: _int(data['streakRank']),
        medals: _int(data['medals']),
        homeState: _string(data['homeState']) ?? '',
        contests: [
          if (contests is List)
            for (final item in contests.whereType<Map>())
              if (_string(item['name']) case final name?)
                RecapContestEntity(
                  name: name,
                  joined: item['joined'] == true,
                  month: _int(item['month']).clamp(1, 12),
                  days: _int(item['days']),
                  hitDays: _int(item['hitDays']),
                ),
        ],
        firstContestDays: _int(data['firstContestDays']),
        firstContestLength: _int(data['firstContestLength']),
        contestHitRate: _int(data['contestHitRate']),
        otherHitRate: _int(data['otherHitRate']),
        stateRank: _int(data['stateRank']),
        peakHour: data['peakHour'] is num ? _int(data['peakHour']) : 18,
        bigHourSteps: _int(data['bigHourSteps']),
        bigHourDays: _int(data['bigHourDays']),
        tenKRunDays: _int(data['tenKRunDays']),
        tenKRunFrom: DateTime.tryParse(_string(data['tenKRunFrom']) ?? ''),
        tenKRunTo: DateTime.tryParse(_string(data['tenKRunTo']) ?? ''),
        brokenStreaks: _int(data['brokenStreaks']),
        comebacks: _int(data['comebacks']),
        sunMornings: _int(data['sunMornings']),
        bingoCards: _int(data['bingoCards']),
        matchesWon: _int(data['matchesWon']),
        matchesPlayed: _int(data['matchesPlayed']),
        tortyHours: _int(data['tortyHours']),
        triedEverything: data['triedEverything'] == true,
        teamSize: _int(data['teamSize']),
        referrals: _int(data['referrals']),
        treesPlanted: _int(data['treesPlanted']),
        communitySteps: _int(data['communitySteps']),
        communityTrees: _int(data['communityTrees']),
        communityReferrals: _int(data['communityReferrals']),
        communityMedals: _int(data['communityMedals']),
        communityFinishers: _int(data['communityFinishers']),
        totalSteps: _int(data['totalSteps']),
        activeDays: _int(data['activeDays']),
        dailySteps: daily is List ? daily.map(_int).toList() : const [],
        bestDay: best is Map && date != null
            ? RecapBestDayEntity(
                date: date,
                steps: _int(best['steps']),
                contest: _string(best['contest']),
                contestDay:
                    best['contestDay'] is num ? _int(best['contestDay']) : null,
              )
            : null,
        stickers: [
          if (stickers is List)
            for (final item in stickers.whereType<Map>())
              if (RecapStickerType.fromApiId(item['type']) case final type?)
                RecapEarnedStickerEntity(
                  type: type,
                  count: item['count'] is num ? _int(item['count']) : null,
                  missedContest: _string(item['missedContest']),
                  returnedContest: _string(item['returnedContest']),
                ),
        ],
      ),
    );
  }

  RecapDataEntity toEntity() => entity;
}
