import 'package:flutter/animation.dart';

/// Seconds and curves, named by role.
abstract final class RecapTimings {
  // Text motion, shared by every scene
  static const Curve textEnter = Cubic(0.16, 1, 0.3, 1);
  static const Curve textExit = Cubic(0.7, 0, 0.84, 0);
  static const double lineEnter = 0.8;
  static const double lineStagger = 0.09;
  static const double supportEnter = 0.6;
  static const double supportRise = 12;
  static const double supportBlur = 6;
  static const double textLeave = 0.45;
  static const double leaveStagger = 0.05;
  static const double holdScale = 0.015;

  static const Curve odometerCurve = Cubic(0.22, 1, 0.36, 1);
  static const double odometerFirst = 1.4;
  static const double odometerLast = 2.2;
  static const double odometerFade = 0.35;

  // Console keys
  static const double keyNavigate = 0.1;
  static const double keyRelease = 0.18;
  static const double skyReturn = 0.6;
  static const double autoVolume = 0.5;

  // Torty
  static const double turnFrame = 0.12;
  static const double blinkEvery = 3.4;
  static const double blink = 0.12;

  /// Art pixels of ground per second: one 24 pixel walk cycle a second.
  static const double walkSpeed = 24;
  static const double walkEaseIn = 1.2;
  static const double walkEaseOut = 0.9;

  // Scene 1
  static const double startIntro = 1.9;
  static const double startHold = 3;
  static const double startOutro = 2.6;
  static const double presentsAt = 0.4;
  static const double titleAt = 0.6;
  static const double buttonAt = 1.5;
  static const double buttonFade = 0.4;
  static const double titleLeaveAt = 0.1;
  static const double turnToSide = 0.35;
  static const double walkAt = 0.6;
  static const double skyBlendAt = 0.7;
  static const double skyBlend = 1.6;

  // Scene 2
  static const double stepsIntro = 6.8;
  static const double stepsHold = 3;
  static const double leadAt = 0.3;
  static const double leadLeaveAt = 2.75;
  static const double numberAt = 3.35;

  /// When the last digit settles and Torty comes to rest.
  static const double numberSettled = numberAt + odometerLast;
  static const double laughAt = 5.95;
  static const double laughEnd = 7.1;
  static const double supportAt = 5.75;
  static const double supportGap = 0.35;
}
