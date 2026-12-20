import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koshiqa/recap/data/mock/recap_mock_data.dart';
import 'package:koshiqa/recap/data/models/recap_model.dart';
import 'package:koshiqa/recap/data/remote_data_source/recap_service.dart';
import 'package:koshiqa/recap/data/repositories/recap_repository_impl.dart';
import 'package:koshiqa/services/remote_service/failure.dart';
import 'package:koshiqa/services/remote_service/network_types.dart';

class _FakeService implements RecapService {
  _FakeService(this.result);
  final Either<Failure, RecapModel> result;

  @override
  APIResponse<RecapModel> fetchRecap() async => result;
}

void main() {
  test('maps success to an entity', () async {
    final repository = RecapRepositoryImpl(
      recapService: _FakeService(Right(RecapModel.fromJson(recapMockJson))),
    );
    final result = await repository.fetchRecap();
    expect(result.getOrElse(() => null)!.percentile, 92);
  });

  test('passes a failure through', () async {
    final repository = RecapRepositoryImpl(
      recapService: _FakeService(const Left(APIFailure('no'))),
    );
    expect((await repository.fetchRecap()).isLeft(), isTrue);
  });
}
