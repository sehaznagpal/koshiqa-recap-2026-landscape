import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:koshiqa/recap/constants/recap_fonts.dart';
import 'package:koshiqa/recap/constants/recap_strings.dart';
import 'package:koshiqa/recap/constants/recap_visual_direction.dart';
import 'package:koshiqa/recap/data/mock/mock_recap_repository.dart';
import 'package:koshiqa/recap/domain/repositories/recap_analytics.dart';
import 'package:koshiqa/recap/domain/usecases/fetch_recap_usecase.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_story_controller.dart';
import 'package:koshiqa/recap/presentation/screens/recap_story_screen.dart';

class _Analytics implements RecapAnalytics {
  @override
  void track(String event, [Map<String, Object>? params]) {}
}

Future<void> _open(
  WidgetTester tester,
  RecapVisualDirection direction,
  RecapMockScenario scenario,
) async {
  await GetIt.instance.reset();
  GetIt.instance.registerFactory(
    () => RecapStoryController(
      fetchRecap: FetchRecapUseCase(MockRecapRepository(scenario: scenario)),
      analytics: _Analytics(),
    ),
  );
  tester.view.physicalSize = const Size(360, 640);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: const TextScaler.linear(1.3)),
        child: child!,
      ),
      home: RecapStoryScreen(firstName: 'Sehaz', direction: direction),
    ),
  );
}

/// The scenery never settles, so step through time instead.
Future<void> _wait(WidgetTester tester, [int frames = 40]) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUpAll(() => RecapFonts.useGoogleFonts = false);

  for (final direction in RecapVisualDirection.values) {
    for (final scenario in RecapMockScenario.values) {
      testWidgets('${direction.name} ${scenario.name} has no overflow',
          (tester) async {
        await _open(tester, direction, scenario);
        await tester.pump();
        expect(tester.takeException(), isNull);
        await _wait(tester, 30);
        expect(tester.takeException(), isNull);

        switch (scenario) {
          case RecapMockScenario.error:
            expect(find.text(RecapStrings.retry), findsOneWidget);
          case RecapMockScenario.empty:
            expect(find.text(RecapStrings.emptyTitle), findsOneWidget);
          default:
            await tester.tapAt(const Offset(300, 300));
            await _wait(tester, 2);
            if (direction == RecapVisualDirection.world) {
              // The first tap may only finish the typed line.
              await tester.tapAt(const Offset(300, 300));
            }
            await _wait(tester);
            expect(find.text(RecapStrings.stepsSuffix), findsOneWidget);
            expect(tester.takeException(), isNull);
        }
        await tester.pumpWidget(const SizedBox());
      });
    }
  }
}
