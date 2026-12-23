import 'package:get_it/get_it.dart';
import 'package:koshiqa/recap/config/recap_config.dart';
import 'package:koshiqa/recap/data/mock/mock_recap_repository.dart';
import 'package:koshiqa/recap/data/remote_data_source/recap_service.dart';
import 'package:koshiqa/recap/data/repositories/recap_debug_analytics.dart';
import 'package:koshiqa/recap/data/repositories/recap_repository_impl.dart';
import 'package:koshiqa/recap/domain/repositories/recap_analytics.dart';
import 'package:koshiqa/recap/domain/repositories/recap_repository.dart';
import 'package:koshiqa/recap/domain/usecases/build_recap_story_usecase.dart';
import 'package:koshiqa/recap/domain/usecases/fetch_recap_usecase.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_key_sound.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_story_controller.dart';
import 'package:koshiqa/services/remote_service/dio_client.dart';

abstract final class RecapDI {
  static void setup() {
    final getIt = GetIt.instance;

    getIt.registerLazySingleton<RecapService>(
      () => RecapServiceImpl(dioClient: getIt<DioClient>()),
    );
    getIt.registerLazySingleton<RecapRepository>(
      () => RecapConfig.useMockData
          ? MockRecapRepository(scenario: RecapConfig.mockScenario)
          : RecapRepositoryImpl(recapService: getIt<RecapService>()),
    );
    getIt.registerLazySingleton<RecapAnalytics>(RecapDebugAnalytics.new);
    getIt.registerLazySingleton<RecapKeySound>(RecapSystemKeySound.new);
    getIt.registerFactory(() => FetchRecapUseCase(getIt<RecapRepository>()));
    getIt.registerLazySingleton(() => const BuildRecapStoryUseCase());
    getIt.registerFactory(
      () => RecapStoryController(
        fetchRecap: getIt<FetchRecapUseCase>(),
        buildStory: getIt<BuildRecapStoryUseCase>(),
        analytics: getIt<RecapAnalytics>(),
      ),
    );
  }
}
