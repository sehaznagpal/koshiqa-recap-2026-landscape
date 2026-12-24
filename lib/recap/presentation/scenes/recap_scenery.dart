import 'dart:math';

import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/constants/recap_strings.dart';
import 'package:koshiqa/recap/constants/recap_text_styles.dart';
import 'package:koshiqa/recap/presentation/art/recap_stage.dart';
import 'package:koshiqa/recap/presentation/motion/recap_text_image.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_journey.dart';
import 'package:koshiqa/recap/presentation/world/recap_world.dart';

/// (art, size, camera distance past arrival, left edge on screen there).
typedef _Prop = (String, Size, double, double);

const double _home = RecapDimens.tortyLeft + 48;
const double _mid = 0.6, _far = 0.2;

const Map<RecapSeason, List<_Prop>> _landmarks = {
  RecapSeason.spring: [
    ('land_charminar', Size(200, 240), 0, 128),
    ('land_boulders', Size(144, 80), 0, 10),
    ('land_boulders', Size(180, 100), 380, 180),
    ('land_charminar', Size(100, 120), 720, 210),
  ],
  RecapSeason.monsoon: [
    ('land_stilthouse', Size(170, 160), 0, 160),
    ('land_teagarden', Size(288, 104), 420, 40),
    ('land_stilthouse', Size(102, 96), 760, 220),
  ],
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
  final Map<String, RecapTextImage> _signs = {};

  double get _clock => stage.world.clock;

  void _box(Canvas canvas, double x, double y, double w, double h, Color colour,
      [double alpha = 1]) {
    _flat.color = colour.withValues(alpha: alpha.clamp(0, 1));
    canvas.drawRect(
        Rect.fromLTWH(x.roundToDouble(), y.roundToDouble(), w, h), _flat);
  }

  /// A stepped skyline filling the view down to its foot, never ending.
  void _ridge(Canvas canvas, Rect view, double travel, double alpha,
      Color colour, double Function(double) top) {
    const step = 8.0;
    var x = ((view.left + travel) / step).floor() * step;
    for (; x - travel < view.right; x += step) {
      final y = (top(x) / 4).round() * 4.0;
      _box(canvas, x - travel, y, step + 0.5, view.bottom - y, colour, alpha);
    }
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
      (34.0, 96.0, RecapColors.kiteRed),
      (298.0, 140.0, RecapColors.kiteBlue),
      (250.0, 60.0, RecapColors.kiteGold),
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

  /// The far silhouettes.
  void far(Canvas canvas, Rect view, double feet, double camera,
      double Function(RecapSeason) share) {
    final travel = camera * _far;
    final hyd = share(RecapSeason.spring);
    if (hyd > 0) {
      _ridge(canvas, view, travel, hyd, RecapColors.farCity, (_) => feet - 92);
      _repeat(view, travel, 150, (x, i) {
        final tall = i.isEven ? 44.0 : 28.0;
        // A dome between two minarets.
        for (var row = 0; row < 6; row++) {
          final half = [8.0, 16.0, 20.0, 24.0, 24.0, 24.0][row];
          _box(canvas, x + 56 - half, feet - 120 + row * 6, half * 2, 6,
              RecapColors.farCity, hyd);
        }
        _box(canvas, x + 54, feet - 132, 4, 12, RecapColors.farCity, hyd);
        for (final side in [x + 16, x + 92]) {
          _box(canvas, side, feet - 92 - tall, 6, tall, RecapColors.farCity,
              hyd);
          _box(canvas, side - 2, feet - 100 - tall, 10, 8, RecapColors.farCity,
              hyd);
        }
      });
    }
    final assam = share(RecapSeason.monsoon);
    if (assam > 0) {
      _ridge(canvas, view, travel, assam, RecapColors.farHill,
          (x) => feet - 140 - 36 * sin(x / 70) - 18 * sin(x / 29));
      _ridge(canvas, view, travel * 1.5, assam, RecapColors.nearHill,
          (x) => feet - 106 - 20 * sin(x / 55 + 2));
      final first = journey.lands
          .where((l) => l.season == RecapSeason.monsoon)
          .firstOrNull;
      if (first != null) {
        _rhino(
            canvas, 250 + (first.arrival - camera) * _far, feet - 112, assam);
      }
    }
    final mp = share(RecapSeason.autumn);
    if (mp > 0) {
      // Flat-topped sandstone.
      _ridge(canvas, view, travel, mp, RecapColors.sandstoneFar, (x) {
        final high = sin(x / 80) + sin(x / 33) * 0.4;
        return feet - (high > 0.3 ? 176 : (high > -0.5 ? 132 : 104));
      });
    }
  }

  /// Small and far off, its head dipping to graze.
  void _rhino(Canvas canvas, double x, double y, double alpha) {
    final dip = sin(_clock * 1.6) > 0 ? 4.0 : 0.0;
    void part(double dx, double dy, double w, double h) =>
        _box(canvas, x + dx, y + dy, w, h, RecapColors.rhino, alpha);
    part(0, 0, 32, 16);
    part(4, 16, 6, 8);
    part(22, 16, 6, 8);
    part(30, 4 + dip, 14, 10);
    part(42, dip, 4, 6);
    part(-4, 2, 4, 6);
  }

  /// The middle layer: each land's rolling ground and what stands on it.
  void middle(Canvas canvas, Rect view, double feet, double camera,
      double Function(RecapSeason) share) {
    final travel = camera * _mid;
    final hyd = share(RecapSeason.spring);
    if (hyd > 0) {
      _ridge(canvas, view, travel, hyd, RecapColors.sandHill,
          (x) => feet - 44 - 14 * sin(x / 90));
    }
    final mp = share(RecapSeason.autumn);
    if (mp > 0) {
      _ridge(canvas, view, travel, mp, RecapColors.sandstone,
          (x) => feet - 52 - 24 * sin(x / 120) - 8 * sin(x / 37));
    }
    final assam = share(RecapSeason.monsoon);
    if (assam > 0) {
      for (var row = 0; row < 4; row++) {
        _ridge(
            canvas,
            view,
            travel + row * 17,
            assam,
            row.isEven ? RecapColors.teaLight : RecapColors.teaDark,
            (x) => feet - 80 + row * 18 - ((x ~/ 16).isEven ? 6 : 0));
      }
    }
    for (final land in journey.lands) {
      for (final (art, size, past, left) in _landmarks[land.season]!) {
        final x = left + (land.arrival + past - camera) * _mid;
        if (x > view.right || x + size.width < view.left) continue;
        if (land.season == RecapSeason.autumn && past == 0 && art == 'land_saltree') {
          _tail(canvas, x + size.width / 2, feet - 44);
        }
        stage.vector(canvas, art, Offset(x, feet - 16 - size.height) & size);
      }
      if (land.season == RecapSeason.monsoon) {
        final x = (land.arrival - camera) * _mid;
        _stall(canvas, x + 44, feet - 16);
        _basket(canvas, x + 132, feet - 16);
        _basket(canvas, x + 330, feet - 16);
        _basket(canvas, x + 354, feet - 16);
      }
    }
    if (assam > 0) {
      for (var i = 0; i < 3; i++) {
        _repeat(
            view,
            travel - _clock * (6 + i * 2) + i * 130,
            420,
            (x, _) => _box(canvas, x, feet - 120 + i * 30, 190, 8,
                RecapColors.opaque, 0.18 * assam));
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

  /// A tea stall with a steaming kettle.
  void _stall(Canvas canvas, double x, double ground) {
    _box(canvas, x, ground - 44, 6, 44, RecapColors.post);
    _box(canvas, x + 58, ground - 44, 6, 44, RecapColors.post);
    for (var i = 0; i < 9; i++) {
      _box(canvas, x - 4 + i * 8, ground - 56, 8, 12,
          i.isEven ? RecapColors.kiteRed : RecapColors.lanternCream);
    }
    _box(canvas, x, ground - 24, 64, 24, RecapColors.plankShade);
    _box(canvas, x - 4, ground - 28, 72, 6, RecapColors.plankLight);
    _box(canvas, x + 20, ground - 40, 18, 12, RecapColors.kettle);
    _box(canvas, x + 38, ground - 38, 8, 4, RecapColors.kettle);
    _box(canvas, x + 24, ground - 44, 10, 4, RecapColors.kettle);
    for (var i = 0; i < 4; i++) {
      final rise = (_clock * 0.6 + i / 4) % 1;
      _box(canvas, x + 44 + sin(rise * 6) * 4, ground - 42 - rise * 28, 4, 4,
          RecapColors.opaque, 0.8 * (1 - rise));
    }
  }

  /// A woven basket heaped with leaves.
  void _basket(Canvas canvas, double x, double ground) {
    _box(canvas, x + 4, ground - 28, 16, 8, RecapColors.teaLight);
    _box(canvas, x, ground - 22, 24, 8, RecapColors.teaDark);
    for (var row = 0; row < 4; row++) {
      for (var i = row; i < 6 - (row ~/ 2); i++) {
        _box(canvas, x + i * 4, ground - 16 + row * 4, 4, 4,
            (i + row).isEven ? RecapColors.plankLight : RecapColors.plank);
      }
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

  /// The land's own ground, cut into stepped cliffs where it meets the river,
  /// with its welcome sign by the path.
  void ground(
      Canvas canvas, Rect view, double feet, double camera, RecapLand land) {
    double screen(double x) => x - camera + _home;
    final left = max(screen(land.from), view.left - 80);
    final right = min(screen(land.to), view.right + 80);
    if (right < view.left || left > view.right) return;
    final top = feet - 20;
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

    final (base, lip, fleck) = switch (land.season) {
      RecapSeason.monsoon => (
          RecapColors.wetGround,
          RecapColors.wetLip,
          RecapColors.wetFleck
        ),
      RecapSeason.autumn => (
          RecapColors.ochreGround,
          RecapColors.ochreLip,
          RecapColors.ochreFleck
        ),
      _ => (RecapColors.sandGround, RecapColors.sandLip, RecapColors.sandFleck),
    };
    canvas.save();
    canvas.clipPath(shape, doAntiAlias: false);
    _box(canvas, left, top, right - left, view.bottom - top, base);
    _box(canvas, left, top, right - left, 6, lip);
    _repeat(view, camera - _home, 28, (x, i) {
      _box(canvas, x, top + 6, 8, 4, lip);
      _box(canvas, x + (i * 13 % 20), top + 18 + (i * 7 % 40), 8, 4, fleck);
    });
    for (var y = top; y < view.bottom; y += 8) {
      _box(canvas, right - step(y) - 6, y, 6, 8, RecapColors.dim, 0.25);
      _box(canvas, left + step(y), y, 6, 8, RecapColors.dim, 0.25);
    }
    canvas.restore();
    _sign(canvas, screen(land.arrival + 120), top + 6, land.contest.name);
  }

  void _sign(Canvas canvas, double x, double ground, String place) {
    final text = _signs[place] ??=
        RecapTextImage(RecapStrings.welcome(place), RecapTextStyles.tag);
    final scale = min(1.0, 150 / text.width);
    final width = text.width * scale + 20;
    if (x > stageWidth * 3 || x + width < -stageWidth * 2) return;
    _box(canvas, x + 12, ground - 40, 6, 40, RecapColors.post);
    _box(canvas, x + width - 18, ground - 40, 6, 40, RecapColors.post);
    _box(canvas, x, ground - 68, width, 34, RecapColors.post);
    _box(canvas, x + 4, ground - 64, width - 8, 26, RecapColors.lanternCream);
    canvas.save();
    canvas.translate(x + 10, ground - 51 - text.height * scale / 2);
    canvas.scale(scale);
    text.paint(canvas, Offset.zero, RecapColors.post);
    canvas.restore();
  }

  static const double stageWidth = RecapDimens.designWidth;

  static double _sag(double u) => 8 * sin(u * pi);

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
        y += 6 * exp(-behind.abs() / 34) * cos(behind / 11);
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

  void dispose() {
    for (final sign in _signs.values) {
      sign.dispose();
    }
    _signs.clear();
  }
}
