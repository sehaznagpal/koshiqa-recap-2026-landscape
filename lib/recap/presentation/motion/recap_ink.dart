import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/constants/recap_text_styles.dart';
import 'package:koshiqa/recap/presentation/motion/recap_text_image.dart';

/// Where each face actually leaves ink, as (first, last) shares of its line
/// box, so gaps are measured from what is seen. Also the one number size.
abstract final class RecapInk {
  /// Digits of the slanted number face.
  static (double, double) digit = (0.26, 0.75);

  /// The stat's top and closing lines, and the cards' hero digits and lines.
  static (double, double) top = (0.2, 0.76);
  static (double, double) closing = (0.21, 0.75);
  static (double, double) statement = (0.18, 0.78);

  /// How far g, j, p, q and y hang below the line, as a share of the size.
  static double dropShare = 0.22;

  /// The extra room [line] needs below its baseline.
  static double drop(String line, double size) =>
      line.contains(RegExp('[gjpqy]')) ? dropShare * size : 0;

  /// Space Grotesk's capital and digit height, as a share of its size.
  static double capShare = 0.7;

  /// The lowest letter of the line above the title.
  static double presentsFoot = 0.98;

  /// The size every slanted stat number is set in, and its line height.
  static double numberSize = 86;
  static double numberHeight = 92;

  /// The longest number, and the share of the screen it fills.
  static const String _longest = '43,12,480';
  static const double _fills = 0.84;
  static const double _slant = 0.178;

  static Future<void> measure() async {
    Future<(double, double)> rows(String text, TextStyle style) async {
      final image = RecapTextImage(text, style);
      final found = await image.inkRows();
      image.dispose();
      return found;
    }

    digit = await rows('0', RecapTextStyles.statNumber);
    top = await rows('H', RecapTextStyles.statTop);
    closing = await rows('H', RecapTextStyles.statClosing);
    statement = await rows('H', RecapTextStyles.statement);
    final hangs = await rows('y', RecapTextStyles.statement);
    dropShare = (hangs.$2 - statement.$2) * 1.08;
    final bold = await rows('H', RecapTextStyles.card(64, FontWeight.w700));
    capShare = (bold.$2 - bold.$1) * 1.05;
    presentsFoot = (await rows('q', RecapTextStyles.presents)).$2;

    // Set as the counter sets it: digits in equal columns.
    final sample = RecapTextStyles.statNumber;
    var column = 0.0, comma = 0.0, line = 0.0;
    for (final char in '0123456789,'.split('')) {
      final image = RecapTextImage(char, sample);
      if (char == ',') {
        comma = image.width;
      } else if (image.width > column) {
        column = image.width;
      }
      line = image.height;
      image.dispose();
    }
    var wide = (digit.$2 - digit.$1) * line * _slant;
    for (final char in _longest.split('')) {
      wide += char == ',' ? comma : column;
    }
    final scale = RecapDimens.designWidth * _fills / wide;
    numberSize = sample.fontSize! * scale;
    numberHeight = line * scale;
  }
}
