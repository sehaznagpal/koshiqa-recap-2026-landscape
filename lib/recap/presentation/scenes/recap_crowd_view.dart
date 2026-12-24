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

/// The small lights, lanterns and trees that keep Torty company, drawn behind
/// him.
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

  /// [shift] is how far Torty is from his usual place.
  void paint(Canvas canvas, double t, double height, double leaveAt,
      [double shift = 0]) {
    switch (crowd.kind) {
      case RecapCrowdKind.join:
        _join(canvas, t, height, leaveAt);
      case RecapCrowdKind.trio:
        _rise(canvas, t, height);
      case RecapCrowdKind.grove:
        _rise(canvas, t, height);
        _grove(canvas, t, height);
      case RecapCrowdKind.release ||
            RecapCrowdKind.rise ||
            RecapCrowdKind.drift:
        _sky(canvas, t, height, shift);
      case RecapCrowdKind.forest:
        _sky(canvas, t, height, shift);
        _forest(canvas, t, height);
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

  /// A small pixel sky lantern, [scale] 1 being 24 by 30. As [star] reaches 1
  /// it has shrunk to a point of light.
  void _lantern(Canvas canvas, Offset centre, double scale,
      {double alpha = 1, double star = 0}) {
    if (alpha <= 0) return;
    if (star > 0.95) {
      final twinkle = 0.75 + 0.25 * sin(stage.world.clock * 2 + centre.dx);
      canvas.drawRect(
          Rect.fromCenter(center: centre, width: 3, height: 3),
          Paint()
            ..color = RecapColors.lanternCream
                .withValues(alpha: alpha * twinkle));
      return;
    }
    final size = scale * (1 - star * 0.9);
    final reach = 30 * size + 3;
    canvas.drawCircle(
        centre,
        reach,
        Paint()
          ..shader = ui.Gradient.radial(centre, reach, [
            RecapColors.lantern.withValues(alpha: 0.4 * alpha),
            RecapColors.lantern.withValues(alpha: 0),
          ]));
    final unit = 3 * size;
    final paint = Paint()..isAntiAlias = false;
    void row(int y, int from, int to, Color colour) {
      paint.color = colour.withValues(alpha: alpha);
      canvas.drawRect(
          Rect.fromLTWH(centre.dx + (from - 4) * unit,
              centre.dy + (y - 5) * unit, (to - from) * unit, unit + 0.3),
          paint);
    }

    row(0, 2, 6, RecapColors.lanternCream);
    row(1, 1, 7, RecapColors.lanternCream);
    for (var y = 2; y < 5; y++) {
      row(y, 0, 8, RecapColors.lanternCream);
    }
    row(5, 0, 8, RecapColors.lantern);
    row(6, 1, 7, RecapColors.lantern);
    row(7, 1, 7, RecapColors.lanternOrange);
    row(8, 2, 6, RecapColors.lanternRim);
    row(9, 3, 5, RecapColors.firefly);
  }

  /// A steady scatter from 0 to 1 for lantern [i].
  double _scatter(int i, double seed) => (i * seed + 0.13) % 1;

  /// The chapter's lanterns. They run on the chapter's own clock, so they carry
  /// on from one screen to the next.
  void _sky(Canvas canvas, double t, double height, double shift) {
    final now = crowd.from + t;
    final horizon = RecapStage.feet(height) - 28;
    final head = RecapStage.headTop(height);
    final text = height * RecapDimens.headerAt;
    final reading = switch (crowd.kind) {
      RecapCrowdKind.drift => recapSpan(t, 0, 0.6),
      RecapCrowdKind.forest => 1.0,
      _ => 0.0,
    };
    // On the last screen each in turn stops and shrinks into a star.
    double starAt(int i) => crowd.kind == RecapCrowdKind.forest
        ? 1.2 + _scatter(i, 0.3819) * 2.4
        : double.infinity;
    double star(int i) => recapSpan(t, starAt(i), starAt(i) + 1.2);
    double frozen(int i) => min(now, crowd.from + starAt(i) + 1.2);

    canvas.save();
    // Never over the top bar, and up from behind the horizon.
    canvas.clipRect(Rect.fromLTRB(0, RecapDimens.skyTop, _w, height));

    if (now >= crowd.riseAt) {
      canvas.save();
      canvas.clipRect(Rect.fromLTRB(0, 0, _w, horizon));
      final span = horizon + 30 - RecapDimens.skyTop;
      for (var i = 0; i < RecapDimens.lanternCount; i++) {
        // One, then three, then all the rest.
        final born = crowd.riseAt +
            (i == 0 ? 0 : (i < 4 ? 1.3 + i * 0.12 : 2.6 + (i - 4) * 0.08));
        final age = frozen(i) - born;
        if (age <= 0) continue;
        final depth = i == 0 ? 1.0 : _scatter(i, 0.618);
        final travel = (age * (24 + 40 * depth)) % span;
        final x = 12 +
            _scatter(i, 0.7548) * (_w - 24) +
            sin(now * (0.5 + depth * 0.4) + i) * (3 + 5 * depth);
        final y = horizon + 18 - travel;
        var alpha = (0.4 + 0.6 * depth) *
            ((y - RecapDimens.skyTop) / 40).clamp(0.0, 1.0);
        // Thinner and dimmer behind the words.
        final behind = (1 - ((y - text).abs() - 100) / 50).clamp(0.0, 1.0);
        alpha *= 1 - behind * reading * (i.isOdd ? 1 : 0.75);
        _lantern(canvas, Offset(x, y), 0.3 + 0.6 * depth,
            alpha: alpha, star: star(i));
      }
      canvas.restore();
    }

    // His own: held overhead, then let go.
    final last = RecapDimens.lanternCount;
    final free = max(0.0, frozen(last) - RecapTimings.release);
    final climbed = 130 * (1 - exp(-free / 2.2)) + 10 * free;
    final at = Offset(
      RecapDimens.tortyLeft +
          48 +
          (free > 0 ? sin(free * 1.1) * 9 : shift),
      max(RecapDimens.skyTop + 24, head - 20 - climbed),
    );
    final behind =
        (1 - ((at.dy - text).abs() - 100) / 50).clamp(0.0, 1.0);
    _lantern(canvas, at, 1,
        alpha: 1 - behind * reading * 0.7, star: star(last));
    canvas.restore();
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
    final feet = RecapStage.feet(height) - RecapDimens.pathAboveFeet;
    final shade = stage.depth.propShade(stage.world.theme);
    for (var i = 0; i < 2; i++) {
      final from = crowd.growAt + i * RecapTimings.treeGrow;
      if (t < from) continue;
      final x = 262 + i * 62 - RecapTimings.walkSpeed * (t - crowd.growAt);
      _tree(canvas, x, feet, RecapDimens.treeHeight,
          recapSpan(t, from, from + RecapTimings.treeGrow), shade);
    }
  }

  /// Dark shapes rising along the land behind the crowd.
  void _forest(Canvas canvas, double t, double height) {
    final feet = RecapStage.feet(height) - RecapDimens.pathAboveFeet;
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
