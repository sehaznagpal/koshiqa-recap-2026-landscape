import 'dart:async';
import 'dart:ui' as ui;

import 'package:koshiqa/recap/constants/recap_assets.dart';
import 'package:koshiqa/recap/constants/recap_text_styles.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/motion/recap_ink.dart';
import 'package:koshiqa/recap/presentation/world/recap_world.dart';
import 'package:koshiqa/sandbox/sandbox_chapters.dart';

/// SANDBOX ONLY: the story's art, the opening chapter's first. The rest arrives
/// in the background, standing in as blank images until then.

/// Art named after a season, needed only by the chapters set in it.
const List<String> _seasonal = [
  'open_cloud', 'open_sun', 'open_sky', //
  'monsoon_cloud', 'monsoon_cloud2', 
  'monsoon_falling', 'autumn_cloud', 
  'autumn_falling', 'winter_sun',
  'winter_sky', 'winter_falling', 
  'spring_sky', 'spring_branch', 'spring_falling',
  'golden_sun', 'golden_cloud', 'night_moon', 
];

/// Art any chapter may draw.
const List<String> _shared = [
  'shell', 'button_ink', 'button_lip', 'tail_lip', 'tail_border', //
  'tail_panel', 'next_arrow', 'sparkle', 'puff_pink_large', 'puff_pink_tall',
  'puff_pink_long', 'puff_pink_small', 'puff_peach_large', 'puff_peach_tall',
  'puff_peach_long', 'puff_peach_small', 'fireflies', 'round_tree',
  'cloud_step', 'tunnel_entrance', 'tunnel_inside', 'lantern',
  'house_small_off', 'house_tall_off', 'house_wide_off', 'hilltop',
  'walkers',
];

/// Art only the walk across the contest lands draws.
const List<String> _walk = [
  'river', 'land_charminar', 'land_boulders', 'land_teagarden', //
  'land_stilthouse', 'land_fort', 'land_saltree',
];

String _prefix(RecapSeason season) {
  if (season.isGolden) return 'golden';
  return switch (season) {
    RecapSeason.openSky => 'open',
    RecapSeason.dusk || RecapSeason.midnight => 'night',
    RecapSeason.blossom => 'spring',
    _ => season.name,
  };
}

Future<ui.Image> _blank() {
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder);
  return recorder.endRecording().toImage(1, 1);
}

/// [chapter] counts from 1; null plays everything.
Future<RecapArt> sandboxLoadArt(int? chapter) async {
  try {
    await RecapTextStyles.preload();
  } catch (_) {}
  await RecapInk.measure();

  final number = chapter ?? 1;
  final specs =
      sandboxScript().where((spec) => spec.chapter == number - 1).toList();
  final prefixes = {
    'open',
    for (final spec in specs)
      for (final (_, season) in spec.seasons) _prefix(season),
    if (number == 5 || number == 6) ...['night', 'golden', 'open'],
    // The way in starts in the evening.
    if (number == 4) ...['golden', 'night', 'spring'],
    // Your pattern begins on the last contest road.
    if (number == 3) ...['autumn', 'golden'],
  };
  // The share card draws every item.
  final album = specs.any((spec) => spec.ending != null);
  final pattern = specs.any((spec) => spec.pattern != null);
  final found = {
    if (specs.any((spec) => spec.side != null)) ...[
      RecapItem.whistle,
      RecapItem.gloves,
      RecapItem.bingo,
      RecapItem.clock,
      RecapItem.backpack,
    ],
    if (pattern) ...[RecapItem.bolt, RecapItem.shoe, RecapItem.bandage],
    if (specs.any((spec) => spec.village != null)) ...[
      RecapItem.torch,
      RecapItem.wateringCan,
    ],
    if (specs.any((spec) => spec.trophy != null)) RecapItem.trophy,
    if (specs.any((spec) => spec.leg != null)) RecapItem.medal,
    for (final spec in specs)
      if (spec.leg case (final journey, _))
        for (final pickup in journey.pickups) pickup.item,
  };

  final blank = await _blank();
  final vector = {
    for (final name in [
      ..._seasonal,
      ..._shared,
      ..._walk,
      ...RecapArt.depthLayers
    ])
      name: blank,
  };
  final items = {for (final item in RecapItem.values) item: blank};
  final large = {for (final item in RecapItem.values) item: blank};
  final torty = List.filled(RecapPose.values.length, blank);
  final lanterns = [
    for (final size in const ['small', 'medium', 'large'])
      await recapImage(RecapAssets.item('lantern_$size')),
  ];

  Future<void> draw(String name) async =>
      vector[name] = name.startsWith('depth_')
          ? await recapImage(RecapAssets.depth(name))
          : await recapSvg(RecapAssets.svg(name));
  Future<void> item(RecapItem item) async {
    items[item] = await recapImage(RecapAssets.item(item.file));
    large[item] = await recapImage(RecapAssets.item(
        item.drawnLarge ? '${item.file}_large' : item.file));
  }

  final walking = number == 3 ||
      specs.any((spec) => spec.leg != null || spec.handoff != null);
  bool now(String name) =>
      name.startsWith('depth_') ||
      _shared.contains(name) ||
      (walking && _walk.contains(name)) ||
      prefixes.contains(name.split('_').first);

  await Future.wait([
    for (final pose in RecapPose.values)
      recapImage(RecapAssets.torty(pose.file))
          .then((image) => torty[pose.index] = image),
    for (final name in vector.keys.toList())
      if (now(name)) draw(name),
    for (final value in RecapItem.values)
      if (album || found.contains(value)) item(value),
  ]);

  unawaited(Future.wait([
    for (final name in vector.keys.toList())
      if (!now(name)) draw(name),
    for (final value in RecapItem.values)
      if (!album && !found.contains(value)) item(value),
  ]));

  await RecapArt.darkStreet(vector);
  return RecapArt(
      torty: torty,
      vector: vector,
      items: items,
      large: large,
      lanterns: lanterns);
}
