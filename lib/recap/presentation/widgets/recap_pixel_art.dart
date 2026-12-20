import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// A pixel SVG at a whole multiple of its grid.
class RecapPixelArt extends StatelessWidget {
  const RecapPixelArt(
    this.asset, {
    super.key,
    required this.cols,
    required this.rows,
    required this.unit,
  });

  final String asset;
  final int cols, rows;
  final double unit;

  @override
  Widget build(BuildContext context) =>
      SvgPicture.asset(asset, width: cols * unit, height: rows * unit);
}
