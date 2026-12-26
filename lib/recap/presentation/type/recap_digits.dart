import 'dart:math';

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/constants/recap_type.dart';
import 'package:koshiqa/recap/presentation/type/recap_part.dart';

/// The one easing of the opening chapter's numbers.
const Curve recapNumberEase = Cubic(0.16, 1, 0.3, 1);

/// One character as it now stands: [dx] across from the box's middle, moved
/// [dy] from its line.
typedef RecapGlyph = ({
  String char,
  double dx,
  double dy,
  double alpha,
  bool rolling
});

/// A whole number [since] its moment: how much it shows, how far below its
/// place it is, its scale, and its characters.
typedef RecapNumberFrame = ({
  double alpha,
  double rise,
  double scale,
  List<RecapGlyph> glyphs
});

/// A number set in fixed slots, each digit as wide as the widest and commas in
/// their own. Its size, box and slots are settled from the final number before
/// it moves, and it is the same element from its first frame to its last.
class RecapDigits {
  RecapDigits(this.text, this.role, {required double max}) {
    var style = role.style();
    _measure(style);
    var scale = 1.0;
    // Too wide for the screen: set smaller before anything moves.
    if (width > max) {
      scale = max / width;
      final size = style.fontSize! * scale;
      style = style.copyWith(
          fontSize: size,
          height: role.line / size,
          letterSpacing: -size * 0.03);
      dispose();
      _measure(style);
    }
    cap = role.cap * scale;
  }

  /// Between the digits and the box's left and right edges.
  static const double side = RecapSpace.x16;

  /// When each opening number has landed, from its own moment.
  static const double countLands = 1.6, daysLands = 1.5, growLands = 1;

  /// The last days, one at a time.
  static const List<double> _days = [0.3, 0.35, 0.45];

  static const double _fade = 0.35;
  static final NumberFormat _format = NumberFormat.decimalPattern('en_IN');

  final String text;
  final RecapRole role;

  /// The capitals' height at the size chosen.
  late final double cap;

  /// All the slots together.
  late double width;

  final Map<String, TextPainter> _painters = {};
  late double _digit, _comma;

  TextPainter _lay(String char, TextStyle style) => _painters[char] =
      TextPainter(
          text: TextSpan(text: char, style: style),
          textDirection: TextDirection.ltr)
        ..layout();

  void _measure(TextStyle style) {
    _digit = [for (var d = 0; d < 10; d++) _lay('$d', style).width].reduce(max);
    _comma = _lay(',', style).width;
    width = text.split('').fold(0.0, (sum, c) => sum + _slot(c));
  }

  double _slot(String char) => char == ',' ? _comma : _digit;

  /// The middle of each of the final number's slots, from the box's middle.
  late final List<double> middles = () {
    var x = -width / 2;
    return [
      for (final char in text.split(''))
        (x += _slot(char)) - _slot(char) / 2,
    ];
  }();

  /// [value] in the final number's slots, from the right.
  List<String> _chars(String value) =>
      value.padLeft(text.length).split('');

  List<RecapGlyph> _still(String value) => [
        for (final (i, char) in _chars(value).indexed)
          if (char != ' ')
            (char: char, dx: middles[i], dy: 0, alpha: 1, rolling: false),
      ];

  /// The number as it stands [since] its moment. [travel] is how far a rolling
  /// digit moves, and [calm] is reduced motion: it only fades in.
  RecapNumberFrame frame(RecapEnter enter, double since,
      {double travel = 0, bool calm = false}) {
    if (calm) {
      return (
        alpha: recapNumberShare(since, 0, 0.3),
        rise: 0,
        scale: 1,
        glyphs: _still(text),
      );
    }
    final total = int.parse(text.replaceAll(',', ''));
    final fading =
        recapNumberEase.transform(recapNumberShare(since, 0, _fade));
    switch (enter) {
      case RecapEnter.countUp:
        // From nine tenths, never with a digit fewer.
        final from = max((total * 0.9).floor(),
            total < 10 ? 0 : pow(10, '$total'.length - 1).toInt());
        final run = recapNumberEase
            .transform(recapNumberShare(since, 0, countLands));
        return (
          alpha: fading,
          rise: 8 * (1 - fading),
          scale: 1,
          glyphs: _still(
              _format.format(from + ((total - from) * run).round())),
        );
      case RecapEnter.rollIn:
        return (
          alpha: fading,
          rise: 0,
          scale: 1,
          glyphs: _added(total, since, travel),
        );
      default:
        return (
          alpha: recapNumberShare(since, 0, 0.3),
          rise: 0,
          scale: 0.85 +
              0.15 *
                  recapNumberEase
                      .transform(recapNumberShare(since, 0, growLands)),
          glyphs: _still(text),
        );
    }
  }

  /// The last three days added: only the digits that change roll up.
  List<RecapGlyph> _added(int total, double since, double travel) {
    // Exactly still from the landing frame, whatever the sums round to.
    if (since >= daysLands) return _still(text);
    final count = min(_days.length, total);
    final steps = _days.sublist(_days.length - count);
    var from = daysLands - steps.fold(0.0, (a, b) => a + b);
    var value = total - count;
    for (final lasts in steps) {
      if (since < from) break;
      if (since < from + lasts) {
        final p = recapNumberEase
            .transform(recapNumberShare(since, from, from + lasts));
        final old = _chars(_format.format(value));
        final next = _chars(_format.format(value + 1));
        return [
          for (var i = 0; i < old.length; i++)
            if (old[i] == next[i]) ...[
              if (old[i] != ' ')
                (char: old[i], dx: middles[i], dy: 0, alpha: 1, rolling: false),
            ] else ...[
              if (old[i] != ' ')
                (
                  char: old[i],
                  dx: middles[i],
                  dy: -travel * p,
                  alpha: 1,
                  rolling: true
                ),
              (
                char: next[i],
                dx: middles[i],
                dy: travel * (1 - p),
                alpha: 1,
                rolling: true
              ),
            ],
        ];
      }
      value++;
      from += lasts;
    }
    return _still(_format.format(value));
  }

  /// The streak's digits, sliding 12 in from the right, 0.15s apart.
  static const double _apart = 0.15, _slide = 0.6;

  double get slideLands => _apart * (text.length - 1) + _slide;

  List<RecapGlyph> slid(double since, {bool calm = false}) => [
        for (final (i, glyph) in _still(text).indexed)
          () {
            final p = calm || since >= slideLands
                ? 1.0
                : recapNumberEase.transform(recapNumberShare(
                    since - _apart * i, 0, _slide));
            return (
              char: glyph.char,
              dx: glyph.dx + 12 * (1 - p),
              dy: 0.0,
              alpha: p,
              rolling: false,
            );
          }(),
      ];

  /// Paints [glyphs] in white, their capitals starting at the top of a line
  /// [top] down [box], which rolling digits fade into the edges of.
  void paint(Canvas canvas, Rect box, double top, List<RecapGlyph> glyphs) {
    final edge = (top - box.top) / box.height;
    for (final glyph in glyphs) {
      if (glyph.alpha <= 0) continue;
      final painter = _painters[glyph.char]!;
      final at = Offset(
          box.center.dx + glyph.dx - painter.width / 2,
          top +
              cap -
              painter.computeDistanceToActualBaseline(TextBaseline.alphabetic) +
              glyph.dy);
      if (!glyph.rolling && glyph.alpha >= 1) {
        painter.paint(canvas, at);
        continue;
      }
      final slot = Rect.fromCenter(
          center: Offset(box.center.dx + glyph.dx, box.center.dy),
          width: _digit,
          height: box.height);
      canvas.saveLayer(glyph.rolling ? slot : null,
          Paint()..color = RecapColors.opaque.withValues(alpha: glyph.alpha));
      if (glyph.rolling) canvas.clipRect(slot);
      painter.paint(canvas, at);
      if (glyph.rolling) {
        canvas.drawRect(
            slot,
            Paint()
              ..blendMode = BlendMode.dstIn
              ..shader = LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: const [
                  RecapColors.clear,
                  RecapColors.opaque,
                  RecapColors.opaque,
                  RecapColors.clear,
                ],
                stops: [0, edge, 1 - edge, 1],
              ).createShader(slot));
      }
      canvas.restore();
    }
  }

  void dispose() {
    for (final painter in _painters.values) {
      painter.dispose();
    }
    _painters.clear();
  }
}

/// 0 to 1 as [t] goes from [from] to [to].
double recapNumberShare(double t, double from, double to) =>
    ((t - from) / (to - from)).clamp(0.0, 1.0);
