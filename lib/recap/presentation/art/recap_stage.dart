import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show VoidCallback;

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/presentation/audio/recap_sound.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/constants/recap_depth.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/constants/recap_timings.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/art/recap_depth_scene.dart';
import 'package:koshiqa/recap/presentation/world/recap_world.dart';

/// The clouds and weather of a season.
class _Season {
  const _Season(this.name, this.clouds, this.fall);

  final String name;

  /// (art, size, starting x, y), high enough to stay clear of the text.
  final List<(String, Size, double, double)> clouds;
  final double fall;
}

const Map<RecapSeason, _Season> _seasons = {
  RecapSeason.openSky: _Season('open', [
    ('open_cloud', Size(96, 33), 30, 58),
    ('open_cloud', Size(72, 25), 230, 96),
  ], 0),
  RecapSeason.spring: _Season('spring', [], RecapTimings.petalFall),
  RecapSeason.monsoon: _Season('monsoon', [
    ('monsoon_cloud', Size(96, 33), 10, 56),
    ('monsoon_cloud2', Size(99, 39), 220, 70),
  ], RecapTimings.rainFall),
  RecapSeason.autumn: _Season('autumn', [
    ('autumn_cloud', Size(44, 16), 20, 8),
    ('autumn_cloud', Size(44, 16), 240, 28),
  ], RecapTimings.leafFall),
  RecapSeason.winter: _Season('winter', [], RecapTimings.snowFall),
  RecapSeason.blossom: _Season('spring', [
    ('open_cloud', Size(72, 25), 30, 8),
    ('open_cloud', Size(72, 25), 250, 30),
  ], RecapTimings.petalFall),
};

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

  /// Where words stand on this screen, in design units. No cloud, sun, star
  /// or weather is drawn there.
  List<Rect> clear = const [];

  /// The camera, where a screen's is not the world's own scroll.
  double? camera;

  /// Set around a draw of him on a bridge or under a tunnel.
  bool onWood = false, inTunnel = false;

  /// Which foot's half of the walk was last drawn.
  int? _half;

  /// A footfall as the walk frames reach each foot's touchdown, 0 and 4.
  void _footfall(RecapPose pose, double middle) {
    final frame = pose.index - RecapPose.walk0.index;
    if (frame < 0 || frame > 7) {
      _half = null;
      return;
    }
    final half = frame ~/ 4;
    if (_half != null && half != _half && middle > 0 && middle < _w) {
      RecapSound.current?.step(_footing);
    }
    _half = half;
  }

  RecapFooting get _footing {
    if (inTunnel) return RecapFooting.echo;
    if (onWood) return RecapFooting.wood;
    if (world.weather[RecapSeason.monsoon]! > 0.5) return RecapFooting.wet;
    return switch (world.land) {
      RecapLandSet.hood ||
      RecapLandSet.hyd ||
      RecapLandSet.hill =>
        RecapFooting.stone,
      _ => RecapFooting.soil,
    };
  }

  /// Where he was last drawn: his middle across the screen, and in the world.
  double tortyAt = 0, tortyWorld = 0;

  /// The progress bar and the chapter's name.
  static const Rect _bar = Rect.fromLTWH(0, -60, _w, 112);

  bool blocked(Rect area) =>
      area.overlaps(_bar) || clear.any(area.overlaps);

  /// Leaves the words' places out of what is drawn next.
  void _keepOut(Canvas canvas) {
    for (final area in [_bar, ...clear]) {
      canvas.clipRect(area, clipOp: ui.ClipOp.difference);
    }
  }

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

  /// Pixel art, set down on whole device pixels.
  void sprite(Canvas canvas, ui.Image art, Rect to,
      [double alpha = 1, Color? shade]) {
    _pixel.colorFilter =
        shade == null ? null : ColorFilter.mode(shade, BlendMode.srcATop);
    _sprite(canvas, art, to, alpha);
    _pixel.colorFilter = null;
  }

  void _sprite(Canvas canvas, ui.Image art, Rect to, double alpha) {
    final m = canvas.getTransform();
    // Turned or leaning art is left where it is.
    if (m[1] != 0 || m[4] != 0 || m[0] <= 0 || m[5] <= 0) {
      image(canvas, art, to, alpha);
      return;
    }
    double x(double v) => ((v * m[0] + m[12]).roundToDouble() - m[12]) / m[0];
    double y(double v) => ((v * m[5] + m[13]).roundToDouble() - m[13]) / m[5];
    final left = x(to.left), top = y(to.top);
    image(
        canvas,
        art,
        Rect.fromLTWH(
            left,
            top,
            (to.width * m[0]).roundToDouble() / m[0],
            (to.height * m[5]).roundToDouble() / m[5]),
        alpha);
  }

  static const double small = 60, large = 108;

  /// A found item [side] across: the small drawing up to 60, the large one
  /// beyond it, so neither is ever scaled up.
  void item(Canvas canvas, RecapItem item, Offset centre,
      [double side = small, double alpha = 1]) {
    final big = side > small;
    final across = min(side, big ? large : small);
    sprite(
        canvas,
        (big ? art.large : art.items)[item]!,
        Rect.fromCenter(center: centre, width: across, height: across),
        alpha);
  }

  void vector(Canvas canvas, String name, Rect to, [double alpha = 1]) =>
      image(canvas, art.vector[name]!, to, alpha);

  /// A piece of art as one flat shape.
  void tinted(Canvas canvas, String name, Rect to, Color tint) {
    _pixel.colorFilter = ColorFilter.mode(tint, BlendMode.srcIn);
    vector(canvas, name, to);
    _pixel.colorFilter = null;
  }

  /// [landDrop] sinks the land out of view. Without [ground] only the sky is
  /// drawn, and without [decor] a spring sky has only its colours.
  void paint(Canvas canvas, double height,
      {double landDrop = 0,
      bool ground = true,
      bool decor = true,
      double? sunk,
      bool sun = true,
      VoidCallback? behind}) {
    final theme = world.theme;
    _sky.shader = ui.Gradient.linear(
        Offset.zero, Offset(0, height), theme.sky, RecapColors.skyStops);
    canvas.drawRect(RecapDimens.screen(height), _sky);

    final feetY = feet(height);
    vector(canvas, 'open_sky', const Rect.fromLTWH(-22, -100, 390, 844),
        world.share(RecapSeason.openSky));
    vector(canvas, 'winter_sky', const Rect.fromLTWH(-22, -100, 390, 844),
        world.share(RecapSeason.winter));
    final spring = decor ? world.share(RecapSeason.spring) : 0.0;
    vector(canvas, 'spring_sky', const Rect.fromLTWH(-22, -100, 390, 844),
        spring);
    vector(canvas, 'spring_branch', const Rect.fromLTWH(220, 52, 130, 78),
        spring);
    // The sun drifts from one season's place to the next.
    final winter = world.share(RecapSeason.winter);
    final open = world.share(RecapSeason.openSky);
    if (world.dawn == null) {
      vector(canvas, 'open_sun', const Rect.fromLTWH(274, 54, 52, 52), open);
      // Dated seasons keep it above the words.
      vector(canvas, 'open_sun', const Rect.fromLTWH(292, 56, 40, 40),
          world.share(RecapSeason.blossom));
    }
    vector(
        canvas, 'winter_sun', const Rect.fromLTWH(292, 56, 40, 40), winter);

    for (final MapEntry(key: season, value: look) in _seasons.entries) {
      final share = world.share(season);
      if (share <= 0) continue;
      for (final (name, size, x, y) in look.clouds) {
        final travel = world.clock * 1.6 + world.scroll * 0.04;
        final left = (x - travel + size.width) % (_w + size.width + 60) -
            size.width;
        // Low enough to clear the chapter's name, and never behind words.
        final area = Offset(left, max(y, 56)) & size;
        if (!blocked(area)) vector(canvas, name, area, share);
      }
    }

    // Drawn once for all four depths, behind the land it sinks into.
    var golden = 0.0;
    for (final season in RecapSeason.values) {
      if (season.isGolden) golden += world.share(season);
    }
    if (golden > 0 && world.dawn == null) {
      // No cloud where a screen's words go.
      if (sunk == null) {
        vector(canvas, 'golden_cloud', const Rect.fromLTWH(30, 62, 96, 21),
            golden);
      }
      final low = feetY - 20 - RecapDimens.sun.height * 0.7;
      final down = sunk ?? Curves.easeInOut.transform(world.sink);
      if (sun) {
        vector(
            canvas,
            'golden_sun',
            Offset(262, 54 + (low - 54) * down) & RecapDimens.sun,
            golden);
      }
    }

    _nightSky(canvas);
    _sunrise(canvas, feetY);

    if (ground) land(canvas, height, landDrop: landDrop, behind: behind);
  }

  /// The layers of the land underfoot, crossfading as one gives way.
  void land(Canvas canvas, double height,
      {double landDrop = 0, double extra = 0, VoidCallback? behind}) {
    final view = Rect.fromLTWH(0, 0, _w + extra, height);
    final scroll = world.scroll;
    final theme = world.theme;
    // The land arriving is drawn over the one leaving, which stays solid.
    final lands = [
      for (final land in RecapLandSet.values)
        if (land != world.land && world.landShare(land) > 0) land,
      world.land,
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
          windows: land == RecapLandSet.hood ? world.windows : 0,
          lit: land == RecapLandSet.hood ? world.lit : 1,
          litFrom: world.litFrom,
          mistOver: behind == null || land != world.land);
      // Landmarks stand behind the mist.
      if (behind != null && land == world.land) {
        behind();
        depth.mist(canvas, view, height, scroll, land, theme, alpha: alpha);
      }
      depth.floor(canvas, view, height, scroll, land, alpha: alpha);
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
      final dot = star & const Size(3, 3);
      if (!blocked(dot)) canvas.drawRect(dot, paint);
    }
    vector(canvas, 'night_moon', const Rect.fromLTWH(274, 54, 52, 52), night);
  }

  /// [phase] sets a second fall between the first.
  void weather(Canvas canvas, double height,
      {double phase = 0, double alpha = 1}) {
    canvas.save();
    canvas.clipRect(RecapDimens.screen(height));
    _keepOut(canvas);
    for (final MapEntry(key: season, value: look) in _seasons.entries) {
      final shown = world.weather[season]! * alpha;
      if (shown <= 0 || look.fall == 0) continue;
      final fallen = (world.clock * look.fall + phase) % 844;
      final left = -((world.scroll * 0.2 + phase) % 392);
      for (var y = fallen - 844; y < height; y += 844) {
        for (var x = left; x < _w; x += 392) {
          vector(canvas, '${look.name}_falling',
              Rect.fromLTWH(x, y, 392, 844), shown);
        }
      }
    }
    if (phase == 0 && world.fireflies > 0.01) {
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
      {double lift = 0, double shift = 0, bool shadow = true}) {
    final m = canvas.getTransform();
    final local = RecapDimens.tortyLeft + shift + RecapDimens.torty.width / 2;
    tortyAt = m[0] * local + m[4] * feet(height) + m[12];
    tortyWorld = (camera ?? world.scroll) + tortyAt;
    // His shadow stays on the ground while he hops.
    final ground = feet(height) - (lift < 0 ? lift : 0);
    final middle =
        RecapDimens.tortyLeft + shift + RecapDimens.torty.width / 2;
    _footfall(pose, middle);
    final paint = Paint()..color = RecapDepthDimens.shadow;
    for (final (width, y) in [
      if (shadow) ...const [(58.0, -3.0), (70.0, -1.0), (58.0, 1.0)],
    ]) {
      canvas.drawRect(
          Rect.fromLTWH(middle - width / 2, ground + y, width, 2), paint);
    }
    sprite(
      canvas,
      art.torty[pose.index],
      Offset(RecapDimens.tortyLeft + shift, headTop(height) - lift + 3) &
          RecapDimens.torty,
    );
  }
}
