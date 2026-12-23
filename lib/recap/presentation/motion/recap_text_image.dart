import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';

/// One line of live text, rasterised once so it can glide and fade smoothly.
class RecapTextImage {
  RecapTextImage(String text, TextStyle style, {double textScale = 1}) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      textScaler: TextScaler.linear(textScale),
    )..layout();
    size = Size(painter.width + _bleed, painter.height + _bleed);
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..scale(_density);
    painter.paint(canvas, Offset.zero);
    final picture = recorder.endRecording();
    _image = picture.toImageSync(
        (size.width * _density).ceil(), (size.height * _density).ceil());
    picture.dispose();
    width = painter.width;
    height = painter.height;
    painter.dispose();
  }

  static const double _density = 4;
  static const double _bleed = 14;

  late final Size size;

  /// The laid-out text, without the room left for shadows.
  late final double width, height;
  late final ui.Image _image;
  final Paint _paint = Paint()..filterQuality = FilterQuality.medium;

  void paint(Canvas canvas, Offset topLeft,
      {double opacity = 1, ui.ImageFilter? filter}) {
    if (opacity <= 0) return;
    _paint
      ..color = RecapColors.opaque.withValues(alpha: opacity.clamp(0, 1))
      ..imageFilter = filter;
    canvas.drawImageRect(
      _image,
      Rect.fromLTWH(0, 0, _image.width.toDouble(), _image.height.toDouble()),
      topLeft & size,
      _paint,
    );
  }

  void dispose() => _image.dispose();
}
