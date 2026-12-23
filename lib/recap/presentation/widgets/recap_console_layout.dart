import 'dart:math';

import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_console_dimens.dart';

/// Where the console's parts land on a given phone. It scales by width, and
/// any difference in height goes into the straight sides of the screen.
class RecapConsoleLayout {
  RecapConsoleLayout(Size size, EdgeInsets safe)
      : scale = size.width / RecapConsoleDimens.width {
    height = size.height / scale;
    bezel = max(0, safe.top / scale - RecapConsoleDimens.opening.top);
    chin = max(0, safe.bottom / scale - RecapConsoleDimens.chinRoom);
    stretch = height - RecapConsoleDimens.height - bezel - chin;
  }

  final double scale;

  /// All in design units.
  late final double height, bezel, chin, stretch;

  Rect get opening => Rect.fromLTWH(
        RecapConsoleDimens.opening.left,
        RecapConsoleDimens.opening.top + bezel,
        RecapConsoleDimens.opening.width,
        RecapConsoleDimens.opening.height + stretch,
      );

  /// A control keeps its place in the chin.
  Rect control(Rect design) =>
      design.shift(Offset(0, height - RecapConsoleDimens.height - chin));

  Rect pixels(Rect design) => Rect.fromLTRB(design.left * scale,
      design.top * scale, design.right * scale, design.bottom * scale);

  /// The body as (top, bottom) on the design and the height each slice gets.
  List<(double, double, double)> get slices {
    final grow = <(double, double), double>{
      RecapConsoleDimens.bezelBand: bezel,
      RecapConsoleDimens.upperSide: stretch / 2,
      RecapConsoleDimens.lowerSide: stretch / 2,
      RecapConsoleDimens.chinBand: chin,
    };
    final result = <(double, double, double)>[];
    var from = 0.0;
    for (final MapEntry(key: (top, bottom), value: extra) in grow.entries) {
      result.add((from, top, top - from));
      result.add((top, bottom, bottom - top + extra));
      from = bottom;
    }
    result.add((
      from,
      RecapConsoleDimens.height,
      RecapConsoleDimens.height - from,
    ));
    return result;
  }
}
