import 'package:flutter/rendering.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_playback_controller.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_progress_bar.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_scene.dart';

class RecapStagePainter extends CustomPainter {
  RecapStagePainter({
    required this.scenes,
    required this.playback,
    required this.textScale,
    this.safeTop = 0,
    this.stillIndex,
  }) : super(repaint: playback);

  final List<RecapScene> scenes;
  final RecapPlaybackController playback;
  final double textScale;

  /// The status bar's height, which only the sky reaches behind.
  final double safeTop;

  /// With reduced motion, the scene whose hold frame is shown.
  final int? stillIndex;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / RecapDimens.designWidth;
    final still = stillIndex;
    final scene = scenes[still ?? playback.index];
    RecapDimens.safeTop = safeTop / scale;
    final height = size.height / scale - RecapDimens.safeTop;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.save();
    canvas.scale(scale);
    canvas.translate(0, RecapDimens.safeTop);
    scene.paint(
        canvas,
        RecapFrame(
          height: height,
          textScale: textScale,
          time: still == null ? playback.time : playback.stillTime,
          leaveAt: playback.leaveAt,
          resting: playback.ready,
        ));
    canvas.restore();
    final progress =
        scene.progress(still == null ? playback.time : playback.stillTime);
    if (progress != null) {
      canvas.save();
      canvas.scale(scale);
      canvas.translate(0, RecapDimens.safeTop);
      recapProgressBar(canvas, progress);
      canvas.restore();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(RecapStagePainter old) =>
      old.scenes != scenes ||
      old.textScale != textScale ||
      old.safeTop != safeTop ||
      old.stillIndex != stillIndex;
}
