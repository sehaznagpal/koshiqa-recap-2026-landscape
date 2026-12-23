import 'dart:math';

import 'package:flutter/animation.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/constants/recap_timings.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';

/// Torty's one walk, from the start screen into the step count. [tau] is the
/// time since he set off, so both scenes read the same path.
abstract final class RecapJourney {
  /// Walking time already spent when scene 2 begins.
  static const double beforeSteps =
      RecapTimings.startOutro - RecapTimings.walkAt;

  static const double restAt = beforeSteps + RecapTimings.numberSettled;

  /// Ground covered, in art pixels.
  static double distance(double tau) {
    const speed = RecapTimings.walkSpeed;
    const rampIn = RecapTimings.walkEaseIn;
    const rampOut = RecapTimings.walkEaseOut;
    if (tau <= 0) return 0;
    final easing = min(tau / rampIn, 1.0);
    var covered = speed * rampIn * (pow(easing, 3) - pow(easing, 4) / 2);
    const brakeAt = restAt - rampOut;
    if (tau > rampIn) covered += speed * (min(tau, brakeAt) - rampIn);
    if (tau > brakeAt) {
      final y = min((tau - brakeAt) / rampOut, 1.0);
      covered += speed * rampOut * (y - pow(y, 3) + pow(y, 4) / 2);
    }
    return covered.toDouble();
  }

  /// Where he is on screen: he eases from right of centre to the left third.
  static double x(double tau) =>
      RecapDimens.tortyStartX +
      (RecapDimens.tortyWalkX - RecapDimens.tortyStartX) *
          Curves.easeInOut.transform((tau / beforeSteps).clamp(0.0, 1.0));

  /// Land travel that keeps his feet planted while he drifts across.
  static double scroll(double tau, double unit) =>
      distance(tau) * unit + RecapDimens.tortyStartX - x(tau);

  /// The frame whose planted foot matches the ground covered. A walk starts
  /// and ends with the feet together.
  static RecapPose frame(double tau) =>
      RecapPose.values[RecapPose.walk0.index + (2 + distance(tau) ~/ 3) % 8];
}

/// A turn of three quick frames or fewer, or null once it is over.
RecapPose? recapTurn(double time, double start, List<RecapPose> frames) {
  if (time < start) return null;
  final index = (time - start) ~/ RecapTimings.turnFrame;
  return index < frames.length ? frames[index] : null;
}

/// Facing front, calm, with an occasional blink.
RecapPose recapCalm(double worldTime) => worldTime % RecapTimings.blinkEvery >
        RecapTimings.blinkEvery - RecapTimings.blink
    ? RecapPose.frontBlink
    : RecapPose.front;
