import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/constants/recap_depth.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/constants/recap_strings.dart';
import 'package:koshiqa/recap/constants/recap_type.dart';
import 'package:koshiqa/recap/presentation/motion/recap_ink_line.dart';
import 'package:koshiqa/recap/presentation/motion/recap_text_image.dart';
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_highlight.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_layouts.dart';

/// Steps: one thought, then the number as the middle of a second one.
class RecapStepsText {
  RecapStepsText(this.number) {
    final style = RecapType.text(RecapLayout.support)
        .copyWith(color: const Color(0xFFFFFFFF));
    List<RecapPlainLine> lines(String text, [TextStyle? as]) => [
          for (final line in RecapInkLine.split(
              text, as ?? style, RecapLayout.wide))
            RecapPlainLine(line, as ?? style)
        ];
    _first = lines(RecapStrings.stepsLead);
    _lead = lines(RecapStrings.youWalked);
    _tail = lines(RecapStrings.stepsYear);
    _note = lines(_far(number), style.copyWith(fontSize: 16));
    final big = RecapType.key(number.length > 4
            ? RecapLayout.longNumber
            : RecapLayout.number)
        .copyWith(
            color: RecapColors.opaque,
            fontFeatures: const [ui.FontFeature.tabularFigures()]);
    _number = RecapInkLine(number, big);
    final painter = TextPainter(
        text: TextSpan(text: number, style: _number.style),
        textDirection: TextDirection.ltr)
      ..layout();
    for (var i = 0; i < number.length; i++) {
      final box = painter
          .getBoxesForSelection(
              TextSelection(baseOffset: i, extentOffset: i + 1))
          .first;
      _at.add((box.left, box.right - box.left));
    }
    painter.dispose();
    for (final char in '0123456789,.'.split('')) {
      _glyphs[char] = RecapTextImage(char, _number.style, pad: true);
    }
  }

  // The first line is all in by 0.62 and is held 1.5 before it leaves.
  static const double _turn = 2.15, thenAt = 2.5, rollAt = 3;
  static const double rest = 6.8;

  final String number;
  late final List<RecapPlainLine> _first, _lead, _tail, _note;
  late final RecapInkLine _number;
  final List<(double, double)> _at = [];
  final Map<String, RecapTextImage> _glyphs = {};

  static String _far(String number) =>
      RecapStrings.howFar(int.parse(number.replaceAll(',', '')));

  static String labelOf(String number) =>
      '${RecapStrings.stepsLead} ${RecapStrings.youWalked} $number '
      '${RecapStrings.stepsYear} ${_far(number)}';

  void paint(Canvas canvas, double t, double height, double leaveAt, Color sky) {
    final ink = RecapPlainInk.on(sky);
    // Leaving, it all slides off to the left.
    final gone = Curves.easeInOutCubic
        .transform(recapSpan(t - leaveAt, 0, RecapLayout.leave));
    if (gone >= 1) return;
    canvas.saveLayer(null,
        Paint()..color = RecapColors.opaque.withValues(alpha: 1 - gone));
    canvas.translate(-160 * gone, 0);
    var y = recapStatTop(height);
    if (t < _turn + RecapLayout.leave) {
      final out = 1 - recapSpan(t, _turn, _turn + RecapLayout.leave);
      var at = y;
      for (final line in _first) {
        recapLand(canvas, line, at, ink.text.withValues(alpha: out), t);
        at += line.height;
      }
    }
    for (final line in _lead) {
      recapLand(canvas, line, y, ink.text, t - thenAt);
      y += line.height;
    }
    y += recapLeadGap;
    final block = Rect.fromCenter(
        center: Offset(RecapLayout.screen / 2, y + 32),
        width: _number.width + 20,
        height: 64);
    recapBlock(canvas, block, ink.block,
        wipe: recapWipe(t - rollAt),
        draw: () => _roll(canvas, t - rollAt,
            block.center.dy - _number.height / 2, ink.onBlock));
    y = block.bottom + recapTailGap;
    for (final line in _tail) {
      recapLand(canvas, line, y, ink.text, t - rollAt - 1.45);
      y += line.height;
    }
    y += recapNoteGap;
    for (final line in _note) {
      recapLand(canvas, line, y, ink.text, t - rollAt - 2.1);
      y += line.height;
    }
    canvas.restore();
  }

  /// Each digit spins and settles in turn, from the left, inside the block.
  void _roll(Canvas canvas, double t, double top, Color colour) {
    final left = (RecapLayout.screen - _number.width) / 2;
    final tall = _number.height;
    final digits = RegExp(r'\d').allMatches(number).length;
    var nth = 0;
    for (var i = 0; i < number.length; i++) {
      final (x, wide) = _at[i];
      final digit = int.tryParse(number[i]);
      void draw(String char, double dy) {
        final image = _glyphs[char]!;
        image.paint(canvas,
            Offset(left + x + (wide - image.width) / 2, top + dy), colour);
      }

      if (digit == null) {
        draw(number[i], 0);
        continue;
      }
      final ends = 0.5 + 0.9 * nth / max(1, digits - 1);
      final left0 =
          (1 - Curves.easeOutCubic.transform(recapSpan(t, 0, ends))) *
              (10 + nth);
      nth++;
      final value = (digit - left0) % 10;
      final step = tall + 14;
      final part = value - value.floor();
      canvas.save();
      canvas.clipRect(Rect.fromLTWH(left + x - 3, top, wide + 6, tall));
      draw('${value.floor() % 10}', -part * step);
      if (part > 0) draw('${(value.floor() + 1) % 10}', (1 - part) * step);
      canvas.restore();
    }
  }

  void dispose() {
    for (final line in [..._first, ..._lead, ..._tail, ..._note]) {
      line.dispose();
    }
    for (final image in _glyphs.values) {
      image.dispose();
    }
    _number.dispose();
  }
}

/// The sky at that hour, India time.
enum RecapHourSky { sunrise, day, sunset, night }

/// The hour is in that sky's sun or moon, between or under two small lines.
class RecapEveningText {
  RecapEveningText(this.peak) : hour = RecapStrings.hour(peak) {
    const white = Color(0xFFFFFFFF);
    _lead = RecapPlainLine(RecapStrings.favouriteHour,
        RecapType.text(RecapLayout.support).copyWith(color: white));
    _hour = RecapPlainLine(
        hour, RecapType.key(RecapLayout.number).copyWith(color: white));
  }

  static RecapHourSky skyAt(int hour) => switch (hour) {
        >= 5 && < 8 => RecapHourSky.sunrise,
        >= 8 && < 16 => RecapHourSky.day,
        >= 16 && < 19 => RecapHourSky.sunset,
        _ => RecapHourSky.night,
      };

  static const double _comes = 0.6, _settles = 2.6;

  /// When he says his piece about afternoons.
  static const double says = _settles + 0.8;

  final int peak;
  final String hour;
  late final RecapPlainLine _lead, _hour;

  RecapHourSky get sky => skyAt(peak);

  double get _radius => sky == RecapHourSky.sunset ? 85 : 72;

  String get label =>
      '${RecapStrings.favouriteHour} $hour. ${RecapStrings.afternoonsAnswer}';

  /// The top of the far buildings under the number, above the screen's top.
  /// [scroll] is where the path comes to a stop.
  double _roof(double height, double scroll) {
    const wide = RecapDimens.designWidth;
    var highest = 100.0;
    for (var x = wide / 2 - 45; x <= wide / 2 + 45; x += 5) {
      final u = x + scroll * RecapDepthDimens.farSpeed;
      final tile = (u / wide).floor();
      var local = u - tile * wide;
      if (tile.isOdd) local = wide - local;
      final a = local * 358 / wide;
      final top = a >= 76 && a < 104
          ? 0.0
          : (a >= 52 && a < 124
              ? 16.0
              : (a >= 32 && a < 150
                  ? 32.0
                  : (a >= 150 && a < 250 ? 72.0 : 100.0)));
      highest = min(highest, top);
    }
    return height - (356 - highest) * wide / 358;
  }

  /// The lead and the block stand where the design has them.
  static double _leadTop(double height) => height * 214 / 844;
  Rect _block(double height) => Rect.fromCenter(
      center: Offset(RecapDimens.designWidth / 2,
          _leadTop(height) + _lead.height + recapLeadGap + 32),
      width: _hour.width + 20,
      height: 64);

  /// Where the disc comes to rest: under the words, on the skyline when it is
  /// low in the sky.
  double _rest(double height, double scroll) {
    final high = _block(height).bottom + 16 + _radius;
    if (sky == RecapHourSky.day) return high;
    final roof = _roof(height, scroll);
    return max(high,
        sky == RecapHourSky.night ? roof - _radius - 10 : roof - _radius / 2);
  }

  /// It comes down by day and at sunset; else it rises from the skyline.
  bool get _rises =>
      sky == RecapHourSky.sunrise || sky == RecapHourSky.night;

  Offset _disc(double t, double height, double scroll) {
    final p = Curves.easeInOutCubic.transform(recapSpan(t, _comes, _settles));
    final rest = _rest(height, scroll);
    final from = _rises
        ? rest + _radius * 2 + 60
        : -_radius - 20 - RecapDimens.safeTop;
    return Offset(RecapDimens.designWidth / 2, from + (rest - from) * p);
  }

  /// All of it leaves to the left together.
  double _away(double t, double leaveAt) => Curves.easeInOutCubic
      .transform(recapSpan(t - leaveAt, 0, RecapLayout.leave));

  /// Behind the land: that hour's sky, and its sun or moon. [alone] when the
  /// chapter opens here, so the sky is already there.
  void paintSky(Canvas canvas, double t, double height, double leaveAt,
      {required double scroll, required bool alone}) {
    final gone = _away(t, leaveAt);
    final shown = (alone ? 1.0 : recapSpan(t, 0, 1.5)) * (1 - gone);
    final colours = switch (sky) {
      RecapHourSky.sunrise => const [
          Color(0xFF45559E),
          Color(0xFFD98BA6),
          Color(0xFFFFD29A)
        ],
      RecapHourSky.day => const [
          Color(0xFF6FB6F5),
          Color(0xFF9CD0FA),
          Color(0xFFD9F0FF)
        ],
      RecapHourSky.sunset => const [
          Color(0xFF3D2A6B),
          Color(0xFFC2527F),
          Color(0xFFFF9E54)
        ],
      RecapHourSky.night => const [
          Color(0xFF0B1033),
          Color(0xFF1B2360),
          Color(0xFF3B427F)
        ],
    };
    canvas.drawRect(
        RecapDimens.screen(height),
        Paint()
          ..shader = ui.Gradient.linear(Offset.zero, Offset(0, height), [
            for (final colour in colours) colour.withValues(alpha: shown),
          ], const [
            0,
            0.42,
            0.72
          ]));
    if (sky == RecapHourSky.night) {
      for (var i = 0; i < 36; i++) {
        canvas.drawRect(
            Rect.fromLTWH((i * 97.0) % RecapDimens.designWidth,
                (i * 61.0) % (height * 0.6), 2, 2),
            Paint()
              ..color =
                  RecapColors.opaque.withValues(alpha: shown * 0.8));
      }
    }
    if (gone >= 1) return;
    final centre = _disc(t, height, scroll) -
        Offset(RecapDimens.designWidth * gone, 0);
    void glow(double radius, Color colour, double alpha) => canvas.drawCircle(
        centre,
        radius,
        Paint()
          ..shader = ui.Gradient.radial(centre, radius, [
            colour.withValues(alpha: alpha * shown),
            colour.withValues(alpha: 0),
          ]));
    final r = _radius;
    switch (sky) {
      case RecapHourSky.sunset:
        glow(300, const Color(0xFFFF5F8F), 0.55);
        glow(180, const Color(0xFFFF9B3D), 0.8);
      case RecapHourSky.sunrise:
        glow(260, const Color(0xFFFFB36B), 0.6);
        glow(130, const Color(0xFFFFD562), 0.6);
      case RecapHourSky.day:
        glow(220, const Color(0xFFFFF4C2), 0.8);
        glow(120, const Color(0xFFFFD562), 0.7);
      case RecapHourSky.night:
        glow(150, const Color(0xFFDDE4FF), 0.4);
    }
    // A disc of chunky pixels, in rows.
    final pixel = Paint()..isAntiAlias = false;
    const row = 4.0;
    for (var y = -r; y < r; y += row) {
      // A few thin gaps across the setting sun's lower half.
      if (sky == RecapHourSky.sunset &&
          const [24, 40, 52, 64].any((gap) => (y - gap).abs() < row / 2 + 0.5)) {
        continue;
      }
      final mid = y + row / 2;
      final half = (sqrt(max(0.0, r * r - mid * mid)) / row).round() * row;
      final down = (y + r) / (2 * r);
      pixel.color = (switch (sky) {
        RecapHourSky.sunset => Color.lerp(
            const Color(0xFFFFA434), const Color(0xFFFF5C7A), down)!,
        RecapHourSky.sunrise => Color.lerp(
            const Color(0xFFFFE27A), const Color(0xFFFFB45C), down)!,
        RecapHourSky.day => const Color(0xFFFFDD55),
        RecapHourSky.night => const Color(0xFFE9EDFF),
      })
          .withValues(alpha: 1 - gone);
      canvas.drawRect(
          Rect.fromLTWH(centre.dx - half, centre.dy + y, half * 2, row), pixel);
    }
    if (sky == RecapHourSky.night) {
      pixel.color = const Color(0xFFC9D0EF).withValues(alpha: 1 - gone);
      for (final (x, y, side) in const [
        (-44.0, -32.0, 16.0),
        (28.0, -48.0, 10.0),
        (36.0, 30.0, 14.0),
      ]) {
        canvas.drawRect(
            Rect.fromLTWH(centre.dx + x, centre.dy + y, side, side), pixel);
      }
    }
  }

  /// The words, over the weather.
  void paint(Canvas canvas, double t, double height, double leaveAt,
      {required double scroll}) {
    final gone = _away(t, leaveAt);
    if (gone >= 1) return;
    final ink = sky == RecapHourSky.day
        ? RecapPlainInk.light
        : RecapPlainInk.dark;
    canvas.save();
    canvas.translate(-RecapDimens.designWidth * gone, 0);
    recapLand(canvas, _lead, _leadTop(height), ink.text, t - _settles + 0.3);
    final block = _block(height);
    recapBlock(canvas, block, ink.block,
        wipe: recapWipe(t - _settles),
        draw: () => _hour.paint(
            canvas, block.center.dy - _hour.height / 2, ink.onBlock));
    canvas.restore();
  }

  void dispose() {
    _lead.dispose();
    _hour.dispose();
  }
}
