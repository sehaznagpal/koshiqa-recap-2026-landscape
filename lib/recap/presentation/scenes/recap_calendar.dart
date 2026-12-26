import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:intl/intl.dart';
import 'package:koshiqa/recap/constants/recap_type.dart';
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';
import 'package:koshiqa/recap/presentation/type/recap_line.dart';
import 'package:koshiqa/recap/presentation/type/recap_part.dart';

/// The page with its stack and the rings that stand [_rings] above it.
const Size _page = Size(112, 132);
const double _rings = 6;
const Color _strip = RecapTone.crimson;
const Color _ink = RecapTone.navy;

/// Seconds a page takes to turn, and how many turn before theirs.
const double _turn = 0.16;
const int _before = 4;

/// The desk calendar that flips through a few dates and lands on [date].
RecapPart recapCalendarPart(DateTime date, {required double at}) {
  final sets = <String, RecapSet>{};
  RecapSet set(String text, RecapRole role, Color colour) =>
      sets['$text${role.name}$colour'] ??=
          RecapSet(text, role, colour: colour);

  void face(Canvas canvas, DateTime day) {
    canvas.drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(-56, 0, 112, 118),
            const Radius.circular(11)),
        Paint()..color = RecapTone.white);
    canvas.drawRRect(
        RRect.fromRectAndCorners(const Rect.fromLTWH(-56, 0, 112, 32),
            topLeft: const Radius.circular(11),
            topRight: const Radius.circular(11)),
        Paint()..color = _strip);
    set(DateFormat.MMMM().format(day).toUpperCase(), RecapRole.label,
            RecapTone.white)
        .paint(canvas, 0, 12);
    set('${day.day}', RecapRole.cardNumber, _ink).paint(canvas, 0, 48);
    set(DateFormat.EEEE().format(day), RecapRole.label,
            const Color(0xFF3A5675))
        .paint(canvas, 0, 88);
  }

  return RecapPart.art((canvas, since) {
    canvas.translate(0, _rings);
    canvas.drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(-48, 16, 96, 109),
            const Radius.circular(11)),
        Paint()..color = const Color(0xFFA9BED3));
    canvas.drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(-52, 10, 104, 112),
            const Radius.circular(11)),
        Paint()..color = const Color(0xFFD6E2EC));
    final run = RecapMotion.calm
        ? _before.toDouble()
        : (since / _turn).clamp(0.0, _before.toDouble());
    final turned = run.floor();
    DateTime day(int back) => date.subtract(Duration(days: back * 23));
    final shown = day(_before - turned);
    if (turned >= _before) {
      face(canvas, shown);
    } else {
      final p = run - turned;
      face(canvas, day(_before - turned - 1));
      // The top page lifts away from its rings.
      canvas.save();
      canvas.scale(1, 1 - Curves.easeIn.transform(p));
      face(canvas, shown);
      canvas.restore();
      canvas.drawRect(
          const Rect.fromLTWH(-56, 32, 112, 86),
          Paint()
            ..color = _ink.withValues(
                alpha: 0.12 * (1 - p) * recapSpan(p, 0, 0.3)));
    }
    for (final x in const [-28.0, 24.0]) {
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTWH(x, -6, 4, 14), const Radius.circular(2)),
          Paint()..color = _ink);
    }
  }, _page, at: at, smallest: 0.85, text: DateFormat('d MMMM').format(date));
}
