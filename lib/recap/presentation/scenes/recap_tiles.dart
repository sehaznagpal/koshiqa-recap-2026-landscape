import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/animation.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';

/// The whole phone turning over in square tiles, rippling out from [from]:
/// each shows the old screen on its front and the new one on its back.
class RecapTiles extends CustomPainter {
  RecapTiles(
      {required this.front,
      required this.back,
      required this.since,
      required this.from})
      : super(repaint: since);

  final ui.Image front;

  /// Null until the new screen has been drawn; nothing turns till then.
  final ui.Image? back;

  /// Seconds since the first tile started.
  final ValueListenable<double> since;
  final Offset from;

  static const double side = 26, each = 0.4, spread = 0.8;

  /// From the first tile starting to the last one landing.
  static const double lasts = spread + each;

  @override
  void paint(Canvas canvas, Size size) {
    final area = Offset.zero & size;
    final tile = side * size.width / RecapDimens.designWidth;
    final farthest = [
      area.topLeft,
      area.topRight,
      area.bottomLeft,
      area.bottomRight,
    ].map((corner) => (corner - from).distance).reduce(max);
    final paint = Paint()
      ..isAntiAlias = false
      ..filterQuality = FilterQuality.low;
    for (var y = 0.0; y < size.height; y += tile) {
      for (var x = 0.0; x < size.width; x += tile) {
        final cell = Rect.fromLTRB(
            x, y, min(x + tile, size.width), min(y + tile, size.height));
        final start = (cell.center - from).distance / farthest * spread;
        final p = back == null
            ? 0.0
            : Curves.easeInOutSine
                .transform(recapSpan(since.value, start, start + each));
        // A hair over, so no seam shows between tiles.
        final whole = cell.inflate(0.3);
        void draw(ui.Image image, Rect to, [double alpha = 1]) {
          final density = image.width / size.width;
          canvas.drawImageRect(
              image,
              Rect.fromLTRB(cell.left * density, cell.top * density,
                  cell.right * density, cell.bottom * density),
              to,
              paint..color = Color.fromRGBO(255, 255, 255, alpha));
        }

        if (p <= 0 || p >= 1) {
          draw(p <= 0 ? front : back!, whole);
          continue;
        }
        // Behind the turning face, so it never leaves a gap.
        draw(front, whole);
        draw(back!, whole, p);
        final face = Rect.fromCenter(
            center: cell.center,
            width: whole.width * cos(pi * p).abs(),
            height: whole.height);
        draw(p < 0.5 ? front : back!, face);
        canvas.drawRect(face,
            Paint()..color = Color.fromRGBO(20, 35, 92, 0.16 * sin(pi * p)));
      }
    }
  }

  @override
  bool shouldRepaint(RecapTiles old) =>
      old.front != front || old.back != back || old.from != from;
}
