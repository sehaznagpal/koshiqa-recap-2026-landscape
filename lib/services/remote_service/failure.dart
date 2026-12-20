import 'package:equatable/equatable.dart';
import 'package:koshiqa/services/remote_service/exceptions.dart';

abstract class Failure extends Equatable {
  final String message;

  const Failure(this.message);

  String get errorMessage => 'Error : $message';

  @override
  List<Object> get props => [message];
}

class APIFailure extends Failure {
  final Map<String, dynamic>? faliureData;
  const APIFailure(message, {this.faliureData}) : super(message);
  APIFailure.fromException(APIException exception) : this(exception.message);
}
