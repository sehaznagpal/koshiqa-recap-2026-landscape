import 'package:flutter/painting.dart';

/// A scene animates for [intro], holds, then plays [outro] into the next one.
class RecapTimeline {
  const RecapTimeline({required this.intro, this.hold = 3, this.outro = 0});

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
  });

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
