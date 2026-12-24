import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';

/// Jersey 10 for headers, Space Grotesk for body, DotGothic16 for Torty.
/// All need engineering approval. Story text is drawn white and tinted with
/// the scene's colour as it is painted.
abstract final class RecapTextStyles {
  static TextStyle _jersey(double size) =>
      GoogleFonts.jersey10(fontSize: size, color: RecapColors.opaque);

  static TextStyle get title => _jersey(149.33);
  static TextStyle get number => _jersey(93.33);
  static TextStyle get button => _jersey(36);
  static TextStyle get bar => _jersey(26);
  static TextStyle get tag => _jersey(22);

  static TextStyle get bodyLarge => GoogleFonts.spaceGrotesk(
      fontSize: 22,
      height: 1.35,
      fontWeight: FontWeight.w500,
      color: RecapColors.opaque);

  static TextStyle get bodySmall => GoogleFonts.spaceGrotesk(
      fontSize: 18, height: 1.4, color: RecapColors.opaque);

  /// The one big statement of a screen, and a label under a number.
  static TextStyle get statement => GoogleFonts.spaceGrotesk(
      fontSize: 48,
      height: 1.08,
      fontWeight: FontWeight.w700,
      color: RecapColors.opaque);

  static TextStyle get caption => GoogleFonts.spaceGrotesk(
      fontSize: 16, height: 1.3, color: RecapColors.opaque);

  static TextStyle get dialog => GoogleFonts.dotGothic16(
      fontSize: 24, height: 1.3, color: RecapColors.opaque);

  /// Loading and message views.
  static TextStyle get body => GoogleFonts.spaceGrotesk(
      fontSize: 18, height: 1.4, color: RecapColors.ink);
}
