import 'dart:math';

import 'package:flutter/rendering.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/constants/recap_strings.dart';
import 'package:koshiqa/recap/constants/recap_text_styles.dart';
import 'package:koshiqa/recap/constants/recap_timings.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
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
          time: still == null ? playback.time : playback.stillTime,
          leaveAt: playback.leaveAt,
          resting: playback.ready,
        ));
    if (playback.showPrompt) _prompt(canvas, height);
    canvas.restore();
  }

  /// Low on the screen, under Torty's feet.
  void _prompt(Canvas canvas, double height) {
    final pulse =
        0.75 + 0.25 * sin(playback.clock * 2 * pi / RecapTimings.promptPulse);
    final text = TextPainter(
      text: TextSpan(
          text: RecapStrings.tapToContinue,
          style: RecapTextStyles.bodySmall.copyWith(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: RecapColors.cream.withValues(alpha: pulse))),
      textDirection: TextDirection.ltr,
    )..layout();
    final centre = Offset(RecapDimens.designWidth / 2, height - 22);
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromCenter(
                center: centre,
                width: text.width + 24,
                height: text.height + 8),
            const Radius.circular(4)),
        Paint()..color = RecapColors.navy.withValues(alpha: 0.55 * pulse));
    text.paint(canvas, centre - Offset(text.width / 2, text.height / 2));
    text.dispose();
  }

  @override
  bool shouldRepaint(RecapStagePainter old) =>
      old.scenes != scenes ||
      old.textScale != textScale ||
      old.stillIndex != stillIndex;
}
