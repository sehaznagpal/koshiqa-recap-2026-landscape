import 'package:flutter/animation.dart';
import 'package:flutter/foundation.dart';
import 'package:koshiqa/recap/constants/recap_timings.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_scene.dart';

/// Owns the one clock of the scene on screen.
class RecapPlaybackController extends ChangeNotifier {
  List<RecapTimeline> _timelines = const [];
  int _index = 0;
  double _time = 0;
  bool _paused = false;
  double _speed = 1;
  double _drift = 0;
  double _skyFrom = 0;
  double _sinceBack = 0;

  int get index => _index;
  double get time => _time;
  bool get paused => _paused;
  double get speed => _speed;
  int get length => _timelines.length;
  bool get isLast => _index >= _timelines.length - 1;

  RecapTimeline? get timeline => _timelines.isEmpty ? null : _timelines[_index];

  double get progress {
    final current = timeline;
    return current == null ? 0 : (_time / current.total).clamp(0.0, 1.0);
  }

  double get worldTime {
    var sum = _time + _drift;
    for (var i = 0; i < _index; i++) {
      sum += _timelines[i].total;
    }
    return sum;
  }

  /// Golden light still fading out after going back.
  double get carriedSky =>
      _skyFrom *
      (1 -
          Curves.easeInOut.transform(
              (_sinceBack / RecapTimings.skyReturn).clamp(0.0, 1.0)));

  void attach(List<RecapTimeline> timelines) {
    _timelines = timelines;
    _index = 0;
    _time = 0;
    _paused = false;
    _drift = 0;
    _skyFrom = 0;
  }

  void tick(double seconds) {
    final current = timeline;
    if (current == null || _paused) return;
    _time += seconds * _speed;
    _sinceBack += seconds * _speed;
    if (_time >= current.total && !isLast) {
      _time -= current.total;
      _index++;
    }
    notifyListeners();
  }

  /// Straight into the transition to the next scene. Does nothing on the last
  /// scene or while a transition is already running.
  void next() {
    final current = timeline;
    if (current == null || isLast) return;
    if (current.outro <= 0) {
      jumpTo(_index + 1);
    } else if (_time < current.leaveAt) {
      _time = current.leaveAt;
      _paused = false;
      notifyListeners();
    }
  }

  /// The previous scene from its start, or this one again if it is the first.
  /// [sky] is how golden the screen is now, so it can fade back.
  void previous({double sky = 0}) {
    if (_timelines.isEmpty) return;
    final world = worldTime;
    jumpTo(_index - 1);
    _drift = world - worldTime;
    _skyFrom = sky;
    _sinceBack = 0;
    notifyListeners();
  }

  void jumpTo(int index) {
    if (_timelines.isEmpty) return;
    _index = index.clamp(0, _timelines.length - 1);
    _time = 0;
    _paused = false;
    _drift = 0;
    _skyFrom = 0;
    notifyListeners();
  }

  void replay() => jumpTo(_index);

  void pause() => _setPaused(true);
  void resume() => _setPaused(false);

  void _setPaused(bool value) {
    if (_paused == value) return;
    _paused = value;
    notifyListeners();
  }

  set speed(double value) {
    _speed = value;
    notifyListeners();
  }

  /// Pauses at a fraction of the whole scene.
  void scrub(double fraction) {
    final current = timeline;
    if (current == null) return;
    _paused = true;
    _time = current.total * fraction.clamp(0.0, 1.0);
    notifyListeners();
  }
}
