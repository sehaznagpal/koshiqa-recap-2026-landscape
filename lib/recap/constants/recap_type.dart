import 'package:flutter/painting.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';

/// The one type system of the recap. Sizes and spacing are given in the units
/// of the 358 wide Figma screen; multiply by [recapUnit] for design units.
///
/// Every text and its role:
/// - number: stat numbers, the hour, "30.4 billion"
/// - phrase: "with one step.", "your first contest.", "It's okay.",
///   "What a year, Meera.", "the best in you"
/// - lead: the line that opens or closes a stat, "Koshiqa presents", the
///   months crossed on a bridge
/// - support: the softer second line
/// - bubble: everything Torty says
/// - label: chapter name, "Koshiqa, 2026", "Tap to continue", the calendar's
///   month and weekday, heat map captions and legend
/// - cardNumber / cardPhrase: a card's highlight, the calendar date, the
///   morning counter
/// - cardText: a card's lead, tail, "You found" and reason
/// - cardTitle: the found item's name on its card
/// - itemName: the welcome board's place, the streak rank
/// - cardSmall: card graphics and the "Together" line
/// - the pixel face: the title screen's words and button only
/// The share card is a finished picture of its own and keeps its Figma art.
const double recapUnit = RecapDimens.designWidth / 358;

enum RecapRole {
  number(56, 56, true),
  phrase(27, 32, true),
  lead(22, 22, false),
  support(18, 18, false),
  bubble(16, 24, false),
  label(14, 20, false),
  cardNumber(36, 36, true),
  cardPhrase(23, 28, true),
  cardText(16, 20, false),
  itemName(20, 24, true),
  cardTitle(28, 32, true),
  cardSmall(14, 14, false);

  const RecapRole(this.size, this.line, this.sora);

  final double size, line;
  final bool sora;

  /// Capitals and digits above the baseline, and letters hanging under it.
  double get cap => size * (sora ? 0.73 : 0.66);
  double get drop => size * 0.21;

  TextStyle style([Color colour = RecapColors.opaque]) => sora
      ? RecapFonts.sora(size).copyWith(
          height: line / size, color: colour, letterSpacing: -size * 0.03)
      // The words around a stat are set regular.
      : (this == lead || this == support || this == cardSmall
              ? RecapFonts.workRegular(size)
              : RecapFonts.work(size))
          .copyWith(height: line / size, color: colour);
}

/// Every face used anywhere.
abstract final class RecapFonts {
  static TextStyle sora(double size) => GoogleFonts.sora(
      fontSize: size,
      fontWeight: FontWeight.w600,
      color: RecapColors.opaque);

  static TextStyle work(double size) => GoogleFonts.workSans(
      fontSize: size,
      fontWeight: FontWeight.w500,
      color: RecapColors.opaque);

  static TextStyle workRegular(double size) =>
      work(size).copyWith(fontWeight: FontWeight.w400);

  /// An item's name as Torty says it.
  static TextStyle soraBold(double size) => GoogleFonts.sora(
      fontSize: size,
      fontWeight: FontWeight.w700,
      color: RecapColors.opaque);

  /// The heat maps' result lines.
  static TextStyle workBold(double size) => GoogleFonts.workSans(
      fontSize: size,
      fontWeight: FontWeight.w700,
      color: RecapColors.opaque);

  /// The title screen only.
  static TextStyle pixel(double size) =>
      GoogleFonts.jersey10(fontSize: size, color: RecapColors.opaque);

  /// Asks for every face, then waits, so nothing is ever drawn in a fallback.
  static Future<void> preload() async {
    sora(16);
    work(16);
    GoogleFonts.workSans(fontWeight: FontWeight.w400);
    soraBold(16);
    workBold(16);
    pixel(16);
    await GoogleFonts.pendingFonts();
  }
}

/// Every gap and padding.
abstract final class RecapSpace {
  static const double x4 = 4, x8 = 8, x12 = 12, x16 = 16, x20 = 20,
      x24 = 24, x28 = 28,
      x32 = 32;

  /// The widest text, the widest number box and the screen itself.
  static const double textWide = 312, boxWide = 326, screen = 358;

  /// Where the middle of a screen's main highlight box sits, as a share of the
  /// screen's height: the same on every stat screen.
  static const double highlightAt = 0.29;

  static double snap(double value) => (value / x4).round() * x4;
}

/// The colours of words and boxes on one kind of sky.
class RecapTone {
  const RecapTone._(this.text, this.soft, this.box, this.onBox, this.onWhite);

  final Color text, soft, box, onBox, onWhite;

  static const Color navy = Color(0xFF0E2A4A);
  static const Color plum = Color(0xFF1E1548);
  static const Color deep = Color(0xFF43157F);
  static const Color white = Color(0xFFFFFFFF);
  static const Color crimson = Color(0xFFC4163B);
  static const Color gold = Color(0xFFFFD23F);

  static const RecapTone day =
      RecapTone._(navy, Color(0xFF0E2A4A), crimson, white, navy);
  static const RecapTone city =
      RecapTone._(plum, Color(0xFF1E1548), Color(0xFF471B5E), white, plum);
  static const RecapTone rain = RecapTone._(Color(0xFF14213A),
      Color(0xFF1F3354), crimson, white, Color(0xFF14213A));
  static const RecapTone night = RecapTone._(
      white, Color(0xFFF6F3FF), gold, Color(0xFF2B1B57), Color(0xFF2B1B57));

  static double contrast(Color a, Color b) {
    final x = a.computeLuminance(), y = b.computeLuminance();
    return x > y ? (x + 0.05) / (y + 0.05) : (y + 0.05) / (x + 0.05);
  }

  /// The tone that reads best on [sky], the colour behind the words.
  static RecapTone on(Color sky, {bool warm = false, bool wet = false}) {
    if (contrast(white, sky) > contrast(navy, sky)) return night;
    final tone = warm ? city : (wet ? rain : day);
    // A lilac sky needs the deeper plum.
    return contrast(tone.soft, sky) < 4.5 ? city : tone;
  }

  /// The colour [share] of the way down a sky.
  static Color at(List<Color> sky, [double share = RecapSpace.highlightAt]) {
    const stops = RecapColors.skyStops;
    for (var i = 1; i < stops.length && i < sky.length; i++) {
      if (share <= stops[i]) {
        return Color.lerp(sky[i - 1], sky[i],
            (share - stops[i - 1]) / (stops[i] - stops[i - 1]))!;
      }
    }
    return sky.last;
  }
}

/// Motion shared by every screen.
abstract final class RecapMotion {
  /// Set while the system asks for reduced motion.
  static bool calm = false;

  /// The longest an exit may take.
  static const double exit = 0.6;

  /// How long one screen's words take to go.
  static const double leave = 0.28;
}
