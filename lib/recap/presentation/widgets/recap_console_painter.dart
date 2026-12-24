import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:koshiqa/recap/constants/recap_console_dimens.dart';
import 'package:koshiqa/recap/presentation/art/recap_console_art.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_keys.dart';
import 'package:koshiqa/recap/presentation/widgets/recap_console_layout.dart';

/// The body and keys, drawn over the screen.
class RecapConsolePainter extends CustomPainter {
  RecapConsolePainter({
    required this.art,
    required this.keys,
    required this.layout,
  }) : super(repaint: keys);

  final RecapConsoleArt art;
  final RecapKeys keys;
  final RecapConsoleLayout layout;
  final Paint _paint = Paint()
    ..filterQuality = FilterQuality.none
    ..isAntiAlias = false;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(layout.scale);
    final density = art.body.width / RecapConsoleDimens.width;
    var y = 0.0;
    for (final (top, bottom, height) in layout.slices) {
      canvas.drawImageRect(
        art.body,
        Rect.fromLTRB(
            0, top * density, art.body.width.toDouble(), bottom * density),
        Rect.fromLTWH(0, y, RecapConsoleDimens.width, height),
        _paint,
      );
      y += height;
    }
    _image(canvas, art.dpad, RecapConsoleDimens.dpad);
    _image(canvas, art.buttonO, RecapConsoleDimens.buttonO);
    for (final key in RecapKey.values) {
      final pose = keys.pose(key);
      final glow = pose == null ? keys.glow(key) : null;
      if (pose == null && glow == null) continue;
      final (depth, lit) = pose ?? (glow!.$1, false);
      final design = key == RecapKey.o
          ? RecapConsoleDimens.buttonO
          : RecapConsoleDimens.dpad;
      final sheet = art.keys[key]!;
      final width = sheet.width / 6, height = sheet.height / 2;
      canvas.drawImageRect(
        sheet,
        Rect.fromLTWH(
            (depth.round() + 1) * width, lit ? height : 0, width, height),
        layout.control(design),
        _paint,
      );
      if (glow == null) continue;
      // The lit frame over the grey one, as strong as the pulse.
      canvas.drawImageRect(
        sheet,
        Rect.fromLTWH((depth.round() + 1) * width, height, width, height),
        layout.control(design),
        Paint()
          ..filterQuality = FilterQuality.none
          ..isAntiAlias = false
          ..color = Color.fromRGBO(255, 255, 255, glow.$2),
      );
    }
    canvas.restore();
  }

  void _image(Canvas canvas, ui.Image image, Rect design) =>
      canvas.drawImageRect(
        image,
        Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        layout.control(design),
        _paint,
      );

  @override
  bool shouldRepaint(RecapConsolePainter old) =>
      old.art != art ||
      old.keys != keys ||
      old.layout.scale != layout.scale ||
      old.layout.height != layout.height ||
      old.layout.bezel != layout.bezel ||
      old.layout.chin != layout.chin;
}
