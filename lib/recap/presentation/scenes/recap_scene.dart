import 'package:flutter/painting.dart';

/// Where the story waits for a tap, and where it carries on from. A null
/// [resume] never waits: it only marks what must be in soon. [own] beats have
/// their own button, so no prompt.
class RecapStop {
  const RecapStop(this.rest, this.resume, {this.own = false});

  final double rest;
  final double? resume;
  final bool own;
}

/// A scene animates for [intro], holds, then plays [outro] into the next one.
class RecapTimeline {
  const RecapTimeline(
      {required this.intro,
      this.hold = 3,
      this.outro = 0,
      this.stops = const [],
      this.steady = const []});

  final List<RecapStop> stops;

  /// Stretches, in scene time, that always play at their own speed. They must
  /// not overlap.
  final List<(double, double)> steady;

  final double intro, hold, outro;

  double get leaveAt => intro + hold;
  double get total => intro + hold + outro;
}

/// Everything a scene needs to draw one frame.
class RecapFrame {
  RecapFrame({
    required this.height,
    required this.textScale,
    this.time = 0,
    this.leaveAt = double.infinity,
    this.resting = false,
  });

  /// Waiting for a tap.
  final bool resting;

  /// Canvas height in design units. Width is always 346.
  final double height;
  final double textScale;

  /// Seconds into the scene.
  final double time;

  /// When the scene starts to leave; earlier than planned if skipped.
  final double leaveAt;
}

abstract class RecapScene {
  RecapTimeline get timeline;

  String get semanticsLabel;

  void paint(Canvas canvas, RecapFrame frame);

  void dispose() {}
}
