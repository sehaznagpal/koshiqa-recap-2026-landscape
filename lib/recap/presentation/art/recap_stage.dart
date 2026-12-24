import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/constants/recap_depth.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/constants/recap_timings.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/art/recap_depth_scene.dart';
import 'package:koshiqa/recap/presentation/world/recap_world.dart';

/// Where a season's art sits, from its Figma scene.
class _Season {
  const _Season(this.name, this.surface, this.props, this.clouds, this.fall);

  final String name;

  /// How far the land image reaches above Torty's feet.
  final double surface;

  /// (art, size, starting x, how far its base sits below the land top).
  final List<(String, Size, double, double)> props;

  /// (art, size, starting x, y), high enough to stay clear of the text.
  final List<(String, Size, double, double)> clouds;
  final double fall;
}

const Map<RecapSeason, _Season> _seasons = {
  RecapSeason.openSky: _Season('open', 20, [
    ('open_ground', Size(20, 28), 290, 24),
  ], [
    ('open_cloud', Size(96, 33), 30, 58),
    ('open_cloud', Size(72, 25), 230, 96),
  ], 0),
  RecapSeason.spring: _Season('spring', 20, [
    ('spring_ground', Size(20, 28), 180, 20),
  ], [], RecapTimings.petalFall),
  RecapSeason.monsoon: _Season('monsoon', 20, [
    ('monsoon_ground', Size(96, 16), 250, 36),
  ], [
    ('monsoon_cloud', Size(96, 33), 10, 56),
    ('monsoon_cloud2', Size(99, 39), 220, 70),
  ], RecapTimings.rainFall),
  RecapSeason.autumn: _Season('autumn', 28, [
    ('autumn_tree', Size(96, 122), 250, 24),
    ('autumn_ground', Size(88, 24), 40, 24),
  ], [
    ('autumn_cloud', Size(44, 16), 270, 66),
  ], RecapTimings.leafFall),
  RecapSeason.winter: _Season('winter', 20, [
    ('winter_ground', Size(44, 20), 230, 32),
  ], [], RecapTimings.snowFall),
  RecapSeason.golden: _golden,
  RecapSeason.amber: _golden,
  RecapSeason.rose: _golden,
  RecapSeason.plum: _golden,
  RecapSeason.dusk: _night,
  RecapSeason.midnight: _night,
};

const _Season _night = _Season('night', 28, [], [], 0);

const _Season _golden = _Season('golden', 20, [], [], 0);

/// The sky, the land, the weather and Torty. Text is never drawn here.
class RecapStage {
  RecapStage(this.art);

  final RecapArt art;
  late final RecapDepthScene depth = RecapDepthScene(art.vector);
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

  /// [landDrop] sinks the land out of view.
  void paint(Canvas canvas, double height, {double landDrop = 0}) {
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
    vector(canvas, 'spring_branch', const Rect.fromLTWH(220, 52, 130, 78),
        spring);
    // The sun drifts from one season's place to the next.
    final winter = world.share(RecapSeason.winter);
    final open = world.share(RecapSeason.openSky);
    if (world.dawn == null) {
      vector(canvas, 'open_sun', const Rect.fromLTWH(274, 54, 52, 52), open);
    }
    vector(canvas, 'winter_sun',
        const Rect.fromLTWH(274, 54, 52, 52), winter);

    for (final MapEntry(key: season, value: look) in _seasons.entries) {
      final share = world.share(season);
      if (share <= 0) continue;
      for (final (name, size, x, y) in look.clouds) {
        final travel = world.clock * 1.6 + world.scroll * 0.04;
        final left = (x - travel + size.width) % (_w + size.width + 60) -
            size.width;
        vector(canvas, name, Offset(left, y) & size, share);
      }
    }

    // Drawn once for all four depths, behind the land it sinks into.
    var golden = 0.0;
    for (final season in RecapSeason.values) {
      if (season.isGolden) golden += world.share(season);
    }
    if (golden > 0 && world.dawn == null) {
      vector(canvas, 'golden_cloud', const Rect.fromLTWH(30, 62, 96, 21),
          golden);
      final low = feetY - 20 - RecapDimens.sun.height * 0.7;
      final sunk = Curves.easeInOut.transform(world.sink);
      vector(
          canvas,
          'golden_sun',
          Offset(262, 54 + (low - 54) * sunk) & RecapDimens.sun,
          golden);
    }

    _nightSky(canvas);
    _sunrise(canvas, feetY);

    _depth(canvas, height, landDrop);

    // Lands without depth layers yet keep their flat strip.
    if (_deep.contains(world.land)) return;
    // The earlier land stays solid underneath while the next fades over it.
    final layers = [
      for (final season in _seasons.keys)
        if (world.share(season) > 0 && season != world.season) season,
      if (_seasons.containsKey(world.season)) world.season,
    ];
    for (final season in layers) {
      final look = _seasons[season]!;
      final alpha = season == world.season ? world.eased : 1.0;
      final land = art.vector['${look.name}_land']!;
      final size = Size(land.width / 3, land.height / 3);
      final top = feetY - look.surface + landDrop;
      for (var x = -(world.scroll % size.width); x < _w; x += size.width) {
        image(canvas, land,
            Rect.fromLTWH(x, top, size.width + 0.5, size.height), alpha);
      }
      for (final (name, size, x, base) in look.props) {
        final left = world.loop(x, size.width);
        // A tree is gone before it can reach Torty's path.
        final path = RecapDimens.tortyLeft + RecapDimens.torty.width + 8;
        final clear = size.height > 60
            ? ((left - path) / 40).clamp(0.0, 1.0)
            : 1.0;
        vector(canvas, name, Offset(left, top + base - size.height) & size,
            world.share(season) * clear);
      }
    }
  }

  static const Set<RecapLandSet> _deep = {
    RecapLandSet.open,
    RecapLandSet.hyd,
    RecapLandSet.hood,
  };

  /// The layers of the land underfoot, crossfading as one gives way.
  void _depth(Canvas canvas, double height, double landDrop) {
    final view = Rect.fromLTWH(0, 0, _w, height);
    final scroll = world.scroll;
    final theme = world.theme;
    // The land arriving is drawn over the one leaving, which stays solid.
    final lands = [
      for (final land in _deep)
        if (land != world.land && world.landShare(land) > 0) land,
      if (_deep.contains(world.land)) world.land,
    ];
    for (final land in lands) {
      final alpha = lands.length > 1 && land == world.land
          ? world.landShare(land)
          : 1.0;
      canvas.save();
      canvas.translate(0, landDrop);
      depth.back(canvas, view, height, scroll, land, theme,
          own: switch (land) {
            RecapLandSet.open => world.share(RecapSeason.openSky),
            RecapLandSet.hood => world.share(RecapSeason.dusk),
            _ => 1,
          },
          alpha: alpha,
          mist: world.share(RecapSeason.winter),
          windows: land == RecapLandSet.hood ? world.windows : 0);
      depth.floor(canvas, view, height, scroll, land, alpha: alpha);
      depth.props(canvas, height, scroll, land, alpha: alpha);
      canvas.restore();
    }
  }

  /// One sun comes up from the land to its place in the open sky.
  void _sunrise(Canvas canvas, double feetY) {
    final dawn = world.dawn;
    if (dawn == null || dawn <= 0) return;
    final up = Curves.easeInOut.transform(dawn);
    final low = feetY - 40;
    vector(canvas, 'open_sun',
        Rect.fromLTWH(274, low + (54 - low) * up, 52, 52));
  }

  static const List<Offset> _firstStars = [
    Offset(44, 92), Offset(128, 70), Offset(214, 128), Offset(70, 196),
    Offset(304, 176), Offset(176, 232), //
  ];

  /// A moon and a few stars.
  void _nightSky(Canvas canvas) {
    final night = world.share(RecapSeason.midnight);
    final dark = night + world.share(RecapSeason.dusk) * 0.6;
    if (dark <= 0) return;
    final paint = Paint()
      ..color = RecapColors.opaque.withValues(alpha: dark.clamp(0.0, 1.0));
    for (final star in _firstStars) {
      canvas.drawRect(star & const Size(3, 3), paint);
    }
    vector(canvas, 'night_moon', const Rect.fromLTWH(274, 54, 52, 52), night);
  }

  void weather(Canvas canvas, double height) {
    canvas.save();
    canvas.clipRect(
        Rect.fromLTRB(0, 0, _w, height));
    for (final MapEntry(key: season, value: look) in _seasons.entries) {
      final alpha = world.weather[season]!;
      if (alpha <= 0 || look.fall == 0) continue;
      final fallen = (world.clock * look.fall) % 844;
      final left = -((world.scroll * 0.2) % 392);
      for (var y = fallen - 844; y < height; y += 844) {
        for (var x = left; x < _w; x += 392) {
          vector(canvas, '${look.name}_falling',
              Rect.fromLTWH(x, y, 392, 844), alpha);
        }
      }
    }
    if (world.fireflies > 0.01) {
      final sway = sin(world.clock * 0.6) * 10;
      vector(
          canvas,
          'fireflies',
          Rect.fromLTWH(-23 + sway, height - 844 + sin(world.clock) * 4, 392,
              844),
          world.fireflies);
    }
    canvas.restore();
  }

  void torty(Canvas canvas, double height, RecapPose pose,
      {double lift = 0, double shift = 0}) {
    // His shadow stays on the ground while he hops.
    final ground = feet(height) - (lift < 0 ? lift : 0);
    final middle =
        RecapDimens.tortyLeft + shift + RecapDimens.torty.width / 2;
    final paint = Paint()..color = RecapDepthDimens.shadow;
    for (final (width, y) in const [(58.0, -3.0), (70.0, -1.0), (58.0, 1.0)]) {
      canvas.drawRect(
          Rect.fromLTWH(middle - width / 2, ground + y, width, 2), paint);
    }
    image(
      canvas,
      art.torty[pose.index],
      Offset(RecapDimens.tortyLeft + shift, headTop(height) - lift + 3) &
          RecapDimens.torty,
    );
  }
}
