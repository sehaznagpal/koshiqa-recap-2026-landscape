import 'package:flutter/material.dart';
import 'package:koshiqa/recap/constants/recap_assets.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/constants/recap_strings.dart';
import 'package:koshiqa/recap/presentation/widgets/recap_pixel_art.dart';

class RecapProgressBar extends StatelessWidget {
  const RecapProgressBar({
    super.key,
    required this.color,
    required this.count,
    required this.current,
    required this.onClose,
  });

  final Color color;
  final int count, current;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          for (var i = 0; i < count; i++)
            Expanded(
              child: Container(
                height: RecapDimens.progressHeight,
                margin: const EdgeInsets.only(right: RecapDimens.px),
                color: color.withValues(alpha: i <= current ? 1 : 0.35),
              ),
            ),
          Semantics(
            button: true,
            label: RecapStrings.close,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onClose,
              child: const Padding(
                padding: EdgeInsets.all(RecapDimens.gapSm),
                child: RecapPixelArt(
                  RecapAssets.close,
                  cols: RecapDimens.iconSize,
                  rows: RecapDimens.iconSize,
                  unit: 3,
                ),
              ),
            ),
          ),
        ],
      );
}
