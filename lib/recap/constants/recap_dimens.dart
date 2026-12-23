import 'dart:ui';

/// Story layout in the units of the Figma console screen, 346 wide.
abstract final class RecapDimens {
  static const double designWidth = 346;
  static const double pagePadding = 24;
  static const double maxTextScale = 1.3;

  /// Heights measured up from the bottom of the screen.
  static const double feetLine = 52;

  static const Size torty = Size(96, 120);
  static const double tortyLeft = 25;

  /// Units of ground per walk frame.
  static const double stride = 4.5;
  static const double sprintStride = 7;

  static const double margin = 24;
  static const double textWidth = designWidth - margin * 2;
  static const double lineGap = 10;

  /// Nothing is drawn over the top bar, above this.
  static const double barBottom = 50;
  static const double textGap = 8;

  /// The share of a header's line box its letters fill, and where they start.
  static const double headerBody = 0.68;
  static const double headerLead = 0.16;

  static const Rect progress = Rect.fromLTWH(16, 6, 314, 4);
  static const double progressGap = 4;
  static const int chapters = 7;
  static const double barTop = 16;
  static const double barHeight = 32;
  static const double barLeft = 16;
  static const double shellRight = 298;
  static const Size shell = Size(36, 32);
  static const double closeSize = 32;
  static const double closeRight = 10;

  static const Size button = Size(204, 60);

  static const double dialogLeft = 23;
  static const double dialogWidth = 300;

  /// Space between Torty's head and the box above him.
  static const double dialogGap = 26;

  static const double modalSide = 16;
  static const double modalTop = 52;
  static const double modalGap = 10;
  static const double itemCentre = 142;
  static const double itemBig = 128;
}
