abstract final class RecapDimens {
  /// One pixel unit for Torty, stickers, borders and scenery.
  static const double px = 4;

  /// Short screens drop to a smaller unit so Torty still fits.
  static double unitFor(double screenHeight) => screenHeight < 700 ? 3 : px;

  static const double gapSm = 8, gapMd = 12, gapLg = 16, gapXl = 24;
  static const double progressHeight = 8, progressArea = 48;
  static const double backZone = 1 / 3;

  static const int tortyCols = 29, tortyRows = 52;
  static const int sneakerCols = 24, sneakerRows = 14;
  static const int portraitCols = 23, portraitRows = 20;
  static const int stripCols = 128;
  static const int hillRows = 30, skylineRows = 26, treeRows = 18;
  static const int groundRows = 40, groundShown = 14;
  static const int milestoneCols = 18, milestoneRows = 24;
  static const int platformCols = 48, platformRows = 12;
  static const int cloudCols = 20, cloudRows = 6;
  static const int sparkleSize = 7, footprintSize = 5, iconSize = 7;

  /// World units walked between two stops, and climbed between platforms.
  static const int segment = 96, climb = 56;
  static const int walkSpeed = 6, calmSpeed = 3;

  static const Duration tick = Duration(milliseconds: 80);
  static const Duration countUp = Duration(milliseconds: 1400);
  static const int countSteps = 28;
  static const List<double> numberSizes = [48, 40, 32, 24, 16];
  static const List<int> drop = [-10, -4, 0, -3, -1, 0];
}
