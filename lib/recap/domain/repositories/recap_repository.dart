import 'package:koshiqa/recap/domain/entities/recap_data_entity.dart';
import 'package:koshiqa/services/remote_service/network_types.dart';

abstract class RecapRepository {
  /// The current user's 2026 totals and the stickers the backend says they
  /// earned. Cutoffs are applied by the backend.
  APIResponse<RecapDataEntity> fetchRecap();
}
