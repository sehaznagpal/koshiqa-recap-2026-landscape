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
  static TextStyle get number => _jersey(162);
  static TextStyle get button => _jersey(36);
  static TextStyle get bar => _jersey(26);
  static TextStyle get tag => _jersey(22);

  /// A stat's number, its top line and its closing line.
  static TextStyle get statNumber => _jersey(186.67);
  static TextStyle get statTop => GoogleFonts.spaceGrotesk(
      fontSize: 20,
      height: 1.3,
      fontWeight: FontWeight.w500,
      color: RecapColors.opaque);
  static TextStyle get statClosing => GoogleFonts.spaceGrotesk(
      fontSize: 16, height: 1.35, color: RecapColors.opaque);

  /// Above the title.
  static TextStyle get presents => GoogleFonts.spaceGrotesk(
      fontSize: 20, fontWeight: FontWeight.w300, color: RecapColors.opaque);

  /// Item cards and welcome boards.
  static TextStyle card(double size, FontWeight weight) =>
      GoogleFonts.spaceGrotesk(
          fontSize: size,
          height: size > 30 ? 1.05 : 1.3,
          fontWeight: weight,
          color: RecapColors.opaque);

  /// Asks for every face and weight, then waits, so nothing is ever drawn in
  /// a fallback.
  static Future<void> preload() async {
    title;
    dialog;
    bodyLarge;
    bodySmall;
    statement;
    caption;
    statTop;
    statClosing;
    presents;
    for (final weight in const [
      FontWeight.w300,
      FontWeight.w400,
      FontWeight.w500,
      FontWeight.w700,
    ]) {
      card(16, weight);
    }
    await GoogleFonts.pendingFonts();
  }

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
