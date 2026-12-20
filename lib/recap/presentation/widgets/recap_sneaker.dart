import 'package:flutter/material.dart';
import 'package:koshiqa/recap/constants/recap_assets.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/domain/entities/recap_entity.dart';
import 'package:koshiqa/recap/presentation/widgets/recap_pixel_art.dart';

String recapSneakerAsset(RecapStickerTier tier) => switch (tier) {
      RecapStickerTier.bronze => RecapAssets.sneakerBronze,
      RecapStickerTier.silver => RecapAssets.sneakerSilver,
      RecapStickerTier.gold => RecapAssets.sneakerGold,
    };

/// The steps sticker: drops in with a short bounce and a few sparkles.
class RecapSneakerDrop extends StatelessWidget {
  const RecapSneakerDrop({
    super.key,
    required this.tier,
    required this.label,
    this.unit = RecapDimens.px,
  });

  final RecapStickerTier tier;
  final String label;
  final double unit;

  @override
  Widget build(BuildContext context) {
    const drop = RecapDimens.drop;
    final width = RecapDimens.sneakerCols * unit;
    final height = RecapDimens.sneakerRows * unit;
    return Semantics(
      label: label,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 360),
        builder: (_, t, __) {
          final step = (t * (drop.length - 1)).floor();
          return Transform.translate(
            offset: Offset(0, drop[step] * unit),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                RecapPixelArt(
                  recapSneakerAsset(tier),
                  cols: RecapDimens.sneakerCols,
                  rows: RecapDimens.sneakerRows,
                  unit: unit,
                ),
                if (t == 1)
                  for (final spot in [
                    Offset(-unit * 6, -unit * 2),
                    Offset(width, -unit * 5),
                    Offset(width - unit * 2, height - unit),
                  ])
                    Positioned(
                      left: spot.dx,
                      top: spot.dy,
                      child: RecapPixelArt(
                        RecapAssets.sparkle,
                        cols: RecapDimens.sparkleSize,
                        rows: RecapDimens.sparkleSize,
                        unit: unit,
                      ),
                    ),
              ],
            ),
          );
        },
      ),
    );
  }
}
