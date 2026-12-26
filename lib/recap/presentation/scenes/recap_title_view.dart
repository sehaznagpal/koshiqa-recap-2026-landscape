import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_strings.dart';
import 'package:koshiqa/recap/constants/recap_type.dart';
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_highlight.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_script.dart';
import 'package:koshiqa/recap/presentation/type/recap_line.dart';

/// The title screen, as in Figma: the pixel words and their button.
class RecapTitleView {
  RecapTitleView(this.cue);

  final RecapCue cue;

  static const double _centre = RecapSpace.screen / 2;
  static const Color _ink = Color(0xFF55204F);
  static const Color _lip = Color(0xFF32102F);
  static const Color _face = Color(0xFFDB3A2E);
  static const double _lean = -0.178;
  static const Size _button = Size(188, 52);

  /// The capitals of the pixel face at the title's size, and its two tops.
  static const double _size = 149.33, _first = 164, _second = 260;

  late final RecapSet _presents =
      RecapSet(RecapStrings.presents, RecapRole.lead,
          style: RecapFonts.work(RecapRole.lead.size)
              .copyWith(height: 28 / RecapRole.lead.size, color: _ink));
  late final TextPainter _go = _lay(RecapStrings.start, 36, RecapTone.white);
  final Map<String, TextPainter> _cache = {};

  /// Where the button stands in design units, once it has been drawn.
  Rect? button;

  /// Set while the button has left to become the way in.
  bool lifted = false;

  TextPainter _lay(String text, double size, Color colour) =>
      _cache['$text$colour'] ??= TextPainter(
          text: TextSpan(
              text: text,
              style: RecapFonts.pixel(size).copyWith(color: colour, height: 1)),
          textDirection: TextDirection.ltr)
        ..layout();

  void _word(Canvas canvas, String text, double centre, double shown) {
    if (shown <= 0) return;
    void draw(Color colour, Offset by) {
      final painter = _lay(text, _size, colour);
      painter.paint(
          canvas, Offset(-painter.width / 2, -painter.height / 2) + by);
    }

    canvas.save();
    canvas.translate(_centre, centre);
    canvas.skew(_lean, 0);
    canvas.scale(0.9 + 0.1 * shown);
    canvas.saveLayer(null,
        Paint()..color = RecapTone.white.withValues(alpha: shown));
    for (final by in const [
      Offset(0, 2), Offset(0, 4), Offset(0, 6), //
      Offset(2, 8), Offset(2, 10), Offset(2, 12),
    ]) {
      draw(_ink, by);
    }
    draw(_face, Offset.zero);
    canvas.restore();
    canvas.restore();
  }

  void paint(Canvas canvas, double time, double height,
      {required double leaveAt}) {
    if (time < cue.at || cue.at >= leaveAt) return;
    final end = cue.until < leaveAt ? cue.until : leaveAt;
    final gone = Curves.easeInCubic
        .transform(recapSpan(time, end, end + RecapMotion.leave));
    if (gone >= 1) return;
    final since = time - cue.at;
    double land(double at) => RecapMotion.calm
        ? 1
        : const Cubic(0.22, 1, 0.36, 1)
            .transform(recapSpan(since, at, at + 0.5));
    final tall = height / recapUnit;
    canvas.save();
    canvas.scale(recapUnit);
    canvas.translate(-_centre * 2 * gone, 0);

    final above = land(0);
    if (above > 0) {
      canvas.save();
      canvas.clipRect(const Rect.fromLTWH(0, 64, RecapSpace.screen, 32));
      _presents.paint(canvas, _centre, 72 + 24 * (1 - above));
      canvas.restore();
    }
    _word(canvas, RecapStrings.titleTop, _first, land(0.1));
    _word(canvas, RecapStrings.titleBottom, _second, land(0.2));

    final shown = land(0.35);
    if (shown > 0) {
      final at = Rect.fromLTWH(_centre - _button.width / 2,
          tall - 28 - _button.height, _button.width, _button.height);
      button = Rect.fromPoints(
          at.topLeft * recapUnit, at.bottomRight * recapUnit);
      if (lifted) {
        canvas.restore();
        return;
      }
      canvas.saveLayer(null,
          Paint()..color = RecapTone.white.withValues(alpha: shown));
      recapBlock(canvas, at, _lip, step: 3);
      final face = Rect.fromLTWH(at.left, at.top, at.width, at.height - 8);
      recapBlock(canvas, face, _ink, step: 3);
      _go.paint(canvas,
          face.center - Offset(_go.width / 2, _go.height / 2));
      canvas.restore();
    }
    canvas.restore();
  }

  void dispose() {
    _presents.dispose();
    for (final painter in _cache.values) {
      painter.dispose();
    }
  }
}
