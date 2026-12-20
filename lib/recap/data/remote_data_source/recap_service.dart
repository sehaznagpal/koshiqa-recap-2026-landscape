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
  final DioClient dioClient;
  RecapServiceImpl({required this.dioClient});

  @override
  APIResponse<RecapModel> fetchRecap() {
    return dioClient.getRequest<APIFailure, RecapModel>(
      Settings.apiBaseURL + RecapEndpoints.summary,
      xUserId: sharedService.getUserId(),
      fromJson: RecapModel.fromJson,
    );
  }
}
