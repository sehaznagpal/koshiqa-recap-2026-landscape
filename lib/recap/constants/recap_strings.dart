abstract final class RecapStrings {
  static String barName(String name) => "${name.toUpperCase()}'S 2026";
  static String shellCount(int n) => '×$n';

  static String hello(String name) =>
      'Hey $name. You left a few things behind in 2026.';
  static const String comeAlong =
      "Come, let's go back to simpler times and find them. "
      'All we have to do is walk.';
  static const String presents = 'Koshiqa presents';
  static const String titleTop = 'RECAP';
  static const String titleBottom = '2026';
  static const String start = "LET'S WALK";
  static const String speaker = 'TORTY';
  static const String newItem = 'NEW ITEM';

  static const String stepsLead = 'It all began with one step. Then came';
  static const String stepsMore = 'more.';

  static const String daysLead = 'You showed up on';
  static const String daysSuffix = ' DAYS';
  static const String daysAside = 'Rain, weddings, Mondays and all.';

  static String bestLead(String date) => 'Your biggest day? $date.';
  static const String bestSuffix = ' STEPS';
  static const String bestAside = 'What were you running from?';

  static const String streakSuffix = ' DAYS';
  static String streakAside(int rank) =>
      'in a row. #$rank on the streak board.';
  static const String foundTrophy = 'You found: The Trophy!';
  static const String intoShell =
      "Into the shell it goes. Let's see what else is out there.";

  static const String keyLeft = 'Previous scene';
  static const String keyRight = 'Next scene';
  static const String keyUp = 'Up';
  static const String keyDown = 'Down';
  static const String buttonA = 'A button';
  static const String buttonB = 'B button';
  static const String close = 'Close';
  static const String emptyTitle = 'No steps to recap yet.';
  static const String errorGeneric = 'Something went wrong. Please try again.';
  static const String retry = 'Retry';
}
