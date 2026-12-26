import 'dart:math';
import 'dart:ui' show Offset;

import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/constants/recap_depth.dart';
import 'package:koshiqa/recap/constants/recap_timings.dart';

enum RecapSeason {
  openSky,
  spring,
  monsoon,
  autumn,
  winter,
  golden,
  amber,
  rose,
  plum,
  lilac,
  dusk,
  midnight,

  /// The spring of a date; [spring] is Hyderabad's orange.
  blossom
}

extension RecapSeasonTheme on RecapSeason {
  /// The four depths of Golden hour.
  bool get isGolden =>
      index >= RecapSeason.golden.index && index <= RecapSeason.plum.index;

  RecapTheme get theme => switch (this) {
        RecapSeason.openSky => RecapColors.openSky,
        RecapSeason.spring => RecapColors.spring,
        RecapSeason.monsoon => RecapColors.monsoon,
        RecapSeason.autumn => RecapColors.autumn,
        RecapSeason.winter => RecapColors.winter,
        RecapSeason.lilac => RecapColors.lilac,
        RecapSeason.dusk => RecapColors.dusk,
        RecapSeason.midnight => RecapColors.midnight,
        RecapSeason.blossom => RecapColors.blossom,
        _ => RecapColors.golden[index - RecapSeason.golden.index],
      };
}

/// The one world behind every screen. It only ever moves forward from where it
/// is, so skipping or going back never cuts.
class RecapWorld {
  RecapSeason _from = RecapSeason.openSky;
  RecapSeason season = RecapSeason.openSky;
  RecapTheme _start = RecapColors.openSky;
  double _mix = 1;

  /// The land underfoot, and the one it is taking over from.
  RecapLandSet land = RecapLandSet.open;
  RecapLandSet _landFrom = RecapLandSet.open;
  double _landMix = 1;

  /// Windows lit in the neighbourhood.
  int windows = 0;

  /// How far the street's sweep of light has got: 0 all dark, 1 all lit.
  double lit = 1;

  /// Where that light spreads from; without it, it sweeps left to right.
  Offset? litFrom;

  /// How much of [set] is underfoot.
  double landShare(RecapLandSet set) =>
      (set == land ? _landMix : 0) + (set == _landFrom ? 1 - _landMix : 0);

  double scroll = 0;
  double speed = 0;
  double clock = 0;

  /// How far the Golden hour sun has sunk, 0 to 1.
  double sink = 0;

  /// How many fireflies are out.
  double fireflies = 0;

  /// Set while the ending's sun comes up, 0 to 1.
  double? dawn;

  /// How long Torty has been standing.
  double still = 10;

  /// Opacity of each season's falling layer.
  final Map<RecapSeason, double> weather = {
    for (final s in RecapSeason.values) s: 0,
  };

  RecapTheme get theme => RecapTheme.lerp(_start, season.theme, eased);
  double get eased => _mix * _mix * (3 - 2 * _mix);

  /// How much of [s] is showing, for land and props.
  double share(RecapSeason s) =>
      (s == season ? eased : 0) + (s == _from ? 1 - eased : 0);

  /// Puts [set] underfoot at once.
  void groundIn(RecapLandSet set) {
    land = _landFrom = set;
    _landMix = 1;
  }

  /// Begins in [first] with nothing to blend from.
  void startIn(RecapSeason first) {
    season = _from = first;
    _start = first.theme;
    _mix = 1;
    sink = 0;
    fireflies = 0;
    dawn = null;
    for (final s in RecapSeason.values) {
      weather[s] = s == first && s != RecapSeason.openSky ? 1 : 0;
    }
  }

  void advance(double dt,
      {required RecapSeason sky,
      required RecapSeason falling,
      required double targetSpeed,
      double blend = RecapTimings.themeBlend,
      double glimmer = 0,
      double fade = RecapTimings.weatherFade,
      RecapLandSet? ground}) {
    if (ground != null && ground != land) {
      // The very first land has nothing to take over from.
      _landFrom = clock == 0 ? ground : land;
      land = ground;
      _landMix = clock == 0 ? 1 : 0;
    }
    _landMix = min(1, _landMix + dt / blend);
    clock += dt;
    if (sky != season) {
      _start = theme;
      _from = season;
      season = sky;
      _mix = 0;
    }
    _mix = min(1, _mix + dt / blend);
    sink = (sink + (sky.isGolden ? dt / RecapTimings.sunset : -dt / blend))
        .clamp(0.0, 1.0);
    fireflies += (glimmer - fireflies) * min(1, dt * 0.5);
    speed += (targetSpeed - speed) * min(1, dt * RecapTimings.speedEase);
    if (targetSpeed == 0 && speed < 3) speed = 0;
    scroll += speed * dt;
    still = speed == 0 ? still + dt : 0;
    for (final s in RecapSeason.values) {
      final target = s == falling && s != RecapSeason.openSky ? 1.0 : 0.0;
      final step = dt / fade;
      weather[s] = weather[s]! +
          (target - weather[s]!).clamp(-step, step).toDouble();
    }
  }
}
