import 'package:flutter/material.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/constants/recap_strings.dart';

/// The hero number. Digits roll and settle from left to right. The size comes
/// from the final value, so it never resizes and always fits on one line.
class RecapRollingNumber extends StatefulWidget {
  const RecapRollingNumber({
    super.key,
    required this.value,
    required this.style,
    required this.onDone,
  });

  final int value;
  final TextStyle style;
  final VoidCallback onDone;

  @override
  State<RecapRollingNumber> createState() => _RecapRollingNumberState();
}

class _RecapRollingNumberState extends State<RecapRollingNumber>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: RecapDimens.countUp);

  @override
  void initState() {
    super.initState();
    _controller.forward().then((_) {
      if (mounted) widget.onDone();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Size _measure(String text, TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final size = painter.size;
    painter.dispose();
    return size;
  }

  @override
  Widget build(BuildContext context) {
    final text = RecapStrings.number(widget.value);
    return LayoutBuilder(
      builder: (context, constraints) {
        final style = widget.style.copyWith(
          fontSize: RecapDimens.numberSizes.firstWhere(
            (size) =>
                _measure(text, widget.style.copyWith(fontSize: size)).width <=
                constraints.maxWidth - RecapDimens.gapSm,
            orElse: () => RecapDimens.numberSizes.last,
          ),
        );
        return Semantics(
          label: text,
          excludeSemantics: true,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (_, __) => _controller.isCompleted
                ? Text(text, style: style, maxLines: 1, softWrap: false)
                : _rolling(text, style),
          ),
        );
      },
    );
  }

  Widget _rolling(String text, TextStyle style) {
    final step = (_controller.value * RecapDimens.countSteps).floor();
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < text.length; i++)
            _cell(text[i], i / text.length, step, style),
        ],
      ),
    );
  }

  Widget _cell(String char, double order, int step, TextStyle style) {
    final digit = int.tryParse(char);
    final settled = _controller.value >= 0.4 + 0.6 * order;
    if (digit == null || settled) return Text(char, style: style);
    final size = _measure('0', style);
    final shown = (digit + step) % 10;
    final half = step.isOdd ? size.height / 2 : 0.0;
    return SizedBox.fromSize(
      size: size,
      child: ClipRect(
        child: Stack(
          children: [
            Positioned(top: -half, child: Text('$shown', style: style)),
            Positioned(
              top: size.height - half,
              child: Text('${(shown + 1) % 10}', style: style),
            ),
          ],
        ),
      ),
    );
  }
}
