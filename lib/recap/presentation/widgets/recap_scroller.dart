import 'package:flutter/material.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/presentation/widgets/recap_pixel_art.dart';

/// A repeating strip of scenery, shifted left by [offset] units.
class RecapScroller extends StatelessWidget {
  const RecapScroller({
    super.key,
    required this.asset,
    required this.rows,
    required this.offset,
    this.unit = RecapDimens.px,
    this.shownRows,
  });

  final String asset;
  final int rows, offset;
  final int? shownRows;
  final double unit;

  @override
  Widget build(BuildContext context) {
    final strip = RecapPixelArt(
      asset,
      cols: RecapDimens.stripCols,
      rows: rows,
      unit: unit,
    );
    return SizedBox(
      height: (shownRows ?? rows) * unit,
      child: ClipRect(
        child: OverflowBox(
          alignment: Alignment.topLeft,
          maxWidth: double.infinity,
          maxHeight: rows * unit,
          child: Transform.translate(
            offset: Offset(-(offset % RecapDimens.stripCols) * unit, 0),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [strip, strip],
            ),
          ),
        ),
      ),
    );
  }
}

/// Footprints left on the ground behind Torty, drifting with the world.
class RecapFootprints extends StatelessWidget {
  const RecapFootprints({
    super.key,
    required this.asset,
    required this.distance,
    required this.length,
  });

  final String asset;
  final int distance;

  /// Room behind Torty, in logical pixels.
  final double length;

  static const int _spacing = 10;

  @override
  Widget build(BuildContext context) {
    const u = RecapDimens.px;
    final shift = distance % _spacing;
    return SizedBox(
      width: length,
      height: RecapDimens.footprintSize * u,
      child: Stack(
        children: [
          for (var i = 0; (i * _spacing + shift + 6) * u < length; i++)
            Positioned(
              right: (i * _spacing + shift) * u,
              top: i.isEven ? 0 : u,
              child: RecapPixelArt(
                asset,
                cols: RecapDimens.footprintSize,
                rows: RecapDimens.footprintSize,
                unit: u,
              ),
            ),
        ],
      ),
    );
  }
}
