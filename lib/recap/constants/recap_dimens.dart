/// Story layout is drawn in design units on a 390 wide canvas.
abstract final class RecapDimens {
  static const double designWidth = 390;
  static const double maxTextScale = 1.3;

  /// Shares of screen height.
  static const double landShare = 0.19;
  static const double tortyShare = 0.14;

  static const double landWidth = 780;
  static const double landHeight = 72;

  /// Gap between the tallest grass and the image top.
  static const double landCrest = 4;

  /// How far Torty's soles sit into the grass.
  static const double soleDepth = 7;

  /// Torty's sprite canvas, in art pixels.
  static const double tortyCanvasWidth = 66;
  static const double tortyCanvasHeight = 82;
  static const double tortySole = 81;
  static const double tortyArtHeight = 77;

  static const double tortyStartX = 248;
  static const double tortyWalkX = 130;

  /// Room kept below the status bar for the progress bar and close button.
  static const double chromeClearance = 70;
  static const double headGap = 24;

  /// Room the progress bar and close button take in the screen, in pixels.
  static const double chromeHeight = 62;
  static const double minBodySize = 16;

  static const double progressHeight = 4;
  static const double progressGap = 4;
  static const double chromePadding = 12;
  static const double pagePadding = 24;
}
