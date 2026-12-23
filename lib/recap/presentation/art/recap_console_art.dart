import 'dart:ui' as ui;

import 'package:koshiqa/recap/constants/recap_assets.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';

/// The console's images, kept once they are decoded.
class RecapConsoleArt {
  const RecapConsoleArt._({
    required this.body,
    required this.pill,
    required this.button,
    required this.buttonPressed,
    required this.dpad,
    required this.dpadLeft,
    required this.dpadRight,
    required this.dpadUp,
    required this.dpadDown,
  });

  final ui.Image body, pill, button, buttonPressed;
  final ui.Image dpad, dpadLeft, dpadRight, dpadUp, dpadDown;

  static RecapConsoleArt? cached;

  static Future<RecapConsoleArt> load() async => cached ??= RecapConsoleArt._(
        body: await recapSvg(RecapAssets.consoleBody),
        pill: await recapSvg(RecapAssets.consolePill),
        button: await recapImage(RecapAssets.consoleButton),
        buttonPressed: await recapImage(RecapAssets.consoleButtonPressed),
        dpad: await recapImage(RecapAssets.dpad),
        dpadLeft: await recapImage(RecapAssets.dpadHeld('left')),
        dpadRight: await recapImage(RecapAssets.dpadHeld('right')),
        dpadUp: await recapImage(RecapAssets.dpadHeld('up')),
        dpadDown: await recapImage(RecapAssets.dpadHeld('down')),
      );
}
