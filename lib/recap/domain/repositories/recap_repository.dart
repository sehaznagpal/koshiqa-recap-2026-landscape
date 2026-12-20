import 'package:koshiqa/recap/domain/entities/recap_entity.dart';
import 'package:koshiqa/services/remote_service/network_types.dart';

abstract class RecapRepository {
  /// The current user's 2026 recap. Null when there is nothing to show yet.
  APIResponse<RecapEntity?> fetchRecap();
}
