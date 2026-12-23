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
    _key(canvas, art.pill, RecapConsoleDimens.pillLeft);
    _key(canvas, art.pill, RecapConsoleDimens.pillRight);
    _key(canvas, _dpad, RecapConsoleDimens.dpad);
    _key(canvas, keys.isDown(RecapKey.a) ? art.buttonPressed : art.button,
        RecapConsoleDimens.buttonA);
    _key(canvas, keys.isDown(RecapKey.b) ? art.buttonPressed : art.button,
        RecapConsoleDimens.buttonB);
    canvas.restore();
  }

  ui.Image get _dpad {
    if (keys.isDown(RecapKey.right)) return art.dpadRight;
    if (keys.isDown(RecapKey.left)) return art.dpadLeft;
    if (keys.isDown(RecapKey.up)) return art.dpadUp;
    if (keys.isDown(RecapKey.down)) return art.dpadDown;
    return art.dpad;
  }

  void _key(Canvas canvas, ui.Image image, Rect design) => canvas.drawImageRect(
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
