abstract final class RecapStrings {  static String shellCount(int n) => '×$n';

  static String hello(String name) =>
      'Hey $name. You left a few things behind in 2026. '
      "Come, let's walk back and find them.";
  static const String presents = 'Koshiqa presents';
  static const String titleTop = 'RECAP';
  static const String titleBottom = '2026';
  static const String start = "LET'S WALK";
  static const String tapToContinue = 'Tap to continue';
  static const String speaker = 'TORTY';
  static const String newItem = 'NEW ITEM';

  static const String stepsLead = 'It all began with one step.';
  static const String youWalked = 'You walked';
  static const String stepsYear = 'steps in 2026.';

  /// How far [steps] would have taken them.
  static String howFar(int steps) {
    final km = steps * 0.00075;
    if (km >= 6400) return "That's India, top to bottom, and back again.";
    if (km >= 3200) return "That's India, top to bottom, on foot.";
    if (km >= 1400) return "That's Delhi to Mumbai, on foot.";
    if (km >= 600) return "That's Mumbai to Goa, on foot.";
    if (km >= 230) return "That's Delhi to Agra, on foot.";
    return "That's ${km.round()} km, on foot.";
  }

  static const String topOne = "You're in the top 1% on Koshiqa.";
  static String aheadOf(int percentile) =>
      "You're ahead of $percentile% of people on Koshiqa.";

  // Everyone's totals, under the person's own.
  static String treesTogether(String n) => 'Together, we planted $n trees.';
  static String peopleTogether(String n) =>
      'Together, we brought in $n people.';
  static String medalsTogether(String n) => 'Together, we won $n medals.';

  static const String daysLead = 'You showed up on';
  static String days(String n) => '$n days.';
  static const String daysExcuses = 'Rain. Deadlines. Mondays.';
  static const String daysManaged = 'You managed it all.';

  // A no-break space (\u00A0) keeps a date, place or "10K" on its line.
  static const String bestAsk = 'Your biggest day?';
  static const String bestUnit = 'steps.';
  static const String bestAside = 'What were you running from?';

  static const String streakLead = 'You kept your streak alive for';
  static const String streakAfter = 'days in a row.';
  static String streakBoard(int rank) => '#$rank on the streak board';
  static const String intoShell =
      "Into the shell it goes. Now, let's cross over into different states.";

  // The walk across the contest lands.
  static String joined(String month) => 'In $month, you joined';
  static const String firstContest = 'your first contest.';
  static String noPressure(int days) => '$days days of walking. No pressure.';
  static const String hitOn = 'You hit 10K\u00A0on';
  static String firstTry(int days) => 'of $days days. Quite the first try.';
  static String satOut(String month, String place) =>
      'You sat out $place in\u00A0$month.';
  static const String itsOkay = "It's okay.";
  static const String blameRain = 'We blame the rain.';
  static String missed(String place) => 'You missed $place.';
  static const String cameBack = 'You came right back.';
  static const String areYouAYoyo = 'Are you a yo-yo?';
  static const String cameHome = 'You came home with';
  static String medals(int n) => switch (n) {
        1 => 'One medal.',
        2 => 'Two medals.',
        _ => '$n medals.',
      };
  static const String medalsAfter = 'And moved up to the';
  static const String club = '12K\u00A0Club.';
  static String welcome(String place) => 'Welcome to $place';
  static const String newRoad = 'New season, new road.';
  static const String rainAndAll = 'Rain and all, you hit 10K\u00A0on';
  static String ofDays(int days) => 'of $days days.';
  static const String neverAway = 'You never stay away for long.';
  static const String regularLead = 'On regular days, you hit 10K';
  static const String giveContest = 'But give you a contest?';
  static const String bestInYou = 'Contests bring out the best in you.';
  static const String percent = '%';
  static const String heatTitle = 'Contests bring out';
  static const String heatBlock = 'the best in you';
  static const String heatWithout = 'Without a contest';
  static const String heatWith = 'With a contest';
  static String heatRate(int rate) => '10K on $rate% of days';
  static const List<String> heatLegend = ['Under 5K', '5K+', '10K+', '15K+'];
  static String ranked(String state) => state.isEmpty
      ? 'You ranked'
      : 'Back home in $state, you ranked';
  static const String rankMark = '#';
  static const String pleaseWave = 'Please wave, your majesty.';

  static const String bolt = 'LIGHTNING BOLT';
  static const String boltMessage = "Blink and we'd have missed you!";
  static const String flame = 'THE FLAME';
  static String flameMessage(String from, String to) =>
      '${from.replaceAll(' ', '\u00A0')} to ${to.replaceAll(' ', '\u00A0')}. '
      'You were on fire!';
  static const String bandage = 'THE BANDAGE';
  static const String bandageMessage =
      'You patched it up every single time. Keep going!';

  static const String hiddenGems =
      'Psst, this way. Your year had some hidden gems too.';
  static const String clock = 'ALARM CLOCK';
  static String clockStat(int days) => '$days Sun-kissed\u00A0Mornings';
  static const String clockMessage = 'The sun knows you by name.';
  static const String bingo = 'BINGO CARD';
  static String bingoStat(int cards) => '$cards cards completed';
  static const String bingoMessage = 'Bingo, bingo, bingo, bingo!';
  static const String gloves = 'BOXING GLOVES';
  static String glovesStat(int won, int played) =>
      '$won of $played Step\u00A0Matches won';
  static const String glovesMessage = "That's a strong year. Who can beat you?";
  static const String whistle = "TORTY'S WHISTLE";
  static String whistleStat(int hours) => '$hours Torty\u00A0Hours joined';
  static const String whistleMessage =
      'You kept showing up for me. I noticed.';
  static const String backpack = 'BACKPACK';
  static const String backpackStat = 'You tried everything';
  static const String backpackMessage = 'We clearly need to build more.';


  static const String sameTime = 'Same time next year?';
  static String whatAYear(String name) => 'What a year, $name.';
  static const String everyOne = 'steps, and every one was yours.';
  static const String titleLine = 'RECAP 2026';
  static String cardOwner(String name) => "${name.toUpperCase()}'S";
  static const Map<String, String> cardNames = {
    'trophy': 'TROPHY',
    'star': 'STAR',
    'yoyo': 'YO-YO',
    'queencrown': 'CROWN',
    'bolt': 'LIGHTNING BOLT',
    'flame': 'FLAME',
    'bandage': 'MENDED HEART',
    'clock': 'ALARM CLOCK',
    'bingo': 'BINGO CARD',
    'gloves': 'BOXING GLOVES',
    'whistle': "TORTY'S WHISTLE",
    'backpack': 'BACKPACK',
    'torch': 'TORCH',
    'wateringCan': 'WATERING CAN',
  };
  static String cardTotals(String steps, int days) =>
      '$steps steps in $days days';
  static const String brandBand = 'KOSHIQA';
  static const String share = 'Share';
  static const String pickHighlight = 'Pick your highlight';
  static const String clubName = '12K Club';
  static const String steps = 'Steps';
  static const String koshiqa = 'Koshiqa';
  static const String recapYear = 'Recap 2026';
  static const String watchAgain = 'Watch again';

  static const String keyLeft = 'Previous scene';
  static const String keyRight = 'Next scene';
  static const String keyUp = 'Up';
  static const String keyDown = 'Down';
  static const String buttonO = 'Confirm';
  static const String close = 'Close';
  static const String emptyTitle = 'No steps to recap yet.';
  static const String errorGeneric = 'Something went wrong. Please try again.';
  static const String retry = 'Retry';


  // Your pattern.
  static const String afternoonsAnswer = "We don't talk about afternoons.";
  static const String boltLabel = 'The Lightning Bolt';
  static const String boltOn = 'On';
  static const String boltDays = 'days,';
  static String boltFit(String steps) =>
      'you fit $steps+ steps into one hour.';
  static const String boltBlink = "Blink and we'd have missed you.";
  static const String movedMost = 'You moved most around';
  static const String favouriteHour = 'Your favourite hour to walk';
  static String hour(int h) =>
      '${h % 12 == 0 ? 12 : h % 12} ${h < 12 ? 'AM' : 'PM'}';
  static const String afternoons =
      "Afternoons? We don't talk about afternoons.";
  static String inAnHour(String steps) =>
      '$steps+ steps in a single hour, on';
  static const String blink = "days. Blink and we'd have missed you.";
  static const String tenKEveryDay = 'You hit 10K every day for';
  static const String daysUnit = 'days.';
  static String streakBroke(int n) => 'Your streak broke $n times.';
  static const String patchedIt = 'You revived your streak';
  static const String times = 'times.';
  static const String goodAsNew = 'Good as new.';

  // Side stuff, on the clouds.
  static const String cameToHour = 'You came to Torty\u00A0Hour';
  static const String noticed = 'I noticed.';
  static const String youWon = 'You won';
  static String ofMatches(int played) =>
      "of $played Step\u00A0Matches. Who can beat you?";
  static const String youFinished = 'You finished';
  static const String bullseye = 'Bingo Challenges.';
  static const String upFor = 'You were up for';
  static const String sunKnows = 'Sun-kissed Mornings.';
  static const String sunByName = 'The sun knows you by name.';
  static const String youTried = 'You tried';
  static const String everything = 'Everything.';
  static const String buildMore = 'We need to build more.';
  static const List<String> tried = [
    'Contests',
    'Bingo',
    'Habits',
    'Teams',
    'Step\u00A0Match',
    'Referrals',
    'Trees',
  ];

  // Community.
  static const String started = 'You started Hyderabad';
  static const String alone = 'alone.';
  static const String hadTeam = 'By Madhya\u00A0Pradesh,';
  static String team(int n) => 'a team of $n.';
  static const String broughtIn = 'You brought in';
  static const String teamOf = 'you were a team of';
  static const String people = 'people.';
  static const String person = 'person.';
  static const String tree = 'tree.';
  static const String koshiqaYear = 'Koshiqa, 2026';
  static const String walkingToday =
      "They're walking today because of you.";
  static const String streakBroken = 'Streak broken';
  static const String youPlanted = 'You planted';
  static const String bigShade = 'Small seeds, big shade.';

  // Koshiqa.
  static String lookUp(String name) =>
      'Look up, $name. You were never walking alone.';
  static const String together = 'Together, we walked';
  static const String billion = 'billion';
  static const String stepsOnly = 'steps.';
  static const String planted = 'Together, we planted';
  static const String treesWord = 'trees.';

  static const List<String> chapterNames = [
    'Total stats',
    'Contests',
    'Your pattern',
    'Side stuff',
    'Community',
    'Koshiqa',
  ];

  // The item cards.
  static const String cardTrophyLead = 'You walked';
  static String cardTrophyTail(int rank) =>
      'days in a row. That\u2019s #$rank on the streak board.';
  static const String cardRocketLead = 'You hit 10K on';
  static String cardRocketTail(int days) =>
      'of $days days in your first contest.';
  static String cardYoyoLead(String missed) => 'You missed $missed, then';
  static const String cardYoyoBig = 'came right back';
  static String cardYoyoTail(String back) => 'for $back.';
  static const String cardCrownLead = 'You ranked';
  static String cardCrownTail(String state) =>
      state.isEmpty ? 'in your state.' : 'in all of $state.';
  static String cardBoltLead(String steps) =>
      'You walked $steps+ steps in one hour on';
  static String cardBoltTail(int n) => n == 1 ? 'day.' : 'days.';
  static const String cardShoeLead = 'You hit 10K every day for';
  static String cardShoeTail(String from, String to) =>
      from.isEmpty || to.isEmpty ? 'days.' : 'days, $from to $to.';
  static const String cardHeartLead = 'You revived your streak';
  static String cardTimes(int n) => n == 1 ? 'time.' : 'times.';
  static const String cardWhistleLead = 'You came to Torty Hour';
  static const String cardGlovesLead = 'You won';
  static String cardGlovesTail(int played) => 'of $played Step Matches.';
  static const String cardBingoLead = 'You finished';
  static String cardBingoTail(int n) =>
      n == 1 ? 'Bingo Challenge.' : 'Bingo Challenges.';
  static const String cardClockLead = 'You were up for';
  static String cardClockTail(int n) =>
      n == 1 ? 'Sun-kissed Morning.' : 'Sun-kissed Mornings.';
  static const String cardBackpackLead = 'You tried';
  static const String cardBackpackBig = 'everything';
  static const String cardBackpackTail = 'Koshiqa has.';
  static const String cardTorchLead = 'You brought in';
  static String cardTorchTail(int n) =>
      n == 1 ? 'person this year.' : 'people this year.';
  static const String cardCanLead = 'You planted';
  static String cardCanTail(int n) => n == 1 ? 'tree in 2026.' : 'trees in 2026.';

  static const String found = 'You found:';
  static const Map<String, (String, String)> cardFound = {
    'trophy': ('The Trophy!', 'For showing up, again and again.'),
    'rocket': ('The Rocket!', 'For taking off on your very first try.'),
    'yoyo': ('The Yo-yo!', 'For always bouncing back.'),
    'queencrown': (
      'The Crown!',
      'For ruling your state. Please wave, your majesty.'
    ),
    'crown': (
      'The Crown!',
      'For ruling your state. Please wave, your majesty.'
    ),
    'bolt': ('The Lightning Bolt!', 'For being faster than a blink.'),
    'shoe': ('The Running Shoe!', 'For never taking a day off.'),
    'bandage': ('The Mended Heart!', 'For never letting it stay broken.'),
    'whistle': ('The Whistle!', 'For showing up when Torty called.'),
    'gloves': ('The Boxing Gloves!', 'For never backing down.'),
    'bingo': ('The Bullseye!', 'For hitting the mark every time.'),
    'clock': (
      'The Alarm Clock!',
      'For being on first-name terms with the sun.'
    ),
    'backpack': ('The Backpack!', 'For packing it all into one year.'),
    'torch': ('The Torch!', 'For lighting the way.'),
    'wateringCan': ('The Watering Can!', 'For helping something grow.'),
  };
}
