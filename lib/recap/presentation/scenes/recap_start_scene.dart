import 'dart:math';

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/constants/recap_strings.dart';
import 'package:koshiqa/recap/constants/recap_text_styles.dart';
import 'package:koshiqa/recap/constants/recap_timings.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/art/recap_stage.dart';
import 'package:koshiqa/recap/presentation/motion/recap_motion.dart';
import 'package:koshiqa/recap/presentation/motion/recap_text_image.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_journey.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_scene.dart';

/// Open sky. The title arrives, then Torty sets off walking while the sky turns
/// golden.
class RecapStartScene extends RecapScene {
  RecapStartScene(this.stage)
      : _presents = RecapSupportingLine(
            RecapTextImage(RecapStrings.presents, RecapTextStyles.presents)),
        _title = RecapLineReveal([
          RecapTextImage(RecapStrings.titleTop, RecapTextStyles.title),
          RecapTextImage(RecapStrings.titleBottom, RecapTextStyles.title),
        ], pitch: 106),
        _label = RecapTextImage(RecapStrings.start, RecapTextStyles.button);

  final RecapStage stage;
  final RecapSupportingLine _presents;
  final RecapLineReveal _title;
  final RecapTextImage _label;
  final Paint _button = Paint();

  /// Height of the title and button together, at full size.
  static const double _blockHeight = 342;
  static const double _buttonOffset = 282;
  static const Size _buttonSize = Size(204, 60);

  @override
  RecapTimeline get timeline => const RecapTimeline(
        intro: RecapTimings.startIntro,
        hold: RecapTimings.startHold,
        outro: RecapTimings.startOutro,
      );

  @override
  String get semanticsLabel =>
      '${RecapStrings.presents}. ${RecapStrings.titleTop} '
      '${RecapStrings.titleBottom}';

  @override
  double golden(double time) => Curves.easeInOut.transform(recapSpan(
      time - timeline.leaveAt,
      RecapTimings.skyBlendAt,
      RecapTimings.skyBlendAt + RecapTimings.skyBlend));

  /// Lowest point the title block may reach, clear of Torty's head.
  double _floor(RecapFrame frame) =>
      RecapStage.tortyHeadTop(frame.height) - RecapDimens.headGap;

  double _scale(RecapFrame frame) =>
      min(1, (_floor(frame) - _top(frame)) / _blockHeight);

  /// Lost height comes out of the empty sky above the title first.
  double _top(RecapFrame frame) => max(
      frame.textTop, min(frame.height * 0.14, _floor(frame) - _blockHeight));

  @override
  Rect? buttonRect(RecapFrame frame) =>
      Offset((RecapDimens.designWidth - _buttonSize.width) / 2,
          _top(frame) + _buttonOffset * _scale(frame)) &
      _buttonSize;

  @override
  void paint(Canvas canvas, RecapFrame frame) {
    final t = frame.time;
    final out = t - timeline.leaveAt;
    final tau = out - RecapTimings.walkAt;
    final unit = RecapStage.tortyUnit(frame.height);
    final sky = max(golden(t), frame.carriedSky);

    stage.paint(canvas, frame.height,
        golden: sky,
        scroll: RecapJourney.scroll(tau, unit),
        drift: frame.worldTime);
    stage.torty(
        canvas, frame.height, _pose(frame, out, tau), RecapJourney.x(tau));

    final exitAt = timeline.leaveAt + RecapTimings.titleLeaveAt;
    final top = _top(frame);
    final scale = _scale(frame);
    canvas.save();
    canvas.translate(RecapDimens.designWidth / 2, top);
    canvas.scale(scale);
    canvas.translate(-RecapDimens.designWidth / 2, -top);
    const centre = RecapDimens.designWidth / 2;
    _presents.paint(canvas, t,
        centre: centre,
        top: top,
        enterAt: RecapTimings.presentsAt,
        exitAt: exitAt);
    _title.paint(canvas, t,
        centre: centre - 5,
        top: top + 3,
        enterAt: RecapTimings.titleAt,
        exitAt: exitAt,
        hold: recapSpan(t, timeline.intro, timeline.leaveAt),
        skew: -0.18);
    canvas.restore();
    _paintButton(canvas, frame, out);
  }

  RecapPose _pose(RecapFrame frame, double out, double tau) {
    if (tau > 0) return RecapJourney.frame(tau);
    if (out > RecapTimings.turnToSide) {
      return recapTurn(
              out, RecapTimings.turnToSide, const [RecapPose.frontQuarter]) ??
          RecapPose.side;
    }
    return recapCalm(frame.worldTime);
  }

  void _paintButton(Canvas canvas, RecapFrame frame, double out) {
    final appear = recapSpan(frame.time, RecapTimings.buttonAt,
        RecapTimings.buttonAt + RecapTimings.buttonFade);
    final leave =
        recapExit(frame.time, timeline.leaveAt + RecapTimings.titleLeaveAt, 2);
    final alpha = appear * (1 - leave);
    if (alpha <= 0) return;
    final rect = buttonRect(frame)!;
    // Also shown pressed as it presses itself.
    final down = buttonDown || (out > 0 && out < 0.18);

    canvas.save();
    canvas.translate(rect.left, rect.top - leave * 40 + (down ? 2 : 0));
    _button.color = RecapColors.button.withValues(alpha: alpha);
    canvas.drawRect(const Rect.fromLTWH(4, 0, 196, 4), _button);
    canvas.drawRect(const Rect.fromLTWH(0, 4, 204, 48), _button);
    canvas.drawRect(const Rect.fromLTWH(4, 52, 196, 4), _button);
    if (!down) {
      _button.color = RecapColors.buttonEdge.withValues(alpha: alpha);
      canvas.drawRect(const Rect.fromLTWH(0, 52, 4, 4), _button);
      canvas.drawRect(const Rect.fromLTWH(200, 52, 4, 4), _button);
      canvas.drawRect(const Rect.fromLTWH(4, 56, 196, 4), _button);
    }
    _label.paint(canvas,
        Offset((rect.width - _label.width) / 2, (56 - _label.height) / 2),
        opacity: alpha);
    canvas.restore();
  }

  @override
  void dispose() {
    _presents.dispose();
    _title.dispose();
    _label.dispose();
  }
}
