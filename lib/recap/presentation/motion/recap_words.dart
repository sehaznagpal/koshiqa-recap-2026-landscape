import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_timings.dart';
import 'package:koshiqa/recap/presentation/motion/recap_text_image.dart';

double recapSpan(double time, double start, double end) =>
    ((time - start) / (end - start)).clamp(0.0, 1.0);

/// 0 before [at], 1 once arrived.
double recapEnter(double time, double at,
        [double duration = RecapTimings.wordEnter]) =>
    RecapTimings.textEnter.transform(recapSpan(time, at, at + duration));

/// 0 in place, 1 gone. [since] is the time since the exit began.
double recapLeave(double? since) => since == null || since <= 0
    ? 0
    : RecapTimings.textExit
        .transform(recapSpan(since, 0, RecapTimings.textLeave));

class _Word {
  _Word(this.image, this.line, this.x);
  final RecapTextImage image;
  final int line;
  final double x;
}

/// A wrapped paragraph whose words rise in one after another.
class RecapWords {
  /// With [maxLines], text that wraps to more, or has a word wider than
  /// [maxWidth], is set smaller until it fits.
  RecapWords(String text, TextStyle style,
      {required double maxWidth,
      double textScale = 1,
      this.centred = true,
      int? maxLines}) {
    var sized = style;
    while (true) {
      _wrap(text, sized, maxWidth, textScale);
      if (maxLines == null ||
          (_lines.length <= maxLines && _lines.every((w) => w <= maxWidth)) ||
          sized.fontSize! < 10) {
        return;
      }
      dispose();
      _words.clear();
      _lines.clear();
      sized = sized.copyWith(fontSize: sized.fontSize! * 0.92);
    }
  }

  void _wrap(
      String text, TextStyle style, double maxWidth, double textScale) {
    final space = RecapTextImage(' .', style, textScale: textScale);
    final dot = RecapTextImage('.', style, textScale: textScale);
    final gap = space.width - dot.width;
    space.dispose();
    dot.dispose();
    final images = [
      for (final part in text.split(' '))
        RecapTextImage(part, style, textScale: textScale, pad: true),
    ];
    lineHeight = images.first.height;
    var breaks = _breaks(images, gap, maxWidth);
    final parts = text.split(' ');
    if (centred && breaks.length > 1) {
      // As narrow as the same number of lines allows, so they come out even.
      var low = images.fold(0.0, (w, i) => i.width > w ? i.width : w);
      var high = maxWidth;
      while (high - low > 1) {
        final middle = (low + high) / 2;
        if (_breaks(images, gap, middle).length > breaks.length) {
          low = middle;
        } else {
          high = middle;
        }
      }
      breaks = _breaks(images, gap, high);
      // Never one word alone on the last line.
      final last = breaks.length - 1;
      if (images.length - breaks[last] == 1 &&
          breaks[last] - breaks[last - 1] > 1) {
        breaks[last]--;
      }
    }
    _lastLine = parts.sublist(breaks.last).join(' ');
    for (var line = 0; line < breaks.length; line++) {
      final end =
          line + 1 < breaks.length ? breaks[line + 1] : images.length;
      var x = 0.0;
      for (var i = breaks[line]; i < end; i++) {
        final left = i == breaks[line] ? 0.0 : x + gap;
        _words.add(_Word(images[i], line, left));
        x = left + images[i].width;
      }
      _lines.add(x);
    }
  }

  /// The first word of each line when wrapped to [maxWidth].
  static List<int> _breaks(
      List<RecapTextImage> images, double gap, double maxWidth) {
    final starts = [0];
    var x = 0.0;
    for (var i = 0; i < images.length; i++) {
      if (x > 0 && x + gap + images[i].width > maxWidth) {
        starts.add(i);
        x = 0;
      }
      x = (x == 0 ? 0.0 : x + gap) + images[i].width;
    }
    return starts;
  }

  final bool centred;
  final List<_Word> _words = [];
  final List<double> _lines = [];
  double lineHeight = 0;

  double get height => lineHeight * _lines.length;

  String get lastLine => _lastLine;
  String _lastLine = '';
  int get count => _words.length;

  int get lines => _lines.length;

  /// The index of the first word on [line].
  int firstOf(int line) => _words.indexWhere((word) => word.line == line);

  /// Each word fades in at its own time in [times], already in its place.
  /// [left] and [top] are the paragraph's corner.
  void paintTyped(Canvas canvas, double time, List<double> times,
      {required double left,
      required double top,
      required Color color,
      double opacity = 1}) {
    for (var i = 0; i < _words.length; i++) {
      final word = _words[i];
      word.image.paint(
          canvas,
          Offset(left + word.x, top + word.line * lineHeight),
          color,
          recapSpan(time, times[i], times[i] + RecapTimings.wordFade) *
              opacity);
    }
  }

  /// [left] is the centre when centred. With [whole] the text fades in at
  /// once, without moving. With [masked] each word rises from behind the foot
  /// of its own line.
  void paint(Canvas canvas, double time,
      {required double left,
      required double top,
      required double at,
      required Color color,
      double? exit,
      double opacity = 1,
      bool whole = false,
      bool masked = false,
      double stagger = RecapTimings.wordStagger}) {
    final leave = recapLeave(exit);
    final drift = -leave * RecapTimings.textDrift;
    for (var i = 0; i < _words.length; i++) {
      final word = _words[i];
      final enter =
          recapEnter(time, whole ? at : at + i * stagger, RecapTimings.wordEnter);
      final start = centred ? left - _lines[word.line] / 2 : left;
      if (masked) {
        if (enter <= 0) continue;
        final at = Offset(start + word.x, top + word.line * lineHeight);
        canvas.save();
        canvas.clipRect(
            Rect.fromLTWH(
            at.dx - 8, at.dy - 6, word.image.width + 16, lineHeight + 10));
        word.image.paint(canvas, at + Offset(0, (1 - enter) * lineHeight),
            color, (1 - leave) * opacity);
        canvas.restore();
        continue;
      }
      word.image.paint(
        canvas,
        Offset(
          start + word.x + drift,
          top +
              word.line * lineHeight +
              (whole ? 0 : (1 - enter) * RecapTimings.wordRise),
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
