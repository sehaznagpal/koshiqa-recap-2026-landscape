import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/sandbox/sandbox_art.dart';
import 'package:koshiqa/sandbox/sandbox_chapters.dart';

/// SANDBOX ONLY: a scene at any size. [open] runs from 0, a tile, to 1, the
/// whole screen laid out as the chapter's first frame.
class SandboxScenePainter extends CustomPainter {
  SandboxScenePainter(this.art, this.scene, {this.open = 0});

  final SandboxArt art;
  final SandboxScene scene;
  final double open;

  static final Paint _pixel = Paint()
    ..filterQuality = FilterQuality.none
    ..isAntiAlias = false;

  void _image(Canvas canvas, String name, Rect to) {
    final image = art.scene(name);
    canvas.drawImageRect(
        image,
        Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        to,
        _pixel);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.save();
    canvas.clipRect(rect);
    final w = size.width, h = size.height;
    _sky(canvas, rect, scene);
    if (scene == SandboxScene.dusk) {
      // Golden hour on the left turning into Midnight on the right.
      canvas.saveLayer(rect, Paint());
      _sky(canvas, rect, SandboxScene.midnight);
      _image(canvas, 'night_stars', const Rect.fromLTWH(0, -20, 390, 570));
      canvas.drawRect(
          rect,
          Paint()
            ..blendMode = BlendMode.dstIn
            ..shader = ui.Gradient.linear(Offset(w * 0.35, 0),
                Offset(w * 0.85, 0), [RecapColors.clear, RecapColors.opaque]));
      canvas.restore();
    }

    /// Something that sits at [tile] in a tile and [full] on the screen.
    void prop(String name, Rect tile, [Rect? full]) =>
        _image(canvas, name, Rect.lerp(tile, full ?? tile, open)!);

    switch (scene) {
      case SandboxScene.openSky:
        prop('open_cloud', Rect.fromLTWH(w * 0.5, 4, 56, 19),
            const Rect.fromLTWH(30, 58, 96, 33));
        prop('open_cloud', Rect.fromLTWH(w - 40, 30, 48, 17),
            const Rect.fromLTWH(230, 96, 72, 25));
        prop('open_sun', Rect.fromLTWH(w * 0.62, 30, 0, 0),
            const Rect.fromLTWH(274, 54, 52, 52));
      case SandboxScene.spring:
        prop('spring_branch', Rect.fromLTWH(w - 104, 0, 104, 62),
            const Rect.fromLTWH(220, 52, 130, 78));
      case SandboxScene.goldenHour:
        prop('golden_cloud', const Rect.fromLTWH(150, 6, 96, 21),
            const Rect.fromLTWH(30, 62, 96, 21));
        prop('golden_sun', Rect.fromLTWH(w * 0.58, h - 40, 52, 36),
            const Rect.fromLTWH(262, 54, 76, 52));
      case SandboxScene.lilac:
        prop('lilac_cloud', const Rect.fromLTWH(150, 4, 72, 25));
        prop('lilac_sparkle', Rect.fromLTWH(w - 100, 8, 20, 20));
        prop('lilac_tree', Rect.fromLTWH(w * 0.52, h - 60, 42, 58));
      case SandboxScene.dusk:
        break;
      case SandboxScene.midnight:
        _image(canvas, 'night_stars', const Rect.fromLTWH(0, -20, 390, 570));
        prop('night_moon', Rect.fromLTWH(w * 0.55, 8, 28, 28),
            const Rect.fromLTWH(274, 54, 52, 52));
    }

    final land = art.scene(switch (scene) {
      SandboxScene.openSky => 'open_land',
      SandboxScene.spring => 'spring_land',
      SandboxScene.goldenHour || SandboxScene.dusk => 'golden_land',
      SandboxScene.lilac => 'lilac_land',
      SandboxScene.midnight => 'night_land',
    });
    final top = h - (14 + (72 - 14) * open);
    canvas.drawImageRect(
        land,
        Rect.fromLTWH(0, 0, land.width.toDouble(), land.height.toDouble()),
        Rect.fromLTWH(0, top, land.width / 3, land.height / 3),
        _pixel);
    if (scene == SandboxScene.openSky) {
      _image(canvas, 'open_ground',
          Rect.fromLTWH(290, top - 4, 20 * open, 28 * open));
    }
    if (scene == SandboxScene.spring) {
      _image(canvas, 'spring_ground',
          Rect.fromLTWH(180, top - 8, 20 * open, 28 * open));
    }
    canvas.restore();
  }

  void _sky(Canvas canvas, Rect rect, SandboxScene of) {
    canvas.drawRect(
        rect,
        Paint()
          ..shader = ui.Gradient.linear(rect.topLeft, rect.bottomLeft,
              sandboxTheme(of).sky, RecapColors.skyStops));
  }

  @override
  bool shouldRepaint(SandboxScenePainter old) =>
      old.open != open || old.scene != scene;
}
