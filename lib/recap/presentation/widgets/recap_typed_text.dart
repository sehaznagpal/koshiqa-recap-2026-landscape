import 'package:flutter/material.dart';
import 'package:koshiqa/recap/constants/recap_fonts.dart';

/// Text that types itself out. The full line is laid out from the start so
/// its box never changes size.
class RecapTypedText extends StatelessWidget {
  const RecapTypedText({
    super.key,
    required this.text,
    required this.count,
    required this.style,
  });

  final String text;
  final int count;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final shown = count.clamp(0, text.length);
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: text.substring(0, shown)),
          TextSpan(
            text: text.substring(shown),
            style: RecapFonts.untyped,
          ),
        ],
      ),
      style: style,
      semanticsLabel: text,
    );
  }
}
