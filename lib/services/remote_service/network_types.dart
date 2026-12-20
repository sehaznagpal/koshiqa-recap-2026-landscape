import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:koshiqa/services/remote_service/failure.dart';

typedef APIResponse<T> = Future<Either<Failure, T>>;

typedef FailureEither<T> = Either<Failure, T>;

typedef FormSubmitCallbackHandler<T> = Future<String> Function(T value);
