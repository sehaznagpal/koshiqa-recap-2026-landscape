import 'package:koshiqa/recap/constants/recap_fonts.dart';
import 'package:koshiqa/recap/constants/recap_visual_direction.dart';
import 'package:koshiqa/recap/data/mock/mock_recap_repository.dart';

abstract final class RecapConfig {
  /// true: MockRecapRepository. false: RecapRepositoryImpl.
  static const bool useMockData = true;
  static const RecapMockScenario mockScenario = RecapMockScenario.success;
  static const RecapVisualDirection direction = RecapVisualDirection.world;
  static const RecapBodyFont bodyFont = RecapBodyFont.generalSans;
}
