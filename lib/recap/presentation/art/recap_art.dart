import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:koshiqa/recap/constants/recap_assets.dart';
import 'package:koshiqa/recap/constants/recap_text_styles.dart';

/// Every view of Torty. The walk frames stay together and in order.
enum RecapPose {
  front('front'),
  frontBlink('front_blink'),
  frontLaugh('front_laugh'),
  frontQuarter('front_quarter'),
  side('side'),
  sideBlink('side_blink'),
  backQuarter('back_quarter'),
  back('back'),
  walk0('walk0'),
  walk1('walk1'),
  walk2('walk2'),
  walk3('walk3'),
  walk4('walk4'),
  walk5('walk5'),
  walk6('walk6'),
  walk7('walk7');

  const RecapPose(this.file);
  final String file;
}

/// Every image the story draws, decoded before it starts.
class RecapArt {
  const RecapArt({
    required this.landDay,
    required this.landGolden,
    required this.cloudDay,
    required this.cloudGolden,
    required this.sunGolden,
    required this.torty,
  });

  final ui.Image landDay, landGolden, cloudDay, cloudGolden, sunGolden;
  final List<ui.Image> torty;

  static Future<RecapArt> load() async {
    await _loadFonts();
    return RecapArt(
      landDay: await _image(RecapAssets.landDay),
      landGolden: await _image(RecapAssets.landGolden),
      cloudDay: await _image(RecapAssets.cloudDay),
      cloudGolden: await _image(RecapAssets.cloudGolden),
      sunGolden: await _image(RecapAssets.sunGolden),
      torty: [
        for (final pose in RecapPose.values)
          await _image(RecapAssets.torty(pose.file)),
      ],
    );
  }

  /// Offline first launch falls back to the system font.
  static Future<void> _loadFonts() async {
    try {
      RecapTextStyles.title;
      RecapTextStyles.support;
      RecapTextStyles.body;
      await GoogleFonts.pendingFonts();
    } catch (_) {}
  }

  static Future<ui.Image> _image(String asset) async {
    final data = await rootBundle.load(asset);
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    return (await codec.getNextFrame()).image;
  }
}
