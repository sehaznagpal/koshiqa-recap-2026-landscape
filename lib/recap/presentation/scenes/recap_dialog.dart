import 'dart:math';

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/constants/recap_type.dart';
import 'package:koshiqa/recap/constants/recap_timings.dart';
import 'package:koshiqa/recap/presentation/art/recap_stage.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_keys.dart';
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_box.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_script.dart';
import 'package:koshiqa/recap/presentation/type/recap_line.dart';

/// Torty's bubble, as in Figma. It opens at the size of all he has to say,
/// above him, and types each line where it will stay. Its words are set left,
/// centre or right by which third of the screen he opens it in.
class RecapDialog {
  RecapDialog(this.cue, this.stage, double textScale,
      {this.wide = _textWide, this.strong})
      : _times = recapTalkTimes(cue.beat.talk!);

  final RecapCue cue;
  final RecapStage stage;
  final List<double> _times;

  /// The breaks come from the whole sentence, so no word jumps lines.
  late final RecapSet _set = RecapSet(cue.beat.talk!, RecapRole.bubble,
      max: wide, colour: _ink, strong: strong);

  /// The widest its text may be, and the words set in the title face.
  final double wide;
  final String? strong;

  static const double _textWide = 252;
  static const Color _ink = Color(0xFF2B1B57);
  static const Color _border = Color(0xFF3B1F5C);
  static const Color _lip = Color(0xFF8A6AA8);
  static const Color _fill = Color(0xFFFFFFFF);

  /// Opening and closing.
  static const double _quick = 0.15;

  /// The tail's art is centred this far across it.
  static const double _tail = 49.5;

  /// A soft tick on every second letter typed between [previous] and [time].
  void sound(double previous, double time, double leaveAt, RecapKeys keys) {
    final talk = cue.beat.talk!;
    final from = cue.at + RecapTimings.dialogOpen;
    final end = min(cue.until, leaveAt);
    var letters = 0;
    for (var i = 0; i < talk.length; i++) {
      if (talk[i] == ' ') continue;
      if (++letters % 2 != 0) continue;
      final at = from + _times[i];
      if (previous < at && time >= at && at < end) {
        keys.typed();
        return;
      }
    }
  }

  /// 0 left, 0.5 centred, 1 right: fixed as it opens.
  double? _align;

  static double _sideOf(double x) => x < RecapDimens.designWidth / 3
      ? 0
      : (x > RecapDimens.designWidth * 2 / 3 ? 1 : 0.5);

  Size get _box => Size(
      _set.width + RecapSpace.x16 * 2,
      RecapSpace.snap(_set.height) + RecapSpace.x16 * 2);

  /// Where the box stands in design units, for what must keep out from behind.
  Rect area(double height, {double? foot, double? head}) {
    final box = _box * recapUnit;
    final base = foot ?? _base(height);
    final centre = (head ?? RecapDimens.tortyX)
        .clamp(8 + box.width / 2, RecapDimens.designWidth - 8 - box.width / 2);
    return Rect.fromLTWH(centre - box.width / 2, base - box.height, box.width,
        box.height);
  }

  /// The tail's tip stands 16 above his head.
  static double _base(double height) => RecapStage.headTop(height) - 32;

  /// [foot] is where the box ends and [head] how far across he is, if he is
  /// not standing in his usual place.
  void paint(Canvas canvas, double time, double height, double leaveAt,
      {double? foot, double? head}) {
    if (time < cue.at || cue.at >= leaveAt) return;
    final open =
        Curves.easeOutCubic.transform(recapSpan(time, cue.at, cue.at + _quick));
    final since = time - min(cue.until, leaveAt);
    final shown =
        open * (1 - Curves.easeIn.transform(recapSpan(since, 0, _quick)));
    if (shown <= 0) return;

    final said = time - cue.at - RecapTimings.dialogOpen;
    final box = _box;
    final x = head ?? RecapDimens.tortyX;
    // A replay opens it afresh.
    if (_align == null || time - cue.at < _quick) _align = _sideOf(x);
    final align = _align!;
    final at = area(height, foot: foot, head: head);
    // The box stays on screen and its tail finds him.
    final tail = ((x - at.left) / recapUnit).clamp(16.0, box.width - 16);
    final slide = tail - _tail;

    canvas.save();
    canvas.translate(at.left, at.top);
    canvas.scale(recapUnit);
    canvas.translate(tail, box.height + 12);
    canvas.scale(0.85 + 0.15 * shown);
    canvas.translate(-tail, -(box.height + 12));

    recapBox(canvas, box,
        lip: _lip, border: _border, fill: _fill, alpha: shown);

    void part(String name, Rect to, Color colour) {
      final image = stage.art.vector[name]!;
      canvas.drawImageRect(
        image,
        Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        to,
        Paint()
          ..filterQuality = FilterQuality.none
          ..color = RecapColors.opaque.withValues(alpha: shown)
          ..colorFilter = ColorFilter.mode(colour, BlendMode.srcIn),
      );
    }

    final bottom = box.height;
    part('tail_lip', Rect.fromLTWH(39 + slide, bottom + 3, 21, 12), _lip);
    part('tail_border', Rect.fromLTWH(39 + slide, bottom - 6, 21, 15), _border);
    part('tail_panel', Rect.fromLTWH(42 + slide, bottom - 6, 15, 12), _fill);

    final typed = said >= _times.last + RecapTimings.talkLetter;
    final role = _set.role;
    canvas.saveLayer(Offset.zero & box,
        Paint()..color = RecapColors.opaque.withValues(alpha: shown));
    var start = 0;
    var cursor = Offset(
        RecapSpace.x16 + _set.width * align, RecapSpace.x16);
    for (var i = 0; i < _set.count; i++) {
      final line = _set.lines[i];
      var count = 0;
      while (count < line.length && said >= _times[start + count]) {
        count++;
      }
      if (count > 0) {
        final painter = _set.painter(i);
        final origin = _set.origin(
            i,
            RecapSpace.x16 +
                painter.width / 2 +
                (_set.width - painter.width) * align,
            RecapSpace.x16);
        var right = painter.width;
        if (count < line.length) {
          right = painter
              .getOffsetForCaret(TextPosition(offset: count), Rect.zero)
              .dx;
        }
        canvas.save();
        canvas.clipRect(Rect.fromLTWH(
            origin.dx - 2, origin.dy - 4, right + 2, painter.height + 8));
        painter.paint(canvas, origin);
        canvas.restore();
        cursor = Offset(
            origin.dx + right + 1, RecapSpace.x16 + i * role.line);
      }
      start += line.length + 1;
    }
    if (!typed && stage.world.clock % 0.8 < 0.5) {
      canvas.drawRect(
          Rect.fromLTWH(cursor.dx, cursor.dy - 2, 2, role.cap + 4),
          Paint()..color = _ink);
    }
    canvas.restore();
    canvas.restore();
  }

  /// Its text as it is broken.
  List<String> get lines => _set.lines;

  void dispose() => _set.dispose();
}
