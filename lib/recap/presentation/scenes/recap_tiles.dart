import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';

/// The whole scene turning over in square tiles, rippling out from a point:
/// each shows the old scene on its front and the new one on its back.
abstract final class RecapTiles {
  static const double side = 26, each = 0.35, spread = 0.55;

  /// From the first tile starting to the last one landing.
  static const double lasts = spread + each;

  static void paint(Canvas canvas, double height,
      {required double since,
      required Offset from,
      required void Function(Canvas) front,
      required void Function(Canvas) back}) {
    final area = RecapDimens.screen(height);
    final views = ui.PlatformDispatcher.instance.views;
    final density = canvas.getTransform()[0].abs() *
        (views.isEmpty ? 1 : views.first.devicePixelRatio);
    ui.Image shot(void Function(Canvas) draw) {
      final recorder = ui.PictureRecorder();
      final into = Canvas(recorder)
        ..scale(density)
        ..translate(-area.left, -area.top);
      draw(into);
      final picture = recorder.endRecording();
      final image = picture.toImageSync(
          (area.width * density).ceil(), (area.height * density).ceil());
      picture.dispose();
      return image;
    }

    final old = shot(front), next = shot(back);
    Rect source(Rect tile) {
      final at = tile.shift(-area.topLeft);
      return Rect.fromLTRB(at.left * density, at.top * density,
          at.right * density, at.bottom * density);
    }

    final farthest = [
      area.topLeft,
      area.topRight,
      area.bottomLeft,
      area.bottomRight,
    ].map((corner) => (corner - from).distance).reduce(max);
    final paint = Paint()
      ..isAntiAlias = false
      ..filterQuality = FilterQuality.low;
    for (var y = area.top; y < area.bottom; y += side) {
      for (var x = area.left; x < area.right; x += side) {
        final tile = Rect.fromLTRB(x, y, min(x + side, area.right),
            min(y + side, area.bottom));
        final start = (tile.center - from).distance / farthest * spread;
        final p = Curves.easeInOutSine
            .transform(recapSpan(since, start, start + each));
        // A hair over, so no seam shows between tiles.
        final whole = tile.inflate(0.3);
        void draw(ui.Image image, Rect to, [double alpha = 1]) =>
            canvas.drawImageRect(image, source(tile), to,
                paint..color = Color.fromRGBO(255, 255, 255, alpha));
        if (p <= 0 || p >= 1) {
          draw(p <= 0 ? old : next, whole);
          continue;
        }
        // Behind the turning face, so it never leaves a gap.
        draw(old, whole);
        draw(next, whole, p);
        final face = Rect.fromCenter(
            center: tile.center,
            width: whole.width * cos(pi * p).abs(),
            height: whole.height);
        draw(p < 0.5 ? old : next, face);
        canvas.drawRect(
            face,
            Paint()
              ..color = Color.fromRGBO(20, 35, 92, 0.16 * sin(pi * p)));
      }
    }
    old.dispose();
    next.dispose();
  }
}
