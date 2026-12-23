import 'package:koshiqa/recap/data/mock/mock_recap_repository.dart';

abstract final class RecapConfig {
  /// true: mock data. false: real API.
  static const bool useMockData = true;

  static const RecapMockScenario mockScenario = RecapMockScenario.typical;
}
