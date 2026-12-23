import 'package:koshiqa/recap/data/models/recap_model.dart';
import 'package:koshiqa/recap/data/remote_data_source/recap_endpoints.dart';
import 'package:koshiqa/services/remote_service/dio_client.dart';
import 'package:koshiqa/services/remote_service/failure.dart';
import 'package:koshiqa/services/remote_service/network_types.dart';
import 'package:koshiqa/services/shared_service.dart';
import 'package:koshiqa/utilities/settings.dart';

abstract class RecapService {
  APIResponse<RecapModel> fetchRecap();
}

class RecapServiceImpl implements RecapService {
  RecapServiceImpl({required this.dioClient});
  final DioClient dioClient;

  @override
  APIResponse<RecapModel> fetchRecap() {
    return dioClient.getRequest<APIFailure, RecapModel>(
      Settings.apiBaseURL + RecapEndpoints.summary,
      queryParameters: {'year': 2026},
      xUserId: sharedService.getUserId(),
      fromJson: RecapModel.fromJson,
    );
  }
}
