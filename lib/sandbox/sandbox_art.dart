import 'dart:ui' as ui;

import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/sandbox/sandbox_chapters.dart';

/// SANDBOX ONLY: the story's art plus what only the index draws.
class SandboxArt {
  SandboxArt._(this.recap, this._extra);

  final RecapArt recap;
  final Map<String, ui.Image> _extra;

  static const List<String> _vectors = [
    'golden_sun', 'golden_cloud', 'golden_land', 'lilac_cloud', //
    'lilac_sparkle', 'lilac_tree', 'lilac_land', 'night_stars', 'night_moon',
    'night_land',
  ];
  static const List<String> _images = ['bolt', 'clock', 'torch', 'shell'];

  static Future<SandboxArt>? _loading;

  static Future<SandboxArt> load() => _loading ??= _load();

  static Future<SandboxArt> _load() async => SandboxArt._(
        await RecapArt.load(),
        {
          for (final name in _vectors)
            name: await recapSvg('assets/sandbox/sandbox_$name.svg'),
          for (final name in _images)
            name: await recapImage('assets/sandbox/sandbox_$name.png'),
        },
      );

  ui.Image scene(String name) => _extra[name] ?? recap.vector[name]!;

  ui.Image item(String name) {
    final item = sandboxRecapItem(name);
    return item == null ? _extra[name]! : recap.items[item]!;
  }
}
