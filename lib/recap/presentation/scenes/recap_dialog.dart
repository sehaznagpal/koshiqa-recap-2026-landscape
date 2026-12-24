import 'dart:math';

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/constants/recap_strings.dart';
import 'package:koshiqa/recap/constants/recap_type.dart';
import 'package:koshiqa/recap/constants/recap_timings.dart';
import 'package:koshiqa/recap/presentation/art/recap_stage.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_keys.dart';
import 'package:koshiqa/recap/presentation/motion/recap_ink_line.dart';
import 'package:koshiqa/recap/presentation/motion/recap_text_image.dart';
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_box.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_script.dart';

/// Torty's box, built as in Figma and coloured by the scene. It opens at the
/// size of all he has to say and types it letter by letter. Everything in it
/// is laid out from the box's own corner.
class RecapDialog {
  RecapDialog(this.cue, this.stage, double textScale,
      {required int chapter, this.waits = true})
      : _style = RecapType.of(chapter).body.copyWith(
            fontSize: RecapType.of(chapter).bodySize * textScale),
        _times = recapTalkTimes(cue.beat.talk!),
        _tag = RecapTextImage(
            RecapStrings.speaker, RecapType.of(chapter).body) {
    // The breaks come from the whole sentence, so no word jumps lines.
    _lines = RecapInkLine.split(
        cue.beat.talk!, _style, RecapDimens.dialogWidth - _pad * 2);
    final probe = TextPainter(textDirection: TextDirection.ltr);
    var widest = 0.0;
    for (final line in _lines) {
      probe
        ..text = TextSpan(text: line, style: _style)
        ..layout();
      widest = max(widest, probe.width);
    }
    _lineHeight = probe.height;
    probe.dispose();
    // It hugs its longest line, wide enough for the tag, tail and arrow.
    _width = (widest + _pad * 2).clamp(_narrow, RecapDimens.dialogWidth);
  }

  final RecapCue cue;
  final RecapStage stage;

  /// Whether a tap is needed to move on, and so whether the arrow shows.
  final bool waits;

  final TextStyle _style;
  final List<double> _times;
  final RecapTextImage _tag;
  late final List<String> _lines;
  late final double _lineHeight, _width;

  static const double _narrow = 130;

  static const double _pad = 16;

  /// Opening and closing.
  static const double _quick = 0.15;

  /// Where the tail points from, inside the box.
  static const double _tailX = 49;

  /// A soft tick on every second letter typed between [previous] and [time].
  void sound(double previous, double time, double leaveAt, RecapKeys keys) {
    final talk = cue.beat.talk!;
    final from = cue.at + RecapTimings.dialogOpen;
    final end = min(cue.until, leaveAt);
    var letters = 0;
    for (var i = 0; i < talk.length; i++) {
      if (talk[i] == ' ') continue;
      if (++letters % 2 != 0) continue;
      final at = from + _times[i];
      if (previous < at && time >= at && at < end) {
        keys.typed();
        return;
      }
    }
  }

  /// [foot] is where the box ends and [head] how far across he is, if he is
  /// not standing in his usual place.
  void paint(Canvas canvas, double time, double height, double leaveAt,
      {double? foot, double? head}) {
    if (time < cue.at || cue.at >= leaveAt) return;
    final open =
        Curves.easeOutCubic.transform(recapSpan(time, cue.at, cue.at + _quick));
    final since = time - min(cue.until, leaveAt);
    final shown =
        open * (1 - Curves.easeIn.transform(recapSpan(since, 0, _quick)));
    if (shown <= 0) return;
    final theme = stage.world.theme;

    final said = time - cue.at - RecapTimings.dialogOpen;
    final box = Size(_width, _pad * 2 + _lines.length * _lineHeight);
    // The foot stays put.
    final base = foot ?? RecapStage.headTop(height) - RecapDimens.dialogGap;

    // The box stays on screen and its tail finds him.
    final left = head == null
        ? RecapDimens.dialogLeft
        : (head - box.width / 2)
            .clamp(8.0, RecapDimens.designWidth - 8 - box.width);
    final tail = head == null
        ? _tailX
        : (head - left).clamp(_tailX, box.width - 26);
    final slide = tail - _tailX;

    canvas.save();
    canvas.translate(left, base - box.height);
    canvas.translate(tail, box.height + 12);
    canvas.scale(0.85 + 0.15 * shown);
    canvas.translate(-tail, -(box.height + 12));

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
    part('tail_lip', Rect.fromLTWH(39 + slide, bottom + 3, 21, 12), theme.lip);
    part('tail_border', Rect.fromLTWH(39 + slide, bottom - 6, 21, 15), theme.ink);
    part('tail_panel', Rect.fromLTWH(42 + slide, bottom - 6, 15, 12), theme.dialog);

    final typed = said >= _times.last + RecapTimings.talkLetter;
    canvas.save();
    canvas.clipRect(Offset.zero & box);
    var start = 0;
    var cursor = const Offset(_pad, _pad);
    for (var i = 0; i < _lines.length; i++) {
      final line = _lines[i];
      var count = 0;
      while (count < line.length && said >= _times[start + count]) {
        count++;
      }
      if (count > 0) {
        final painter = TextPainter(
            text: TextSpan(
                text: line.substring(0, count),
                style: _style.copyWith(
                    color: theme.ink.withValues(alpha: shown))),
            textDirection: TextDirection.ltr)
          ..layout();
        painter.paint(canvas, Offset(_pad, _pad + i * _lineHeight));
        cursor = Offset(_pad + painter.width + 1, _pad + i * _lineHeight);
        painter.dispose();
      }
      start += line.length + 1;
    }
    if (!typed && stage.world.clock % 0.8 < 0.5) {
      canvas.drawRect(
          Rect.fromLTWH(cursor.dx, cursor.dy + 3, 2, _lineHeight - 6),
          Paint()..color = theme.ink.withValues(alpha: shown));
    }
    canvas.restore();

    if (waits && typed && stage.world.clock % 0.9 < 0.6) {
      part('next_arrow', Rect.fromLTWH(box.width - 30, bottom - 16, 15, 9),
          theme.ink);
    }

    canvas.drawRect(Rect.fromLTWH(15, -12, _tag.width + 18, 27),
        Paint()..color = theme.ink.withValues(alpha: shown));
    _tag.paint(canvas, Offset(24, 1.5 - _tag.height / 2), theme.dialog, shown);
    canvas.restore();
  }

  void dispose() => _tag.dispose();
}
