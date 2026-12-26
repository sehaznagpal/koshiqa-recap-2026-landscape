import 'dart:math';

const _boomerang = {
  'type': 'boomerang',
  'missedContest': 'Hyderabad',
  'returnedContest': 'Assam',
};
const _lightning = {'type': 'lightning_legs', 'count': 38};

/// Sample API response. This is the contract for the backend.
Map<String, dynamic> recapMockJson(List<Map<String, Object>> stickers,
        {DateTime? bestDay}) =>
    {
      'data': {
        'userName': 'Meera',
        'percentile': 90, // PLACEHOLDER
        'streakDays': 214,
        'streakRank': 41,
        'medals': 2,
        'homeState': 'Telangana',
        'contests': [
          {
            'name': 'Hyderabad',
            'joined': true,
            'month': 2,
            'days': 60,
            'hitDays': 46,
          },
          {'name': 'Assam', 'joined': false, 'month': 6, 'days': 60},
          {
            'name': 'Madhya Pradesh',
            'joined': true,
            'month': 10,
            'days': 60,
            'hitDays': 41,
          },
        ],
        'firstContestDays': 46,
        'firstContestLength': 60,
        'contestHitRate': 87,
        'otherHitRate': 56,
        'stateRank': 2,
        'peakHour': 18,
        'bigHourSteps': 4000,
        'bigHourDays': 64,
        'tenKRunDays': 62,
        'tenKRunFrom': '2026-10-01',
        'tenKRunTo': '2026-12-01',
        'brokenStreaks': 6,
        'comebacks': 6,
        'sunMornings': 24,
        'bingoCards': 4,
        'matchesWon': 22,
        'matchesPlayed': 34,
        'tortyHours': 4,
        'triedEverything': true,
        'teamSize': 8,
        'referrals': 3,
        'treesPlanted': 2,
        'communitySteps': 30400000000,
        'communityTrees': 24664, // PLACEHOLDER
        'communityReferrals': 12000, // PLACEHOLDER
        'communityMedals': 50000, // PLACEHOLDER
        'communityFinishers': 18000, // PLACEHOLDER, no screen shows it yet
        'totalSteps': 4312480,
        'activeDays': 331,
        'bestDay': {
          'date': bestDay?.toIso8601String() ?? '2026-03-14',
          'steps': 31240,
          'contest': 'Hyderabad',
          'contestDay': 19,
        },
        'dailySteps': _dailySteps(),
        'stickers': stickers,
      },
    };

const List<Map<String, Object>> recapTypicalStickers = [
  _boomerang,
  _lightning,
  {'type': 'slow_and_steady', 'count': 62},
  {'type': 'medal_jar', 'count': 6},
];

const List<Map<String, Object>> recapOneSticker = [_lightning];

const List<Map<String, Object>> recapCollectorStickers = [
  {'type': 'sky_high'},
  {'type': 'hot_streak'},
  {'type': 'tough_to_beat'},
  {'type': 'bandaged_flame', 'count': 6},
  {'type': 'swiss_army_knife'},
  _boomerang,
  _lightning,
  {'type': 'slow_and_steady', 'count': 118},
  {'type': 'medal_jar', 'count': 9},
  {'type': 'sunrise_mug', 'count': 24},
  {'type': 'full_house', 'count': 4},
  {'type': 'torty_o_clock', 'count': 4},
  {'type': 'never_walks_alone', 'count': 3},
  {'type': 'shifting_gears'},
  {'type': 'green_footprint', 'count': 3},
];

/// 355 days, 331 of them active, summing to 43,12,480 with the best on
/// 29 November.
List<int> _dailySteps() {
  const days = 355, active = 331, total = 4312480, best = 31240, bestAt = 332;
  final random = Random(2026);
  final list = List<int>.filled(days, 0);
  final others = [
    for (var i = 0; i < days; i++)
      if (i != bestAt) i,
  ]..shuffle(random);
  final chosen = others.take(active - 1).toList();
  final weights = [for (final _ in chosen) 0.5 + random.nextDouble()];
  final sum = weights.reduce((a, b) => a + b);
  var used = 0;
  for (var i = 0; i < chosen.length; i++) {
    final value = ((total - best) * weights[i] / sum).floor();
    list[chosen[i]] = value;
    used += value;
  }
  list[chosen.first] += total - best - used;
  list[bestAt] = best;
  return list;
}
