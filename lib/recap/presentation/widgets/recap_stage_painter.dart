import 'package:flutter/rendering.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_playback_controller.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_scene.dart';

class RecapStagePainter extends CustomPainter {
  RecapStagePainter({
    required this.scenes,
    required this.playback,
    required this.safeTop,
    required this.textScale,
    this.stillIndex,
  }) : super(repaint: stillIndex == null ? playback : null);

  final List<RecapScene> scenes;
  final RecapPlaybackController playback;
  final double safeTop;
  final double textScale;

  /// With reduced motion, the scene whose hold frame is shown.
  final int? stillIndex;

  RecapFrame? _frame;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / RecapDimens.designWidth;
    final frame = _frame ??= RecapFrame(
      height: size.height / scale,
      safeTop: safeTop / scale,
      textScale: textScale,
    );
    final index = stillIndex ?? playback.index;
    final scene = scenes[index];
    frame.time = stillIndex == null ? playback.time : scene.timeline.intro;
    frame.worldTime = stillIndex == null ? playback.worldTime : 0;
    frame.carriedSky = stillIndex == null ? playback.carriedSky : 0;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.scale(scale);
    scene.paint(canvas, frame);
    canvas.restore();
  }

  @override
  bool shouldRepaint(RecapStagePainter old) =>
      old.scenes != scenes ||
      old.safeTop != safeTop ||
      old.textScale != textScale ||
      old.stillIndex != stillIndex;
}
