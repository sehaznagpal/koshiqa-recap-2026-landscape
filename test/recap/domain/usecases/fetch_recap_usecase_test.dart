import 'package:flutter_test/flutter_test.dart';
import 'package:koshiqa/recap/data/mock/mock_recap_repository.dart';
import 'package:koshiqa/recap/domain/usecases/fetch_recap_usecase.dart';

void main() {
  test('delegates to the repository', () async {
    final result = await FetchRecapUseCase(MockRecapRepository()).call();
    expect(result.getOrElse(() => null)!.totalSteps2026, 2345678);
  });
}
