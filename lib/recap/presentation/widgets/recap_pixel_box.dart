import 'package:flutter/material.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';

/// A box with a one-unit border and notched pixel corners.
class RecapPixelBox extends StatelessWidget {
  const RecapPixelBox({
    super.key,
    required this.fill,
    required this.border,
    this.child,
    this.padding = const EdgeInsets.all(RecapDimens.gapLg),
  });

  final Color fill, border;
  final Widget? child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => CustomPaint(
        painter: _RecapBoxPainter(fill, border),
        child: Padding(padding: padding, child: child),
      );
}

class _RecapBoxPainter extends CustomPainter {
  const _RecapBoxPainter(this.fill, this.border);
  final Color fill, border;

  @override
  void paint(Canvas canvas, Size size) {
    const u = RecapDimens.px;
    final w = size.width, h = size.height;
    final paint = Paint()
      ..isAntiAlias = false
      ..color = fill;
    canvas.drawRect(Rect.fromLTWH(u, u, w - u * 2, h - u * 2), paint);
    paint.color = border;
    canvas
      ..drawRect(Rect.fromLTWH(u, 0, w - u * 2, u), paint)
      ..drawRect(Rect.fromLTWH(u, h - u, w - u * 2, u), paint)
      ..drawRect(Rect.fromLTWH(0, u, u, h - u * 2), paint)
      ..drawRect(Rect.fromLTWH(w - u, u, u, h - u * 2), paint);
  }

  @override
  bool shouldRepaint(_RecapBoxPainter old) =>
      old.fill != fill || old.border != border;
}

class RecapPixelButton extends StatelessWidget {
  const RecapPixelButton({
    super.key,
    required this.label,
    required this.fill,
    required this.border,
    required this.style,
    required this.onTap,
  });

  final String label;
  final Color fill, border;
  final TextStyle style;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        child: GestureDetector(
          onTap: onTap,
          child: RecapPixelBox(
            fill: fill,
            border: border,
            padding: const EdgeInsets.symmetric(
              horizontal: RecapDimens.gapXl,
              vertical: RecapDimens.gapMd,
            ),
            child: Text(label, style: style, textAlign: TextAlign.center),
          ),
        ),
      );
}
