import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';

/// Jersey 10 for headlines and numbers, Space Grotesk for body.
/// Both need engineering approval.
abstract final class RecapTextStyles {
  static const List<Shadow> _depth = [
    Shadow(color: RecapColors.titleDepth, offset: Offset(2, 12)),
    Shadow(color: RecapColors.titleDepth, offset: Offset(2, 10)),
    Shadow(color: RecapColors.titleDepth, offset: Offset(2, 8)),
    Shadow(color: RecapColors.titleDepth, offset: Offset(0, 6)),
    Shadow(color: RecapColors.titleDepth, offset: Offset(0, 4)),
    Shadow(color: RecapColors.titleDepth, offset: Offset(0, 2)),
  ];

  /// Only for "RECAP 2026".
  static TextStyle get title => GoogleFonts.jersey10(
      fontSize: 168, color: RecapColors.titleFill, shadows: _depth);

  static TextStyle get presents =>
      GoogleFonts.jersey10(fontSize: 37.33, color: RecapColors.ink);

  static TextStyle get headline =>
      GoogleFonts.jersey10(fontSize: 52, height: 1, color: RecapColors.ink);

  static TextStyle get number =>
      GoogleFonts.jersey10(fontSize: 120, height: 1, color: RecapColors.ink);

  static TextStyle get support => GoogleFonts.spaceGrotesk(
      fontSize: 19,
      height: 1.4,
      fontWeight: FontWeight.w600,
      color: RecapColors.ink);

  static TextStyle get button =>
      GoogleFonts.jersey10(fontSize: 37.33, color: RecapColors.buttonLabel);

  static TextStyle get body => GoogleFonts.spaceGrotesk(
      fontSize: 18, height: 1.4, color: RecapColors.ink);
}
