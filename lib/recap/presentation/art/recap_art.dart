import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:koshiqa/recap/constants/recap_assets.dart';
import 'package:koshiqa/recap/constants/recap_text_styles.dart';
import 'package:koshiqa/recap/presentation/motion/recap_ink.dart';

/// Every view of Torty. The walk frames stay together and in order. Faces the
/// art has no drawing of borrow the nearest one.
enum RecapPose {
  happy('happy'),
  blink('blink'),
  wave('wave'),
  laugh('laugh'),
  thinking('thinking'),
  worried('worried'),
  cheer('cheer'),
  frontQuarter('front_quarter'),
  side('side'),
  walk0('walk0'),
  walk1('walk1'),
  walk2('walk2'),
  walk3('walk3'),
  walk4('walk4'),
  walk5('walk5'),
  walk6('walk6'),
  walk7('walk7'),
  suspicious('thinking'),
  starstruck('laugh'),
  proud('happy'),
  yawn('blink'),
  curious('thinking'),
  zapped('worried'),
  dizzy('worried'),
  sniff('thinking'),
  scrunch('blink'),
  teary('worried'),
  hug('hold'),
  wink('laugh'),
  hold('hold'),
  torchUp('torch_up'),
  sideCrouch('side_crouch'),
  sideAir('side_air'),
  sideLand('side_land');

  const RecapPose(this.file);
  final String file;
}

/// Things Torty finds and keeps in his shell.
enum RecapItem {
  trophy,
  star,
  boomerang,
  crown,
  bolt,
  flame,
  bandage,
  clock,
  bingo,
  gloves,
  whistle,
  backpack,
  torch,
  wateringCan('wateringcan'),
  rocket,
  yoyo,
  queencrown,
  medal,
  shoe;

  const RecapItem([this._file]);
  final String? _file;
  String get file => _file ?? name;

  /// Whether the art comes in a second, larger drawing for cards.
  bool get drawnLarge =>
      !const [star, boomerang, flame, medal].contains(this);
}

Future<ui.Image> recapImage(String asset) async {
  final data = await rootBundle.load(asset);
  final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
  return (await codec.getNextFrame()).image;
}

/// Rasterises exported vector art at [density] pixels per unit.
Future<ui.Image> recapSvg(String asset, {double density = 3}) async {
  final info = await vg.loadPicture(SvgAssetLoader(asset), null);
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder)
    ..scale(density)
    ..drawPicture(info.picture);
  final picture = recorder.endRecording();
  final image = await picture.toImage((info.size.width * density).ceil(),
      (info.size.height * density).ceil());
  picture.dispose();
  info.picture.dispose();
  return image;
}

/// Every image the story draws, decoded before it starts.
class RecapArt {
  const RecapArt(
      {required this.torty,
      required this.vector,
      required this.items,
      required this.large,
      required this.lanterns});


  final List<ui.Image> torty;
  final Map<String, ui.Image> vector;

  /// [items] are the small drawings, for the path and clouds; [large] the ones
  /// for cards. Neither is ever scaled up.
  final Map<RecapItem, ui.Image> items, large;

  /// The sky lantern, small to large.
  final List<ui.Image> lanterns;

  /// Adds the street as it is before its lights come on.
  static Future<void> darkStreet(Map<String, ui.Image> vector) async {
    for (final name in ['depth_hood_mid', 'depth_hood_backprops']) {
      vector['${name}_off'] = await _unlit(vector[name]!);
    }
  }

  /// [lit] with its warm window and lamp pixels gone dark.
  static Future<ui.Image> _unlit(ui.Image lit) async {
    final data = await lit.toByteData();
    if (data == null) return lit;
    final pixels = data.buffer.asUint8List();
    for (var i = 0; i < pixels.length; i += 4) {
      final r = pixels[i], g = pixels[i + 1], b = pixels[i + 2];
      final warm = r - b > 60 && g > 150;
      // The bright glint in a lamp's glass.
      final glint = r > 230 && g > 220 && b > 200 && r - b > 15;
      if (!warm && !glint) continue;
      pixels[i] = r * 92 ~/ 255;
      pixels[i + 1] = g * 74 ~/ 255;
      pixels[i + 2] = min(255, b * 3 ~/ 4 + 24);
    }
    final image = Completer<ui.Image>();
    ui.decodeImageFromPixels(pixels, lit.width, lit.height,
        ui.PixelFormat.rgba8888, image.complete);
    return image.future;
  }

  /// Every depth layer, kept beside the vectors.
  static const List<String> depthLayers = [
    'depth_bloom_backprops',
    'depth_bloom_far',
    'depth_bloom_front',
    'depth_bloom_haze',
    'depth_bloom_mid',
    'depth_bloom_path',
    'depth_snow_backprops',
    'depth_snow_far',
    'depth_snow_front',
    'depth_snow_haze',
    'depth_snow_mid',
    'depth_snow_path',
    'depth_assam_backprops',
    'depth_assam_far',
    'depth_assam_front',
    'depth_assam_haze',
    'depth_assam_mid',
    'depth_assam_path',
    'depth_hill_backprops',
    'depth_hill_far',
    'depth_hill_front',
    'depth_hill_haze',
    'depth_hill_lights',
    'depth_hill_mid',
    'depth_hill_path',
    'depth_hood_backprops',
    'depth_hood_far',
    'depth_hood_front',
    'depth_hood_haze',
    'depth_hood_lights',
    'depth_hood_mid',
    'depth_hood_path',
    'depth_hyd_backprops',
    'depth_hyd_far',
    'depth_hyd_front',
    'depth_hyd_haze',
    'depth_hyd_lights',
    'depth_hyd_mid',
    'depth_hyd_path',
    'depth_mp_backprops',
    'depth_mp_far',
    'depth_mp_front',
    'depth_mp_haze',
    'depth_mp_mid',
    'depth_mp_path',
    'depth_open_backprops',
    'depth_open_far',
    'depth_open_front',
    'depth_open_haze',
    'depth_open_mid',
    'depth_open_path',
    'depth_pattern_backprops',
    'depth_pattern_far',
    'depth_pattern_front',
    'depth_pattern_haze',
    'depth_pattern_lights',
    'depth_pattern_mid',
    'depth_pattern_path',
  ];

  static const List<String> _vectors = [
    'open_cloud', 'open_sun', 'open_sky',
    'monsoon_cloud', 'monsoon_cloud2', 
    'monsoon_falling', 'autumn_cloud', 
    'autumn_falling', 'winter_sun',
    'winter_sky', 'winter_falling', 'shell', 'button_ink',
    'button_lip', 'tail_lip', 'tail_border', 'tail_panel', 'next_arrow',
    'spring_sky', 'spring_branch', 
    'spring_falling', 'sparkle', 'golden_sun', 'golden_cloud',
    'puff_pink_large', 'puff_pink_tall', 'puff_pink_long',
    'puff_pink_small', 'puff_peach_large', 'puff_peach_tall',
    'puff_peach_long', 'puff_peach_small', 'night_moon',
    'fireflies', 'round_tree',
    'river', 'land_charminar', 'land_boulders', 'land_teagarden',
    'land_stilthouse', 'land_fort', 'land_saltree', //
    'cloud_step', 'tunnel_entrance', 'tunnel_inside', 'lantern',
    'house_small_off', 'house_tall_off', 'house_wide_off', 'hilltop',
    'walkers',
  ];

  static Future<RecapArt> load() async {
    await _loadFonts();
    final art = RecapArt(
      torty: [
        for (final pose in RecapPose.values)
          await recapImage(RecapAssets.torty(pose.file)),
      ],
      vector: {
        for (final name in _vectors)
          name: await recapSvg(RecapAssets.svg(name)),
        for (final name in depthLayers)
          name: await recapImage(RecapAssets.depth(name)),
      },
      items: {
        for (final item in RecapItem.values)
          item: await recapImage(RecapAssets.item(item.file)),
      },
      large: {
        for (final item in RecapItem.values)
          item: await recapImage(RecapAssets.item(
              item.drawnLarge ? '${item.file}_large' : item.file)),
      },
      lanterns: [
        for (final size in const ['small', 'medium', 'large'])
          await recapImage(RecapAssets.item('lantern_$size')),
      ],
    );
    await darkStreet(art.vector);
    return art;
  }

  /// Offline first launch falls back to the system font.
  static Future<void> _loadFonts() async {
    try {
      await RecapTextStyles.preload();
    } catch (_) {}
    await RecapInk.measure();
  }
}
