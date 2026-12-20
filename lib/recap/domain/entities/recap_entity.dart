import 'package:koshiqa/recap/domain/entities/recap_sticker_entity.dart';

enum RecapStickerTier { bronze, silver, gold }

class RecapEntity {
  final String firstName;
  final int totalSteps2026;

  /// Share of Koshiqa walkers this user walked more than, 0 to 99.
  final int percentile;
  final RecapStickerEntity stepsSticker;

  const RecapEntity({
    required this.firstName,
    required this.totalSteps2026,
    required this.percentile,
    required this.stepsSticker,
  });

  bool get isTopHalf => percentile >= 50;

  /// Gold for the top 10%, silver for the rest of the top half.
  RecapStickerTier get stepsTier => percentile >= 90
      ? RecapStickerTier.gold
      : isTopHalf
          ? RecapStickerTier.silver
          : RecapStickerTier.bronze;
}
