import 'dart:math';

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/constants/recap_timings.dart';
import 'package:koshiqa/recap/constants/recap_type.dart';
import 'package:koshiqa/recap/presentation/motion/recap_headline.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/art/recap_stage.dart';
import 'package:koshiqa/recap/presentation/motion/recap_text_image.dart';
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_script.dart';

/// The one stat text block: Subheading, Display (the number or the big
/// phrase) and Body, centred, in the chapter's type.
class RecapStatView {
  RecapStatView(this.cue, this.stage, double textScale, {required int chapter})
      : stat = cue.beat.stat!,
        type = RecapType.of(chapter) {
    RecapWords words(String text, TextStyle style, int lines) => RecapWords(
        text, style,
        maxWidth: RecapType.wide, textScale: textScale, maxLines: lines);
    RecapWords? sub(String? text) =>
        text == null
            ? null
            : words(type.upper ? text.toUpperCase() : text, type.sub, 2);
    RecapWords? body(String? text) =>
        text == null ? null : words(text, type.body, 3);
    _lead = sub(stat.lead)!;
    _laterLead = sub(stat.laterLead);
    final hero = stat.number ?? stat.big;
    if (hero != null) {
      _hero = RecapHeadline(type, hero, suffix: stat.suffix);
    }
    if (stat.bigLater case final text?) {
      _later = RecapHeadline(type, text);
    }
    _closing = body(stat.closing);
    _laterClosing = body(stat.laterClosing);
    _after = body(stat.after);
    _labels = [
      for (final place in stat.medals) RecapTextImage(place, type.body),
    ];
  }

  final RecapCue cue;
  final RecapStat stat;
  final RecapStage stage;
  final RecapType type;
  late final RecapWords _lead;
  RecapWords? _laterLead, _closing, _laterClosing, _after;
  RecapHeadline? _hero, _later;
  late final List<RecapTextImage> _labels;

  void paint(Canvas canvas, double time, double height, double leaveAt,
      {Color? ink}) {
    if (time < cue.at || cue.at >= leaveAt) return;
    final since = time - min(cue.until, leaveAt);
    final leave = Curves.easeIn.transform(recapSpan(
        since, 0, stat.lifts ? RecapTimings.liftAway : 0.28));
    if (leave >= 1) return;
    final t = time - cue.at;
    final theme = stage.world.theme;
    final rise = -leave * (stat.lifts ? 40 : 12);
    final swap = stat.swapAt;
    final swapped = swap != null && t >= swap;

    // Read against the sky it is on, or the one the caller says it is on.
    final hint = ink ?? stat.ink;
    final colour = hint == null
        ? type.on(theme.sky[1])
        : (hint.computeLuminance() > 0.4 ? RecapType.light : type.dark);
    final heroColour = type.move == RecapMove.letters &&
            colour.computeLuminance() > 0.4
        ? RecapType.accent
        : colour;

    // Subheading, then Display, then Body, never sooner than their moments.
    final leadAt = stat.leadAt;
    final heroAt = max(stat.numberAt, leadAt + 0.15);
    final closingAt = max(stat.closingAt, heroAt + 0.25);

    void line(RecapWords? words, double at, double top, [double alpha = 1]) {
      if (words == null || t < at) return;
      final opacity = alpha * (1 - leave);
      if (type.move == RecapMove.letters) {
        // The Subheading fades in; the Body also rises 12.
        final body = words != _lead && words != _laterLead;
        final p = recapSpan(t - at, 0, 0.6);
        words.paint(canvas, t - at,
            left: RecapDimens.designWidth / 2,
            top: top +
                (body && !RecapType.calm
                    ? (1 - Curves.easeOutExpo.transform(p)) * 12
                    : 0),
            at: 0,
            color: colour,
            opacity: opacity,
            whole: true);
        return;
      }
      recapReveal(canvas, words, t - at,
          top: top, colour: colour, opacity: opacity);
    }

    /// The first words give way to the later ones at the swap.
    void either(RecapWords? first, RecapWords? later, double at, double top) {
      if (swapped && later != null) {
        line(later, swap, top);
      } else {
        line(first, at, top,
            later == null || swap == null
                ? 1
                : 1 - recapSpan(t, swap - 0.2, swap));
      }
    }

    var y = RecapType.top + rise;
    either(_lead, _laterLead, leadAt, y);
    y += _lead.height + type.gap;

    final hero = swapped && _later != null ? _later : _hero;
    if (hero != null) {
      final target = double.tryParse((stat.number ?? '').replaceAll(',', ''));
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
        value = from + (target - from) * climbed;
      } else if (stat.countFor case final length? when target != null) {
        value = target *
            Curves.easeOutCubic
                .transform(recapSpan(t, heroAt, heroAt + length));
      }
      final at = identical(hero, _later) ? swap! : heroAt;
      hero.paint(canvas, t - at,
          top: y,
          colour: heroColour,
          value: value,
          opacity: 1 - leave);
      y += hero.height + type.gap;
    }

    if (stat.medals.isNotEmpty) {
      _paintMedals(canvas, t, y, leave, colour);
      y += _medalTall + 8 + 22 + type.gap;
    }
    final closing = _closing;
    if (closing != null) {
      either(closing, _laterClosing, closingAt, y);
      line(_after, stat.afterAt, y + closing.height + 6);
    }
  }

  static const double _medalWide = 72;
  static const double _medalTall = _medalWide * 54 / 40;

  /// The medals, swinging in from their ribbons as a centred pair.
  void _paintMedals(Canvas canvas, double t, double top, double leave,
      Color colour) {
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
          Offset(x - label.width / 2, top + _medalTall + 8), colour, alpha);
    }
  }

  void dispose() {
    for (final words in [
      _lead,
      _laterLead,
      _closing,
      _laterClosing,
      _after
    ]) {
      words?.dispose();
    }
    _hero?.dispose();
    _later?.dispose();
    for (final label in _labels) {
      label.dispose();
    }
  }
}
