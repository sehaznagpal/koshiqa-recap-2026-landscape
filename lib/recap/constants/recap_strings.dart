import 'package:intl/intl.dart';

abstract final class RecapStrings {
  static final NumberFormat _number = NumberFormat.decimalPattern('en_IN');

  static String number(int value) => _number.format(value);
  static String welcomeTitle(String name) => 'Pack your bags, $name.';
  static const String welcomeBody = "Here's your 2026, through Torty's eyes.";
  static const String year = '2026';
  static const String start = 'Press start';
  static const String startButton = 'START';
  static const String arcadeTitle = "Welcome to Torty's world";
  static const String arcadeReady = 'Are you ready?';
  static const String levelClear = 'Level clear!';
  static const String itemGet = 'Item get!';
  static const String narrator = 'TORTY';
  static const String stepsSuffix = 'steps this year.';
  static String topHalf(int percent) =>
      'You walked more than $percent% of Koshiqa walkers.';

  /// Placeholder copy for the bottom half.
  static String moving(String name) => "That's a lot of moving, $name.";
  static const String emptyTitle = 'No steps to show yet. Take a short walk.';
  static const String errorGeneric = 'Something went wrong. Please try again.';
  static const String retry = 'Retry';
  static const String close = 'Close';
}
