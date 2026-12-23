import 'package:koshiqa/core/usecases/usecases.dart';
import 'package:koshiqa/recap/domain/entities/recap_data_entity.dart';
import 'package:koshiqa/recap/domain/repositories/recap_repository.dart';
import 'package:koshiqa/services/remote_service/network_types.dart';

class FetchRecapUseCase extends UseCaseWithoutParams<RecapDataEntity> {
  const FetchRecapUseCase(this.repository);
  final RecapRepository repository;

  @override
  APIResponse<RecapDataEntity> call() => repository.fetchRecap();
}
