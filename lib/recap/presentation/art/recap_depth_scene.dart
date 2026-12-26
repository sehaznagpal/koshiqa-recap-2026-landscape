import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/constants/recap_depth.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';

/// How far one land has slid over another, and whether this is the one coming.
typedef RecapSlide = (double, bool);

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
    RecapLandSet.assam,
    RecapLandSet.snow,
    RecapLandSet.bloom,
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
    final from =
        Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble());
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

  Color _shape(RecapTheme theme, double amount) => Color.lerp(theme.sky[2],
      theme.isNight ? RecapDepthTints.nightShade : theme.ink, amount)!;

  /// The shade of [theme]'s sky that background objects are drawn in.
  Color propShade(RecapTheme theme) => _shape(theme, RecapDepthTints.props);

  /// Everything behind the path: far, mid, background props and mist. [own] is
  /// how much of the land's own colouring shows over the tint of [theme]'s
  /// sky.
  void back(Canvas canvas, Rect view, double height, double scroll,
      RecapLandSet land, RecapTheme theme,
      {double own = 1,
      double alpha = 1,
      double mist = 0,
      int windows = 0,
      double lit = 1,
      Offset? litFrom,
      bool mistOver = true,
      RecapSlide? slide}) {
    final painted = _painted.contains(land);
    void layer(String name, double speed, Color tint, double drop) {
      final image = _image(land, name);
      if (image == null) return;
      final travel = scroll * speed;
      final bottom = height + drop * _scale;
      void band(ui.Image image) {
        if (!painted || own < 1) {
          _band(canvas, image, view, bottom, travel, alpha, tint);
        }
        if (painted) _band(canvas, image, view, bottom, travel, alpha * own);
      }

      _slid(canvas, view, slide, speed, () {
        final dark = lit < 1 ? _image(land, '${name}_off') : null;
        if (dark == null) return band(image);
        band(dark);
        _swept(canvas, view, lit, litFrom, () => band(image));
      });
    }

    layer('far', RecapDepthDimens.farSpeed, _shape(theme, RecapDepthTints.far),
        RecapDepthDimens.backDrop);
    layer('mid', RecapDepthDimens.midSpeed, _shape(theme, RecapDepthTints.mid),
        RecapDepthDimens.backDrop);
    _windows(canvas, view, height, scroll, windows, alpha);
    layer('backprops', RecapDepthDimens.propSpeed, propShade(theme), 0);
    final lights = _image(land, 'lights');
    if (lights != null) {
      _slid(
          canvas,
          view,
          slide,
          RecapDepthDimens.propSpeed,
          () => _swept(
              canvas,
              view,
              lit,
              litFrom,
              () => _band(canvas, lights, view, height,
                  scroll * RecapDepthDimens.propSpeed, alpha)));
    }
    if (mistOver) {
      this.mist(canvas, view, height, scroll, land, theme,
          alpha: alpha, winter: mist);
    }
  }

  /// Shows what [draw] draws only as far as the light has reached, with a soft
  /// edge: spreading out [from] a point, or sweeping left to right.
  void _swept(Canvas canvas, Rect view, double lit, Offset? from,
      VoidCallback draw) {
    if (lit >= 1) return draw();
    if (lit <= 0) return;
    const soft = 120.0;
    const colours = [RecapColors.opaque, RecapColors.clear];
    final ui.Gradient light;
    if (from == null) {
      final edge = view.left + (view.width + soft) * lit;
      light = ui.Gradient.linear(
          Offset(edge - soft, 0), Offset(edge, 0), colours);
    } else {
      final farthest = [
        view.topLeft,
        view.topRight,
        view.bottomLeft,
        view.bottomRight,
      ].map((corner) => (corner - from).distance).reduce(max);
      final reach = (farthest + soft) * lit;
      light = ui.Gradient.radial(from, reach,
          [RecapColors.opaque, ...colours], [0, max(0, reach - soft) / reach, 1]);
    }
    canvas.saveLayer(view, Paint());
    draw();
    canvas.drawRect(
        view,
        Paint()
          ..blendMode = BlendMode.dstIn
          ..shader = light);
    canvas.restore();
  }

  /// Draws a layer only on its own side of the seam as one land slides in
  /// over another, nearer layers leading the far ones.
  void _slid(Canvas canvas, Rect view, RecapSlide? slide, double speed,
      VoidCallback draw) {
    if (slide == null) {
      draw();
      return;
    }
    const soft = 80.0;
    final (progress, incoming) = slide;
    final eased = progress * progress * (3 - 2 * progress);
    final led = pow(eased, 1.6 - speed).toDouble();
    final edge = view.right + soft - led * (view.width + soft * 2);
    canvas.saveLayer(view, Paint());
    draw();
    canvas.drawRect(
        view,
        Paint()
          ..blendMode = BlendMode.dstIn
          ..shader = ui.Gradient.linear(
              Offset(edge - soft / 2, 0),
              Offset(edge + soft / 2, 0),
              incoming
                  ? const [RecapColors.clear, RecapColors.opaque]
                  : const [RecapColors.opaque, RecapColors.clear]));
    canvas.restore();
  }

  /// The mist over the foot of everything behind the path.
  void mist(Canvas canvas, Rect view, double height, double scroll,
      RecapLandSet land, RecapTheme theme,
      {double alpha = 1, double winter = 0, RecapSlide? slide}) {
    final image = _image(land, 'haze');
    if (image == null) return;
    final tint = Color.lerp(
        theme.sky.last, RecapDepthTints.light, RecapDepthTints.haze)!;
    final drop = land == RecapLandSet.hood
        ? RecapDepthDimens.hoodMistDrop
        : land == RecapLandSet.assam
            // Low enough to leave the ferry clear.
            ? RecapDepthDimens.assamMistDrop
            : RecapDepthDimens.mistDrop;
    final bottom = height + drop * _scale;
    final travel = scroll * RecapDepthDimens.hazeSpeed;
    final painted = _painted.contains(land);
    final own = land == RecapLandSet.open
        ? theme.sky.first == RecapColors.openSky.sky.first
        : painted;
    _slid(
        canvas,
        view,
        slide,
        RecapDepthDimens.hazeSpeed,
        () => _band(
            canvas, image, view, bottom, travel, alpha, own ? null : tint));
    if (winter > 0) {
      _band(canvas, image, view, bottom - 36, travel + 90, winter * 0.6, tint);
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
      canvas.drawRect(Rect.fromLTWH(left, height - up + 29, 8, 10), _paint);
    }
  }

  /// The path and the front edge. [drop] sinks them out of view.
  void floor(
      Canvas canvas, Rect view, double height, double scroll, RecapLandSet land,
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

  /// A collectible's small shadow on the path, [bottom] being its foot.
  void shadow(Canvas canvas, double middle, double bottom, double size) {
    final paint = Paint()..color = RecapDepthDimens.shadow;
    for (final (part, y) in const [(0.73, -3.0), (0.93, -1.0), (0.73, 1.0)]) {
      canvas.drawRect(
          Rect.fromLTWH(middle - size * part / 2, bottom + y, size * part, 2),
          paint);
    }
  }
}
