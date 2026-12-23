import 'package:dartz/dartz.dart';
import 'package:koshiqa/recap/data/remote_data_source/recap_service.dart';
import 'package:koshiqa/recap/domain/entities/recap_data_entity.dart';
import 'package:koshiqa/recap/domain/repositories/recap_repository.dart';
import 'package:koshiqa/services/remote_service/network_types.dart';

class RecapRepositoryImpl implements RecapRepository {
  RecapRepositoryImpl({required this.recapService});
  final RecapService recapService;

  @override
  APIResponse<RecapDataEntity> fetchRecap() async {
    final response = await recapService.fetchRecap();
    return response.fold(Left.new, (model) => Right(model.toEntity()));
  }
}
