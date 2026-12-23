import 'dart:math';

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/constants/recap_text_styles.dart';
import 'package:koshiqa/recap/constants/recap_timings.dart';
import 'package:koshiqa/recap/presentation/art/recap_stage.dart';
import 'package:koshiqa/recap/presentation/motion/recap_odometer.dart';
import 'package:koshiqa/recap/presentation/motion/recap_text_image.dart';
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_script.dart';

/// Lays a block out centred between the top bar and Torty's head, shrinking
/// its headers if it would not fit.
class RecapBlockView {
  RecapBlockView(this.block, this.stage, double textScale) {
    for (final line in block.lines) {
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
            line.kind == RecapLineKind.large
                ? RecapTextStyles.bodyLarge
                : RecapTextStyles.bodySmall,
            maxWidth: RecapDimens.textWidth,
            textScale: textScale,
          ));
      }
    }
  }

  final RecapBlock block;
  final RecapStage stage;
  final List<Object> _items = [];

  double _heightOf(Object item) => switch (item) {
        RecapOdometer header => header.height * RecapDimens.headerBody,
        RecapWords words => words.height,
        _ => RecapDimens.button.height,
      };

  void paint(Canvas canvas, double time, double height,
      {double? leaving, double? pressAt}) {
    // Text that already left stays gone while the screen is being left.
    final until = block.until;
    final since = until == null ? 0.0 : time - until;
    final exit = since > 0 ? since + (leaving ?? 0) : leaving;
    final leave = recapLeave(exit);
    if (leave >= 1) return;

    const top = RecapDimens.barBottom + RecapDimens.textGap;
    final room = RecapStage.headTop(height) - RecapDimens.textGap - top;
    var headers = 0.0, rest = RecapDimens.lineGap * (_items.length - 1);
    for (final item in _items) {
      if (item is RecapOdometer) {
        headers += _heightOf(item);
      } else {
        rest += _heightOf(item);
      }
    }
    final fit = headers == 0 ? 1.0 : min(1.0, max(0.4, (room - rest) / headers));
    var y = top + max(0, room - rest - headers * fit) / 2;

    const centre = RecapDimens.designWidth / 2;
    final theme = stage.world.theme;
    for (var i = 0; i < _items.length; i++) {
      final item = _items[i];
      final line = block.lines[i];
      final size = _heightOf(item) * (item is RecapOdometer ? fit : 1);
      switch (item) {
        case RecapWords words:
          words.paint(canvas, time,
              left: centre,
              top: y,
              at: line.at,
              color: theme.ink,
              exit: exit);
        case RecapOdometer header:
          _header(canvas, time, header, line, y, fit, leave, theme);
        case RecapTextImage label:
          _button(canvas, time, label, line, y, leave, theme,
              pressAt != null &&
                  time >= pressAt &&
                  time < pressAt + RecapTimings.pressDown);
      }
      y += size + RecapDimens.lineGap;
    }
  }

  /// Rises from behind a mask at its own baseline, growing into place, and
  /// leaves upward through the top of it.
  void _header(Canvas canvas, double time, RecapOdometer header,
      RecapLine line, double y, double fit, double leave, RecapTheme theme) {
    final enter = recapEnter(
        time, line.at, line.slide ? RecapTimings.slideIn : RecapTimings.headerEnter);
    if (time < line.at) return;
    final body = header.height * RecapDimens.headerBody;
    final travel = body + 20;
    const centre = RecapDimens.designWidth / 2;
    double? value;
    final count = line.count;
    if (count != null) {
      final target = double.parse(line.text.replaceAll(',', ''));
      value = 1 +
          (target - 1) *
              Curves.easeOutCubic
                  .transform(recapSpan(time, count.$1, count.$2));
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
    header.paint(canvas,
        centre: centre + shift.dx,
        top: shift.dy - leave * travel - header.height * RecapDimens.headerLead,
        theme: theme,
        value: value,
        opacity: 1 - leave);
    canvas.restore();
  }

  void _button(
      Canvas canvas,
      double time,
      RecapTextImage label,
      RecapLine line,
      double y,
      double leave,
      RecapTheme theme,
      bool down) {
    final enter = recapEnter(time, line.at);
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

    part('button_lip', Rect.fromLTWH(left, top + 48, width, 12), theme.lip);
    final sink = down ? 4.0 : 0.0;
    part('button_ink', Rect.fromLTWH(left, top + sink, width, 56), theme.ink);
    label.paint(
        canvas,
        Offset(left + (width - label.width) / 2,
            top + sink + 27 - label.height / 2),
        theme.label,
        alpha);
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
