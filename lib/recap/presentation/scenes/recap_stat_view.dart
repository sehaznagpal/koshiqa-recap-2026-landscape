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

/// The one stat text block: top line, number (or a big statement in its
/// place) and closing line, all centred, with a clear gap above and below.
class RecapStatView {
  RecapStatView(this.cue, this.stage, double textScale)
      : stat = cue.beat.stat! {
    RecapWords words(String text, TextStyle style) => RecapWords(text, style,
        maxWidth: _width, textScale: textScale, maxLines: 2);
    _lead = words(stat.lead, RecapTextStyles.statTop);
    if (stat.laterLead case final text?) {
      _laterLead = words(text, RecapTextStyles.statTop);
    }
    if (stat.big case final text?) {
      _big = words(text, RecapTextStyles.statement);
    }
    if (stat.bigLater case final text?) {
      _bigLater = words(text, RecapTextStyles.statement);
    }
    final number = stat.number;
    if (number != null) {
      _number = RecapOdometer(number, RecapTextStyles.statNumber,
          maxWidth: 270, suffix: stat.suffix, depth: _depth, skew: _skew);
    }
    if (stat.closing case final text?) {
      _closing = words(text, RecapTextStyles.statClosing);
    }
    if (stat.laterClosing case final text?) {
      _laterClosing = words(text, RecapTextStyles.statClosing);
    }
    if (stat.after case final text?) {
      _after = words(text, RecapTextStyles.statClosing);
    }
  }

  final RecapCue cue;
  final RecapStat stat;
  final RecapStage stage;
  late final RecapWords _lead;
  RecapWords? _laterLead, _big, _bigLater, _closing, _laterClosing, _after;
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
    final swap = stat.swapAt;
    final swapped = swap != null && t >= swap;

    void line(RecapWords? words, double at, double top, [double alpha = 1]) =>
        words?.paint(canvas, t,
            left: centre,
            top: top,
            at: at,
            color: theme.ink,
            opacity: alpha * (1 - leave));

    /// The first words give way to the later ones at the swap.
    void either(
        RecapWords? first, RecapWords? later, double at, double Function(RecapWords) top) {
      if (swapped && later != null) {
        line(later, swap, top(later));
      } else if (first != null) {
        final fading = later == null || swap == null
            ? 1.0
            : 1 - recapSpan(t, swap - 0.2, swap);
        line(first, at, top(first), fading);
      }
    }

    final number = _number;
    // What is seen of the number, its depth included.
    var inkTop = 0.0, seen = stat.slot;
    if (number != null) {
      inkTop = RecapInk.digit.$1 * number.height;
      final foot = (number.formatted.contains(',')
                  ? max(RecapInk.digit.$2, RecapInk.comma.$2)
                  : RecapInk.digit.$2) *
              number.height +
          _depth.first.dy;
      seen = foot - inkTop;
    } else if (_big == null && stat.closing == null) {
      line(_lead, stat.leadAt, middle - _lead.height / 2);
      return;
    }
    final above = middle - seen / 2, below = middle + seen / 2;

    either(_lead, _laterLead, stat.leadAt, (w) => above - _gap - w.height);
    either(_big, _bigLater, stat.numberAt, (w) => middle - w.height / 2);

    final enter = recapEnter(t, stat.numberAt, RecapTimings.headerEnter);
    if (number != null && enter > 0) {
      final target = double.tryParse(number.formatted.replaceAll(',', ''));
      double? value;
      if (stat.from case final from? when target != null && swap != null) {
        final climbed = Curves.easeInOut.transform(
            recapSpan(t, swap, swap + RecapTimings.statCount));
        value = (from + (target - from) * climbed).floorToDouble();
      } else if (stat.count && target != null) {
        value = (target *
                Curves.easeOutCubic.transform(recapSpan(t, stat.numberAt,
                    stat.numberAt + RecapTimings.statCount)))
            .floorToDouble();
      }
      // The slant leans the letters right of where they are set, the depth a
      // little further: take both back so what is seen sits in the middle.
      final mid = (RecapInk.digit.$1 + RecapInk.digit.$2) / 2;
      final lean = -_skew * (1 - mid) * number.height + _depth.first.dx / 2;
      number.paint(canvas,
          centre: centre - lean,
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
          value: value,
          opacity: enter * (1 - leave));
    }
    either(_closing, _laterClosing, stat.closingAt, (_) => below + _gap);
    line(_after, stat.afterAt, below + _gap + (_closing?.height ?? 0) + 8);
  }

  void dispose() {
    for (final words in [
      _lead,
      _laterLead,
      _big,
      _bigLater,
      _closing,
      _laterClosing,
      _after
    ]) {
      words?.dispose();
    }
    _number?.dispose();
  }
}
