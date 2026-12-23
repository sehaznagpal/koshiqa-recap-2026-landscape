import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_timings.dart';
import 'package:koshiqa/recap/presentation/motion/recap_text_image.dart';

double recapSpan(double time, double start, double end) =>
    ((time - start) / (end - start)).clamp(0.0, 1.0);

/// 0 before [at], 1 once arrived.
double recapEnter(double time, double at,
        [double duration = RecapTimings.wordEnter]) =>
    RecapTimings.textEnter.transform(recapSpan(time, at, at + duration));

/// 0 in place, 1 gone with the world.
double recapLeave(double time, double? at) => at == null
    ? 0
    : RecapTimings.textExit
        .transform(recapSpan(time, at, at + RecapTimings.textLeave));

class _Word {
  _Word(this.image, this.line, this.x);
  final RecapTextImage image;
  final int line;
  final double x;
}

/// A wrapped paragraph whose words rise in one after another.
class RecapWords {
  RecapWords(String text, TextStyle style,
      {required double maxWidth, double textScale = 1, this.centred = true}) {
    final space = RecapTextImage(' .', style, textScale: textScale);
    final dot = RecapTextImage('.', style, textScale: textScale);
    final gap = space.width - dot.width;
    space.dispose();
    dot.dispose();
    var x = 0.0;
    for (final part in text.split(' ')) {
      final image = RecapTextImage(part, style, textScale: textScale);
      if (x > 0 && x + gap + image.width > maxWidth) {
        _lines.add(x);
        x = 0;
      }
      final left = x == 0 ? 0.0 : x + gap;
      _words.add(_Word(image, _lines.length, left));
      x = left + image.width;
      lineHeight = image.height;
    }
    _lines.add(x);
  }

  final bool centred;
  final List<_Word> _words = [];
  final List<double> _lines = [];
  double lineHeight = 0;

  double get height => lineHeight * _lines.length;

  /// [left] is the centre when centred. With [byLine] each line fades in whole
  /// and does not rise.
  void paint(Canvas canvas, double time,
      {required double left,
      required double top,
      required double at,
      required Color color,
      double? exitAt,
      double opacity = 1,
      bool byLine = false}) {
    final leave = recapLeave(time, exitAt);
    final drift = -leave * RecapTimings.textDrift;
    for (var i = 0; i < _words.length; i++) {
      final word = _words[i];
      final enter = byLine
          ? recapEnter(time, at + word.line * RecapTimings.lineStagger,
              RecapTimings.lineFade)
          : recapEnter(time, at + i * RecapTimings.wordStagger);
      final start = centred ? left - _lines[word.line] / 2 : left;
      word.image.paint(
        canvas,
        Offset(
          start + word.x + drift,
          top +
              word.line * lineHeight +
              (byLine ? 0 : (1 - enter) * RecapTimings.wordRise),
        ),
        color,
        enter * (1 - leave) * opacity,
      );
    }
  }

  void dispose() {
    for (final word in _words) {
      word.image.dispose();
    }
  }
}
