import 'dart:math';

import 'package:flutter/painting.dart';
import 'package:intl/intl.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/constants/recap_strings.dart';
import 'package:koshiqa/recap/constants/recap_text_styles.dart';
import 'package:koshiqa/recap/constants/recap_timings.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/art/recap_stage.dart';
import 'package:koshiqa/recap/presentation/motion/recap_motion.dart';
import 'package:koshiqa/recap/presentation/motion/recap_odometer.dart';
import 'package:koshiqa/recap/presentation/motion/recap_text_image.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_journey.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_scene.dart';

/// Golden hour. Torty keeps walking while the count rolls up, then stops.
class RecapTotalStepsScene extends RecapScene {
  RecapTotalStepsScene(this.stage, this.total)
      : _number = RecapOdometer(
            NumberFormat.decimalPattern('en_IN').format(total),
            RecapTextStyles.number,
            maxWidth: _textWidth);

  final RecapStage stage;
  final int total;
  final RecapOdometer _number;
  RecapLineReveal? _lead;
  RecapSupportingLine? _unit, _aside;
  double _textScale = 0;

  static const double _textWidth =
      RecapDimens.designWidth - RecapDimens.pagePadding * 2;

  @override
  RecapTimeline get timeline => const RecapTimeline(
        intro: RecapTimings.stepsIntro,
        hold: RecapTimings.stepsHold,
      );

  @override
  String get semanticsLabel => '${RecapStrings.stepsLead.join(' ')} $total '
      '${RecapStrings.stepsUnit} ${RecapStrings.stepsAside}';

  @override
  double golden(double time) => 1;

  void _prepare(double textScale) {
    if (_textScale == textScale) return;
    _textScale = textScale;
    _disposeText();
    // Large text settings grow the headline only as far as it still fits.
    final style = RecapTextStyles.headline;
    var lines = [
      for (final line in RecapStrings.stepsLead)
        RecapTextImage(line, style, textScale: textScale),
    ];
    final widest = lines.map((l) => l.width).reduce(max);
    if (widest > _textWidth) {
      for (final line in lines) {
        line.dispose();
      }
      lines = [
        for (final line in RecapStrings.stepsLead)
          RecapTextImage(line, style,
              textScale: textScale * _textWidth / widest),
      ];
    }
    _lead = RecapLineReveal(lines);
    _unit = _support(RecapStrings.stepsUnit, textScale);
    _aside = _support(RecapStrings.stepsAside, textScale);
  }

  RecapSupportingLine _support(String text, double textScale) =>
      RecapSupportingLine(
          RecapTextImage(text, RecapTextStyles.support, textScale: textScale));

  @override
  void paint(Canvas canvas, RecapFrame frame) {
    _prepare(frame.textScale);
    final t = frame.time;
    final tau = RecapJourney.beforeSteps + t;
    final unit = RecapStage.tortyUnit(frame.height);

    stage.paint(canvas, frame.height,
        golden: 1,
        scroll: RecapJourney.scroll(tau, unit),
        drift: frame.worldTime);
    stage.torty(canvas, frame.height, _pose(frame, tau), RecapJourney.x(tau));

    const centre = RecapDimens.designWidth / 2;
    final bottom = RecapStage.tortyHeadTop(frame.height) - RecapDimens.headGap;
    _lead!.paint(canvas, t,
        centre: centre,
        top: max(frame.textTop, frame.height * 0.19),
        enterAt: RecapTimings.leadAt,
        exitAt: RecapTimings.leadLeaveAt);

    // Number and its two lines sit as one block in the middle of the sky.
    final lineHeight = _unit!.line.height;
    final block = _number.height + 14 + lineHeight * 2;
    final top = max(
        frame.textTop,
        min(bottom - block,
            (frame.textTop + bottom) / 2 - block / 2 - frame.height * 0.02));
    _number.paint(canvas, t,
        centre: centre, top: top, enterAt: RecapTimings.numberAt);
    _unit!.paint(canvas, t,
        centre: centre,
        top: top + _number.height + 14,
        enterAt: RecapTimings.supportAt);
    _aside!.paint(canvas, t,
        centre: centre,
        top: top + _number.height + 14 + lineHeight,
        enterAt: RecapTimings.supportAt + RecapTimings.supportGap);
  }

  RecapPose _pose(RecapFrame frame, double tau) {
    if (tau < RecapJourney.restAt) return RecapJourney.frame(tau);
    final sinceRest = tau - RecapJourney.restAt;
    if (sinceRest < RecapTimings.turnFrame) return RecapPose.side;
    final turning = recapTurn(
        sinceRest, RecapTimings.turnFrame, const [RecapPose.frontQuarter]);
    if (turning != null) return turning;
    // His one change of expression.
    if (frame.time >= RecapTimings.laughAt &&
        frame.time < RecapTimings.laughEnd) {
      return RecapPose.frontLaugh;
    }
    return recapCalm(frame.worldTime);
  }

  void _disposeText() {
    _lead?.dispose();
    _unit?.dispose();
    _aside?.dispose();
  }

  @override
  void dispose() {
    _number.dispose();
    _disposeText();
  }
}
