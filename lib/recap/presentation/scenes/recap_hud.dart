import 'dart:math';

import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/constants/recap_strings.dart';
import 'package:koshiqa/recap/constants/recap_text_styles.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/art/recap_stage.dart';
import 'package:koshiqa/recap/presentation/motion/recap_text_image.dart';

/// The chapter segments and the top bar, on every screen.
class RecapHud {
  RecapHud(this.stage, String name)
      : _name = RecapTextImage(RecapStrings.barName(name), RecapTextStyles.bar),
        _counts = [
          for (var i = 1; i <= RecapItem.values.length; i++)
            RecapTextImage(RecapStrings.shellCount(i), RecapTextStyles.bar),
        ];

  final RecapStage stage;
  final RecapTextImage _name;
  final List<RecapTextImage> _counts;
  final Paint _paint = Paint();

  /// Where found items fly to.
  Offset shellCentre(int count) {
    final right = RecapDimens.shellRight - (count > 0 ? _counts[count - 1].width + 6 : 0);
    return Offset(right - RecapDimens.shell.width / 2,
        RecapDimens.barTop + RecapDimens.barHeight / 2);
  }

  /// [fill] is how full the current chapter is. [pulse] runs 0 to 1 once as an
  /// item arrives.
  void paint(Canvas canvas,
      {required int chapter,
      required double fill,
      required int count,
      double pulse = 0}) {
    final ink = stage.world.theme.bar;
    const bar = RecapDimens.progress;
    final width = (bar.width -
            RecapDimens.progressGap * (RecapDimens.chapters - 1)) /
        RecapDimens.chapters;
    for (var i = 0; i < RecapDimens.chapters; i++) {
      final left = bar.left + i * (width + RecapDimens.progressGap);
      _paint.color = ink.withValues(alpha: 0.25);
      canvas.drawRect(
          Rect.fromLTWH(left, bar.top, width, bar.height), _paint);
      final part = i < chapter ? 1.0 : (i == chapter ? fill : 0.0);
      _paint.color = ink;
      canvas.drawRect(
          Rect.fromLTWH(left, bar.top, width * part, bar.height), _paint);
    }

    const middle = RecapDimens.barTop + RecapDimens.barHeight / 2;
    _name.paint(canvas,
        Offset(RecapDimens.barLeft, middle - _name.height / 2), ink);
    final centre = shellCentre(count);
    final grow = 1 + 0.3 * sin(pulse * pi);
    stage.vector(
        canvas,
        'shell',
        Rect.fromCenter(
            center: centre,
            width: RecapDimens.shell.width * grow,
            height: RecapDimens.shell.height * grow));
    if (count > 0) {
      final text = _counts[count - 1];
      text.paint(
          canvas,
          Offset(
              RecapDimens.shellRight - text.width, middle - text.height / 2),
          ink);
    }
  }

  void dispose() {
    _name.dispose();
    for (final text in _counts) {
      text.dispose();
    }
  }
}
