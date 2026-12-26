import 'dart:math';

import 'package:flutter/animation.dart';

/// Seconds, curves and speeds, named by role.
abstract final class RecapTimings {
  static const Curve textEnter = Curves.easeOutCubic;
  static const Curve textExit = Curves.easeIn;
  static const double wordEnter = 0.5;
  static const double wordStagger = 0.06;
  static const double wordRise = 24;
  static const double headerEnter = 0.6;
  static const double headerFrom = 0.94;
  static const double textLeave = 0.25;

  /// The tap hint: its wait once a beat is in, its fades and one breath.
  static const double hintWait = 0.6, hintIn = 0.4, hintOut = 0.15;
  static const double hintBreath = 2.4;
  static const double textDrift = 40;
  static const double dialogOpen = 0.2;

  /// Torty's talk: a letter at a time, a breath after punctuation.
  static const double talkLetter = 0.04, talkPause = 0.35;
  static const double slideIn = 1;

  /// Between one line of a block and the next.
  static const double lineStagger = 0.2;
  static const double countUp = 0.9;

  /// From "Let's walk": into the screen, then the tiles turn.
  static const double intoScreen = 0.9, turned = intoScreen + 0.9;

  /// The opening chapter.
  static const double statCount = 1.2;
  static const double liftAway = 0.4;
  static const double greetingHold = 2.5;
  static const double stepsHold = 1.5;

  /// From the last words settling to the arrows lighting.
  static const double settled = 1;
  static const double seasonTurn = 2.5;
  /// Only Torty walking, between one idea and the next.
  static const double quiet = 0.4;

  /// How long to leave [words] up once they are all in.
  static double hold(int words) => max(2, 1 + 0.2 * words);

  /// The new item moment.
  static const double curious = 0.6;
  static const double delight = 0.4;
  static const double lift = 0.8;
  static const double modalOpen = 0.3;
  static const double beat = 0.3;
  static const double beatEnter = 0.25;
  static const double modalClose = 0.45;
  static const double itemFly = 0.5;
  static const double shellPulse = 0.45;
  static const double sparkle = 0.6;
  static const double dim = 0.25;
  static const double glintEvery = 1;
  static const double glint = 0.3;

  /// How long the sun takes to reach the land.
  static const double sunset = 5;
  static const double boltDrop = 0.35;
  static const double boltGlow = 0.9;
  static const double flameHop = 0.45;
  static const double stumble = 0.35;

  /// The climb.
  static const double partAt = 0.4;
  static const double part = 0.4;
  static const double climbJumpAt = 1.05;
  static const double climbJump = 0.65;
  static const double climbFollow = 0.7;

  /// The sliding bar's one swing before he jumps.
  static const double swing = 2;
  static const double toot = 0.7;
  static const double climbLift = 0.5;

  static const double firstLight = 0.5;
  static const double joinStagger = 0.2;
  static const double treeGrow = 0.9;

  /// The last chapter, calmer than the rest.
  static const double calmSpeed = 26;
  /// When he lets his lantern go.
  static const double release = 1.8;
  static const double lingerLast = 1;
  static const double walkOnLast = 1.5;

  /// The ending: he walks off, the land sinks, the card rises, the stickers
  /// fly in.
  static const double landSinks = 0.6;
  static const double cardFrom = 2.1;
  static const double stickersFrom = 2.9;
  static const double stickerStagger = 0.22;
  static const double stickerFlight = 0.6;
  static const double stickerPress = 0.18;

  /// The last screen waits for the user.
  static const double forever = 1e9;

  /// Between chapters.
  static const double walkOffSpeed = 150;
  static const double walkOff = 2.2;
  static const double walkIn = 0.9;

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

  /// Tap to continue. From a tap to the next beat at rest is never longer
  /// than [entranceMax]; anything longer plays faster.
  static const double entranceMax = 2.5;

  /// One slow pulse of the arrow keys while a beat waits.
  static const double keyPulse = 1.8;

  /// Unhurried pacing, for chapters told beat by beat. Limits are on top of
  /// [moveBetween], the walk from one beat to the next.
  static const double entranceLong = 5.4;
  static const double entranceText = 3.5;
  static const double moveBetween = 0.9;

  /// An item: noticed, run to, taken, celebrated.
  static const double spotIt = 0.7;
  static const double runToItem = 1.5;
  static const double takeItem = 1.2;
  static const double celebrate = 1.8;

  static const double bridgeCross = 5.2;

  /// When a beat's words start, and between one line and the next.
  static const double textStart = 0.4;
  static const double textStagger = 0.9;
  static const double slowCount = 1.4;
  static const double monthEvery = 1.35;
  static const double monthRoll = 0.4;

  /// How long a number stands before it climbs.
  static const double standsFor = 1.2;

  /// Torty's breathing while he rests.
  static const double breath = 2.4;
  static const double breathLift = 1.5;

  // Console keys
  static const double keyNavigate = 0.08;
  static const double pressDownKey = 0.06;
  static const double keyRelease = 0.14;

  /// How long a key pressed by the story, or by a tap, stays down.
  static const double keyHold = 0.18;
}
