import 'package:dartz/dartz.dart';
import 'package:koshiqa/recap/data/mock/recap_mock_data.dart';
import 'package:koshiqa/recap/data/models/recap_model.dart';
import 'package:koshiqa/recap/domain/entities/recap_data_entity.dart';
import 'package:koshiqa/recap/domain/repositories/recap_repository.dart';
import 'package:koshiqa/services/remote_service/failure.dart';
import 'package:koshiqa/services/remote_service/network_types.dart';

enum RecapMockScenario {
  typical,
  collector,
  oneSticker,
  noStickers,
  error,
  empty,
}

class MockRecapRepository implements RecapRepository {
  MockRecapRepository({
    this.scenario = RecapMockScenario.typical,
    this.delay = const Duration(milliseconds: 600),
    this.bestDay,
  });

  final RecapMockScenario scenario;
  final Duration delay;

  /// Another date for the biggest day, to try its season.
  final DateTime? bestDay;

  @override
  APIResponse<RecapDataEntity> fetchRecap() async {
    await Future<void>.delayed(delay);
    final stickers = switch (scenario) {
      RecapMockScenario.typical => recapTypicalStickers,
      RecapMockScenario.collector => recapCollectorStickers,
      RecapMockScenario.oneSticker => recapOneSticker,
      _ => const <Map<String, Object>>[],
    };
    if (scenario == RecapMockScenario.error) {
      return const Left(APIFailure('Something went wrong. Please try again.'));
    }
    final json = scenario == RecapMockScenario.empty
        ? const <String, dynamic>{}
        : recapMockJson(stickers, bestDay: bestDay);
    return Right(RecapModel.fromJson(json).toEntity());
  }
}
