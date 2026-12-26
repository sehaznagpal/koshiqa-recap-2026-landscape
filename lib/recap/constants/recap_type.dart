import 'package:flutter/painting.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';

/// How a chapter's Display arrives.
enum RecapMove { odometer, weigh, letters, float, grow, glow }

/// The only type on the recap: Sora SemiBold for numbers, key phrases and item
/// names, Work Sans Medium for everything else. Story text is drawn white and
/// tinted as it is painted.
class RecapType {
  const RecapType._(this.move, this.colour, this.dark, this.gap);

  final RecapMove move;
  final Color colour, dark;
  final double gap;

  /// Design units to one unit of the 358 wide screen the sizes are given for.
  static const double unit = RecapDimens.designWidth / 358;
  static const double top = 60 * unit;
  static const double side = 32 * unit;
  static const double wide = RecapDimens.designWidth - side * 2;
  static const Color light = Color(0xFFFFF6DC);
  static const Color accent = Color(0xFFFFDF8A);
  static const Color _navy = Color(0xFF14235C);

  /// Set while the system asks for reduced motion.
  static bool calm = false;

  static const double _number = 56, _around = 24, _bubble = 16;

  /// Numbers, key phrases and item names.
  static TextStyle key(double size) => GoogleFonts.sora(
      fontSize: size,
      height: size > 30 ? 1.05 : 1.3,
      fontWeight: FontWeight.w600,
      color: RecapColors.opaque)
      .copyWith(leadingDistribution: TextLeadingDistribution.even);

  /// Everything else.
  static TextStyle text(double size) => GoogleFonts.workSans(
      fontSize: size,
      height: 1.35,
      fontWeight: FontWeight.w500,
      color: RecapColors.opaque)
      .copyWith(leadingDistribution: TextLeadingDistribution.even);

  /// A supporting line.
  TextStyle get aside => text(RecapLayout.support * unit);

  TextStyle get sub => key(_around);
  TextStyle get percent => key(40 * unit);
  TextStyle get body => text(_bubble);
  double get subSize => _around;
  double get bodySize => _bubble;
  double get displaySize => _number;

  /// Each face at a size of the caller's own.
  TextStyle subAt(double size) => key(size);
  TextStyle bodyAt(double size) => text(size);
  TextStyle displayAt(double size) => key(size);

  /// The number face at [size], in 358 wide units.
  TextStyle display({double? size}) =>
      key(size == null ? _number : size * unit);

  /// The chapter's colour on a sky that carries it, else the other one.
  Color on(Color sky, {Color? colour}) {
    final wanted = colour ?? this.colour;
    double contrast(Color a, Color b) {
      final x = a.computeLuminance(), y = b.computeLuminance();
      return x > y ? (x + 0.05) / (y + 0.05) : (y + 0.05) / (x + 0.05);
    }

    if (contrast(wanted, sky) >= 4.5) return wanted;
    final other = wanted.computeLuminance() > 0.4 ? dark : light;
    return contrast(other, sky) > contrast(wanted, sky) ? other : wanted;
  }

  static RecapType of(int chapter) => _all[chapter.clamp(0, 5)];

  static const List<RecapType> _all = [
    RecapType._(RecapMove.odometer, _navy, _navy, 12),
    RecapType._(RecapMove.weigh, _navy, _navy, 12),
    RecapType._(RecapMove.letters, light, _navy, 10),
    RecapType._(RecapMove.float, _navy, _navy, 8),
    RecapType._(RecapMove.grow, light, _navy, 8),
    RecapType._(RecapMove.glow, light, _navy, 10),
  ];
}

/// Sizes, spacing and motion of the screens set by their glyphs.
abstract final class RecapLayout {
  static const double screen = RecapDimens.designWidth;
  static const double side = 24;
  static const double wide = screen - side * 2;
  static const double number = 56, longNumber = 56;
  static const double statement = 24, support = 24, label = 13;
  static const double gap = 12, punch = 32;
  static const double kicker = 15, punchline = 24;
  static const double rise = 0.5, leave = 0.3, stagger = 0.12;

  /// The longest an exit may take.
  static const double exit = 0.6;
}
