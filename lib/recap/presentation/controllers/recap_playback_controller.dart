import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:koshiqa/recap/constants/recap_timings.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_scene.dart';

/// The beat controller every chapter shares. It owns the one clock of the
/// scene on screen: a beat plays in, the clock rests until a tap, and the tap
/// carries it on to the next beat.
class RecapPlaybackController extends ChangeNotifier {
  List<RecapTimeline> _timelines = const [];
  int _index = 0;
  double _time = 0;
  bool _paused = false;
  double _speed = 1;

  /// Stops of this scene already behind.
  int _passed = 0;
  bool _ready = false;

  /// Since the last tap moved the story, how far the next beat was then, and
  /// how long the user has left the screen alone.
  double _since = 0, _span = 0, _idle = 0;

  /// Seconds of the way to the next beat that are never hurried.
  double _steady = 0;
  bool _tapped = false;
  int _beats = 0;

  int get index => _index;
  double get time => _time;
  bool get paused => _paused;
  double get speed => _speed;
  int get length => _timelines.length;
  bool get isLast => _index >= _timelines.length - 1;

  /// Seconds on screen, resting or not.
  double get clock => _clock;
  double _clock = 0;

  /// The beat is in and waiting for a tap.
  bool get ready => _ready;

  /// The last beat's text is on its way out.
  bool get leaving => _tapped && !_ready && _since < RecapTimings.textLeave;

  RecapTimeline? get timeline => _timelines.isEmpty ? null : _timelines[_index];
  double get leaveAt => timeline?.leaveAt ?? 0;
  double get _total => leaveAt + (timeline?.outro ?? 0);

  RecapStop? get _stop {
    final stops = timeline?.stops ?? const <RecapStop>[];
    return _passed < stops.length ? stops[_passed] : null;
  }

  bool get showPrompt =>
      _ready &&
      !(_stop?.own ?? false) &&
      (_beats <= RecapTimings.promptBeats || _idle >= RecapTimings.promptIdle);

  /// The frame shown with reduced motion: the coming beat at rest.
  double get stillTime => _ready ? _time : _stop?.rest ?? _time;

  /// How fast the clock runs, so the next beat is in soon enough.
  double get rate {
    if (_ready || _since < RecapTimings.textLeave) return 1;
    final steady = timeline?.steady ?? const <(double, double)>[];
    if (steady.any((w) => _time >= w.$1 && _time < w.$2)) return 1;
    return max(
        1,
        (_span - RecapTimings.textLeave) /
            max(
                0.6,
                RecapTimings.entranceMax -
                    RecapTimings.textLeave -
                    0.1 -
                    _steady));
  }

  double get progress =>
      timeline == null || _total <= 0 ? 0 : (_time / _total).clamp(0.0, 1.0);

  void attach(List<RecapTimeline> timelines, {int start = 0}) {
    _timelines = timelines;
    _paused = false;
    _beats = 0;
    _idle = 0;
    _tapped = false;
    _start(start, 0);
  }

  /// Plays on from [time] in scene [index].
  void _start(int index, double time) {
    _index = index;
    _time = time;
    _passed = 0;
    _ready = false;
    _since = 0;
    _measure();
  }

  /// Scene time from here to the next beat, across any scenes between.
  void _measure() {
    var span = 0.0, steady = 0.0, from = _time, passed = _passed;
    void add(RecapTimeline scene, double to) {
      var own = 0.0;
      for (final (a, b) in scene.steady) {
        own += max(0.0, min(b, to) - max(a, from));
      }
      steady += own;
      span += to - from - own;
    }

    for (var i = _index; i < _timelines.length; i++) {
      final scene = _timelines[i];
      if (passed < scene.stops.length) {
        add(scene, scene.stops[passed].rest);
        break;
      }
      add(scene, scene.leaveAt + scene.outro);
      from = 0;
      passed = 0;
    }
    _span = span;
    _steady = steady;
  }

  void tick(double seconds) {
    if (timeline == null || _paused) return;
    _idle += seconds;
    _clock += seconds;
    if (!_ready) {
      final step = seconds * _speed * rate;
      _since += seconds * _speed;
      final stop = _stop;
      if (stop != null && _time + step >= stop.rest) {
        if (stop.resume == null) {
          _time += step;
          _passed++;
          _span = 0;
        } else {
          _time = stop.rest;
          _ready = true;
          _beats++;
        }
      } else {
        _time += step;
        if (_time >= _total && !isLast) {
          _time -= _total;
          _index++;
          _passed = 0;
        }
      }
    }
    notifyListeners();
  }

  /// The user touched something.
  void touched() => _idle = 0;

  /// On to the next beat. Ignored until this one is in.
  void next() {
    final resume = _stop?.resume;
    if (!_ready || resume == null) return;
    _time = resume;
    _passed++;
    _ready = false;
    _paused = false;
    _tapped = true;
    _since = 0;
    _idle = 0;
    _measure();
    notifyListeners();
  }

  /// The beat before, already in.
  void previous() {
    var index = _index, passed = _passed - 1;
    bool waits(int i, int stop) => _timelines[i].stops[stop].resume != null;
    while (index >= 0) {
      while (passed >= 0 && !waits(index, passed)) {
        passed--;
      }
      if (passed >= 0) break;
      index--;
      if (index >= 0) passed = _timelines[index].stops.length - 1;
    }
    if (index < 0) return jumpTo(0);
    _index = index;
    _passed = passed;
    _time = _stop!.rest;
    _ready = true;
    _paused = false;
    _idle = 0;
    notifyListeners();
  }

  void jumpTo(int index) {
    if (_timelines.isEmpty) return;
    _paused = false;
    _tapped = false;
    _idle = 0;
    _start(index.clamp(0, _timelines.length - 1), 0);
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
    _ready = false;
    _time = current.total * fraction.clamp(0.0, 1.0);
    _passed = current.stops.where((stop) => stop.rest <= _time).length;
    notifyListeners();
  }
}
