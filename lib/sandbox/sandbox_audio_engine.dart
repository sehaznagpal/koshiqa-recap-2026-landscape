import 'package:flutter_soloud/flutter_soloud.dart';
import 'package:koshiqa/recap/presentation/audio/recap_audio_engine.dart';

/// SANDBOX ONLY: the recap's sounds through flutter_soloud. The one file to
/// change to use another package. Silent mode and mixing with the user's own
/// music come from the ambient session SandboxKeySound sets.
class SandboxAudioEngine implements RecapAudioEngine {
  final SoLoud _soloud = SoLoud.instance;
  final Map<String, AudioSource> _sources = {};

  @override
  Future<void> init() async {
    if (!_soloud.isInitialized) await _soloud.init();
  }

  @override
  Future<void> load(String asset) async =>
      _sources[asset] ??= await _soloud.loadAsset(asset);

  @override
  Object? play(String asset,
      {required double volume, double rate = 1, bool loop = false}) {
    final source = _sources[asset];
    if (source == null) return null;
    final handle = _soloud.play(source, volume: volume, looping: loop);
    if (rate != 1) _soloud.setRelativePlaySpeed(handle, rate);
    return handle;
  }

  /// A voice that has played out is left alone.
  void _on(Object voice, void Function(SoundHandle handle) act) {
    final handle = voice as SoundHandle;
    if (_soloud.getIsValidVoiceHandle(handle)) act(handle);
  }

  @override
  void volume(Object voice, double volume) =>
      _on(voice, (handle) => _soloud.setVolume(handle, volume));

  @override
  void stop(Object voice, Duration fade) => _on(voice, (handle) {
        _soloud.fadeVolume(handle, 0, fade);
        _soloud.scheduleStop(handle, fade);
      });

  @override
  void pause(Object voice, bool paused) =>
      _on(voice, (handle) => _soloud.setPause(handle, paused));

  @override
  void master(double volume, Duration fade) {
    if (fade == Duration.zero) {
      _soloud.setGlobalVolume(volume);
    } else {
      _soloud.fadeGlobalVolume(volume, fade);
    }
  }
}
