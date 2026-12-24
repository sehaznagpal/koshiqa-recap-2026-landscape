import 'dart:ui';

/// The lands behind the story. Each has far, mid, haze, path and front layers.
enum RecapLandSet { open, hyd, hood, assam, mp, pattern, hill }

/// The depth system, on the 358 x 726 scene it was drawn on.
abstract final class RecapDepthDimens {
  static const double sceneWidth = 358;
  static const double pathBottom = 656;
  static const double sceneHeight = 726;

  /// How fast each layer travels, the path matching Torty's steps.
  static const double farSpeed = 0.2;
  static const double midSpeed = 0.5;
  static const double hazeSpeed = 0.35;
  static const double frontSpeed = 1.15;

  /// Near props stay clear of Torty and come round this far apart.
  static const double propClear = 129;
  static const double propFade = 40;
  static const List<double> propAt = [216, 560];
  static const double propEvery = 692;
  static const double propBottom = 610;

  static const Color shadow = Color(0x4D2B1F33);
}

/// How far a season's far and mid shapes stray from its sky.
abstract final class RecapDepthTints {
  static const double far = 0.14;
  static const double mid = 0.28;
  static const double haze = 0.6;
  static const Color nightShade = Color(0xFF000000);
  static const Color light = Color(0xFFFFFFFF);
  static const Color window = Color(0xFFFFD57A);
}
