import 'package:koshiqa/services/remote_service/network_types.dart';

abstract class UseCaseWithParams<Type, Params> {
  const UseCaseWithParams();
  APIResponse<Type> call(Params params);
}

abstract class UseCaseWithParamsNonFuture<Type, Params> {
  const UseCaseWithParamsNonFuture();
  Type call(Params params);
}

abstract class UseCaseWithParamsWithoutDartz<Type, Params> {
  const UseCaseWithParamsWithoutDartz();
  Future<Type> call(Params params);
}

abstract class UseCaseWithoutParams<Type> {
  const UseCaseWithoutParams();
  APIResponse<Type> call();
}
