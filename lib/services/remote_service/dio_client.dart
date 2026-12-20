import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:koshiqa/services/remote_service/failure.dart';

/// SANDBOX STUB: same public API as the app's DioClient, no network.
class DioClient {
  Future<Either<Error, T>> _offline<Error, T>(String endPoint) async =>
      Left(APIFailure('Sandbox has no network: $endPoint') as Error);

  Future<Either<Error, T>> getRequest<Error, T>(
    String endPoint, {
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? data,
    int? handleForStatusCode,
    Function? fromJson,
    String? xUserId,
    String? errorMessage,
  }) =>
      _offline(endPoint);

  Future<Either<Error, T>> postRequest<Error, T>(
    String endPoint, {
    Map<String, dynamic>? body,
    Map<String, dynamic>? body2,
    Map<String, dynamic>? query,
    FormData? form,
    List<MultipartFile>? files,
    bool isMultiPartFile = false,
    bool isAuth = false,
    Function? fromJson,
    Duration? timeout,
  }) =>
      _offline(endPoint);

  Future<Either<Error, T>> putRequest<Error, T>(
    String endPoint, {
    Map<String, dynamic>? body,
    Map<String, dynamic>? query,
    bool isMultiPartFile = false,
    List<MultipartFile>? files,
    bool isFormData = true,
    FormData? form,
    Function? fromJson,
  }) =>
      _offline(endPoint);

  Future<Either<Error, T>> patchRequest<Error, T>(
    String endPoint, {
    Map<String, dynamic>? body,
    Map<String, dynamic> query = const {},
    bool isFormData = false,
    Function? fromJson,
  }) =>
      _offline(endPoint);

  Future<Either<Error, T>> deleteRequest<Error, T>(
    String endPoint, {
    Map<String, dynamic>? body,
    Map<String, dynamic>? body2,
    Map<String, dynamic>? query,
    Function? fromJson,
  }) =>
      _offline(endPoint);
}
