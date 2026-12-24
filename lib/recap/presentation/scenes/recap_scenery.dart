import 'dart:math';

import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/constants/recap_depth.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/presentation/art/recap_stage.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_journey.dart';
import 'package:koshiqa/recap/presentation/world/recap_world.dart';

/// (art, size, camera distance past arrival, left edge on screen there).
typedef _Prop = (String, Size, double, double);

const double _home = RecapDimens.tortyX;
const double _mid = 0.6;

const Map<RecapSeason, List<_Prop>> _landmarks = {
  // Hyderabad's and Assam's are part of their own scenes.
  RecapSeason.spring: [],
  RecapSeason.monsoon: [],
  RecapSeason.autumn: [
    ('land_fort', Size(300, 180), 0, 60),
    ('land_saltree', Size(112, 208), 0, 250),
    ('land_saltree', Size(112, 208), 360, 60),
    ('land_saltree', Size(84, 156), 420, 250),
    ('land_fort', Size(200, 120), 760, 120),
    ('land_saltree', Size(112, 208), 900, 250),
  ],
};

/// Everything behind, under and between the lands. World layers are drawn in
/// screen units that may be zoomed out, so each covers the whole of [view].
class RecapScenery {
  RecapScenery(this.journey, this.stage);

  final RecapJourney journey;
  final RecapStage stage;

  final Paint _flat = Paint()..isAntiAlias = false;

  double get _clock => stage.world.clock;

  void _box(Canvas canvas, double x, double y, double w, double h, Color colour,
      [double alpha = 1]) {
    _flat.color = colour.withValues(alpha: alpha.clamp(0, 1));
    canvas.drawRect(
        Rect.fromLTWH(x.roundToDouble(), y.roundToDouble(), w, h), _flat);
  }

  /// Calls [draw] at every [every] units of a layer that travels.
  void _repeat(Rect view, double travel, double every,
      void Function(double x, int i) draw) {
    for (var i = ((view.left + travel - every) / every).floor();
        i * every - travel < view.right + every;
        i++) {
      draw(i * every - travel, i);
    }
  }

  /// Kites, over Hyderabad.
  void kites(Canvas canvas, double alpha) {
    if (alpha <= 0) return;
    const kites = [
      // Below the words, at the sides.
      (30.0, 356.0, RecapColors.kiteRed),
      (318.0, 388.0, RecapColors.kiteBlue),
    ];
    for (final (i, (x, y, colour)) in kites.indexed) {
      final dx = x + sin(_clock * 0.9 + i * 2) * 10;
      final dy = y + cos(_clock * 1.3 + i) * 8;
      for (var row = -3; row <= 3; row++) {
        final half = (4 - row.abs()) * 4.0;
        _box(canvas, dx - half, dy + row * 4, half * 2, 4, colour, alpha);
      }
      for (var k = 1; k < 7; k++) {
        _box(canvas, dx + sin(_clock * 4 + k) * 4, dy + 12 + k * 6, 4, 4,
            colour, alpha * 0.8);
      }
    }
  }

  /// Rang Ghar far back, a ferry out on the river and a rhino grazing by the
  /// path, set out for the scene he stands in.
  void assam(Canvas canvas, double feet, double camera, double alpha) {
    if (alpha <= 0) return;
    for (final land in journey.lands) {
      if (land.season != RecapSeason.monsoon) continue;
      final stop = land.board ?? land.arrival;
      double at(double x, double speed) => x + (stop - camera) * speed;
      _rangGhar(canvas, at(236, RecapDepthDimens.farSpeed), feet - 134, alpha);
      _ferry(canvas, at(138, RecapDepthDimens.midSpeed) + sin(_clock * 0.4) * 3,
          feet - 104 + (sin(_clock * 2) > 0 ? 2 : 0), alpha);
    }
  }

  /// One in the grass, between him and the board.
  void rhinos(Canvas canvas, double feet, double camera, double alpha) {
    if (alpha <= 0) return;
    const scale = 1.3;
    for (final land in journey.lands) {
      if (land.season != RecapSeason.monsoon) continue;
      final stop = land.board ?? land.arrival;
      canvas.save();
      canvas.translate(135 + stop - camera, feet - 28 - 32 * scale);
      canvas.scale(scale);
      _rhino(canvas, 0, 0, alpha);
      canvas.restore();
    }
  }

  /// The royal pavilion: two tiers of arches under a roof like an upturned
  /// boat, only a silhouette in the mist.
  void _rangGhar(
      Canvas canvas, double x, double foot, double alpha) {
    const shade = RecapColors.farShape;
    void part(double dx, double dy, double w, double h) =>
        _box(canvas, x + dx, foot + dy, w, h, shade, alpha);
    part(0, -6, 72, 6);
    for (var i = 0; i <= 6; i++) {
      part(4.0 + i * 10, -18, 4, 12);
    }
    part(2, -22, 68, 4);
    for (var i = 0; i <= 4; i++) {
      part(14.0 + i * 10, -32, 4, 10);
    }
    // The roof, its two ends turned up.
    part(10, -36, 52, 4);
    part(6, -38, 8, 2);
    part(58, -38, 8, 2);
    part(18, -40, 36, 4);
    part(26, -44, 20, 4);
    part(34, -50, 4, 6);
  }

  void _ferry(Canvas canvas, double x, double y, double alpha) {
    void part(double dx, double dy, double w, double h, Color colour) =>
        _box(canvas, x + dx, y + dy, w, h, colour, alpha);
    part(0, -4, 8, 4, RecapColors.plankLight);
    part(72, -4, 8, 4, RecapColors.plankLight);
    part(4, 0, 72, 6, RecapColors.plank);
    part(10, 6, 60, 4, RecapColors.plankShade);
    part(22, -18, 36, 4, RecapColors.bambooDark);
    part(20, -14, 40, 2, RecapColors.bamboo);
    part(24, -12, 4, 12, RecapColors.post);
    part(52, -12, 4, 12, RecapColors.post);
    part(62, -16, 4, 16, RecapColors.post);
  }

  /// One horned rhino in the grass, its head dipping to graze.
  void _rhino(Canvas canvas, double x, double y, double alpha) {
    final dip = sin(_clock * 1.4) > 0 ? 4.0 : 0.0;
    void part(double dx, double dy, double w, double h,
            [Color colour = RecapColors.rhino]) =>
        _box(canvas, x + dx, y + dy, w, h, colour, alpha);
    part(4, 0, 40, 24);
    part(0, 4, 4, 16);
    part(8, -4, 30, 4);
    part(8, 24, 8, 8);
    part(32, 24, 8, 8);
    part(44, 6 + dip, 14, 18);
    part(56, 14 + dip, 10, 12);
    part(64, 8 + dip, 4, 8, RecapColors.lanternCream);
    part(46, dip, 4, 6);
    part(52, 10 + dip, 2, 2, RecapColors.tigerStripe);
  }

  /// The middle layer: each land's rolling ground and what stands on it.
  void middle(Canvas canvas, Rect view, double feet, double camera,
      double Function(RecapSeason) share) {
    for (final land in journey.lands) {
      for (final (art, size, past, left) in _landmarks[land.season]!) {
        final x = left + (land.arrival + past - camera) * _mid;
        if (x > view.right || x + size.width < view.left) continue;
        if (land.season == RecapSeason.autumn &&
            past == 0 &&
            art == 'land_saltree') {
          _tail(canvas, x + size.width / 2, feet - 44);
        }
        // Landmarks take the mid layer's tint of the sky.
        final sky = land.season.theme;
        final rect = Offset(x, feet - 28 - size.height) & size;
        stage.tinted(canvas, art, rect,
            Color.lerp(sky.sky[2], sky.ink, RecapDepthTints.mid + 0.08)!);
      }
    }
  }

  /// A tiger's tail, flicking from behind the trunk.
  void _tail(Canvas canvas, double x, double y) {
    // Drawn in behind the trunk well before he could reach it.
    final out = ((x - 200) / 40).clamp(0.0, 1.0);
    if (out <= 0) return;
    final flick = sin(_clock * 3);
    for (var i = 0; i < 9; i++) {
      final lift = i * i * 0.45 * (0.7 + 0.3 * flick);
      _box(canvas, x + i * 6 * out, y - lift, 8, 8,
          i % 3 == 2 ? RecapColors.tigerStripe : RecapColors.tiger, out);
    }
  }

  void river(Canvas canvas, Rect view, double height) {
    final top = height - 32;
    _box(canvas, view.left, top + 28, view.width, view.bottom - top,
        RecapColors.riverDeep);
    _repeat(view, _clock * 14, 192, (x, _) {
      stage.vector(canvas, 'river', Rect.fromLTWH(x, top, 192.5, 32));
    });
  }

  /// Soft clouds filling a gap below the road, set from its right-hand ledge.
  void clouds(Canvas canvas, double left, double right, double height) {
    if (right <= left) return;
    canvas.save();
    canvas.clipRect(Rect.fromLTRB(left, 0, right, height));
    final soft = Paint()
      ..color = RecapColors.opaque.withValues(alpha: 0.92);
    final from = max(left, -60.0);
    canvas.drawRect(Rect.fromLTRB(from, height - 30, right, height + 40), soft);
    var i = 0;
    for (var x = right - 16; x > from - 40; x -= 34, i++) {
      final y = height - 36 + (i.isOdd ? 10 : 0) + sin(_clock * 0.8 + i) * 3;
      canvas.drawCircle(Offset(x, y), i.isOdd ? 20 : 27, soft);
    }
    canvas.restore();
  }

  /// A small boat drifting under the first bridge.
  void boat(Canvas canvas, double left, double height) {
    final x = left + 190 + sin(_clock * 0.5) * 30;
    final y = height - 34 + (sin(_clock * 2) > 0 ? 2 : 0);
    _box(canvas, x, y, 44, 8, RecapColors.plank);
    _box(canvas, x + 6, y + 8, 32, 6, RecapColors.plankShade);
    _box(canvas, x + 20, y - 24, 4, 24, RecapColors.post);
    for (var row = 0; row < 4; row++) {
      _box(canvas, x + 24, y - 22 + row * 4, (row + 1) * 4, 4,
          RecapColors.lanternCream);
    }
  }

  /// The land's own ground, cut into stepped cliffs where it meets the river.
  void ground(Canvas canvas, Rect view, double feet, double camera,
      RecapLand land, double height) {
    double screen(double x) => x - camera + _home;
    final left = max(screen(land.from), view.left - 80);
    final right = min(screen(land.to), view.right + 80);
    if (right < view.left || left > view.right) return;
    final top = feet - RecapDimens.pathAboveFeet - 2;
    double step(double y) => ((y - top) / 8).floor() * 4;
    final shape = Path()..moveTo(left, top);
    shape.lineTo(right, top);
    for (var y = top; y < view.bottom; y += 8) {
      shape
        ..lineTo(right - step(y), y)
        ..lineTo(right - step(y), y + 8);
    }
    for (var y = top + ((view.bottom - top) / 8).ceil() * 8; y > top; y -= 8) {
      shape
        ..lineTo(left + step(y - 8), y)
        ..lineTo(left + step(y - 8), y - 8);
    }
    shape.close();

    final set = switch (land.season) {
      RecapSeason.monsoon => RecapLandSet.assam,
      RecapSeason.autumn => RecapLandSet.mp,
      _ => RecapLandSet.hyd,
    };
    canvas.save();
    canvas.clipPath(shape, doAntiAlias: false);
    final ground = Rect.fromLTRB(left, top, right, view.bottom);
    stage.depth.floor(canvas, ground, height, camera, set);
    canvas.restore();
  }

  static double _sag(double u) => 6 * sin(u * pi);

  /// How far below the path the deck is at [u] of the way over.
  static double drop(double u) => _sag(u) + 4 * sin(u * pi);

  /// Bridge [index]: rope first, then bamboo. The [back] is the hand rail
  /// behind him; the rest is the deck under him, which gives under each step
  /// and springs back. [fallen] is how long ago the loose plank went.
  void bridge(Canvas canvas, double feet, double left, int index,
      {required bool back, double? fallen}) {
    const length = RecapJourney.bridgeLength;
    final bamboo = index.isOdd;
    final torty = _home - left;
    final crossing = torty > 0 && torty < length;
    double sway(double x) =>
        crossing ? sin(_clock * 6 + x / 36) * 3 * sin(x / length * pi) : 0;
    double deck(double x) {
      var y = feet + _sag(x / length);
      final behind = torty - x;
      if (crossing && behind > -16) {
        y += 4 * exp(-behind.abs() / 34) * cos(behind / 11);
      }
      return y;
    }

    final rail = bamboo ? RecapColors.bambooDark : RecapColors.bridgeRope;
    if (back) {
      for (var x = 16.0; x < length - 16; x += 4) {
        final y = deck(x) - 32 + sway(x);
        _box(canvas, left + x, y, 4, 4, rail);
        if (x % 32 == 16) _box(canvas, left + x, y + 4, 4, 28 - sway(x), rail);
      }
      return;
    }
    // The loose one, third of the way past the middle.
    const loose = 112.0;
    for (var x = 16.0; x < length - 16; x += 16) {
      var y = deck(x + 6);
      var alpha = 1.0;
      if (x == loose && fallen != null && fallen > 0) {
        y += 240 * fallen * fallen;
        alpha = 1 - fallen;
      }
      if (alpha <= 0) continue;
      _box(canvas, left + x - 2, y - 2, bamboo ? 18 : 16, 16, RecapColors.post,
          alpha);
      if (bamboo) {
        for (var i = 0; i < 2; i++) {
          _box(canvas, left + x + i * 8, y, 6, 12, RecapColors.bamboo, alpha);
          _box(canvas, left + x + i * 8, y + 4, 6, 2, RecapColors.bambooDark,
              alpha);
        }
      } else {
        _box(canvas, left + x, y, 12, 4, RecapColors.plankLight, alpha);
        _box(canvas, left + x, y + 4, 12, 4, RecapColors.plank, alpha);
        _box(canvas, left + x, y + 8, 12, 4, RecapColors.plankShade, alpha);
      }
    }
    for (final x in const [0.0, length - 16]) {
      _box(canvas, left + x, feet - 48, 16, 4,
          bamboo ? RecapColors.bamboo : RecapColors.plankLight);
      _box(canvas, left + x + 2, feet - 44, 12, 60,
          bamboo ? RecapColors.bamboo : RecapColors.plankShade);
      for (var k = 0; k < 3; k++) {
        _box(canvas, left + x + 2, feet - 30 + k * 18, 12, 3,
            bamboo ? RecapColors.bambooDark : RecapColors.post);
      }
    }
  }

}
