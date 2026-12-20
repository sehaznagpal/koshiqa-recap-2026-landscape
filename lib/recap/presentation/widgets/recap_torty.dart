import 'package:flutter/material.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/presentation/widgets/recap_pixel_art.dart';

/// One frame of Torty. All frames stay mounted so swapping never flickers.
class RecapTorty extends StatelessWidget {
  const RecapTorty({
    super.key,
    required this.frames,
    required this.frame,
    required this.unit,
  });

  final List<String> frames;
  final int frame;
  final double unit;

  @override
  Widget build(BuildContext context) => IndexedStack(
        index: frame,
        children: [
          for (final asset in frames)
            RecapPixelArt(
              asset,
              cols: RecapDimens.tortyCols,
              rows: RecapDimens.tortyRows,
              unit: unit,
            ),
        ],
      );
}
