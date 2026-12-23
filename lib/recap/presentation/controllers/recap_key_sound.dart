import 'package:flutter/services.dart';

/// The click a console key makes. The app may supply its own player.
abstract class RecapKeySound {
  /// [volume] runs from 0 to 1.
  void play(double volume);
}

/// The system click, which follows the phone's own sound settings. It has one
/// volume, so [play] cannot soften it.
class RecapSystemKeySound implements RecapKeySound {
  const RecapSystemKeySound();

  @override
  void play(double volume) => SystemSound.play(SystemSoundType.click);
}
