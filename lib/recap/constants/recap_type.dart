import 'dart:ui';

import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';

/// How a chapter's Display arrives.
enum RecapMove { odometer, weigh, letters, float, grow, glow }

class _Face {
  const _Face(this.family, this.size, this.spacing, this.line,
      {this.weight = 400,
      this.axes = const [],
      this.italic = false,
      this.upper = false});
  final String family;

  /// Size at a 358 wide screen, letter spacing and line height in percent.
  final double size, spacing, line, weight;
  final List<FontVariation> axes;
  final bool italic, upper;
}

/// The only type on the recap: six chapters, three roles each. Story text is
/// drawn white and tinted as it is painted.
class RecapType {
  const RecapType._(this.move, this.colour, this.dark, this.gap, this._sub,
      this._display, this._body);

  final RecapMove move;
  final Color colour, dark;
  final double gap;
  final _Face _sub, _display, _body;

  /// Design units to one unit of the 358 wide screen the sizes are given for.
  static const double unit = RecapDimens.designWidth / 358;
  static const double top = 60 * unit;
  static const double side = 32 * unit;
  static const double wide = RecapDimens.designWidth - side * 2;
  static const Color light = Color(0xFFFFF6DC);
  static const Color accent = Color(0xFFFFDF8A);
  static const Color _navy = Color(0xFF14235C);
  static const Color _maroon = Color(0xFF48120D);

  /// Set while the system asks for reduced motion.
  static bool calm = false;

  static TextStyle _style(_Face face, double size, double weight) => TextStyle(
        fontFamily: face.family,
        fontStyle: face.italic ? FontStyle.italic : FontStyle.normal,
        fontSize: size,
        height: face.line / 100,
        letterSpacing: size * face.spacing / 100,
        fontWeight: FontWeight.values[(weight / 100).round() - 1],
        fontVariations: [...face.axes, FontVariation('wght', weight)],
        leadingDistribution: TextLeadingDistribution.even,
        color: RecapColors.opaque,
      );

  static const _Face _aside = _Face('RType_Newsreader', 21, -1, 120,
      weight: 300, italic: true);

  /// A quiet aside, the same in every chapter.
  static TextStyle aside() =>
      _style(_aside, _aside.size * unit, _aside.weight);

  TextStyle get sub => _style(_sub, _sub.size * unit, _sub.weight);
  /// The pixel % beside a chapter 2 number.
  TextStyle get percent => _style(
      const _Face('RType_GeistPixel', 40, 0, 100,
          axes: [FontVariation('ELSH', 20)]),
      40 * unit,
      400);

  /// Whether the Subheading is set in capitals.
  bool get upper => _sub.upper;

  TextStyle get body => _style(_body, _body.size * unit, _body.weight);
  double get subSize => _sub.size * unit;
  double get bodySize => _body.size * unit;
  double get displaySize => _display.size * unit;
  double get displayWeight => _display.weight;

  /// Each face at a size of the caller's own.
  TextStyle subAt(double size) => _style(_sub, size, _sub.weight);
  TextStyle bodyAt(double size) => _style(_body, size, _body.weight);
  TextStyle displayAt(double size) => _style(_display, size, _display.weight);

  /// The Display face at [size] (in 358 wide units) and [weight].
  TextStyle display({double? size, double? weight}) => _style(
      _display, (size ?? _display.size) * unit, weight ?? _display.weight);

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
    RecapType._(
        RecapMove.odometer,
        _navy,
        _navy,
        12,
        _Face('RType_GeistPixel', 28, -6, 86,
            axes: [FontVariation('ELSH', 20)]),
        _Face('RType_Newsreader', 66, -5, 100),
        _Face('RType_Geist', 16, -1, 140)),
    RecapType._(
        RecapMove.weigh,
        _maroon,
        _maroon,
        8,
        _Face('RType_Newsreader', 30, -3, 106, weight: 300, italic: true),
        _Face('RType_Newsreader', 72, -5, 100, weight: 500),
        _Face('RType_Geist', 16, -1, 140)),
    RecapType._(
        RecapMove.letters,
        light,
        _navy,
        10,
        _Face('RType_DMMono', 13, 4, 130, upper: true),
        _Face('RType_Funnel', 64, -6, 100, weight: 600),
        _Face('RType_Funnel', 17, -1, 140)),
    RecapType._(
        RecapMove.float,
        _navy,
        _navy,
        8,
        _Face('RType_Gilroy', 30, -3, 110, weight: 300),
        _Face('RType_Gilroy', 72, -4, 100, weight: 300),
        _Face('RType_Outfit', 17, 0, 140)),
    RecapType._(
        RecapMove.grow,
        light,
        _navy,
        8,
        _Face('RType_Garamond', 32, -3, 104),
        _Face('RType_Garamond', 72, -4, 100, weight: 500),
        _Face('RType_DMSans', 16, -1, 140, weight: 500)),
    RecapType._(
        RecapMove.glow,
        light,
        _navy,
        10,
        _Face('RType_Funnel', 26, -4, 110, weight: 300),
        _Face('RType_Funnel', 56, -6, 104, weight: 300),
        _Face('RType_DMMono', 14, -2, 150)),
  ];
}

/// Sizes, spacing and motion of the screens set by their glyphs.
abstract final class RecapLayout {
  static const double screen = RecapDimens.designWidth;
  static const double side = 24;
  static const double wide = screen - side * 2;
  static const double number = 70, longNumber = 56;
  static const double statement = 32, support = 18, label = 13;
  static const double gap = 12, punch = 32;
  static const double kicker = 15, punchline = 22;
  static const double rise = 0.5, leave = 0.3, stagger = 0.12;
}
