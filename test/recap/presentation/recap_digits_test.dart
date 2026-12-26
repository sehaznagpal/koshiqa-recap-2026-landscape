import 'dart:io';

import 'package:flutter/services.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:koshiqa/recap/constants/recap_type.dart';
import 'package:koshiqa/recap/presentation/type/recap_digits.dart';
import 'package:koshiqa/recap/presentation/type/recap_part.dart';

/// Nothing is swapped, re-spaced or resized as a number lands.
void main() {
  testWidgets('each number is the same on landing and a second later',
      (tester) async {
    // With the real Sora, not the test's blocks.
    await tester.runAsync(() async {
      HttpOverrides.global = null;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (call) async => Directory.systemTemp.createTempSync().path);
      await RecapFonts.preload();
    });
    for (final text in const [
      '43,12,480', '1,11,111', '9,87,654', '331', '111', '31,240' //
    ]) {
      for (final role in [RecapRole.number, RecapRole.cardNumber]) {
        final digits = RecapDigits(text, role, max: 294);
        expect(digits.width, lessThanOrEqualTo(294.01), reason: text);
        final box = digits.width + RecapDigits.side * 2;
        for (final (enter, lands) in const [
          (RecapEnter.countUp, RecapDigits.countLands),
          (RecapEnter.rollIn, RecapDigits.daysLands),
          (RecapEnter.grow, RecapDigits.growLands),
        ]) {
          final at = digits.frame(enter, lands, travel: 56);
          final after = digits.frame(enter, lands + 1, travel: 56);
          expect(at.glyphs, after.glyphs, reason: '$text $enter');
          expect((at.alpha, at.rise, at.scale), (1.0, 0.0, 1.0));
          expect((after.alpha, after.rise, after.scale), (1.0, 0.0, 1.0));
          expect(at.glyphs.map((g) => g.char).join(), text);
          // The first frame already has every slot, inside the same box.
          final first = digits.frame(enter, 0.001, travel: 56);
          expect(first.glyphs.map((g) => g.dx), at.glyphs.map((g) => g.dx),
              reason: '$text $enter');
        }
        expect(digits.slid(digits.slideLands), digits.slid(digits.slideLands + 1),
            reason: text);
        expect(digits.width + RecapDigits.side * 2, box);
        digits.dispose();
      }
    }
  });
}
