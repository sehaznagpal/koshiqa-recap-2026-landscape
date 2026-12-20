import 'package:dartz/dartz.dart';
import 'package:koshiqa/recap/data/mock/recap_mock_data.dart';
import 'package:koshiqa/recap/data/models/recap_model.dart';
import 'package:koshiqa/recap/domain/entities/recap_entity.dart';
import 'package:koshiqa/recap/domain/repositories/recap_repository.dart';
import 'package:koshiqa/services/remote_service/failure.dart';
import 'package:koshiqa/services/remote_service/network_types.dart';

enum RecapMockScenario {
  /// Top 10% of walkers.
  success,
  top40,
  belowHalf,
  empty,
  error,
  stress,
}

class MockRecapRepository implements RecapRepository {
  MockRecapRepository({this.scenario = RecapMockScenario.success});
  final RecapMockScenario scenario;

  @override
  APIResponse<RecapEntity?> fetchRecap() async {
    await Future<void>.delayed(const Duration(milliseconds: 800));
    return switch (scenario) {
      RecapMockScenario.error => const Left(APIFailure('Mock error')),
      RecapMockScenario.empty => const Right(null),
      RecapMockScenario.success =>
        Right(RecapModel.fromJson(recapMockJson).toEntity()),
      RecapMockScenario.top40 =>
        Right(RecapModel.fromJson(recapTop40MockJson).toEntity()),
      RecapMockScenario.belowHalf =>
        Right(RecapModel.fromJson(recapBelowHalfMockJson).toEntity()),
      RecapMockScenario.stress =>
        Right(RecapModel.fromJson(recapStressMockJson).toEntity()),
    };
  }
}
