import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:koshiqa/recap/presentation/audio/recap_audio_engine.dart';

/// What Torty's feet are on.
enum RecapFooting { soil, stone, wood, wet, echo }

/// One effect now sounding.
class _Voice {
  _Voice(this.id, this.rank, this.handle, this.level, this.until);

  final String id;
  final int rank;
  final Object handle;
  final double level;

  /// Until when it holds down what matters less.
  final double until;
}

class _Loop {
  Object? handle;
  double gain = 0, target = 0;
}

/// Every sound of the recap: what plays, how loud, and what gives way to what.
/// Volumes, timings and files are in assets/recap/sounds/recap_sounds.json.
/// Without an engine, or if anything fails, the recap is silent.
class RecapSound extends ChangeNotifier {
  RecapSound(this.engine,
      {bool muted = false, this.choices = const {}, this.onMuted})
      : _muted = muted;

  /// The one the scenes report to, set by the screen while it is up.
  static RecapSound? current;

  static const String folder = 'assets/recap/sounds/';
  static const String settingsAsset = '${folder}recap_sounds.json';

  final RecapAudioEngine engine;

  /// The option picked for a sound, "A" where nothing is picked.
  final Map<String, String> choices;
  final ValueChanged<bool>? onMuted;

  // Least important first.
  static const int _music = 0, _weather = 1, _steps = 2;
  static const Map<String, int> _ranks = {
    'weather': _weather,
    'steps': _steps,
    'moment': 3,
    'item': 4,
    'chime': 5,
  };

  Map<String, dynamic> _settings = const {};

  /// Each loaded sound's takes, length and rank.
  final Map<String, (List<String>, double, int)> _sounds = {};
  final List<_Voice> _voices = [];
  final Map<String, _Loop> _loops = {};
  final Map<int, double> _duck = {};
  final Map<Object, double> _seen = {};
  final Map<String, int> _lastTake = {};
  final List<String> _collected = [];
  final Random _random = Random();
  Object? _musicVoice;
  double _clock = 0, _cardUntil = 0, _card = 1;
  bool _muted, _ready = false, _started = false, _away = false;
  Timer? _pausing;

  bool get muted => _muted;

  double _number(String group, String key) =>
      ((_settings[group] as Map)[key] as num).toDouble();

  Future<void> load() async {
    try {
      _settings = json.decode(await rootBundle.loadString(settingsAsset))
          as Map<String, dynamic>;
      await engine.init();
      engine.master(0, Duration.zero);
      await Future.wait([
        for (final sound in _settings['sounds'] as List)
          _load(sound as Map<String, dynamic>),
      ]);
      _ready = true;
      if (_started) _open(const Duration(seconds: 1));
    } catch (error) {
      debugPrint('recap sound unavailable: $error');
    }
  }

  Future<void> _load(Map<String, dynamic> sound) async {
    try {
      final id = sound['id'] as String;
      final options = sound['options'] as Map;
      final option = (options[choices[id]] ?? options['A']) as Map;
      final files = [
        for (final file in option['files'] as List) '$folder$file'
      ];
      await Future.wait(files.map(engine.load));
      _sounds[id] = (
        files,
        (option['seconds'] as num).toDouble(),
        _ranks[sound['group']]!,
      );
    } catch (error) {
      debugPrint('recap sound ${sound['id']}: $error');
    }
  }

  /// The first touch. Browsers allow no sound before it.
  void start() {
    if (_started) return;
    _started = true;
    if (_ready) _open(const Duration(seconds: 1));
  }

  void _open(Duration fade) =>
      _safely(() => engine.master(_muted || _away ? 0 : 1, fade));

  void toggle() {
    _muted = !_muted;
    _started = true;
    if (_ready) _open(const Duration(milliseconds: 200));
    onMuted?.call(_muted);
    notifyListeners();
  }

  bool get _audible => _ready && _started && !_muted && !_away;

  /// Plays [id] once. A second copy replaces the first.
  void play(String id, {double volume = 1, double rate = 1, int? take}) {
    final sound = _sounds[id];
    if (!_audible || sound == null) return;
    final (files, seconds, rank) = sound;
    final group = rank == _steps ? 'step' : id;
    _safely(() {
      _voices.removeWhere((voice) {
        if (voice.id != group) return false;
        engine.stop(voice.handle, const Duration(milliseconds: 30));
        return true;
      });
      if (!_room(rank)) return;
      final level = _level(rank) * volume;
      final handle = engine.play(files[take ?? 0],
          volume: level * (_duck[rank] ?? 1), rate: rate);
      if (handle == null) return;
      // Steps hold the weather down evenly, not once a footfall.
      final held = rank == _steps ? 0.6 : seconds / rate;
      _voices.add(_Voice(group, rank, handle, level, _clock + held));
    });
  }

  /// Makes space for one more, at the cost of something that matters less.
  bool _room(int rank) {
    final loops = _loops.values.where((loop) => loop.handle != null).length;
    if (loops + _voices.length < (_settings['maxVoices'] as int)) return true;
    _Voice? least;
    for (final voice in _voices) {
      if (voice.rank <= rank && voice.rank < (least?.rank ?? 99)) {
        least = voice;
      }
    }
    if (least == null) return false;
    engine.stop(least.handle, const Duration(milliseconds: 60));
    _voices.remove(least);
    return true;
  }

  double _level(int rank) => _number(
      'volumes',
      const ['music', 'weather', 'steps', 'moment', 'item', 'chime'][rank]);

  /// One footfall, never the same take twice running.
  void step(RecapFooting footing) {
    final id = 'step_${footing.name}';
    final takes = _sounds[id]?.$1.length ?? 0;
    if (takes == 0) return;
    var take = _random.nextInt(takes);
    if (takes > 1 && take == _lastTake[id]) take = (take + 1) % takes;
    _lastTake[id] = take;
    play(id,
        take: take,
        rate: 0.95 + _random.nextDouble() * 0.1,
        volume: 0.85 + _random.nextDouble() * 0.15);
  }

  /// How much of each weather is on screen, by sound id, 0 to 1.
  void surroundings(Map<String, double> shares) {
    final loudest = shares.keys.where((id) => shares[id]! > 0.01).toList()
      ..sort((a, b) => shares[b]!.compareTo(shares[a]!));
    for (final loop in _loops.values) {
      loop.target = 0;
    }
    for (final id in loudest.take(2)) {
      (_loops[id] ??= _Loop()).target = min(1, shares[id]!);
    }
  }

  /// Called on every frame an item card is open.
  void cardOpen() => _cardUntil = _clock + 0.2;

  /// An item has landed on its card: the same chime, a step higher for each
  /// new one.
  void collected(String item) {
    if (!_ready) return;
    if (!_collected.contains(item)) _collected.add(item);
    final steps = _settings['chimeSteps'] as List;
    final step = steps[min(_collected.indexOf(item), steps.length - 1)] as num;
    play('chime', rate: pow(2, step / 12).toDouble());
  }

  /// Watching again starts the collection over.
  void restart() => _collected.clear();

  /// Whether the animation called [key] has just passed [at], playing on from
  /// frame to frame. A jump past it is silent.
  bool crossed(Object key, double now, double at) {
    final mark = (key, at);
    final was = _seen[mark];
    _seen[mark] = now;
    return was != null && was < at && now >= at && now - was < 0.6;
  }

  /// Plays [id] as the animation called [key] passes [at].
  void at(Object key, double now, double at, String id) {
    if (crossed(key, now, at)) play(id);
  }

  /// Skipping: the last screen's effects go quickly, so nothing plays late.
  void cut() {
    _safely(() {
      for (final voice in _voices) {
        engine.stop(voice.handle, const Duration(milliseconds: 150));
      }
    });
    _voices.clear();
    _seen.clear();
    _cardUntil = 0;
  }

  /// The team's music, when there is some. It gives way like everything else.
  Future<void> music(String asset) async {
    try {
      await engine.load(asset);
      _musicVoice =
          engine.play(asset, volume: _level(_music), loop: true);
    } catch (error) {
      debugPrint('recap music: $error');
    }
  }

  void tick(double dt) {
    if (!_ready || !_started) return;
    _clock += dt;
    _safely(() {
      _voices.removeWhere((voice) => _clock > voice.until + 1);
      final down = _number('duck', 'down'), up = _number('duck', 'up');
      for (var rank = _music; rank <= 5; rank++) {
        var target = 1.0;
        for (final voice in _voices) {
          if (voice.rank <= rank || _clock >= voice.until) continue;
          target = min(target,
              _number('duck', voice.rank == _steps ? 'stepsTo' : 'to'));
        }
        final depth = 1 - _number('duck', 'to');
        final was = _duck[rank] ?? 1;
        _duck[rank] = target < was
            ? max(target, was - dt * depth / down)
            : min(target, was + dt * depth / up);
      }
      for (final voice in _voices) {
        engine.volume(voice.handle, voice.level * _duck[voice.rank]!);
      }
      final card = _clock < _cardUntil
          ? (_settings['cardWeather'] as num).toDouble()
          : 1.0;
      _card += (card - _card) * min(1, dt * 5);
      final fade = (_settings['crossfade'] as num).toDouble();
      for (final MapEntry(key: id, value: loop) in _loops.entries) {
        loop.gain = loop.target > loop.gain
            ? min(loop.target, loop.gain + dt / fade)
            : max(loop.target, loop.gain - dt / fade);
        // Eased, so it comes and goes softly.
        final soft = loop.gain * loop.gain * (3 - 2 * loop.gain);
        final volume = _level(_weather) * soft * _duck[_weather]! * _card;
        final handle = loop.handle;
        if (handle != null) {
          if (loop.gain <= 0) {
            engine.stop(handle, const Duration(milliseconds: 50));
            loop.handle = null;
          } else {
            engine.volume(handle, volume);
          }
        } else if (loop.gain > 0) {
          final files = _sounds[id]?.$1;
          if (files != null) {
            loop.handle = engine.play(files.first, volume: volume, loop: true);
          }
        }
      }
      if (_musicVoice case final music?) {
        engine.volume(music, _level(_music) * _duck[_music]!);
      }
    });
  }

  /// Hidden, or the recap closed: fades out, then pauses until it is back.
  void away(bool value) {
    if (_away == value) return;
    _away = value;
    _pausing?.cancel();
    if (!_ready || !_started) return;
    if (value) cut();
    _open(const Duration(milliseconds: 300));
    void pause() => _safely(() {
          for (final loop in _loops.values) {
            if (loop.handle case final handle?) engine.pause(handle, value);
          }
          if (_musicVoice case final music?) engine.pause(music, value);
        });
    if (value) {
      _pausing = Timer(const Duration(milliseconds: 350), pause);
    } else {
      pause();
    }
  }

  void _safely(VoidCallback run) {
    try {
      run();
    } catch (error) {
      debugPrint('recap sound: $error');
    }
  }
}
