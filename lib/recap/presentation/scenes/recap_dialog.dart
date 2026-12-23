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
import 'package:koshiqa/recap/presentation/scenes/recap_script.dart';

/// Torty's box, built as in Figma and coloured by the scene.
class RecapDialog {
  RecapDialog(this.spec, this.stage, double textScale)
      : _words = RecapWords(spec.text, RecapTextStyles.dialog,
            maxWidth: spec.item != null ? 162 : 246,
            textScale: textScale,
            centred: false),
        _tag = RecapTextImage(
            spec.item != null ? RecapStrings.newItem : RecapStrings.speaker,
            RecapTextStyles.tag);

  final RecapDialogSpec spec;
  final RecapStage stage;
  final RecapWords _words;
  final RecapTextImage _tag;
  final Paint _paint = Paint()..isAntiAlias = false;

  void paint(Canvas canvas, double time, double height, double? exitAt) {
    final open = recapEnter(time, spec.at, RecapTimings.dialogOpen);
    final until = spec.until;
    final leave = recapLeave(
        time,
        until == null || (exitAt != null && exitAt < until) ? exitAt : until);
    final alpha = open * (1 - leave);
    if (alpha <= 0) return;
    final theme = stage.world.theme;
    final inner =
        spec.item != null ? max(_words.height, RecapDimens.itemSize) : _words.height;
    final box = Size(RecapDimens.dialogWidth, 24 + inner + 20);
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

    void rect(Color colour, double l, double t, double r, double b) {
      _paint.color = colour.withValues(alpha: alpha);
      canvas.drawRect(
          Rect.fromLTRB(l, t, box.width - r, box.height - b), _paint);
    }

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

    rect(theme.lip, 0, 12, 0, 0);
    rect(theme.lip, 3, 9, 3, -3);
    rect(theme.lip, 6, 6, 6, -6);
    rect(theme.ink, 0, 6, 0, 6);
    rect(theme.ink, 3, 3, 3, 3);
    rect(theme.ink, 6, 0, 6, 0);
    rect(theme.dialog, 3, 9, 3, 9);
    rect(theme.dialog, 6, 6, 6, 6);
    rect(theme.dialog, 9, 3, 9, 3);

    final bottom = box.height;
    if (spec.item == null) {
      part('tail_lip', Rect.fromLTWH(39, bottom + 3, 21, 12), theme.lip);
      part('tail_border', Rect.fromLTWH(39, bottom - 6, 21, 15), theme.ink);
      part('tail_panel', Rect.fromLTWH(42, bottom - 6, 15, 12), theme.dialog);
    }
    if (time % 0.9 < 0.6) {
      part('next_arrow', Rect.fromLTWH(box.width - 30, bottom - 21, 15, 9),
          theme.ink);
    }
    var textLeft = 18.0;
    if (spec.item case final item?) {
      stage.image(
          canvas,
          stage.art.items[item]!,
          const Rect.fromLTWH(
              18, 24, RecapDimens.itemSize, RecapDimens.itemSize),
          alpha);
      textLeft += RecapDimens.itemSize + 12;
    }
    _words.paint(canvas, time,
        left: textLeft,
        top: 24 + (inner - _words.height) / 2,
        at: spec.at + 0.15,
        color: theme.ink,
        opacity: alpha,
        byLine: true);

    _paint.color = theme.ink.withValues(alpha: alpha);
    canvas.drawRect(Rect.fromLTWH(15, -12, _tag.width + 18, 27), _paint);
    _tag.paint(canvas, const Offset(24, -12), theme.dialog, alpha);
    canvas.restore();
  }

  void dispose() {
    _words.dispose();
    _tag.dispose();
  }
}
