import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/constants/recap_depth.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';

/// The one scene every chapter stands in: far shapes, mid shapes, haze, the
/// path, near props and the front edge, all from pre-rendered layers.
class RecapDepthScene {
  RecapDepthScene(this.images);

  final Map<String, ui.Image> images;

  static const double _scale =
      RecapDimens.designWidth / RecapDepthDimens.sceneWidth;

  final Paint _paint = Paint()
    ..filterQuality = FilterQuality.none
    ..isAntiAlias = false;

  ui.Image? _image(RecapLandSet land, String layer) =>
      images['depth_${land.name}_$layer'];

  /// Lands drawn in their own colours; the rest are always tinted.
  static const Set<RecapLandSet> _painted = {
    RecapLandSet.open,
    RecapLandSet.hyd,
    RecapLandSet.hood,
  };

  /// Repeats [image] across [view], every other copy mirrored so no edge shows.
  void _band(Canvas canvas, ui.Image image, Rect view, double bottom,
      double travel, double alpha,
      [Color? tint]) {
    if (alpha <= 0) return;
    final width = image.width * _scale, height = image.height * _scale;
    _paint
      ..color = RecapColors.opaque.withValues(alpha: alpha.clamp(0, 1))
      ..colorFilter =
          tint == null ? null : ColorFilter.mode(tint, BlendMode.srcIn);
    final from = Rect.fromLTWH(
        0, 0, image.width.toDouble(), image.height.toDouble());
    for (var i = ((view.left + travel) / width).floor();
        i * width - travel < view.right;
        i++) {
      final x = i * width - travel;
      canvas.save();
      canvas.translate(i.isOdd ? x + width : x, bottom - height);
      if (i.isOdd) canvas.scale(-1, 1);
      canvas.drawImageRect(
          image, from, Rect.fromLTWH(0, 0, width + 0.5, height), _paint);
      canvas.restore();
    }
    _paint.colorFilter = null;
  }

  Color _shape(RecapTheme theme, double amount) => Color.lerp(
      theme.sky[2],
      theme.isNight ? RecapDepthTints.nightShade : theme.ink,
      amount)!;

  /// Sky's-hue layers: far, mid and haze. [own] is how much of the land's own
  /// colouring shows over the tint of [theme]'s sky.
  void back(Canvas canvas, Rect view, double height, double scroll,
      RecapLandSet land, RecapTheme theme,
      {double own = 1,
      double alpha = 1,
      double mist = 0,
      int windows = 0}) {
    final painted = _painted.contains(land);
    void layer(String name, double speed, Color tint) {
      final image = _image(land, name);
      if (image == null) return;
      final travel = scroll * speed;
      if (!painted || own < 1) {
        _band(canvas, image, view, height, travel, alpha, tint);
      }
      if (painted) _band(canvas, image, view, height, travel, alpha * own);
    }

    layer('far', RecapDepthDimens.farSpeed,
        _shape(theme, RecapDepthTints.far));
    layer('mid', RecapDepthDimens.midSpeed,
        _shape(theme, RecapDepthTints.mid));
    _windows(canvas, view, height, scroll, windows, alpha);
    final haze = Color.lerp(
        theme.sky.last, RecapDepthTints.light, RecapDepthTints.haze)!;
    layer('haze', RecapDepthDimens.hazeSpeed, haze);
    final image = _image(land, 'haze');
    if (mist > 0 && image != null) {
      _band(canvas, image, view, height - 36,
          scroll * RecapDepthDimens.hazeSpeed + 90, mist * 0.6, haze);
    }
  }

  /// One lit window for each person, among the mid layer's buildings.
  void _windows(Canvas canvas, Rect view, double height, double scroll,
      int count, double alpha) {
    const spots = [
      (150.0, 196.0), (306.0, 214.0), (42.0, 208.0), (228.0, 182.0), //
      (90.0, 230.0), (262.0, 236.0), (188.0, 222.0), (330.0, 188.0),
    ];
    const every = RecapDimens.designWidth * 2;
    final travel = scroll * RecapDepthDimens.midSpeed;
    _paint.color = RecapDepthTints.window.withValues(alpha: alpha);
    for (final (x, up) in spots.take(count)) {
      final left = (x - travel) % every;
      canvas.drawRect(Rect.fromLTWH(left, height - up, 8, 10), _paint);
    }
  }

  /// The path and the front edge. [drop] sinks them out of view.
  void floor(Canvas canvas, Rect view, double height, double scroll,
      RecapLandSet land,
      {double alpha = 1, double drop = 0}) {
    final path = _image(land, 'path'), front = _image(land, 'front');
    if (path != null) {
      _band(
          canvas,
          path,
          view,
          height -
              (RecapDepthDimens.sceneHeight - RecapDepthDimens.pathBottom) *
                  _scale +
              drop,
          scroll,
          alpha);
    }
    if (front != null) {
      _band(canvas, front, view, height + drop,
          scroll * RecapDepthDimens.frontSpeed, alpha);
    }
  }

  /// One near prop at [left], its foot on the path.
  void prop(Canvas canvas, double height, RecapLandSet land, int index,
      double left, double alpha) {
    final image = _image(land, 'prop$index');
    if (image == null || alpha <= 0) return;
    final size = Size(image.width * _scale, image.height * _scale);
    final bottom = height -
        (RecapDepthDimens.sceneHeight - RecapDepthDimens.propBottom) * _scale;
    _paint.color = RecapColors.opaque.withValues(alpha: alpha.clamp(0, 1));
    canvas.drawImageRect(
        image,
        Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        Offset(left, bottom - size.height) & size,
        _paint);
  }

  /// At most two near props, gone before they can reach Torty.
  void props(Canvas canvas, double height, double scroll, RecapLandSet land,
      {double alpha = 1}) {
    for (final (i, at) in RecapDepthDimens.propAt.indexed) {
      const every = RecapDepthDimens.propEvery;
      final left = (at - scroll + 100) % every - 100;
      final clear = ((left - RecapDepthDimens.propClear) /
              RecapDepthDimens.propFade)
          .clamp(0.0, 1.0);
      prop(canvas, height, land, i, left, alpha * clear);
    }
  }
}
