import 'dart:ui';

/// The console as drawn on its 390 x 844 design.
abstract final class RecapConsoleDimens {
  static const double width = 390;
  static const double height = 844;
  static const Rect opening = Rect.fromLTWH(22, 48, 346, 666);
  static const double openingRadius = 6;

  /// Gap between the screen and the bottom of the design that the home
  /// indicator may use before the chin has to grow.
  static const double chinRoom = 32;

  /// Heights at which every row of the body is identical, so it can be
  /// stretched or cut there without distorting anything.
  static const (double, double) bezelBand = (36, 38);
  static const (double, double) upperSide = (100, 340);
  static const (double, double) lowerSide = (440, 640);
  static const (double, double) chinBand = (760, 762);

  static const Rect pillLeft = Rect.fromLTWH(160, 788, 30, 14);
  static const Rect pillRight = Rect.fromLTWH(200, 788, 30, 14);
  static const Rect dpad = Rect.fromLTWH(32, 732, 76, 80);
  static const Rect buttonA = Rect.fromLTWH(316, 730, 44, 48);
  static const Rect buttonB = Rect.fromLTWH(268, 752, 44, 48);

  /// Half the side of the square around the D-pad that answers touches.
  static const double dpadReach = 56;

  /// Half the width of the strip above and below the centre that is up/down.
  static const double dpadSpine = 14;
  static const double buttonReach = 4;
}
