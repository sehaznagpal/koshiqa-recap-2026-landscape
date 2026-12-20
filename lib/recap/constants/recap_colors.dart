import 'package:flutter/material.dart';

/// Direction A: side-scroller.
abstract final class RecapColorsA {
  static const List<Color> sky = [
    Color(0xFF2458B8),
    Color(0xFF6FB6EA),
    Color(0xFFFFD29A),
  ];
  static const Color ink = Color(0xFF15162F);
  static const Color box = Color(0xFFFFF8EA);
  static const Color soil = Color(0xFF8A5A3B);
  static const Color title = Color(0xFFFFFFFF);
  static const Color accent = Color(0xFFD6001C);
  static const Color namePlate = Color(0xFFFECD09);
  static const Color portrait = Color(0xFF9DD6F5);
}

/// Direction B: blue arcade climb.
abstract final class RecapColorsB {
  static const List<Color> sky = [
    Color(0xFF070B2B),
    Color(0xFF0F1B4C),
    Color(0xFF2563EB),
  ];
  static const Color navy = Color(0xFF0F1B4C);
  static const Color blue = Color(0xFF2B6AF6);
  static const Color light = Color(0xFFF3F7FE);
  static const Color grain = Color(0x1FF3F7FE);
}

/// Direction C: handheld. The four LCD tones, then the oat shell.
abstract final class RecapColorsC {
  static const Color dark = Color(0xFF2B2B23);
  static const Color mid = Color(0xFF5F5D4C);
  static const Color soft = Color(0xFFA4A187);
  static const Color light = Color(0xFFD8D4BA);
  static const Color shell = Color(0xFFD9CBB3);
  static const Color shellLight = Color(0xFFEFE5D2);
  static const Color shellShade = Color(0xFFB7A78C);
  static const Color bezel = Color(0xFF3A3A40);
  static const Color pad = Color(0xFF2B2B33);
  static const Color button = Color(0xFFA83A5B);
  static const Color buttonShade = Color(0xFF6E1F3A);
  static const Color outline = Color(0xFF000000);
  static const Color backdrop = Color(0xFF2B2B33);
  static const Color backdropCheck = Color(0xFF34343E);
}
