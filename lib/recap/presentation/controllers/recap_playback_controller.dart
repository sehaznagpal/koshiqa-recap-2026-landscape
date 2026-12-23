import 'package:flutter/foundation.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_scene.dart';

/// Owns the one clock of the scene on screen.
class RecapPlaybackController extends ChangeNotifier {
  List<RecapTimeline> _timelines = const [];
  int _index = 0;
  double _time = 0;
  bool _paused = false;
  double _speed = 1;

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
    var sum = _time;
    for (var i = 0; i < _index; i++) {
      sum += _timelines[i].total;
    }
    return sum;
  }

  void attach(List<RecapTimeline> timelines) {
    _timelines = timelines;
    _index = 0;
    _time = 0;
    _paused = false;
  }

  void tick(double seconds) {
    final current = timeline;
    if (current == null || _paused) return;
    _time += seconds * _speed;
    if (_time >= current.total && !isLast) {
      _time -= current.total;
      _index++;
    }
    notifyListeners();
  }

  /// Animating: jump to the hold frame. Holding: move on.
  void forward() {
    final current = timeline;
    if (current == null) return;
    _paused = false;
    if (_time < current.intro) {
      _time = current.intro;
    } else if (_time < current.leaveAt && current.outro > 0) {
      _time = current.leaveAt;
    } else if (!isLast) {
      _index++;
      _time = 0;
    }
    notifyListeners();
  }

  /// The on-screen button: go straight into the exit.
  void leave() {
    final current = timeline;
    if (current == null || _time >= current.leaveAt) return;
    _time = current.leaveAt;
    notifyListeners();
  }

  void back() => jumpTo(_index - 1);

  void jumpTo(int index) {
    if (_timelines.isEmpty) return;
    _index = index.clamp(0, _timelines.length - 1);
    _time = 0;
    _paused = false;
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
