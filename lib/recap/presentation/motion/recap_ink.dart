import 'package:koshiqa/recap/constants/recap_text_styles.dart';
import 'package:koshiqa/recap/presentation/motion/recap_text_image.dart';

/// Where the number face actually leaves ink, as shares of its line box, so
/// gaps are measured from what is seen.
abstract final class RecapInk {
  static (double, double) digit = (0.26, 0.75);
  static (double, double) comma = (0.66, 0.84);

  static Future<void> measure() async {
    Future<(double, double)> rows(String text) async {
      final image = RecapTextImage(text, RecapTextStyles.statNumber);
      final found = await image.inkRows();
      image.dispose();
      return found;
    }

    digit = await rows('0');
    comma = await rows(',');
  }
}
