import 'package:flutter/rendering.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_playback_controller.dart';

class RecapProgressPainter extends CustomPainter {
  RecapProgressPainter(this.playback) : super(repaint: playback);

  final RecapPlaybackController playback;
  final Paint _paint = Paint();

  @override
  void paint(Canvas canvas, Size size) {
    final count = playback.length;
    if (count == 0) return;
    final width = (size.width - RecapDimens.progressGap * (count - 1)) / count;
    for (var i = 0; i < count; i++) {
      final left = i * (width + RecapDimens.progressGap);
      _paint.color = RecapColors.progressTrack;
      canvas.drawRect(Rect.fromLTWH(left, 0, width, size.height), _paint);
      final fill = i < playback.index
          ? 1.0
          : i == playback.index
              ? playback.progress
              : 0.0;
      _paint.color = RecapColors.progressFill;
      canvas.drawRect(
          Rect.fromLTWH(left, 0, width * fill, size.height), _paint);
    }
  }

  @override
  bool shouldRepaint(RecapProgressPainter old) => old.playback != playback;
}
