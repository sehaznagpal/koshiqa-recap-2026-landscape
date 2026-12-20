Map<String, dynamic> _recap(int steps, int percentile) => {
      'data': {
        'firstName': 'Sehaz',
        'totalSteps2026': steps,
        'percentile': percentile,
        'stepsSticker': {'id': 'steps_2026', 'label': 'Steps'},
      },
    };

/// Top 10%.
final recapMockJson = _recap(2345678, 92);
final recapTop40MockJson = _recap(1482300, 68);
final recapBelowHalfMockJson = _recap(612450, 34);
final recapStressMockJson = _recap(12345678, 99);
