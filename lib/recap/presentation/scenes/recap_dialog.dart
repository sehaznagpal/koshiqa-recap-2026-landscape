import 'dart:math';

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/constants/recap_strings.dart';
import 'package:koshiqa/recap/constants/recap_type.dart';
import 'package:koshiqa/recap/constants/recap_timings.dart';
import 'package:koshiqa/recap/presentation/art/recap_stage.dart';
import 'package:koshiqa/recap/presentation/motion/recap_text_image.dart';
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_box.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_script.dart';

/// Torty's box, built as in Figma and coloured by the scene. It types what he
/// says word by word and grows upwards a line at a time, its foot and tail
/// staying over his head. Everything in it is laid out from the box's own
/// corner.
class RecapDialog {
  RecapDialog(this.cue, this.stage, double textScale,
      {required int chapter, this.waits = true})
      : _words = RecapWords(cue.beat.talk!, RecapType.of(chapter).body,
            maxWidth: RecapDimens.dialogWidth - _pad * 2,
            textScale: textScale,
            centred: false),
        _times = recapTalkTimes(cue.beat.talk!),
        _tag = RecapTextImage(
            RecapStrings.speaker, RecapType.of(chapter).body);

  final RecapCue cue;
  final RecapStage stage;

  /// Whether a tap is needed to move on, and so whether the arrow shows.
  final bool waits;

  final RecapWords _words;
  final List<double> _times;
  final RecapTextImage _tag;

  static const double _pad = 16;

  /// Opening, closing and growing by a line.
  static const double _quick = 0.15;

  /// Where the tail points from, inside the box.
  static const double _tailX = 49;

  /// [foot] is where the box ends, if he is not standing in his usual place.
  void paint(Canvas canvas, double time, double height, double leaveAt,
      {double? foot}) {
    if (time < cue.at || cue.at >= leaveAt) return;
    final open =
        Curves.easeOutCubic.transform(recapSpan(time, cue.at, cue.at + _quick));
    final since = time - min(cue.until, leaveAt);
    final shown =
        open * (1 - Curves.easeIn.transform(recapSpan(since, 0, _quick)));
    if (shown <= 0) return;
    final theme = stage.world.theme;

    final said = time - cue.at - RecapTimings.dialogOpen;
    // One line, and one more as each new line begins.
    var lines = 1.0;
    for (var line = 1; line < _words.lines; line++) {
      final from = _times[_words.firstOf(line)];
      lines += Curves.easeInOut.transform(recapSpan(said, from, from + _quick));
    }
    final box = Size(
        RecapDimens.dialogWidth, _pad * 2 + lines * _words.lineHeight);
    // The foot stays put.
    final base = foot ?? RecapStage.headTop(height) - RecapDimens.dialogGap;

    canvas.save();
    canvas.translate(RecapDimens.dialogLeft, base - box.height);
    canvas.translate(_tailX, box.height + 12);
    canvas.scale(0.85 + 0.15 * shown);
    canvas.translate(-_tailX, -(box.height + 12));

    recapBox(canvas, box,
        lip: theme.lip, border: theme.ink, fill: theme.dialog, alpha: shown);

    void part(String name, Rect to, Color colour) {
      final image = stage.art.vector[name]!;
      canvas.drawImageRect(
        image,
        Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        to,
        Paint()
          ..filterQuality = FilterQuality.none
          ..color = RecapColors.opaque.withValues(alpha: shown)
          ..colorFilter = ColorFilter.mode(colour, BlendMode.srcIn),
      );
    }

    final bottom = box.height;
    part('tail_lip', Rect.fromLTWH(39, bottom + 3, 21, 12), theme.lip);
    part('tail_border', Rect.fromLTWH(39, bottom - 6, 21, 15), theme.ink);
    part('tail_panel', Rect.fromLTWH(42, bottom - 6, 15, 12), theme.dialog);

    canvas.save();
    canvas.clipRect(Offset.zero & box);
    _words.paintTyped(canvas, said, _times,
        left: _pad, top: _pad, color: theme.ink, opacity: shown);
    canvas.restore();

    final typed = said >= _times.last + RecapTimings.wordFade;
    if (waits && typed && stage.world.clock % 0.9 < 0.6) {
      part('next_arrow', Rect.fromLTWH(box.width - 30, bottom - 16, 15, 9),
          theme.ink);
    }

    canvas.drawRect(Rect.fromLTWH(15, -12, _tag.width + 18, 27),
        Paint()..color = theme.ink.withValues(alpha: shown));
    _tag.paint(canvas, Offset(24, 1.5 - _tag.height / 2), theme.dialog, shown);
    canvas.restore();
  }

  void dispose() {
    _words.dispose();
    _tag.dispose();
  }
}
