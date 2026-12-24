import 'dart:ui';

/// The console as drawn on its 390 x 844 design.
abstract final class RecapConsoleDimens {
  static const double width = 390;
  static const double height = 844;
  static const Rect opening = Rect.fromLTWH(16, 16, 358, 726);
  static const double openingRadius = 14;

  /// Gap under the keys that the home indicator may use before the chin has
  /// to grow.
  static const double chinRoom = 32;

  /// Heights at which every row of the body is identical, so it can be
  /// stretched or cut there without distorting anything.
  static const (double, double) bezelBand = (1, 3);
  static const (double, double) upperSide = (100, 340);
  static const (double, double) lowerSide = (440, 590);
  static const (double, double) chinBand = (780, 782);

  static const Rect dpad = Rect.fromLTWH(290, 752, 72, 78);
  static const Rect buttonO = Rect.fromLTWH(28, 762, 52, 58);

  /// The invisible touch areas under the screen, far bigger than the art.
  static const Rect dpadTouch = Rect.fromLTRB(240, 744, 390, 844);
  static const Rect buttonOTouch = Rect.fromLTRB(0, 744, 120, 844);
}
