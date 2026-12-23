import 'package:flutter/animation.dart';

/// Seconds, curves and speeds, named by role.
abstract final class RecapTimings {
  static const Curve textEnter = Curves.easeOutCubic;
  static const Curve textExit = Curves.easeIn;
  static const double wordEnter = 0.55;
  static const double wordStagger = 0.06;
  static const double wordRise = 12;
  static const double textLeave = 0.6;
  static const double textDrift = 56;
  static const double lineFade = 0.35;
  static const double lineStagger = 0.3;
  static const double dialogOpen = 0.3;

  /// World.
  static const double walkSpeed = 36;
  static const double sprintSpeed = 130;
  static const double speedEase = 4;
  static const double themeBlend = 1.6;
  static const double weatherLead = 0.7;
  static const double weatherFade = 0.8;
  static const double rainFall = 420;
  static const double leafFall = 60;
  static const double snowFall = 45;
  static const double petalFall = 50;
  static const double turnFrame = 0.12;
  static const double blinkEvery = 3.4;
  static const double blink = 0.12;
  static const double waveFrame = 0.28;
  static const double jump = 0.7;
  static const double pressDown = 0.25;

  // Console keys
  static const double keyNavigate = 0.1;
  static const double keyRelease = 0.18;
  static const double autoVolume = 0.5;
}
