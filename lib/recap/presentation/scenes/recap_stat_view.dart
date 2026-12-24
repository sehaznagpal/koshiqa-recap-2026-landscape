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
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_script.dart';

/// The one stat text block: top line, number and closing line, all centred,
/// with a clear gap above and below what is seen of the number.
class RecapStatView {
  RecapStatView(this.cue, this.stage, double textScale)
      : stat = cue.beat.stat! {
    RecapWords words(String text, TextStyle style) => RecapWords(text, style,
        maxWidth: _width, textScale: textScale, maxLines: 2);
    _lead = words(stat.lead, RecapTextStyles.statTop);
    final number = stat.number;
    if (number != null) {
      _number = RecapOdometer(number, RecapTextStyles.statNumber,
          maxWidth: 270, depth: _depth, skew: _skew);
    }
    if (stat.closing case final text?) {
      _closing = words(text, RecapTextStyles.statClosing);
    }
    if (stat.after case final text?) {
      _after = words(text, RecapTextStyles.statClosing);
    }
  }

  final RecapCue cue;
  final RecapStat stat;
  final RecapStage stage;
  late final RecapWords _lead;
  RecapWords? _closing, _after;
  RecapOdometer? _number;

  static const double _width = 310;
  static const double _gap = 16;
  static const double _skew = -0.178;
  static const List<Offset> _depth = [
    Offset(2, 8),
    Offset(2, 6),
    Offset(0, 4),
    Offset(0, 2),
  ];

  void paint(Canvas canvas, double time, double height, double leaveAt) {
    if (time < cue.at || cue.at >= leaveAt) return;
    final since = time - min(cue.until, leaveAt);
    final leave = Curves.easeIn.transform(recapSpan(
        since, 0, stat.lifts ? RecapTimings.liftAway : RecapTimings.textLeave));
    if (leave >= 1) return;
    final t = time - cue.at;
    final theme = stage.world.theme;
    const centre = RecapDimens.designWidth / 2;
    final rise = stat.lifts ? -leave * 40 : 0.0;
    final middle = height * stat.centre + rise;

    void line(RecapWords? words, double at, double top) => words?.paint(
        canvas, t,
        left: centre,
        top: top,
        at: at,
        color: theme.ink,
        opacity: 1 - leave);

    final number = _number;
    if (number == null) {
      line(_lead, stat.leadAt, middle - _lead.height / 2);
      return;
    }
    // What is seen of the number, its depth included.
    final inkTop = RecapInk.digit.$1 * number.height;
    final inkFoot = (number.formatted.contains(',')
                ? max(RecapInk.digit.$2, RecapInk.comma.$2)
                : RecapInk.digit.$2) *
            number.height +
        _depth.first.dy;
    final seen = inkFoot - inkTop;
    final above = middle - seen / 2, below = middle + seen / 2;

    line(_lead, stat.leadAt, above - _gap - _lead.height);
    final enter = recapEnter(t, stat.numberAt, RecapTimings.headerEnter);
    if (enter > 0) {
      final target = double.tryParse(number.formatted.replaceAll(',', ''));
      number.paint(canvas,
          // The slant leans the letters to the right of where they are set.
          centre: centre + _skew * number.height * 0.5,
          top: above - inkTop + (1 - enter) * 24,
          theme: RecapTheme(
            sky: theme.sky,
            ink: theme.ink,
            lip: theme.lip,
            label: theme.label,
            dialog: theme.dialog,
            header: theme.ink,
            headerDepth: theme.lip,
            headerShine: theme.ink,
          ),
          value: stat.count && target != null
              ? (target *
                      Curves.easeOutCubic.transform(recapSpan(t, stat.numberAt,
                          stat.numberAt + RecapTimings.statCount)))
                  .floorToDouble()
              : null,
          opacity: enter * (1 - leave));
    }
    line(_closing, stat.closingAt, below + _gap);
    line(_after, stat.afterAt, below + _gap + (_closing?.height ?? 0) + 8);
  }

  void dispose() {
    _lead.dispose();
    _closing?.dispose();
    _after?.dispose();
    _number?.dispose();
  }
}
