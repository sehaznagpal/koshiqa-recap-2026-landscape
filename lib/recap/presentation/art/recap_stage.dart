import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/constants/recap_timings.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/world/recap_world.dart';

/// Where a season's art sits, from its Figma scene.
class _Season {
  const _Season(this.name, this.surface, this.props, this.clouds, this.fall);

  final String name;

  /// How far the land image reaches above Torty's feet.
  final double surface;

  /// (art, size, starting x, how far its base sits below the land top).
  final List<(String, Size, double, double)> props;

  /// (art, size, starting x, height as a share of the screen).
  final List<(String, Size, double, double)> clouds;
  final double fall;
}

const Map<RecapSeason, _Season> _seasons = {
  RecapSeason.openSky: _Season('open', 20, [
    ('open_ground', Size(20, 28), 290, 24),
  ], [
    ('open_cloud', Size(128, 44), 30, 0.50),
    ('open_cloud', Size(128, 44), 300, 0.38),
  ], 0),
  RecapSeason.spring: _Season('spring', 20, [
    ('spring_ground', Size(20, 28), 180, 20),
  ], [], RecapTimings.petalFall),
  RecapSeason.monsoon: _Season('monsoon', 20, [
    ('monsoon_ground', Size(96, 16), 250, 36),
  ], [
    ('monsoon_cloud', Size(128, 44), 10, 0.09),
    ('monsoon_cloud2', Size(132, 52), 260, 0.44),
  ], RecapTimings.rainFall),
  RecapSeason.autumn: _Season('autumn', 28, [
    ('autumn_tree', Size(120, 152), 250, 24),
    ('autumn_ground', Size(88, 24), 40, 24),
  ], [
    ('autumn_cloud', Size(44, 16), 270, 0.42),
  ], RecapTimings.leafFall),
  RecapSeason.winter: _Season('winter', 20, [
    ('winter_ground', Size(44, 20), 230, 32),
  ], [], RecapTimings.snowFall),
};

/// The sky, the land, the weather and Torty. Text is never drawn here.
class RecapStage {
  RecapStage(this.art);

  final RecapArt art;
  final RecapWorld world = RecapWorld();
  final Paint _sky = Paint();
  final Paint _pixel = Paint()
    ..filterQuality = FilterQuality.none
    ..isAntiAlias = false;

  static const double _w = RecapDimens.designWidth;

  static double feet(double height) => height - RecapDimens.feetLine;
  static double headTop(double height) =>
      feet(height) - RecapDimens.torty.height;

  void image(Canvas canvas, ui.Image image, Rect to, [double alpha = 1]) {
    if (alpha <= 0) return;
    _pixel.color = RecapColors.opaque.withValues(alpha: alpha.clamp(0, 1));
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      to,
      _pixel,
    );
  }

  void vector(Canvas canvas, String name, Rect to, [double alpha = 1]) =>
      image(canvas, art.vector[name]!, to, alpha);

  void paint(Canvas canvas, double height) {
    final theme = world.theme;
    _sky.shader = ui.Gradient.linear(
        Offset.zero, Offset(0, height), theme.sky, RecapColors.skyStops);
    canvas.drawRect(Rect.fromLTWH(0, 0, _w, height), _sky);

    final feetY = feet(height);
    vector(canvas, 'open_sky', const Rect.fromLTWH(-22, -100, 390, 844),
        world.share(RecapSeason.openSky));
    vector(canvas, 'winter_sky', const Rect.fromLTWH(-22, -100, 390, 844),
        world.share(RecapSeason.winter));
    final spring = world.share(RecapSeason.spring);
    vector(canvas, 'spring_sky', const Rect.fromLTWH(-22, -100, 390, 844),
        spring);
    vector(canvas, 'spring_branch', const Rect.fromLTWH(88, -48, 280, 168),
        spring);
    // The sun drifts from one season's place to the next.
    final winter = world.share(RecapSeason.winter);
    final open = world.share(RecapSeason.openSky);
    final drift = (world.clock * 0.8) % 40;
    vector(canvas, 'open_sun',
        Rect.fromLTWH(268 - drift, height * 0.40, 68, 68), open);
    vector(canvas, 'winter_sun',
        Rect.fromLTWH(20 + drift, height * 0.40, 68, 68), winter);

    for (final MapEntry(key: season, value: look) in _seasons.entries) {
      final share = world.share(season);
      if (share <= 0) continue;
      for (final (name, size, x, y) in look.clouds) {
        final travel = world.clock * 1.6 + world.scroll * 0.04;
        final left = (x - travel + size.width) % (_w + size.width + 60) -
            size.width;
        vector(canvas, name, Offset(left, height * y) & size, share);
      }
    }

    // The earlier land stays solid underneath while the next fades over it.
    final layers = [
      for (final season in _seasons.keys)
        if (world.share(season) > 0 && season != world.season) season,
      world.season,
    ];
    for (final season in layers) {
      final look = _seasons[season]!;
      final alpha = season == world.season ? world.eased : 1.0;
      final land = art.vector['${look.name}_land']!;
      final size = Size(land.width / 3, land.height / 3);
      final top = feetY - look.surface;
      for (var x = -(world.scroll % size.width); x < _w; x += size.width) {
        image(canvas, land,
            Rect.fromLTWH(x, top, size.width + 0.5, size.height), alpha);
      }
      for (final (name, size, x, base) in look.props) {
        final left = world.loop(x, size.width);
        vector(canvas, name,
            Offset(left, top + base - size.height) & size, world.share(season));
      }
    }
  }

  void weather(Canvas canvas, double height) {
    for (final MapEntry(key: season, value: look) in _seasons.entries) {
      final alpha = world.weather[season]!;
      if (alpha <= 0) continue;
      final fallen = (world.clock * look.fall) % 844;
      final left = -((world.scroll * 0.2) % 392);
      for (var y = fallen - 844; y < height; y += 844) {
        for (var x = left; x < _w; x += 392) {
          vector(canvas, '${look.name}_falling',
              Rect.fromLTWH(x, y, 392, 844), alpha);
        }
      }
    }
  }

  void torty(Canvas canvas, double height, RecapPose pose, {double lift = 0}) {
    image(
      canvas,
      art.torty[pose.index],
      Offset(RecapDimens.tortyLeft, headTop(height) - lift + 3) &
          RecapDimens.torty,
    );
  }
}
