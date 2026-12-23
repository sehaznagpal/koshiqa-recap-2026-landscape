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

/// Everyone and everything that joins Torty on the land, drawn behind him.
class RecapCrowdView {
  RecapCrowdView(this.crowd, this.stage);

  final RecapCrowd crowd;
  final RecapStage stage;

  static const double _w = RecapDimens.designWidth;

  /// Where the seven who join him settle.
  static const List<double> _team = [20, 136, 168, 200, 232, 266, 312];
  static const List<double> _followers = [22, 58, 94];
  static const List<double> _many = [
    14, 156, 318, 46, 192, 262, 110, 334, 228, 80, 292, 174 //
  ];

  void paint(Canvas canvas, double t, double height, double leaveAt) {
    switch (crowd.kind) {
      case RecapCrowdKind.join:
        _join(canvas, t, height, leaveAt);
      case RecapCrowdKind.followers:
        _follow(canvas, t, height);
      case RecapCrowdKind.grove:
        _follow(canvas, t, height);
        _grove(canvas, t, height);
      case RecapCrowdKind.multitude:
        _multitude(canvas, t, height);
      case RecapCrowdKind.forest:
        _forest(canvas, t, height);
        _multitude(canvas, t, height);
    }
  }

  /// One of the others, smaller and a little behind, out of step.
  void _walker(Canvas canvas, double x, double feet, int phase,
      {double alpha = 1, bool left = false}) {
    final moving = stage.world.speed > 0;
    final frame = moving
        ? (stage.world.scroll / RecapDimens.stride + phase * 3).floor() % 8
        : 2;
    const size = RecapDimens.walker;
    canvas.save();
    if (left) {
      canvas.translate(x * 2, 0);
      canvas.scale(-1, 1);
    }
    stage.image(
        canvas,
        stage.art.walkers[frame],
        Offset(x - size.width / 2, feet - size.height + 2) & size,
        alpha);
    canvas.restore();
  }

  void _glow(Canvas canvas, Offset centre, double reach, double alpha) {
    if (alpha <= 0) return;
    canvas.drawCircle(
        centre,
        reach,
        Paint()
          ..shader = ui.Gradient.radial(centre, reach, [
            RecapColors.lantern.withValues(alpha: 0.55 * alpha),
            RecapColors.lantern.withValues(alpha: 0),
          ]));
  }

  void _join(Canvas canvas, double t, double height, double leaveAt) {
    final feet = RecapStage.feet(height) - 6;
    // They drift back and fade before the next screen.
    final drift = max(0.0, t - (leaveAt - 0.6));
    final alpha = 1 - recapSpan(t, leaveAt - 0.2, leaveAt + 0.7);
    for (var i = 0; i < _team.length; i++) {
      final from = crowd.from + i * RecapTimings.joinStagger;
      if (t < from) continue;
      final home = _team[i];
      final start = home < 73 ? -50.0 : _w + 50;
      final p = Curves.easeOut.transform(recapSpan(t, from, from + 0.9));
      _walker(canvas, start + (home - start) * p - drift * 90,
          feet - (i.isOdd ? 6 : 0), i,
          alpha: alpha, left: home >= 73 && p < 0.95);
    }
  }

  void _follow(Canvas canvas, double t, double height) {
    final feet = RecapStage.feet(height) - 8;
    for (var i = 0; i < _followers.length; i++) {
      final from = crowd.from + i * 0.35;
      final on = recapSpan(t, from, from + 0.4);
      if (on <= 0) continue;
      final x = _followers[i];
      final y = feet - (i == 1 ? 7 : 0);
      _glow(canvas, Offset(x + 14, y - 34), 30, on);
      _walker(canvas, x, y, i + 1, alpha: recapSpan(t, from + 0.15, from + 0.6));
    }
  }

  void _multitude(Canvas canvas, double t, double height) {
    final feet = RecapStage.feet(height);
    for (var i = 0; i < _many.length; i++) {
      final from = crowd.from + i * 0.18;
      final alpha = recapSpan(t, from, from + 0.6);
      if (alpha <= 0) continue;
      final y = feet - (i < 6 ? 18 : 7);
      _walker(canvas, _many[i], y, i, alpha: alpha);
      _glow(canvas, Offset(_many[i] + 14, y - 32), 22, alpha);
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
