import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/constants/recap_depth.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/constants/recap_strings.dart';
import 'package:koshiqa/recap/constants/recap_type.dart';
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';
import 'package:koshiqa/recap/presentation/type/recap_block.dart';
import 'package:koshiqa/recap/presentation/type/recap_part.dart';

/// The sky at that hour, India time.
enum RecapHourSky { sunrise, day, sunset, night }

/// The sky of the favourite hour and its sun or moon, under the words.
class RecapEvening {
  RecapEvening(this.peak) : hour = RecapStrings.hour(peak);

  late final RecapBlock block = RecapBlock([
    const RecapPart(RecapStrings.favouriteHour, RecapRole.lead,
        at: _settles - 0.3),
    RecapPart(hour, RecapRole.number, at: _settles, fill: RecapFill.colour),
  ]);

  RecapTone get tone =>
      sky == RecapHourSky.day ? RecapTone.day : RecapTone.night;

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

  /// Where the words end, in design units. Nothing of the disc goes above.
  double _under(double height) => block.area(height).bottom;

  /// Where the disc comes to rest: under the words, on the skyline when it is
  /// low in the sky.
  double _rest(double height, double scroll) {
    final high = _under(height) + 16 + _radius;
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
    // It never crosses the words: up from the skyline, or down from just
    // under them.
    final from = _rises
        ? rest + _radius * 2 + 60
        : _under(height) + 8 + _radius;
    return Offset(RecapDimens.designWidth / 2, from + (rest - from) * p);
  }

  /// All of it leaves to the left together.
  double _away(double t, double leaveAt) => Curves.easeInOutCubic
      .transform(recapSpan(t - leaveAt, 0, RecapMotion.leave));

  /// Behind the land: that hour's sky, and its sun or moon. [alone] when the
  /// chapter opens here, so the sky is already there.
  void paintSky(Canvas canvas, double t, double height, double leaveAt,
      {required double scroll, required bool alone}) {
    final gone = _away(t, leaveAt);
    final shown = (alone ? 1.0 : recapSpan(t, 0, 1.5)) * (1 - gone);
    final colours = switch (sky) {
      RecapHourSky.sunrise => const [
          Color(0xFF45559E),
          Color(0xFF8A5A96),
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
      final words = block.area(height).inflate(8);
      for (var i = 0; i < 36; i++) {
        final star = Rect.fromLTWH((i * 97.0) % RecapDimens.designWidth,
            (i * 61.0) % (height * 0.6), 2, 2);
        if (words.overlaps(star)) continue;
        canvas.drawRect(
            star,
            Paint()
              ..color =
                  RecapColors.opaque.withValues(alpha: shown * 0.8));
      }
    }
    if (gone >= 1 || t < _comes) return;
    final centre = _disc(t, height, scroll) -
        Offset(RecapDimens.designWidth * gone, 0);
    final faded = shown * recapSpan(t, _comes, _comes + 0.6);
    // Every glow has faded away before it reaches the words.
    void glow(double wanted, Color colour, double alpha) {
      final radius = min(wanted, centre.dy - _under(height) - 4);
      if (radius <= 0) return;
      canvas.drawCircle(
          centre,
          radius,
          Paint()
            ..shader = ui.Gradient.radial(centre, radius, [
              colour.withValues(alpha: alpha * faded),
              colour.withValues(alpha: 0),
            ]));
    }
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
          .withValues(alpha: (1 - gone) * faded);
      canvas.drawRect(
          Rect.fromLTWH(centre.dx - half, centre.dy + y, half * 2, row), pixel);
    }
    if (sky == RecapHourSky.night) {
      pixel.color = const Color(0xFFC9D0EF).withValues(alpha: (1 - gone) * faded);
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
  void paint(Canvas canvas, double t, double height, double leaveAt) =>
      block.paint(canvas, t, height, tone, leaveAt: leaveAt);

  void dispose() => block.dispose();
}
