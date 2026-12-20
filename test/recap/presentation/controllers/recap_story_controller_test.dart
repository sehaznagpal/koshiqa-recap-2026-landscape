import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koshiqa/recap/data/mock/mock_recap_repository.dart';
import 'package:koshiqa/recap/domain/entities/recap_entity.dart';
import 'package:koshiqa/recap/domain/repositories/recap_analytics.dart';
import 'package:koshiqa/recap/domain/repositories/recap_repository.dart';
import 'package:koshiqa/recap/domain/usecases/fetch_recap_usecase.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_journey.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_story_controller.dart';
import 'package:koshiqa/services/remote_service/failure.dart';
import 'package:koshiqa/services/remote_service/network_types.dart';

class _Analytics implements RecapAnalytics {
  @override
  void track(String event, [Map<String, Object>? params]) {}
}

class _Repository implements RecapRepository {
  int calls = 0;
  bool fail = false;

  @override
  APIResponse<RecapEntity?> fetchRecap() async {
    calls++;
    if (fail) return const Left(APIFailure('no'));
    return MockRecapRepository().fetchRecap();
  }
}

RecapStoryController _controller(RecapRepository repository) =>
    RecapStoryController(
      fetchRecap: FetchRecapUseCase(repository),
      analytics: _Analytics(),
    );

void main() {
  test('error then retry', () async {
    final repository = _Repository()..fail = true;
    final controller = _controller(repository);
    await controller.load();
    expect(controller.state, RecapLoadState.error);
    repository.fail = false;
    await controller.load();
    expect(controller.state, RecapLoadState.ready);
  });

  test('empty, duplicate load and dispose mid-request', () async {
    final empty = _controller(
      MockRecapRepository(scenario: RecapMockScenario.empty),
    );
    await empty.load();
    expect(empty.state, RecapLoadState.empty);

    final repository = _Repository();
    final controller = _controller(repository);
    final first = controller.load();
    final second = controller.load();
    controller.dispose();
    await Future.wait([first, second]);
    expect(repository.calls, 1);
  });

  test('paging stays in range and the sticker stays collected', () async {
    final controller = _controller(_Repository());
    await controller.load();
    controller
      ..previous()
      ..next()
      ..next()
      ..collectSteps()
      ..previous();
    expect(controller.page, 0);
    expect(controller.stepsCollected, isTrue);
  });

  test('journey walks to the next stop in steps', () {
    final journey = RecapJourney(speed: 6)..goTo(1);
    addTearDown(journey.dispose);
    expect(journey.walking, isTrue);
    for (var i = 0; i < 40; i++) {
      journey.advance();
    }
    expect(journey.walking, isFalse);
    expect(journey.progress, 1);
  });
}
