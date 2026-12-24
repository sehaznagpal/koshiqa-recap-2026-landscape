import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';

const double _density = 4;
const double _bleed = 16;

/// Live text rasterised once in white, then tinted as it is painted so it can
/// follow the scene's colours.
class RecapTextImage {
  RecapTextImage(String text, TextStyle style,
      {double textScale = 1, bool pad = false})
      : this._(text, style, textScale, null, pad ? 8 : 0);

  /// Only the top edge of the glyphs, [shine] units deep.
  RecapTextImage.shine(String text, TextStyle style, double shine)
      : this._(text, style, 1, shine, 0);

  RecapTextImage._(
      String text, TextStyle style, double textScale, double? shine,
      this._pad) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      textScaler: TextScaler.linear(textScale),
    )..layout();
    width = painter.width;
    height = painter.height;
    size = Size(width + _bleed, height + _bleed);
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..scale(_density);
    canvas.translate(_pad, _pad);
    painter.paint(canvas, Offset.zero);
    if (shine != null) {
      canvas.saveLayer(null, Paint()..blendMode = BlendMode.dstOut);
      painter.paint(canvas, Offset(0, shine));
      canvas.restore();
    }
    final picture = recorder.endRecording();
    _image = picture.toImageSync(
        (size.width * _density).ceil(), (size.height * _density).ceil());
    picture.dispose();
    painter.dispose();
  }

  final double _pad;
  late final Size size;
  late final double width, height;
  late final ui.Image _image;
  final Paint _paint = Paint()..filterQuality = FilterQuality.medium;

  void paint(Canvas canvas, Offset topLeft, Color color, [double opacity = 1]) {
    if (opacity <= 0) return;
    _paint
      ..color = RecapColors.opaque.withValues(alpha: opacity.clamp(0, 1))
      ..colorFilter = ColorFilter.mode(color, BlendMode.srcIn);
    canvas.drawImageRect(
      _image,
      Rect.fromLTWH(0, 0, _image.width.toDouble(), _image.height.toDouble()),
      (topLeft - Offset(_pad, _pad)) & size,
      _paint,
    );
  }

  /// The first and last inked rows, as shares of the line box.
  Future<(double, double)> inkRows() async {
    final data = await _image.toByteData();
    final w = _image.width;
    int? first;
    var last = 0;
    for (var y = 0; y < _image.height; y++) {
      for (var x = 0; x < w; x++) {
        if (data!.getUint8((y * w + x) * 4 + 3) > 127) {
          first ??= y;
          last = y + 1;
          break;
        }
      }
    }
    final box = height * _density;
    return ((first ?? 0) / box, last / box);
  }

  void dispose() => _image.dispose();
}
