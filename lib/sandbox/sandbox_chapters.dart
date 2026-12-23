import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/data/mock/recap_mock_data.dart';
import 'package:koshiqa/recap/data/models/recap_model.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_script.dart';

/// SANDBOX ONLY: the chapters as reviewers pick them.
class SandboxChapter {
  const SandboxChapter(
      this.number, this.name, this.route, this.scene, this.item);

  final int number;
  final String name, route;
  final SandboxScene scene;

  /// A recap item's name, or a sandbox image's.
  final String item;
}

enum SandboxScene { openSky, spring, goldenHour, lilac, dusk, midnight }

const String sandboxHome = '/';
const String sandboxPlayAll = '/all';

const List<SandboxChapter> sandboxChapters = [
  SandboxChapter(1, 'Total stats', '/total-stats', SandboxScene.openSky,
      'trophy'),
  SandboxChapter(2, 'Contests', '/contests', SandboxScene.spring, 'star'),
  SandboxChapter(3, 'Your pattern', '/your-pattern', SandboxScene.goldenHour,
      'bolt'),
  SandboxChapter(4, 'Side stuff', '/side-stuff', SandboxScene.lilac, 'clock'),
  SandboxChapter(5, 'Community', '/community', SandboxScene.dusk, 'torch'),
  SandboxChapter(6, 'Koshiqa', '/koshiqa', SandboxScene.midnight, 'shell'),
  SandboxChapter(
      7, 'Share card', '/share-card', SandboxScene.openSky, 'crown'),
];

/// The scripted screens of chapter [number], as (first, one past the last), or
/// null while it has none. A chapter unlocks as soon as it is scripted.
(int, int)? sandboxSpan(int number) {
  final data = RecapModel.fromJson(recapMockJson(recapTypicalStickers))
      .toEntity();
  final script = recapScript(data);
  bool own(RecapScreenSpec spec) => spec.chapter == number - 1;
  final first = script.indexWhere(own);
  return first < 0 ? null : (first, script.lastIndexWhere(own) + 1);
}

RecapItem? sandboxRecapItem(String name) {
  for (final item in RecapItem.values) {
    if (item.name == name) return item;
  }
  return null;
}

RecapTheme _night(List<Color> sky, Color ink, Color lip) => RecapTheme(
      sky: sky,
      ink: ink,
      lip: lip,
      label: ink,
      dialog: ink,
      header: ink,
      headerDepth: lip,
      headerShine: ink,
    );

/// Colours of the scenes the story has not reached yet.
RecapTheme sandboxTheme(SandboxScene scene) => switch (scene) {
      SandboxScene.openSky => RecapColors.openSky,
      SandboxScene.spring => RecapColors.spring,
      SandboxScene.goldenHour || SandboxScene.dusk => _night(const [
          Color(0xFF8E7CC3),
          Color(0xFFB98AC6),
          Color(0xFFE59DB4),
          Color(0xFFF8B79A),
          Color(0xFFFFDDA8),
        ], const Color(0xFF43103A), const Color(0xFFB9707E)),
      SandboxScene.lilac => _night(const [
          Color(0xFFC4BCF0),
          Color(0xFFCBC4F2),
          Color(0xFFD3CBF4),
          Color(0xFFDDD2F4),
          Color(0xFFE8DAF2),
        ], const Color(0xFF340A80), const Color(0xFF8E83DB)),
      SandboxScene.midnight => _night(const [
          Color(0xFF0F1B4D),
          Color(0xFF121F59),
          Color(0xFF172868),
          Color(0xFF1F347C),
          Color(0xFF2A4092),
        ], const Color(0xFFFFFFFF), const Color(0xFF8E9DE0)),
    };
