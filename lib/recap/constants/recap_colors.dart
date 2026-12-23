import 'package:flutter/material.dart';

abstract final class RecapColors {
  static const List<Color> skyDay = [
    Color(0xFF6CB2DB),
    Color(0xFF7ABDE1),
    Color(0xFF8CC9E8),
    Color(0xFFA5D7EE),
    Color(0xFFC0E4F3),
  ];
  static const List<Color> skyGolden = [
    Color(0xFF9C8CD0),
    Color(0xFFB794CC),
    Color(0xFFD69DBC),
    Color(0xFFF0AFA2),
    Color(0xFFFBD0A0),
  ];
  static const List<double> skyStops = [0, 0.25, 0.5, 0.72, 0.9];

  static const Color landDay = Color(0xFF3F7D46);
  static const Color landGolden = Color(0xFF5A2F5E);
  static const Color opaque = Color(0xFFFFFFFF);

  static const Color titleFill = Color(0xFFDB3A2E);
  static const Color titleDepth = Color(0xFF55204F);
  static const Color ink = Color(0xFF340A80);

  static const Color button = Color(0xFF340A80);
  static const Color buttonEdge = Color(0xFF8E83DB);
  static const Color buttonLabel = Color(0xFFCBC4F2);

  static const Color clear = Color(0x00000000);
  static const Color consoleOuter = Color(0xFF0E0F11);
  static const Color background = Color(0xFF6CB2DB);
  static const Color progressTrack = Color(0x55FFFFFF);
  static const Color progressFill = Color(0xFFFFFFFF);
  static const Color chromeIcon = Color(0xFFFFFFFF);
  static const Color chromeShadow = Color(0x66000000);
  static const Color shimmerBase = Color(0xFF8CC9E8);
  static const Color shimmerHighlight = Color(0xFFC0E4F3);
}
