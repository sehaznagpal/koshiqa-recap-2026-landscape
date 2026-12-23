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

  static const String stepsLead = 'It all began with one step.';
  static const String stepsThen = 'Then came';
  static const String stepsMore = 'more steps.';

  static const String daysLead = 'You showed up on';
  static const String daysSuffix = ' DAYS';
  static const String daysAside = 'Rain, weddings, Mondays and all.';

  // A no-break space (\u00A0) keeps a date, place or "10K" on its line.
  static const String bestAsk = 'Your biggest day?';
  static String bestDate(String date) => date.replaceAll(' ', '\u00A0');
  static const String bestSuffix = ' STEPS';
  static const String bestAside = 'What were you running from?';

  static const String trophy = 'THE TROPHY';
  static String streakStat(int days) => '$days days in a row';
  static String streakMessage(int rank) =>
      '#$rank on the streak board. That takes heart. Keep it up!';
  static const String intoShell =
      "Into the shell it goes. Let's see what else is out there.";

  static const String bigOnes = 'Then came the big ones.';
  static const String hyderabad = 'Hyderabad,\u00A0done.';
  static const String madhya = 'Madhya\u00A0Pradesh,\u00A0done.';
  static const String medalsLead = 'You brought home';
  static const String medalsSuffix = ' MEDALS';
  static const String medalsAside =
      'Up from the 10K\u00A0Club to the 12K\u00A0Club.';

  static const String star = 'THE STAR';
  static String firstStat(int hit, int total) =>
      '10K on $hit of $total days';
  static const String firstMessage =
      'Your first contest ever. What a way to start!';

  static const String missed = 'You missed Assam.';
  static const String boomerang = 'THE BOOMERANG';
  static const String cameBack = 'You came back';
  static const String cameBackMessage =
      "Missed Assam, showed up for the very next one. That's the spirit!";

  static const String otherLead = 'On other days, you hit\u00A010K';
  static const String contestLead = 'On contest days, you hit\u00A010K';
  static const String percent = '%';
  static const String ofTime = 'of the time.';
  static const String contests = 'Contests bring out something in you.';

  static const String crown = 'THE CROWN';
  static String stateStat(int place) => '#$place in all of Telangana';
  static const String pleaseWave = 'Please wave, your majesty.';

  static const String evenings = 'EVENINGS';
  static const String yourTime = 'were your time.';
  static const String afternoons =
      "Afternoons? We don't talk about afternoons.";
  static const String bolt = 'LIGHTNING BOLT';
  static String boltStat(String steps, int days) =>
      '$steps+ steps in one hour, on $days\u00A0days';
  static const String boltMessage = "Blink and we'd have missed you!";
  static const String flame = 'THE FLAME';
  static String flameStat(int days) => '10K every day for $days\u00A0days';
  static String flameMessage(String from, String to) =>
      '${from.replaceAll(' ', '\u00A0')} to ${to.replaceAll(' ', '\u00A0')}. '
      'You were on fire!';
  static const String bandage = 'THE BANDAGE';
  static String bandageStat(int broken, int back) =>
      '$broken broken streaks, $back comebacks';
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
  static const String glovesMessage = "That's a strong year. Who's next?";
  static const String whistle = "TORTY'S WHISTLE";
  static String whistleStat(int hours) => '$hours Torty\u00A0Hours joined';
  static const String whistleMessage =
      'You kept showing up for me. I noticed.';
  static const String backpack = 'BACKPACK';
  static const String backpackStat = 'You tried everything';
  static const String backpackMessage = 'We clearly need to build more.';

  static const String started = 'You started Hyderabad';
  static const String alone = 'ALONE';
  static const String hadTeam = 'By Madhya\u00A0Pradesh, you had';
  static String team(int size) => 'A TEAM OF $size';
  static const String torch = 'THE TORCH';
  static String torchStat(int people) => '$people people joined through you';
  static const String torchMessage = "They're walking today because of you!";
  static const String seed = 'THE SEED';
  static String seedStat(int trees) => '$trees trees planted';
  static const String seedMessage = 'Small seed, big shade. Keep them coming!';
  static String lookUp(String name) => 'Look up, $name.';
  static const String neverAlone = 'You were never walking alone.';
  static const String together = 'Together, we walked';
  static String billions(int steps) =>
      '${(steps / 1e9).toStringAsFixed(1)} BILLION';
  static const String stepsWord = 'steps.';
  static const String planted = 'And planted';
  static const String treesWord = 'trees.';

  static const String yours =
      "That's everything you left behind. Here, they're yours.";
  static const String sameTime = 'Best walk I\'ve had. Same time next year?';
  static const String titleLine = 'RECAP 2026';
  static String cardOwner(String name) => "${name.toUpperCase()}'S";
  static const Map<String, String> cardNames = {
    'trophy': 'TROPHY',
    'star': 'STAR',
    'boomerang': 'BOOMERANG',
    'crown': 'CROWN',
    'bolt': 'LIGHTNING BOLT',
    'flame': 'FLAME',
    'bandage': 'BANDAGE',
    'clock': 'ALARM CLOCK',
    'bingo': 'BINGO CARD',
    'gloves': 'BOXING GLOVES',
    'whistle': "TORTY'S WHISTLE",
    'backpack': 'BACKPACK',
    'torch': 'TORCH',
    'seed': 'SEED',
  };
  static String streakDaysShort(int days) => '$days day streak';
  static String stateShort(int place) => '#$place in Telangana';
  static String matchesShort(int won) => '$won matches won';
  static String cardSteps(String steps) => '$steps steps';
  static String cardDays(int days) => '$days days';
  static const String brand = 'Koshiqa';
  static const String share = 'SHARE MY 2026';
  static const String watchAgain = 'Watch again';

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
