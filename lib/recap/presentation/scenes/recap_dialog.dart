import 'dart:math';

import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/constants/recap_strings.dart';
import 'package:koshiqa/recap/constants/recap_text_styles.dart';
import 'package:koshiqa/recap/constants/recap_timings.dart';
import 'package:koshiqa/recap/presentation/art/recap_stage.dart';
import 'package:koshiqa/recap/presentation/motion/recap_text_image.dart';
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_box.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_script.dart';

/// Torty's box, built as in Figma and coloured by the scene.
class RecapDialog {
  RecapDialog(this.cue, this.stage, double textScale)
      : _words = RecapWords(cue.beat.talk!, RecapTextStyles.dialog,
            maxWidth: 246, textScale: textScale, centred: false),
        _tag = RecapTextImage(RecapStrings.speaker, RecapTextStyles.tag);

  final RecapCue cue;
  final RecapStage stage;
  final RecapWords _words;
  final RecapTextImage _tag;

  /// [aside] is how far right of his usual place he stands.
  void paint(Canvas canvas, double time, double height, double leaveAt,
      {double aside = 0}) {
    if (time < cue.at || cue.at >= leaveAt) return;
    final open = recapEnter(time, cue.at, RecapTimings.dialogOpen);
    final leave = recapLeave(time - min(cue.until, leaveAt));
    final alpha = open * (1 - leave);
    if (alpha <= 0) return;
    final theme = stage.world.theme;
    final box = Size(RecapDimens.dialogWidth, 24 + _words.height + 20);
    final left = RecapDimens.dialogLeft - leave * RecapTimings.textDrift;
    final top = RecapStage.headTop(height) -
        RecapDimens.dialogGap -
        box.height +
        (1 - open) * 8;

    canvas.save();
    canvas.translate(left + 60, top + box.height);
    canvas.scale(0.96 + 0.04 * open);
    canvas.translate(-(left + 60), -(top + box.height));
    canvas.translate(left, top);

    recapBox(canvas, box,
        lip: theme.lip, border: theme.ink, fill: theme.dialog, alpha: alpha);

    void part(String name, Rect to, Color colour) {
      final image = stage.art.vector[name]!;
      canvas.drawImageRect(
        image,
        Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        to,
        Paint()
          ..filterQuality = FilterQuality.none
          ..color = RecapColors.opaque.withValues(alpha: alpha)
          ..colorFilter = ColorFilter.mode(colour, BlendMode.srcIn),
      );
    }

    final bottom = box.height;
    canvas.save();
    canvas.translate(aside, 0);
    part('tail_lip', Rect.fromLTWH(39, bottom + 3, 21, 12), theme.lip);
    part('tail_border', Rect.fromLTWH(39, bottom - 6, 21, 15), theme.ink);
    part('tail_panel', Rect.fromLTWH(42, bottom - 6, 15, 12), theme.dialog);
    canvas.restore();
    if (stage.world.clock % 0.9 < 0.6) {
      part('next_arrow', Rect.fromLTWH(box.width - 30, bottom - 21, 15, 9),
          theme.ink);
    }
    _words.paint(canvas, time,
        left: 18,
        top: 24,
        at: cue.at + RecapTimings.dialogOpen,
        color: theme.ink,
        opacity: alpha,
        whole: !cue.beat.typed,
        stagger: RecapTimings.typeWord);

    final tag = Paint()..color = theme.ink.withValues(alpha: alpha);
    canvas.drawRect(Rect.fromLTWH(15, -12, _tag.width + 18, 27), tag);
    _tag.paint(canvas, const Offset(24, -12), theme.dialog, alpha);
    canvas.restore();
  }

  void dispose() {
    _words.dispose();
    _tag.dispose();
  }
}
