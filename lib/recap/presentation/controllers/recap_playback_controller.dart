import 'package:flutter/foundation.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_scene.dart';

/// Owns the one clock of the scene on screen.
class RecapPlaybackController extends ChangeNotifier {
  List<RecapTimeline> _timelines = const [];
  int _index = 0;
  double _time = 0;
  double? _leftAt;
  int? _previousIndex;
  double _previousTime = 0;

  /// The scene just left and how far it had got, so its text can leave as the
  /// next one's arrives.
  int? get previousIndex => _previousIndex;
  double get previousTime => _previousTime;
  bool _paused = false;
  double _speed = 1;

  int get index => _index;
  double get time => _time;
  bool get paused => _paused;
  double get speed => _speed;
  int get length => _timelines.length;
  bool get isLast => _index >= _timelines.length - 1;

  RecapTimeline? get timeline => _timelines.isEmpty ? null : _timelines[_index];

  /// When this scene's text starts to leave; earlier than planned if skipped.
  double get leaveAt => _leftAt ?? timeline?.leaveAt ?? 0;
  double get _total => leaveAt + (timeline?.outro ?? 0);

  double get progress {
    final current = timeline;
    return current == null ? 0 : (_time / _total).clamp(0.0, 1.0);
  }

  void attach(List<RecapTimeline> timelines, {int start = 0}) {
    _timelines = timelines;
    _index = start;
    _previousIndex = null;
    _time = 0;
    _leftAt = null;
    _paused = false;
  }

  void tick(double seconds) {
    final current = timeline;
    if (current == null || _paused) return;
    _time += seconds * _speed;
    if (_time >= _total && !isLast) {
      _previousIndex = _index;
      _previousTime = leaveAt;
      _time -= _total;
      _leftAt = null;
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
    } else if (_time < leaveAt) {
      _leftAt = _time;
      _paused = false;
      notifyListeners();
    }
  }

  /// The previous scene from its start, or this one again if it is the first.
  void previous() => jumpTo(_index - 1);

  void jumpTo(int index) {
    if (_timelines.isEmpty) return;
    _previousIndex = _index;
    _previousTime = _time;
    _index = index.clamp(0, _timelines.length - 1);
    _time = 0;
    _leftAt = null;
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
