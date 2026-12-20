import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

enum RecapBodyFont { generalSans, spaceGrotesk }

/// Pixel type is only for game words, hero numbers and tiny labels.
abstract final class RecapFonts {
  /// Tests turn this off so that nothing is fetched over the network.
  static bool useGoogleFonts = true;

  /// Holds the space of text that has not been typed yet.
  static const TextStyle untyped = TextStyle(color: Colors.transparent);

  static TextStyle gameWord(double size, Color color) => useGoogleFonts
      ? GoogleFonts.pixelifySans(fontSize: size, color: color, height: 1.15)
      : TextStyle(fontSize: size, color: color, height: 1.15);

  /// Hero numbers and labels in directions A and B.
  static TextStyle heavy(double size, Color color) => useGoogleFonts
      ? GoogleFonts.pressStart2p(fontSize: size, color: color, height: 1.4)
      : TextStyle(fontSize: size, color: color, height: 1.4);

  /// Hero number and labels in direction C.
  static TextStyle thin(double size, Color color) => useGoogleFonts
      ? GoogleFonts.dotGothic16(fontSize: size, color: color, height: 1.3)
      : TextStyle(fontSize: size, color: color, height: 1.3);

  static TextStyle body(RecapBodyFont font, double size, Color color) {
    final base = TextStyle(fontSize: size, color: color, height: 1.4);
    if (font == RecapBodyFont.spaceGrotesk && useGoogleFonts) {
      return GoogleFonts.spaceGrotesk(textStyle: base);
    }
    return base.copyWith(fontFamily: 'General Sans');
  }
}
