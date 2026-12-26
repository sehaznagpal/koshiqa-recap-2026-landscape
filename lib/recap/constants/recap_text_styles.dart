import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/constants/recap_type.dart';

/// Sora and Work Sans, as [RecapType] sets them; the pixel face is for the
/// title alone. Story text is drawn white and tinted with the scene's colour
/// as it is painted.
abstract final class RecapTextStyles {
  static TextStyle get title => GoogleFonts.jersey10(
      fontSize: 149.33, color: RecapColors.opaque);
  static TextStyle get number => RecapType.key(56);
  static TextStyle get button => RecapType.text(24);
  static TextStyle get bar => RecapType.text(RecapLayout.label);
  static TextStyle get tag => RecapType.text(16);

  /// A stat's number, its top line and its closing line.
  static TextStyle get statNumber => RecapType.key(186.67);
  static TextStyle get statTop => RecapType.text(24);
  static TextStyle get statClosing => RecapType.text(24);

  /// Above the title.
  static TextStyle get presents => RecapType.text(20);

  /// Item cards and welcome boards.
  static TextStyle card(double size, FontWeight weight) =>
      weight.value >= FontWeight.w600.value
          ? RecapType.key(size)
          : RecapType.text(size);

  /// Asks for every face, then waits, so nothing is ever drawn in a fallback.
  static Future<void> preload() async {
    title;
    RecapType.key(16);
    RecapType.text(16);
    await GoogleFonts.pendingFonts();
  }

  static TextStyle get bodyLarge => RecapType.text(24);
  static TextStyle get bodySmall => RecapType.text(24);

  /// The one big statement of a screen, and a label under a number.
  static TextStyle get statement => RecapType.key(24);
  static TextStyle get caption => RecapType.text(16);
  static TextStyle get dialog => RecapType.text(16);

  /// Loading and message views.
  static TextStyle get body =>
      RecapType.text(16).copyWith(color: RecapColors.ink);
}
