import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:koshiqa/recap/constants/recap_assets.dart';

/// The console's images, kept once they are decoded.
class RecapConsoleArt {
  const RecapConsoleArt._({
    required this.body,
    required this.button,
    required this.buttonPressed,
    required this.dpad,
    required this.dpadLeft,
    required this.dpadRight,
    required this.dpadUp,
    required this.dpadDown,
  });

  final ui.Image body, button, buttonPressed;
  final ui.Image dpad, dpadLeft, dpadRight, dpadUp, dpadDown;

  static RecapConsoleArt? cached;

  static Future<RecapConsoleArt> load() async => cached ??= RecapConsoleArt._(
        body: await _image(RecapAssets.consoleBody),
        button: await _image(RecapAssets.consoleButton),
        buttonPressed: await _image(RecapAssets.consoleButtonPressed),
        dpad: await _image(RecapAssets.dpad),
        dpadLeft: await _image(RecapAssets.dpadHeld('left')),
        dpadRight: await _image(RecapAssets.dpadHeld('right')),
        dpadUp: await _image(RecapAssets.dpadHeld('up')),
        dpadDown: await _image(RecapAssets.dpadHeld('down')),
      );

  static Future<ui.Image> _image(String asset) async {
    final data = await rootBundle.load(asset);
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    return (await codec.getNextFrame()).image;
  }
}
