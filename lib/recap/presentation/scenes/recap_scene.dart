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
    this.leaving,
  });

  /// Canvas height in design units. Width is always 346.
  final double height;
  final double textScale;

  /// Seconds into the scene.
  final double time;

  /// Seconds since the scene was left, while its text is still going.
  final double? leaving;
}

abstract class RecapScene {
  RecapTimeline get timeline;

  String get semanticsLabel;

  void paint(Canvas canvas, RecapFrame frame);

  /// Only the text, over the scene that follows.
  void paintLeaving(Canvas canvas, RecapFrame frame);

  void dispose() {}
}
