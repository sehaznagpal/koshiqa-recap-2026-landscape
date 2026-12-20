import 'package:koshiqa/core/usecases/usecases.dart';
import 'package:koshiqa/recap/domain/entities/recap_entity.dart';
import 'package:koshiqa/recap/domain/repositories/recap_repository.dart';
import 'package:koshiqa/services/remote_service/network_types.dart';

class FetchRecapUseCase extends UseCaseWithoutParams<RecapEntity?> {
  final RecapRepository repository;
  const FetchRecapUseCase(this.repository);

  @override
  APIResponse<RecapEntity?> call() => repository.fetchRecap();
}
