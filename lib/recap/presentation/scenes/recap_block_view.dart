import 'dart:math';

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/constants/recap_text_styles.dart';
import 'package:koshiqa/recap/constants/recap_timings.dart';
import 'package:koshiqa/recap/presentation/art/recap_stage.dart';
import 'package:koshiqa/recap/presentation/motion/recap_ink.dart';
import 'package:koshiqa/recap/presentation/motion/recap_odometer.dart';
import 'package:koshiqa/recap/presentation/motion/recap_text_image.dart';
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_script.dart';

/// One block of text. A stat keeps its header at the same height on every
/// screen; the line above grows upward from it and the support downward.
class RecapBlockView {
  RecapBlockView(this.cue, this.stage, double textScale) {
    for (final line in cue.beat.lines) {
      switch (line.kind) {
        case RecapLineKind.header || RecapLineKind.title:
          _items.add(RecapOdometer(
            line.text,
            line.kind == RecapLineKind.title
                ? RecapTextStyles.title
                : RecapTextStyles.number,
            suffix: line.suffix,
            maxWidth: RecapDimens.textWidth - 10,
          ));
        case RecapLineKind.button:
          _items.add(RecapTextImage(line.text, RecapTextStyles.button));
        case RecapLineKind.large || RecapLineKind.small:
          _items.add(RecapWords(
            line.text,
            _title
                ? RecapTextStyles.presents
                : line.kind == RecapLineKind.large
                ? RecapTextStyles.bodyLarge
                : RecapTextStyles.bodySmall,
            maxWidth: RecapDimens.textWidth,
            textScale: textScale,
          ));
      }
    }
  }

  final RecapCue cue;
  final RecapStage stage;

  /// The opening lockup: it carries the button.
  late final bool _title =
      cue.beat.lines.any((line) => line.kind == RecapLineKind.button);

  /// 8 between what is seen of the two title lines, 12 above them and 32 below.
  (List<double>, double) _lockup(double height) {
    final title = _items[1] as RecapOdometer;
    final inkTop = RecapInk.digit.$1 * title.height;
    // The title's depth runs 12 below its face.
    final seen =
        (RecapInk.digit.$2 - RecapInk.digit.$1) * title.height + 12;
    final lead = _heightOf(_items[0]) * RecapInk.presentsFoot;
    final total = lead + 16 + seen * 2 + 8 + 32 + RecapDimens.button.height;
    final top = max(RecapDimens.skyTop + RecapDimens.textGap,
        (RecapStage.headTop(height) - total) / 2);
    final first = top + lead + 16;
    final second = first + seen + 8;
    // A header is drawn this far above the place it is given.
    final raised = RecapDimens.headerLead * title.height - inkTop;
    return (
      [top, first + raised, second + raised, second + seen + 32],
      1,
    );
  }
  final List<Object> _items = [];

  /// The middle of the button, once it has been drawn.
  Offset? pressed;

  double _heightOf(Object item) => switch (item) {
        RecapOdometer header => header.height * RecapDimens.headerBody,
        RecapWords words => words.height,
        _ => RecapDimens.button.height,
      };

  /// The top of each item, and how much the headers shrink.
  (List<double>, double) _layout(double height) {
    final lines = cue.beat.lines;
    final sizes = [for (final item in _items) _heightOf(item)];
    final header = lines.indexWhere((l) => l.kind == RecapLineKind.header);
    final tops = List<double>.filled(_items.length, 0);

    if (header >= 0) {
      final centre = height * RecapDimens.headerAt;
      tops[header] = centre - sizes[header] / 2;
      var y = tops[header] - RecapDimens.aboveGap;
      for (var i = header - 1; i >= 0; i--) {
        y -= sizes[i];
        tops[i] = y;
        y -= RecapDimens.lineGap;
      }
      y = tops[header] + sizes[header] + RecapDimens.belowGap;
      for (var i = header + 1; i < _items.length; i++) {
        tops[i] = y;
        y += sizes[i] + RecapDimens.lineGap;
      }
      return (tops, 1);
    }

    var headers = 0.0, rest = RecapDimens.lineGap * (_items.length - 1);
    for (var i = 0; i < _items.length; i++) {
      if (_items[i] is RecapOdometer) {
        headers += sizes[i];
      } else {
        rest += sizes[i];
      }
    }
    const top = RecapDimens.skyTop + RecapDimens.textGap;
    final room = RecapStage.headTop(height) - RecapDimens.textGap - top;
    final fit =
        headers == 0 ? 1.0 : min(1.0, max(0.4, (room - rest) / headers));
    final total = rest + headers * fit;
    // Words alone sit where a header would; the title fills the space.
    var y = headers == 0
        ? height * RecapDimens.headerAt - total / 2
        : top + max(0, room - total) / 2;
    for (var i = 0; i < _items.length; i++) {
      tops[i] = y;
      y += sizes[i] * (_items[i] is RecapOdometer ? fit : 1) +
          RecapDimens.lineGap;
    }
    return (tops, fit);
  }

  void paint(Canvas canvas, double time, double height,
      {required double leaveAt, double? pressAt}) {
    // Skipped before its turn: it never shows.
    if (time < cue.at || cue.at >= leaveAt) return;
    final end = min(cue.until, leaveAt);
    final exit = time > end ? time - end : null;
    final leave = recapLeave(exit);
    if (leave >= 1) return;

    final (tops, fit) = _title ? _lockup(height) : _layout(height);
    const centre = RecapDimens.designWidth / 2;
    final theme = stage.world.theme;
    for (var i = 0; i < _items.length; i++) {
      final line = cue.beat.lines[i];
      final at = cue.at + i * RecapTimings.lineStagger;
      final y = tops[i];
      switch (_items[i]) {
        case RecapWords words:
          canvas.save();
          if (_title) {
            // A synthetic slant about the line's own foot.
            canvas.translate(centre, y + words.height);
            canvas.skew(-0.18, 0);
            canvas.translate(-centre, -(y + words.height));
          }
          words.paint(canvas, time,
              left: centre,
              top: y,
              at: at,
              color: theme.ink,
              exit: exit);
          canvas.restore();
        case RecapOdometer header:
          _header(canvas, time, header, line, at, y, fit, leave, theme);
        case RecapTextImage label:
          _button(canvas, time, label, at, y, leave, theme,
              pressAt != null &&
                  time >= pressAt &&
                  time < pressAt + RecapTimings.pressDown);
      }
    }
  }

  /// Rises from behind a mask at its own baseline, growing into place, and
  /// leaves upward through the top of it.
  void _header(
      Canvas canvas,
      double time,
      RecapOdometer header,
      RecapLine line,
      double at,
      double y,
      double fit,
      double leave,
      RecapTheme theme) {
    if (time < at) return;
    final enter = recapEnter(time, at,
        line.slide ? RecapTimings.slideIn : RecapTimings.headerEnter);
    final body = header.height * RecapDimens.headerBody;
    final travel = body + 20;
    const centre = RecapDimens.designWidth / 2;
    double? value;
    if (line.count) {
      final target = double.parse(line.text.replaceAll(',', ''));
      value = 1 +
          (target - 1) *
              Curves.easeOutCubic.transform(
                  recapSpan(time, at, at + RecapTimings.countUp));
    }
    canvas.save();
    canvas.translate(centre, y + body * fit / 2);
    final grow = fit *
        (RecapTimings.headerFrom + (1 - RecapTimings.headerFrom) * enter);
    canvas.scale(grow);
    canvas.translate(-centre, -body / 2);
    if (!line.slide) {
      canvas.clipRect(
          Rect.fromLTRB(-20, -6, RecapDimens.designWidth + 20, body + 16));
    }
    final shift = line.slide
        ? Offset((1 - enter) * RecapDimens.designWidth, 0)
        : Offset(0, (1 - enter) * travel);
    final stat = line.kind == RecapLineKind.header;
    header.paint(canvas,
        centre: centre + shift.dx,
        top: shift.dy - leave * travel - header.height * RecapDimens.headerLead,
        theme: stat
            ? RecapTheme(
                sky: theme.sky,
                ink: theme.ink,
                lip: theme.lip,
                label: theme.label,
                dialog: theme.dialog,
                header: theme.ink,
                headerDepth: theme.lip,
                headerShine: theme.ink,
              )
            : RecapColors.openSky,
        value: value,
        opacity: 1 - leave);
    canvas.restore();
  }

  void _button(Canvas canvas, double time, RecapTextImage label, double at,
      double y, double leave, RecapTheme theme, bool down) {
    final enter = recapEnter(time, at);
    final alpha = enter * (1 - leave);
    if (alpha <= 0) return;
    final width = RecapDimens.button.width;
    final left = (RecapDimens.designWidth - width) / 2 -
        leave * RecapTimings.textDrift;
    final top = y + (1 - enter) * RecapTimings.wordRise;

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

    final tall = RecapDimens.button.height;
    pressed = Offset(left + width / 2, top + tall / 2);
    part('button_lip',
        Rect.fromLTWH(left, top + tall * 0.8, width, tall * 0.2), theme.lip);
    final sink = down ? 3.0 : 0.0;
    part('button_ink', Rect.fromLTWH(left, top + sink, width, tall * 0.93),
        theme.ink);
    const small = 0.75;
    canvas.save();
    canvas.translate(left + width / 2, top + sink + tall * 0.45);
    canvas.scale(small);
    label.paint(canvas, Offset(-label.width / 2, -label.height / 2),
        theme.label, alpha);
    canvas.restore();
  }

  void dispose() {
    for (final item in _items) {
      switch (item) {
        case RecapOdometer header:
          header.dispose();
        case RecapWords words:
          words.dispose();
        case RecapTextImage label:
          label.dispose();
      }
    }
  }
}
