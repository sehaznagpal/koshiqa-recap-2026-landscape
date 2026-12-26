/// The only thing the recap asks of an audio package. The package sits behind
/// this in one file, which the host passes in, so it can be swapped there.
abstract interface class RecapAudioEngine {
  Future<void> init();

  /// Reads one sound so that it can start at once.
  Future<void> load(String asset);

  /// Starts a loaded sound and returns its voice, or null if it cannot.
  Object? play(String asset,
      {required double volume, double rate = 1, bool loop = false});

  void volume(Object voice, double volume);
  void stop(Object voice, Duration fade);
  void pause(Object voice, bool paused);

  /// Fades everything, 0 to 1.
  void master(double volume, Duration fade);
}
