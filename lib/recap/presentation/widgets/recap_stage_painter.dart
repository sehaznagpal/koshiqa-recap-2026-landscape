import 'package:flutter/rendering.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/constants/recap_timings.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_playback_controller.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_scene.dart';

class RecapStagePainter extends CustomPainter {
  RecapStagePainter({
    required this.scenes,
    required this.playback,
    required this.textScale,
    this.stillIndex,
  }) : super(repaint: playback);

  final List<RecapScene> scenes;
  final RecapPlaybackController playback;
  final double textScale;

  /// With reduced motion, the scene whose hold frame is shown.
  final int? stillIndex;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / RecapDimens.designWidth;
    final still = stillIndex;
    final scene = scenes[still ?? playback.index];
    final height = size.height / scale;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.scale(scale);
    scene.paint(
        canvas,
        RecapFrame(
          height: height,
          textScale: textScale,
          time: still == null ? playback.time : scene.timeline.intro - 0.01,
        ));
    final previous = playback.previousIndex;
    if (still == null &&
        previous != null &&
        previous != playback.index &&
        playback.time < RecapTimings.textLeave) {
      scenes[previous].paintLeaving(
          canvas,
          RecapFrame(
            height: height,
            textScale: textScale,
            time: playback.previousTime,
            leaving: playback.time,
          ));
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(RecapStagePainter old) =>
      old.scenes != scenes ||
      old.textScale != textScale ||
      old.stillIndex != stillIndex;
}
