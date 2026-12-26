import 'dart:ui';

import 'package:intl/intl.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/constants/recap_depth.dart';
import 'package:koshiqa/recap/domain/entities/recap_data_entity.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';

/// What the share card's picture stands in.
typedef RecapCardScene = ({RecapLandSet land, RecapTheme theme, bool moon});

/// One thing the share card can say. A new one only needs an entry in [of].
class RecapHighlight {
  const RecapHighlight(
      {required this.label,
      required this.headline,
      required this.line,
      required this.item,
      required this.scene,
      required this.pose,
      required this.colour,
      required this.second,
      this.holds = true,
      this.count});

  final String label, headline, line;
  final RecapItem item;
  final RecapCardScene scene;
  final RecapPose pose;
  final Color colour;

  /// The second stat box as (value, label). The first is always steps.
  final (String, String)? second;

  /// Whether Torty holds the item up.
  final bool holds;

  /// Its number in the collected row, or null if it is not a collected item.
  final String? count;

  static const Color green = Color(0xFFA8D53C);
  static const Color orange = Color(0xFFF2A94C);
  static const Color blue = Color(0xFF86C8EA);
  static const Color yellow = Color(0xFFF7DA6A);
  static const Color pink = Color(0xFFF29DC0);
  static const Color lilac = Color(0xFFBBA5EC);
  static const Color teal = Color(0xFF62CDBB);
  static const List<Color> _colours = [
    blue, green, orange, yellow, pink, lilac, teal //
  ];

  /// Those the person has data for, strongest first.
  static List<RecapHighlight> of(RecapDataEntity data) {
    final number = NumberFormat.decimalPattern('en_IN');
    String s(int n, String one, [String? many]) =>
        n == 1 ? one : (many ?? '${one}s');

    const openSky = (
      land: RecapLandSet.open,
      theme: RecapColors.openSky,
      moon: false
    );
    RecapCardScene at(RecapLandSet land, RecapTheme theme,
            [bool moon = false]) =>
        (land: land, theme: theme, moon: moon);
    final street = at(RecapLandSet.hood, RecapColors.dusk, true);
    RecapCardScene state(String name) => switch (name) {
          'Hyderabad' => at(RecapLandSet.hyd, RecapColors.spring),
          'Assam' => at(RecapLandSet.assam, RecapColors.monsoon),
          'Madhya Pradesh' => at(RecapLandSet.mp, RecapColors.autumn),
          _ => openSky,
        };

    final best = data.bestDay;
    final days = data.activeDays > 0
        ? (
            number.format(data.activeDays),
            s(data.activeDays, 'Day out', 'Days out')
          )
        : null;
    final medals = data.medals > 0
        ? ('${data.medals}', s(data.medals, 'Medal'))
        : null;
    final biggest =
        best == null ? null : (number.format(best.steps), 'Biggest day');
    final joined = data.contests.where((c) => c.joined).toList();
    final contests = joined.isEmpty
        ? null
        : ('${joined.length}', s(joined.length, 'Contest'));
    final other = medals ?? biggest ?? contests;

    // The place they hit 10K most often.
    final place = joined.isEmpty
        ? null
        : joined.reduce((a, b) => b.hitDays > a.hitDays ? b : a);
    // A contest they missed, with one joined after it.
    RecapContestEntity? missed;
    for (var i = 0; i < data.contests.length - 1; i++) {
      if (!data.contests[i].joined &&
          data.contests.skip(i + 1).any((c) => c.joined)) {
        missed = data.contests[i];
      }
    }

    final hour = data.peakHour;
    final (time, timeLine, timeScene) = switch (hour) {
      >= 5 && < 12 => (
          'Mornings',
          "Afternoons? We don't talk about afternoons.",
          at(RecapLandSet.open, RecapColors.blossom)
        ),
      >= 12 && < 17 => (
          'Afternoons',
          'The sun and I have an understanding.',
          openSky
        ),
      >= 17 && < 21 => (
          'Evenings',
          "Afternoons? We don't talk about afternoons.",
          street
        ),
      _ => (
          'Nights',
          "Afternoons? We don't talk about afternoons.",
          at(RecapLandSet.hood, RecapColors.midnight, true)
        ),
    };

    final list = <RecapHighlight>[
      if (data.streakDays > 0)
        RecapHighlight(
            label: 'Proudest of',
            headline:
                '${number.format(data.streakDays)} ${s(data.streakDays, 'day')}',
            line: 'in a row. Rain, deadlines, Mondays and all.',
            item: RecapItem.trophy,
            count: '${data.streakDays}',
            scene: openSky,
            pose: RecapPose.cheer,
            colour: blue,
            second: biggest ?? medals ?? contests),
      if (data.totalSteps > 0)
        RecapHighlight(
            label: 'My time of day',
            headline: time,
            line: timeLine,
            item: RecapItem.bolt,
            scene: timeScene,
            pose: RecapPose.wave,
            holds: false,
            colour: green,
            second: days ?? other),
      if (place != null)
        RecapHighlight(
            label: 'My favourite place',
            headline: place.name,
            line: '${identical(place, joined.first) ? 'My first contest ever. ' : ''}'
                '10K on ${place.hitDays} of ${place.days} days.',
            item: RecapItem.rocket,
            scene: state(place.name),
            pose: RecapPose.happy,
            holds: false,
            colour: orange,
            second: medals ?? biggest),
      if (best != null)
        RecapHighlight(
            label: 'My biggest day',
            headline: number.format(best.steps),
            line: "steps on ${DateFormat('d MMMM').format(best.date)}. "
                "Don't ask why.",
            item: RecapItem.flame,
            scene: switch (best.date.month) {
              12 || 1 || 2 => at(RecapLandSet.snow, RecapColors.winter),
              3 || 4 || 5 => at(RecapLandSet.bloom, RecapColors.blossom),
              10 || 11 => at(RecapLandSet.open, RecapColors.autumn),
              _ => at(RecapLandSet.open, RecapColors.monsoon),
            },
            pose: RecapPose.laugh,
            colour: yellow,
            second: days ?? medals ?? contests),
      if (data.stateRank > 0)
        RecapHighlight(
            label: 'My rank',
            headline: '#${data.stateRank}',
            line: data.homeState.isEmpty
                ? 'in my state. Please wave.'
                : 'in all of ${data.homeState}. Please wave.',
            item: RecapItem.queencrown,
            count: '#${data.stateRank}',
            scene: state(data.homeState),
            pose: RecapPose.proud,
            colour: pink,
            second: days ?? other),
      if (data.tenKRunDays > 0)
        RecapHighlight(
            label: 'My longest run',
            headline:
                '${data.tenKRunDays} ${s(data.tenKRunDays, 'day')}',
            line: 'of 10K, every single day.',
            item: RecapItem.shoe,
            count: '${data.tenKRunDays}',
            scene: at(RecapLandSet.open, RecapColors.autumn),
            pose: RecapPose.happy,
            colour: lilac,
            second: other),
      if (data.bigHourDays > 0)
        RecapHighlight(
            label: 'My fastest',
            headline: '${number.format(data.bigHourSteps)}+',
            line: 'steps in one hour, on ${data.bigHourDays} '
                '${s(data.bigHourDays, 'day')}.',
            item: RecapItem.bolt,
            count: '${data.bigHourDays}',
            scene: street,
            pose: RecapPose.starstruck,
            colour: teal,
            second: days ?? other),
      if (data.comebacks > 0 && missed != null)
        RecapHighlight(
            label: 'My comeback',
            headline: 'Right back',
            line: 'Missed ${missed.name}. Never missed the next one.',
            item: RecapItem.yoyo,
            count: '${data.comebacks}',
            scene: state(missed.name),
            pose: RecapPose.wink,
            colour: blue,
            second: days ?? medals ?? biggest),
      if (data.brokenStreaks > 0)
        RecapHighlight(
            label: 'My streak',
            headline:
                '${data.brokenStreaks} ${s(data.brokenStreaks, 'repair')}',
            line: 'Broke it, patched it, kept walking.',
            item: RecapItem.bandage,
            count: '${data.brokenStreaks}',
            scene: at(RecapLandSet.open, RecapColors.golden.first),
            pose: RecapPose.proud,
            colour: orange,
            second: days ?? other),
      if (data.sunMornings > 0)
        RecapHighlight(
            label: 'My mornings',
            headline:
                '${data.sunMornings} ${s(data.sunMornings, 'sunrise')}',
            line: 'The sun knows me by name.',
            item: RecapItem.clock,
            count: '${data.sunMornings}',
            scene: at(RecapLandSet.open, RecapColors.golden.first),
            pose: RecapPose.laugh,
            colour: yellow,
            second: days ?? other),
      if (data.matchesWon > 0)
        RecapHighlight(
            label: 'My record',
            headline:
                '${data.matchesWon} ${s(data.matchesWon, 'win')}',
            line: 'out of ${data.matchesPlayed} Step '
                "${s(data.matchesPlayed, 'Match', 'Matches')}. Who can beat you?",
            item: RecapItem.gloves,
            count: '${data.matchesWon}',
            scene: at(RecapLandSet.bloom, RecapColors.blossom),
            pose: RecapPose.cheer,
            colour: pink,
            second: days ?? other),
      if (data.bingoCards > 0)
        RecapHighlight(
            label: 'My aim',
            headline: '${data.bingoCards} ${s(data.bingoCards, 'bingo')}',
            line: 'Every box, ticked.',
            item: RecapItem.bingo,
            count: '${data.bingoCards}',
            scene: at(RecapLandSet.open, RecapColors.lilac),
            pose: RecapPose.wink,
            colour: lilac,
            second: days ?? other),
      if (data.tortyHours > 0)
        RecapHighlight(
            label: 'My hour',
            headline: '${data.tortyHours} ${s(data.tortyHours, 'time')}',
            line: 'at Torty Hour. Torty noticed.',
            item: RecapItem.whistle,
            count: '${data.tortyHours}',
            scene: at(RecapLandSet.open, RecapColors.midnight, true),
            pose: RecapPose.happy,
            colour: teal,
            second: days ?? other),
      if (data.triedEverything)
        RecapHighlight(
            label: 'My style',
            headline: 'Everything',
            line: 'I tried all of it.',
            item: RecapItem.backpack,
            count: '✓',
            scene: openSky,
            pose: RecapPose.hug,
            colour: green,
            second: days ?? other),
      if (data.referrals > 0)
        RecapHighlight(
            label: 'My people',
            headline:
                '${data.referrals} ${s(data.referrals, 'friend')}',
            line: '${s(data.referrals, 'is', 'are')} walking today '
                'because of me.',
            item: RecapItem.torch,
            count: '${data.referrals}',
            scene: street,
            pose: RecapPose.proud,
            colour: orange,
            second: days ?? other),
      if (data.treesPlanted > 0)
        RecapHighlight(
            label: 'My trees',
            headline:
                '${data.treesPlanted} ${s(data.treesPlanted, 'tree')}',
            line: 'Small seeds, big shade.',
            item: RecapItem.wateringCan,
            count: '${data.treesPlanted}',
            scene: at(RecapLandSet.hill, RecapColors.openSky),
            pose: RecapPose.happy,
            colour: blue,
            second: days ?? other),
    ];

    // Neighbours never share a colour, round the loop included.
    final used = <Color>[];
    for (var i = 0; i < list.length; i++) {
      var colour = list[i].colour;
      bool clashes(Color c) =>
          (i > 0 && c == used[i - 1]) ||
          (i > 0 && i == list.length - 1 && c == used.first);
      if (clashes(colour)) {
        colour = _colours.firstWhere((c) => !clashes(c));
      }
      used.add(colour);
    }
    return [
      for (var i = 0; i < list.length; i++) list[i]._in(used[i]),
    ];
  }

  RecapHighlight _in(Color colour) => RecapHighlight(
      label: label,
      headline: headline,
      line: line,
      item: item,
      scene: scene,
      pose: pose,
      colour: colour,
      second: second,
      holds: holds,
      count: count);
}
