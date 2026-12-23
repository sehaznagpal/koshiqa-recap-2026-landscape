import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_timings.dart';
import 'package:koshiqa/recap/presentation/motion/recap_text_image.dart';

double recapSpan(double time, double start, double end) =>
    ((time - start) / (end - start)).clamp(0.0, 1.0);

/// The shared exit: text carries on upward and fades. 0 is still in place.
double recapExit(double time, double? exitAt, [int order = 0]) {
  if (exitAt == null) return 0;
  final start = exitAt + order * RecapTimings.leaveStagger;
  return RecapTimings.textExit
      .transform(recapSpan(time, start, start + RecapTimings.textLeave));
}

/// Lines that rise from behind a mask at their own baseline, one after another.
class RecapLineReveal {
  RecapLineReveal(this.lines, {this.pitch});

  final List<RecapTextImage> lines;

  /// Distance between line tops. Defaults to the line height.
  final double? pitch;

  double get height =>
      (pitch ?? lines.first.height) * (lines.length - 1) + lines.first.height;

  /// Draws the block centred on [centre] with its first line at [top].
  /// [hold] runs 0 to 1 across the still part and grows the text very slightly.
  void paint(
    Canvas canvas,
    double time, {
    required double centre,
    required double top,
    required double enterAt,
    double? exitAt,
    double hold = 0,
    double skew = 0,
  }) {
    canvas.save();
    final scale = 1 + RecapTimings.holdScale * hold;
    canvas.translate(centre, top + height / 2);
    canvas.scale(scale);
    canvas.translate(-centre, -(top + height / 2));
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      final start = enterAt + i * RecapTimings.lineStagger;
      final enter = RecapTimings.textEnter
          .transform(recapSpan(time, start, start + RecapTimings.lineEnter));
      final leave = recapExit(time, exitAt, i);
      final opacity = enter * (1 - leave);
      if (opacity <= 0) continue;
      final y = top + i * (pitch ?? line.height);
      final left = centre - line.width / 2;
      canvas.save();
      canvas.clipRect(Rect.fromLTWH(
          left - 24, y - 2, line.width + 48, line.size.height + 2));
      final shift = (1 - enter - leave) * line.size.height;
      if (skew != 0) {
        canvas.translate(left + line.width / 2, y + line.height + shift);
        canvas.skew(skew, 0);
        line.paint(canvas, Offset(-line.width / 2, -line.height),
            opacity: opacity);
      } else {
        line.paint(canvas, Offset(left, y + shift), opacity: opacity);
      }
      canvas.restore();
    }
    canvas.restore();
  }

  void dispose() {
    for (final line in lines) {
      line.dispose();
    }
  }
}

/// A short rise with a fade while a slight blur clears.
class RecapSupportingLine {
  RecapSupportingLine(this.line);

  final RecapTextImage line;

  static final List<ui.ImageFilter> _blurs = [
    for (var i = 1; i <= 12; i++)
      ui.ImageFilter.blur(
        sigmaX: RecapTimings.supportBlur * i / 12 / 2,
        sigmaY: RecapTimings.supportBlur * i / 12 / 2,
        tileMode: TileMode.decal,
      ),
  ];

  void paint(
    Canvas canvas,
    double time, {
    required double centre,
    required double top,
    required double enterAt,
    double? exitAt,
  }) {
    final enter = RecapTimings.textEnter.transform(
        recapSpan(time, enterAt, enterAt + RecapTimings.supportEnter));
    final leave = recapExit(time, exitAt);
    final blur = ((1 - enter) * 12).round();
    line.paint(
      canvas,
      Offset(
        centre - line.width / 2,
        top + (1 - enter) * RecapTimings.supportRise - leave * line.size.height,
      ),
      opacity: enter * (1 - leave),
      filter: blur == 0 ? null : _blurs[blur - 1],
    );
  }

  void dispose() => line.dispose();
}
