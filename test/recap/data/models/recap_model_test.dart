import 'package:flutter_test/flutter_test.dart';
import 'package:koshiqa/recap/data/mock/recap_mock_data.dart';
import 'package:koshiqa/recap/data/models/recap_model.dart';
import 'package:koshiqa/recap/domain/entities/recap_entity.dart';

void main() {
  test('maps the sample', () {
    final entity = RecapModel.fromJson(recapMockJson).toEntity()!;
    expect(entity.totalSteps2026, 2345678);
    expect(entity.percentile, 92);
    expect(entity.isTopHalf, isTrue);
    expect(entity.stepsTier, RecapStickerTier.gold);
  });

  test('tiers follow the percentile', () {
    RecapEntity of(Map<String, dynamic> json) =>
        RecapModel.fromJson(json).toEntity()!;
    expect(of(recapTop40MockJson).stepsTier, RecapStickerTier.silver);
    expect(of(recapBelowHalfMockJson).stepsTier, RecapStickerTier.bronze);
    expect(of(recapBelowHalfMockJson).isTopHalf, isFalse);
  });

  test('never throws on bad input', () {
    for (final json in [
      null,
      <String, dynamic>{},
      {'data': null},
      {
        'data': {'totalSteps2026': 'many', 'percentile': true, 'firstName': 4}
      },
    ]) {
      expect(RecapModel.fromJson(json).toEntity(), isNull);
    }
  });
}
