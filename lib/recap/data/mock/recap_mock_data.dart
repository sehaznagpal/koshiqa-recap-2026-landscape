import 'dart:math';

const _boomerang = {
  'type': 'boomerang',
  'missedContest': 'Hyderabad',
  'returnedContest': 'Assam',
};
const _lightning = {'type': 'lightning_legs', 'count': 38};

/// Sample API response. This is the contract for the backend.
Map<String, dynamic> recapMockJson(List<Map<String, Object>> stickers) => {
      'data': {
        'totalSteps': 2480312,
        'activeDays': 244,
        'bestDay': {
          'date': '2026-03-14',
          'steps': 28540,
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

/// 355 days, 244 of them active, summing to 24,80,312 with the best on day 73.
List<int> _dailySteps() {
  const days = 355, active = 244, total = 2480312, best = 28540, bestAt = 72;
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
