import 'dart:math';

import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_type.dart';
import 'package:koshiqa/recap/presentation/motion/recap_balance.dart';

/// Text of one role, placed by what the eye sees: its top is the top of the
/// first line's capitals and its foot the last baseline.
class RecapSet {
  RecapSet(this.text, this.role,
      {double max = RecapSpace.textWide,
      Color colour = RecapTone.white,
      TextStyle? style,
      String? strong}) {
    var sized = style ?? role.style(colour);
    // A number that would not fit is set smaller; nothing else ever is.
    if (role == RecapRole.number) {
      final one = _lay(text, sized);
      if (one.width > max) {
        final size = sized.fontSize! * max / one.width;
        sized = sized.copyWith(
            fontSize: size,
            height: role.line / size,
            letterSpacing: -size * 0.03);
      }
      one.dispose();
    }
    this.style = sized;
    final breaks = role == RecapRole.number
        ? [text]
        : [for (final part in text.split('\n')) ..._split(part, sized, max)];
    for (final line in breaks) {
      final painter = _lay(line, sized, strong);
      _lines.add((line, painter));
      width = _max(width, painter.width);
    }
  }

  static double _max(double a, double b) => max(a, b);

  /// [strong], where the line holds it, is set in Sora Bold.
  static TextPainter _lay(String text, TextStyle style, [String? strong]) {
    final at = strong == null ? -1 : text.indexOf(strong);
    final span = at < 0
        ? TextSpan(text: text, style: style)
        : TextSpan(style: style, children: [
            TextSpan(text: text.substring(0, at)),
            TextSpan(
                text: strong,
                style: RecapFonts.soraBold(style.fontSize!)
                    .copyWith(color: style.color, height: style.height)),
            TextSpan(text: text.substring(at + strong!.length)),
          ]);
    return TextPainter(text: span, textDirection: TextDirection.ltr)..layout();
  }

  /// Even lines, split on normal spaces only, and never one word alone on the
  /// last.
  static List<String> _split(String text, TextStyle style, double maxWidth) {
    final balanced = recapBalanced(text, style, maxWidth);
    final target = min(balanced.width, maxWidth) + 0.5;
    balanced.dispose();
    final painter = TextPainter(textDirection: TextDirection.ltr);
    bool fits(String line) {
      painter
        ..text = TextSpan(text: line, style: style)
        ..layout();
      return painter.width <= target;
    }

    final lines = <List<String>>[[]];
    for (final word in text.split(' ').where((w) => w.isNotEmpty)) {
      if (lines.last.isNotEmpty && !fits('${lines.last.join(' ')} $word')) {
        lines.add([]);
      }
      lines.last.add(word);
    }
    painter.dispose();
    if (lines.length > 1 &&
        lines.last.length == 1 &&
        lines[lines.length - 2].length > 2) {
      lines.last.insert(0, lines[lines.length - 2].removeLast());
    }
    return [for (final line in lines) line.join(' ')];
  }

  final String text;
  final RecapRole role;
  late final TextStyle style;
  final List<(String, TextPainter)> _lines = [];
  double width = 0;

  int get count => _lines.length;
  List<String> get lines => [for (final (line, _) in _lines) line];
  TextPainter painter(int i) => _lines[i].$2;

  /// Commas are not counted: they barely show.
  bool get hangs => _lines.last.$1.contains(RegExp('[gjpqy]'));

  /// From the first capitals to the last baseline.
  double get height => role.cap + (count - 1) * role.line;

  /// Where line [i] is painted so the block's capitals start at [top],
  /// centred on [centre].
  Offset origin(int i, double centre, double top) {
    final painter = _lines[i].$2;
    return Offset(
        centre - painter.width / 2,
        top +
            role.cap +
            i * role.line -
            painter.computeDistanceToActualBaseline(TextBaseline.alphabetic));
  }

  void paint(Canvas canvas, double centre, double top) {
    for (var i = 0; i < count; i++) {
      _lines[i].$2.paint(canvas, origin(i, centre, top));
    }
  }

  void dispose() {
    for (final (_, painter) in _lines) {
      painter.dispose();
    }
  }
}
