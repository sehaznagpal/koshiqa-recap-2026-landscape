import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:koshiqa/recap/constants/recap_type.dart';
import 'package:koshiqa/recap/presentation/world/recap_world.dart';

void main() {
  test('every tone reads on every sky it is chosen for', () {
    for (final season in RecapSeason.values) {
      final theme = season.theme;
      final ui.Color sky = RecapTone.at(theme.sky);
      final tone = RecapTone.on(sky,
          warm: season == RecapSeason.spring,
          wet: season == RecapSeason.monsoon);
      for (final ink in [tone.text, tone.soft]) {
        expect(RecapTone.contrast(ink, sky), greaterThanOrEqualTo(4.5),
            reason: '$season: $ink on $sky');
      }
      expect(RecapTone.contrast(tone.onBox, tone.box),
          greaterThanOrEqualTo(4.5));
    }
  });
}
