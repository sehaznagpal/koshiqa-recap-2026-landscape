import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';

/// The sky, the low land and Torty. Text is never drawn here.
class RecapStage {
  RecapStage(this.art);

  final RecapArt art;
  final Paint _sky = Paint();
  final Paint _fade = Paint();
  final Paint _soft = Paint()..isAntiAlias = false;
  final Paint _pixel = Paint()
    ..filterQuality = FilterQuality.none
    ..isAntiAlias = false;
  double _shaderHeight = 0;
  late ui.Gradient _day, _golden;

  static const double _w = RecapDimens.designWidth;

  /// Top of the tallest grass.
  static double landTop(double height) => height * (1 - RecapDimens.landShare);

  /// Design units per art pixel of Torty.
  static double tortyUnit(double height) =>
      height * RecapDimens.tortyShare / RecapDimens.tortyArtHeight;

  static double tortyHeadTop(double height) =>
      landTop(height) +
      RecapDimens.soleDepth -
      height * RecapDimens.tortyShare -
      2;

  /// [golden] blends Open sky into Golden hour. [scroll] is how far the land
  /// has travelled and [drift] moves the clouds.
  void paint(Canvas canvas, double height,
      {double golden = 0, double scroll = 0, double drift = 0}) {
    if (_shaderHeight != height) {
      _shaderHeight = height;
      _day = _gradient(RecapColors.skyDay, height);
      _golden = _gradient(RecapColors.skyGolden, height);
    }
    final full = Rect.fromLTWH(0, 0, _w, height);
    _skyLayer(canvas, full, _day, 1);
    if (golden > 0) _skyLayer(canvas, full, _golden, golden);

    final top = landTop(height);
    // The sun is part of golden hour and never moves.
    if (golden > 0) {
      _image(
          canvas, art.sunGolden, Rect.fromLTWH(284, top - 40, 76, 52), golden);
    }
    final travel = drift * 1.6 + scroll * 0.04;
    _cloud(canvas, 40 - travel, tortyHeadTop(height) - 12, 128, 44, golden);
    _cloud(
        canvas, 292 - travel * 0.7, tortyHeadTop(height) + 14, 88, 30, golden,
        flat: true);

    final landY = top - RecapDimens.landCrest;
    if (golden < 1) {
      _land(canvas, art.landDay, RecapColors.landDay, landY, height, scroll);
    }
    if (golden <= 0) return;
    // Faded as one layer, so overlapping pieces cannot show through.
    if (golden < 1) {
      _fade.color = RecapColors.opaque.withValues(alpha: golden);
      canvas.saveLayer(Rect.fromLTRB(0, landY, _w, height), _fade);
    }
    _land(
        canvas, art.landGolden, RecapColors.landGolden, landY, height, scroll);
    if (golden < 1) canvas.restore();
  }

  void torty(Canvas canvas, double height, RecapPose pose, double x) {
    final unit = tortyUnit(height);
    _image(
      canvas,
      art.torty[pose.index],
      Rect.fromLTWH(
        x - RecapDimens.tortyCanvasWidth / 2 * unit,
        landTop(height) + RecapDimens.soleDepth - RecapDimens.tortySole * unit,
        RecapDimens.tortyCanvasWidth * unit,
        RecapDimens.tortyCanvasHeight * unit,
      ),
      1,
    );
  }

  ui.Gradient _gradient(List<Color> colors, double height) =>
      ui.Gradient.linear(
          Offset.zero, Offset(0, height), colors, RecapColors.skyStops);

  void _skyLayer(Canvas canvas, Rect rect, ui.Gradient sky, double alpha) {
    _sky
      ..shader = sky
      ..color = RecapColors.opaque.withValues(alpha: alpha);
    canvas.drawRect(rect, _sky);
  }

  void _image(Canvas canvas, ui.Image image, Rect to, double alpha) {
    _pixel.color = RecapColors.opaque.withValues(alpha: alpha);
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      to,
      _pixel,
    );
  }

  void _cloud(Canvas canvas, double x, double y, double width, double height,
      double golden,
      {bool flat = false}) {
    const loop = _w + 170;
    final left = (x + 140) % loop - 140;
    final to = Rect.fromLTWH(left, y, width, height);
    final dayAlpha = (flat ? 0.6 : 0.85) * (1 - golden);
    if (dayAlpha > 0) _image(canvas, art.cloudDay, to, dayAlpha);
    if (golden > 0) {
      _image(
          canvas,
          art.cloudGolden,
          Rect.fromLTWH(left, y + height * 0.2, width, width * 32 / 144),
          golden * 0.9);
    }
  }

  /// The grass strip, then its speckled body repeated down to the screen edge,
  /// shifted each time so the pattern does not line up.
  void _land(Canvas canvas, ui.Image image, Color base, double y, double height,
      double scroll) {
    final imageScale = image.height / RecapDimens.landHeight;
    final body = Rect.fromLTRB(0, _bodyTop * imageScale, image.width.toDouble(),
        _bodyBottom * imageScale);
    const bodyHeight = _bodyBottom - _bodyTop;
    _soft.color = base;
    canvas.drawRect(Rect.fromLTRB(0, y + _bodyBottom - 1, _w, height), _soft);
    _pixel.color = RecapColors.opaque;
    var row = 0;
    for (var top = y; top < height; row++) {
      final source =
          row == 0 ? Rect.fromLTRB(0, 0, body.right, body.bottom) : body;
      final rowHeight = row == 0 ? _bodyBottom : bodyHeight;
      for (var x = -((scroll + row * 290) % RecapDimens.landWidth);
          x < _w;
          x += RecapDimens.landWidth) {
        canvas.drawImageRect(
          image,
          source,
          Rect.fromLTWH(x, top, RecapDimens.landWidth + 0.5, rowHeight),
          _pixel,
        );
      }
      top += rowHeight;
    }
  }

  static const double _bodyTop = 20;
  static const double _bodyBottom = 64;
}
