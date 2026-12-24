import 'dart:math';

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/constants/recap_text_styles.dart';
import 'package:koshiqa/recap/constants/recap_timings.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/art/recap_stage.dart';
import 'package:koshiqa/recap/presentation/motion/recap_ink.dart';
import 'package:koshiqa/recap/presentation/motion/recap_odometer.dart';
import 'package:koshiqa/recap/presentation/motion/recap_text_image.dart';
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
      // One size for every number, however many digits.
      _number = RecapOdometer(number,
          RecapTextStyles.statNumber.copyWith(fontSize: RecapInk.numberSize),
          maxWidth: double.infinity,
          suffix: stat.suffix,
          depth: _depth,
          skew: _skew);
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
    _labels = [
      for (final place in stat.medals)
        RecapTextImage(place, RecapTextStyles.card(13, FontWeight.w500)),
    ];
  }

  final RecapCue cue;
  final RecapStat stat;
  final RecapStage stage;
  late final RecapWords _lead;
  RecapWords? _laterLead, _big, _bigLater, _closing, _laterClosing, _after;
  RecapOdometer? _number;
  late final List<RecapTextImage> _labels;

  static const double _width = 310;
  static const double _gap = 14;

  /// Where the digits of every stat begin, and how tall they stand.
  static double get digits =>
      (RecapInk.digit.$2 - RecapInk.digit.$1) * RecapInk.numberHeight;
  static const double _skew = -0.178;
  static const List<Offset> _depth = [
    Offset(2, 8),
    Offset(2, 6),
    Offset(0, 4),
    Offset(0, 2),
  ];

  /// Where every top line's capitals begin.
  static const double _topAt = 80;

  void paint(Canvas canvas, double time, double height, double leaveAt,
      {Color? ink}) {
    if (time < cue.at || cue.at >= leaveAt) return;
    final since = time - min(cue.until, leaveAt);
    final leave = Curves.easeIn.transform(recapSpan(
        since, 0, stat.lifts ? RecapTimings.liftAway : RecapTimings.textLeave));
    if (leave >= 1) return;
    final t = time - cue.at;
    final theme = stage.world.theme;
    const centre = RecapDimens.designWidth / 2;
    final rise = stat.lifts ? -leave * 40 : 0.0;
    final swap = stat.swapAt;
    final swapped = swap != null && t >= swap;

    void line(RecapWords? words, double at, double top) => words?.paint(
        canvas, t,
        left: centre,
        top: top,
        at: at,
        color: ink ?? stat.ink ?? theme.ink,
        opacity: 1 - leave);

    /// The first words give way to the later ones at the swap.
    void either(RecapWords? first, RecapWords? later, double at, double top) {
      if (swapped && later != null) {
        line(later, swap, top);
      } else if (first != null) {
        final fading = later == null || swap == null
            ? 1.0
            : 1 - recapSpan(t, swap - 0.2, swap);
        first.paint(canvas, t,
            left: centre,
            top: top,
            at: at,
            color: ink ?? stat.ink ?? theme.ink,
            opacity: fading * (1 - leave));
      }
    }

    // Every gap is between what is seen, not between line boxes.
    final leadTop = _topAt + rise - RecapInk.top.$1 * _lead.lineHeight;
    either(_lead, _laterLead, stat.leadAt, leadTop);
    final heroTop = leadTop +
        _lead.height -
        _lead.lineHeight * (1 - RecapInk.top.$2) +
        RecapInk.drop(_lead.lastLine, RecapTextStyles.statTop.fontSize!) +
        _gap;

    var below = heroTop;
    final big = _big, number = _number;
    if (number != null) {
      below = heroTop + digits;
    } else if (big != null) {
      final top = heroTop - RecapInk.statement.$1 * big.lineHeight;
      either(big, _bigLater, stat.numberAt, top);
      below = top +
          big.height -
          big.lineHeight * (1 - RecapInk.statement.$2) +
          RecapInk.drop(
              big.lastLine, RecapTextStyles.statement.fontSize!);
    }

    final enter = recapEnter(t, stat.numberAt, RecapTimings.headerEnter);
    if (number != null && enter > 0) {
      final target = double.tryParse(number.formatted.replaceAll(',', ''));
      double? value;
      if (stat.ticks.isNotEmpty && target != null) {
        final from = stat.from ?? 0;
        final passed = stat.ticks.where((at) => t >= at).length;
        value = (from + (target - from) * passed / stat.ticks.length)
            .floorToDouble();
      } else if (stat.from case final from?
          when target != null && swap != null) {
        final climbed = Curves.easeInOut.transform(
            recapSpan(t, swap, swap + RecapTimings.statCount));
        value = (from + (target - from) * climbed).floorToDouble();
      } else if (stat.count && target != null) {
        // Counted in its last decimal place.
        final dot = number.formatted.indexOf('.');
        final scale =
            dot < 0 ? 1 : pow(10, number.formatted.length - dot - 1);
        value = (target *
                    scale *
                    Curves.easeOutCubic.transform(recapSpan(t, stat.numberAt,
                        stat.numberAt +
                            (stat.countFor ?? RecapTimings.statCount))))
                .floorToDouble() /
            scale;
      }
      // The slant leans the letters right of where they are set.
      final mid = (RecapInk.digit.$1 + RecapInk.digit.$2) / 2;
      final lean = -_skew * (1 - mid) * number.height;
      number.paint(canvas,
          centre: centre - lean,
          top: heroTop -
              RecapInk.digit.$1 * number.height +
              (1 - enter) * 24,
          theme: RecapTheme(
            sky: theme.sky,
            ink: theme.ink,
            lip: theme.lip,
            label: theme.label,
            dialog: theme.dialog,
            header: ink ?? stat.hero ?? theme.ink,
            headerDepth:
                stat.hero == null ? theme.lip : const Color(0xFF7A4D0C),
            headerShine: ink ?? stat.hero ?? theme.ink,
          ),
          value: value,
          opacity: enter * (1 - leave));
    }

    if (stat.medals.isNotEmpty) {
      _paintMedals(canvas, t, below + _gap, leave, theme);
      below += _gap + _medalTall + 8 + 17;
    }
    final closing = _closing;
    if (closing != null) {
      final top = below + _gap - RecapInk.closing.$1 * closing.lineHeight;
      either(closing, _laterClosing, stat.closingAt, top);
      line(_after, stat.afterAt, top + closing.height + 6);
    }
  }

  static const double _medalWide = 72;
  static const double _medalTall = _medalWide * 54 / 40;

  /// The medals, swinging in from their ribbons as a centred pair.
  void _paintMedals(Canvas canvas, double t, double top, double leave,
      RecapTheme theme) {
    const apart = 128.0;
    for (var i = 0; i < stat.medals.length; i++) {
      final s = t - stat.medalsAt - i * 0.35;
      if (s < 0) continue;
      final x = RecapDimens.designWidth / 2 +
          (i - (stat.medals.length - 1) / 2) * apart;
      final alpha = recapSpan(s, 0, 0.25) * (1 - leave);
      canvas.save();
      canvas.translate(x, top);
      canvas.rotate((i.isEven ? 1 : -1) * 0.9 * exp(-s * 2.2) * cos(s * 7));
      stage.image(
          canvas,
          stage.art.items[RecapItem.medal]!,
          const Rect.fromLTWH(-_medalWide / 2, 0, _medalWide, _medalTall),
          alpha);
      canvas.restore();
      final label = _labels[i];
      label.paint(canvas,
          Offset(x - label.width / 2, top + _medalTall + 8), theme.ink, alpha);
    }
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
    for (final label in _labels) {
      label.dispose();
    }
  }
}
