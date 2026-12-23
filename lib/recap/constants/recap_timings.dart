import 'package:flutter/animation.dart';

/// Seconds, curves and speeds, named by role.
abstract final class RecapTimings {
  static const Curve textEnter = Curves.easeOutCubic;
  static const Curve textExit = Curves.easeIn;
  static const double wordEnter = 0.35;
  static const double wordStagger = 0.04;
  static const double wordRise = 24;
  static const double headerEnter = 0.45;
  static const double headerFrom = 0.94;
  static const double textLeave = 0.25;
  static const double textDrift = 40;
  static const double dialogOpen = 0.2;
  static const double dialogHold = 1.8;
  static const double slideIn = 1;

  /// The new item moment.
  static const double curious = 0.5;
  static const double lift = 0.4;
  static const double modalOpen = 0.3;
  static const double beatAfter = 0.3;
  static const double beat = 0.18;
  static const double beatEnter = 0.25;
  static const double itemHold = 2.2;
  static const double modalClose = 0.3;
  static const double itemFly = 0.5;
  static const double shellPulse = 0.45;
  static const double sparkle = 0.6;
  static const double dim = 0.25;

  /// World.
  static const double walkSpeed = 36;
  static const double sprintSpeed = 130;
  static const double speedEase = 4;
  static const double themeBlend = 1.6;
  static const double stormSpeed = 220;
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
  static const double pressDown = 0.25;

  // Console keys
  static const double keyNavigate = 0.1;
  static const double keyRelease = 0.18;
  static const double autoVolume = 0.5;
}
