import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';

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
    required this.safeTop,
    required this.textScale,
    this.time = 0,
    this.worldTime = 0,
  });

  /// Canvas height in design units. Width is always 390.
  final double height;
  final double safeTop;
  final double textScale;

  /// Seconds into the scene. Keeps running after the hold.
  double time;

  /// Seconds into the story, for ambient motion that spans scenes.
  double worldTime;

  /// Golden light left over from the scene just walked back from.
  double carriedSky = 0;

  /// Highest point text may reach, clear of the progress bar and close button.
  double get textTop => safeTop + RecapDimens.chromeClearance;
}

abstract class RecapScene {
  RecapTimeline get timeline;

  String get semanticsLabel;

  /// Draws the scene as a pure function of [RecapFrame.time].
  void paint(Canvas canvas, RecapFrame frame);

  /// How golden the sky is at [time]: 0 is open sky, 1 golden hour.
  double golden(double time);

  /// An on-screen button, in design units.
  Rect? buttonRect(RecapFrame frame) => null;

  /// Set while a finger is on the button.
  bool buttonDown = false;

  void dispose() {}
}
