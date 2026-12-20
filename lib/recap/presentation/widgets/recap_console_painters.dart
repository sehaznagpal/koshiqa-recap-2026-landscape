import 'package:flutter/material.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';

const double _u = RecapDimens.px;

void _block(
    Canvas canvas, Color color, double x, double y, double w, double h) {
  canvas.drawRect(
    Rect.fromLTWH(x, y, w, h),
    Paint()
      ..isAntiAlias = false
      ..color = color,
  );
}

/// The quiet checker behind the console.
class RecapCheckerPainter extends CustomPainter {
  const RecapCheckerPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const cell = _u * 8;
    _block(canvas, RecapColorsC.backdrop, 0, 0, size.width, size.height);
    for (var row = 0; row * cell < size.height; row++) {
      for (var col = row % 2; col * cell < size.width; col += 2) {
        _block(canvas, RecapColorsC.backdropCheck, col * cell, row * cell, cell,
            cell);
      }
    }
  }

  @override
  bool shouldRepaint(RecapCheckerPainter old) => false;
}

/// D-pad, two buttons, two pills and a speaker. Decoration only.
class RecapControlsPainter extends CustomPainter {
  const RecapControlsPainter({required this.pressed});
  final bool pressed;

  /// Pixel rows of a round button, as half-widths in units.
  static const List<int> _round = [2, 4, 5, 5, 6, 6, 6, 5, 5, 4, 2];

  @override
  void paint(Canvas canvas, Size size) {
    final cy = (size.height / 2 / _u).round() * _u;
    final pad = 14 * _u;
    _block(canvas, RecapColorsC.outline, pad - _u * 11, cy - _u * 4, _u * 22,
        _u * 8);
    _block(canvas, RecapColorsC.outline, pad - _u * 4, cy - _u * 11, _u * 8,
        _u * 22);
    _block(
        canvas, RecapColorsC.pad, pad - _u * 10, cy - _u * 3, _u * 20, _u * 6);
    _block(
        canvas, RecapColorsC.pad, pad - _u * 3, cy - _u * 10, _u * 6, _u * 20);
    _button(canvas, size.width - _u * 8, cy - _u * 2, pressed);
    _button(canvas, size.width - _u * 23, cy + _u * 6, false);
    final mid = (size.width / 2 / _u).round() * _u;
    for (final x in [mid - _u * 11, mid + _u]) {
      _block(canvas, RecapColorsC.mid, x, size.height - _u * 4, _u * 9, _u * 2);
    }
    for (var line = 0; line < 4; line++) {
      for (var i = 0; i < 5; i++) {
        _block(
          canvas,
          RecapColorsC.shellShade,
          size.width - _u * 20 + (line * 4 + i) * _u,
          size.height - (i + 1) * _u,
          _u,
          _u,
        );
      }
    }
  }

  void _button(Canvas canvas, double x, double y, bool down) {
    void disc(double top, Color color, int grow) {
      for (var i = 0; i < _round.length; i++) {
        final half = (_round[i] + grow) * _u;
        _block(canvas, color, x - half, top + i * _u, half * 2, _u);
      }
    }

    final top = y - _u * 6 + (down ? _u * 2 : 0);
    if (!down) disc(top + _u * 2, RecapColorsC.buttonShade, 0);
    disc(top - _u / 2, RecapColorsC.outline, 1);
    disc(top, RecapColorsC.button, 0);
    _block(canvas, RecapColorsC.shellLight, x - _u * 3, top + _u * 2, _u, _u);
  }

  @override
  bool shouldRepaint(RecapControlsPainter old) => old.pressed != pressed;
}

/// Ground ticks under the single LCD ground line.
class RecapTicksPainter extends CustomPainter {
  const RecapTicksPainter(this.distance);
  final int distance;

  @override
  void paint(Canvas canvas, Size size) {
    const gap = 12;
    for (var x = -(distance % gap) * _u; x < size.width; x += gap * _u) {
      _block(canvas, RecapColorsC.soft, x, _u * 2, _u * 3, _u / 2);
    }
  }

  @override
  bool shouldRepaint(RecapTicksPainter old) => old.distance != distance;
}
