import 'package:flutter_test/flutter_test.dart';
import 'package:koshiqa/recap/data/mock/recap_mock_data.dart';
import 'package:koshiqa/recap/data/models/recap_model.dart';

void main() {
  test('parses the sample response', () {
    final data =
        RecapModel.fromJson(recapMockJson(recapTypicalStickers)).toEntity();
    expect(data.totalSteps, 4312480);
    expect(data.dailySteps, hasLength(355));
    expect(data.dailySteps.where((d) => d > 0), hasLength(331));
    expect(data.dailySteps.reduce((a, b) => a + b), 4312480);
    expect(data.bestDay!.steps, 31240);
    expect(data.stickers, hasLength(4));
  });

  test('never throws on broken input', () {
    for (final json in [
      null,
      <String, dynamic>{},
      {'data': null},
      {
        'data': {
          'totalSteps': 'many',
          'bestDay': {'date': 5},
          'dailySteps': 'x',
          'stickers': [
            1,
            {'type': 'unknown'},
            {'type': null}
          ],
        },
      },
    ]) {
      final data = RecapModel.fromJson(json).toEntity();
      expect(data.isEmpty, isTrue);
      expect(data.stickers, isEmpty);
    }
  });
}
