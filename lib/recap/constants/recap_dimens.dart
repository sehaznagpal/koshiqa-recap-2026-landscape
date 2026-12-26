import 'dart:ui';

/// Story layout in the units of the Figma console screen, 346 wide.
abstract final class RecapDimens {
  static const double designWidth = 346;

  /// The status bar, in design units. Scenes are laid out below it, and only
  /// their skies reach up behind it.
  static double safeTop = 0;

  /// All of a screen [height] tall, the strip above it included.
  static Rect screen(double height) =>
      Rect.fromLTRB(0, -safeTop, designWidth, height);
  static const double pagePadding = 24;
  static const double maxTextScale = 1.3;

  /// Heights measured up from the bottom of the screen.
  static const double feetLine = 89;

  static const Size torty = Size(96, 120);
  /// Where his middle is whenever he stops.
  static const double tortyX = designWidth * 0.24;

  /// How far right of there the middle of the screen is, where he stands while
  /// a stat is read.
  static const double centreShift = designWidth / 2 - tortyX;
  static const double tortyLeft = tortyX - 48;

  /// Units of ground per walk frame.
  static const double stride = 4.5;
  static const double sprintStride = 7;

  static const double margin = 28;
  static const double textWidth = designWidth - margin * 2;
  static const double lineGap = 10;

  /// Where every stat header sits, as a share of the screen's height.
  static const double headerAt = 0.207;
  static const double aboveGap = -10;
  static const double belowGap = 18;

  /// Text and props stay below this.
  static const double skyTop = 16;
  static const double textGap = 8;

  /// The share of a header's line box its letters fill, and where they start.
  static const double headerBody = 0.68;
  static const double headerLead = 0.16;

  /// How far below the top of his head found items go into his shell.
  static const double shellDepth = 65;

  /// Background things stand at the top of the path, this far above his feet.
  static const double pathAboveFeet = 30;

  static const Size button = Size(150, 44);

  static const double dialogLeft = 33;
  static const double dialogWidth = 300;

  /// Space between Torty's head and the box above him.
  static const double dialogGap = 26;

  static const double modalSide = 16;
  static const double modalPadding = 28;
  static const double itemBig = 140;
  static const double itemGap = 24;
  static const double statGap = 16;
  static const double messageGap = 8;
  static const double raysReach = 92;

  /// An item lying in wait, large enough to notice from far off.
  static const double itemFound = 64;
  static const Size sun = Size(76, 52);
  static const double stumbleDip = 8;

  /// The climb: bar sizes, their spacing and where his feet rest.
  static const double barWidth = 156;
  static const double topBarWidth = 220;
  static const double barGap = 180;
  static const double barFeet = 0.78;
  static const double barDip = 4;

  /// The shared image, and the room kept under it for its actions.
  static const Size card = Size(920, 1480);
  static const Size shareImage = Size(1080, 1920);
  static const double cardActions = 122;
  static const double cardSide = 10;

  /// How tall new trees are: short of his head.
  static const double treeHeight = 62;
}
