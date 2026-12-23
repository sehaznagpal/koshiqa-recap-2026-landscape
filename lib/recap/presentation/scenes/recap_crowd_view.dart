import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/constants/recap_timings.dart';
import 'package:koshiqa/recap/presentation/art/recap_stage.dart';
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_script.dart';

/// The small lights and trees that keep Torty company, drawn behind him.
class RecapCrowdView {
  RecapCrowdView(this.crowd, this.stage);

  final RecapCrowd crowd;
  final RecapStage stage;

  static const double _w = RecapDimens.designWidth;

  /// Where lights settle around him, from his feet up, clear of his face. The
  /// first is the one beside him while he is alone.
  static const List<Offset> _team = [
    Offset(138, -68), Offset(160, -116), Offset(120, -146), Offset(20, -98),
    Offset(14, -46), Offset(190, -58), Offset(204, -128), Offset(46, -144), //
  ];

  /// Where the three from the Torch drift with him.
  static const List<Offset> _trio = [
    Offset(138, -92), Offset(164, -56), Offset(126, -134), //
  ];

  void paint(Canvas canvas, double t, double height, double leaveAt) {
    switch (crowd.kind) {
      case RecapCrowdKind.join:
        _join(canvas, t, height, leaveAt);
      case RecapCrowdKind.trio:
        _rise(canvas, t, height);
      case RecapCrowdKind.grove:
        _rise(canvas, t, height);
        _grove(canvas, t, height);
      case RecapCrowdKind.lanterns:
        _lanterns(canvas, t, height);
      case RecapCrowdKind.forest:
        _forest(canvas, t, height);
        _lanterns(canvas, t, height);
    }
  }

  /// A warm firefly: a soft glow round a small pixel cross.
  void _light(Canvas canvas, Offset at, int phase,
      {double alpha = 1, double reach = 16}) {
    if (alpha <= 0) return;
    final clock = stage.world.clock;
    final centre = at +
        Offset(sin(clock * 0.9 + phase * 1.7) * 4,
            cos(clock * 1.2 + phase * 2.3) * 5);
    canvas.drawCircle(
        centre,
        reach,
        Paint()
          ..shader = ui.Gradient.radial(centre, reach, [
            RecapColors.lantern.withValues(alpha: 0.6 * alpha),
            RecapColors.lantern.withValues(alpha: 0),
          ]));
    final core = Paint()
      ..isAntiAlias = false
      ..color = RecapColors.firefly.withValues(alpha: alpha);
    canvas.drawRect(
        Rect.fromCenter(center: centre, width: 8, height: 4), core);
    canvas.drawRect(
        Rect.fromCenter(center: centre, width: 4, height: 8), core);
  }

  void _join(Canvas canvas, double t, double height, double leaveAt) {
    final feet = RecapStage.feet(height);
    final fade = 1 - recapSpan(t, leaveAt - 0.2, leaveAt + 0.7);
    for (var i = 0; i < _team.length; i++) {
      final from = i == 0
          ? RecapTimings.firstLight
          : crowd.from + (i - 1) * RecapTimings.joinStagger;
      final p = Curves.easeOut.transform(recapSpan(t, from, from + 1.2));
      if (p <= 0) continue;
      final home = Offset(_team[i].dx, feet + _team[i].dy);
      // In softly from whichever side is nearer.
      final start = home + Offset(home.dx < 73 ? -60 : 90, -20);
      _light(canvas, Offset.lerp(start, home, p)!, i, alpha: p * fade);
    }
  }

  void _rise(Canvas canvas, double t, double height) {
    final feet = RecapStage.feet(height);
    final torch = Offset(154, feet - 30);
    for (var i = 0; i < _trio.length; i++) {
      final from = crowd.from + i * 0.3;
      final p = Curves.easeInOut.transform(recapSpan(t, from, from + 1.2));
      if (t < from) continue;
      final home = Offset(_trio[i].dx, feet + _trio[i].dy);
      _light(canvas, Offset.lerp(torch, home, p)!, i + 1,
          alpha: recapSpan(t, from, from + 0.3));
    }
  }

  /// Many small lights low along the horizon, going his way.
  void _lanterns(Canvas canvas, double t, double height) {
    final feet = RecapStage.feet(height);
    for (var i = 0; i < 30; i++) {
      final from = crowd.from + (i % 10) * 0.18;
      final x =
          (i * 37.0 + stage.world.clock * (7 + i % 3 * 2)) % (_w + 40) - 20;
      final y = feet - 18 - (i * 13 % 38);
      _light(canvas, Offset(x, y), i,
          alpha: recapSpan(t, from, from + 0.6), reach: 11);
    }
  }

  void _tree(Canvas canvas, double x, double feet, double tall, double grown,
      [Color? tint]) {
    if (grown <= 0) return;
    final rise = Curves.easeOutCubic.transform(grown);
    final image = stage.art.vector['round_tree']!;
    final size = Size(tall * image.width / image.height, tall * rise);
    final paint = Paint()..filterQuality = FilterQuality.none;
    if (tint != null) {
      paint.colorFilter = ColorFilter.mode(tint, BlendMode.srcIn);
    }
    canvas.drawImageRect(
        image,
        Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        Offset(x - size.width / 2, feet - size.height + 2) & size,
        paint);
  }

  /// Two trees come up ahead and pass by, never tall enough to reach his head.
  void _grove(Canvas canvas, double t, double height) {
    final feet = RecapStage.feet(height) - 2;
    for (var i = 0; i < 2; i++) {
      final from = crowd.growAt + i * RecapTimings.treeGrow;
      if (t < from) continue;
      final x = 262 + i * 62 - RecapTimings.walkSpeed * (t - crowd.growAt);
      _tree(canvas, x, feet, RecapDimens.treeHeight,
          recapSpan(t, from, from + RecapTimings.treeGrow));
    }
  }

  /// Dark shapes rising along the land behind the crowd.
  void _forest(Canvas canvas, double t, double height) {
    final feet = RecapStage.feet(height) - 14;
    for (var i = 0; i < 9; i++) {
      final x = (i * 47.0 + 20 - stage.world.scroll * 0.3) % (_w + 80) - 40;
      final from = 0.6 + ((i * 4) % 9) * 0.22;
      _tree(
          canvas,
          x,
          feet,
          RecapDimens.treeHeight - (i % 3) * 8,
          recapSpan(t, from, from + RecapTimings.treeGrow),
          RecapColors.nightTree);
    }
  }
}
