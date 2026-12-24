import 'dart:ui';

/// The lands behind the story. Each has far, mid, haze, path and front layers.
enum RecapLandSet { open, hyd, hood, assam, mp, pattern, hill, snow, bloom }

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

  static const double propSpeed = 0.65;

  /// How far the layers behind the path sit below where they were drawn, to
  /// meet the thinner path.
  static const double backDrop = 30;
  static const double mistDrop = 38;
  static const double hoodMistDrop = 42;
  static const double assamMistDrop = 92;

  /// The top of the path.
  static const double pathTop = 602;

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

  /// How far background props are taken from the ink towards the sky.
  static const double props = 0.4;
}
