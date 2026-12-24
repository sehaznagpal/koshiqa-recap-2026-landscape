import 'dart:ui' as ui;

import 'package:koshiqa/recap/constants/recap_assets.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_keys.dart';

/// The console's images, kept once they are decoded.
class RecapConsoleArt {
  const RecapConsoleArt._(
      {required this.body,
      required this.dpad,
      required this.buttonO,
      required this.keys});

  final ui.Image body, dpad, buttonO;

  /// Each key's frames.
  final Map<RecapKey, ui.Image> keys;

  static RecapConsoleArt? cached;

  static Future<RecapConsoleArt> load() async => cached ??= RecapConsoleArt._(
        body: await recapSvg(RecapAssets.consoleBody),
        dpad: await recapImage(RecapAssets.dpad),
        buttonO: await recapImage(RecapAssets.buttonO),
        keys: {
          for (final key in RecapKey.values)
            key: await recapImage(key == RecapKey.o
                ? RecapAssets.buttonOKey
                : RecapAssets.dpadKey(key.name)),
        },
      );
}
