import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_timings.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_progress_bar.dart';

/// Where the story waits for a tap, and where it carries on from. A null
/// [resume] never waits: it only marks what must be in soon. [own] beats have
/// their own button, so no prompt.
class RecapStop {
  const RecapStop(this.rest, this.resume,
      {this.own = false, this.skips = false});

  final double rest;
  final double? resume;
  final bool own;

  /// Whether a tap before [rest] jumps straight to it.
  final bool skips;
}

/// A scene animates for [intro], holds, then plays [outro] into the next one.
class RecapTimeline {
  const RecapTimeline(
      {required this.intro,
      this.hold = 3,
      this.outro = 0,
      this.stops = const [],
      this.entrance = RecapTimings.entranceMax,
      this.unhurried = false});

  /// Plays at its own pace, however long the next beat takes.
  final bool unhurried;

  final List<RecapStop> stops;

  /// The longest a tap may take to bring this scene's beat in.
  final double entrance;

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

  /// The bar over this screen at [time], or null where there is none.
  RecapProgress? progress(double time) => null;

  void dispose() {}
}
