// The highlight's height and overlaps at phone sizes, in the real fonts:
// flutter test tool/recap_layout_test.dart
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/constants/recap_type.dart';
import 'package:koshiqa/recap/data/mock/recap_mock_data.dart';
import 'package:koshiqa/recap/data/models/recap_model.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/art/recap_stage.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_item_show.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_script.dart';
import 'package:koshiqa/recap/presentation/type/recap_block.dart';

class _Art extends Fake implements RecapArt {}

/// A screen's height in design units.
double _design(double width, double height) =>
    height * RecapDimens.designWidth / width;

void main() {
  final data =
      RecapModel.fromJson(recapMockJson(recapTypicalStickers)).toEntity();
  const items = [
    RecapItem.trophy,
    RecapItem.rocket,
    RecapItem.yoyo,
    RecapItem.queencrown,
    RecapItem.bolt,
    RecapItem.shoe,
    RecapItem.bandage,
    RecapItem.whistle,
    RecapItem.gloves,
    RecapItem.bingo,
    RecapItem.clock,
    RecapItem.backpack,
    RecapItem.torch,
    RecapItem.wateringCan,
  ];

  testWidgets('every highlight stands at one height and nothing overlaps',
      (tester) async {
    await tester.runAsync(() async {
      HttpOverrides.global = null;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (call) async => Directory.systemTemp.createTempSync().path);
      await RecapFonts.preload();
    });
    final problems = <String>[];
    void check(bool ok, String what) {
      if (!ok) problems.add(what);
    }

    for (final (width, tall) in const [
      (360.0, 640.0),
      (390.0, 844.0),
      (430.0, 932.0),
    ]) {
      final height = _design(width, tall);
      final middle = height * RecapSpace.highlightAt;
      final head = RecapStage.headTop(height);

      for (final item in items) {
        final show =
            RecapItemShow(item, data, RecapStage(_Art()), 1, plants: 2);
        final (hero, bubble) = show.places(height);
        final stat = show.area(height);
        check((hero.center.dy - middle).abs() < 0.5, '$item $tall: highlight');
        check(stat.top >= 60 * recapUnit,
            '$item $tall: top ${stat.top} reaches the chapter name');
        check(stat.bottom <= bubble.top + 0.5,
            '$item $tall: bottom ${stat.bottom} into bubble ${bubble.top}');
      }

      for (final spec in recapScript(data)) {
        final stats = [
          for (final cue in spec.cues)
            if (cue.beat.stat case final stat?) stat.parts,
          for (final step in [if (spec.leg case (final j, final i)) j.steps[i]])
            for (final cue in step.cues)
              if (cue.beat.stat case final stat?) stat.parts,
        ];
        for (final parts in stats) {
          if (parts.isEmpty) continue;
          final block = RecapBlock(parts);
          final hero = block.rect(block.hero, height);
          final text = parts.first.text;
          check((hero.center.dy - middle).abs() < 0.5, '$text $tall: highlight');
          check(block.area(height).top >= 60 * recapUnit,
              '$text $tall: top ${block.area(height).top}');
          check(block.area(height).bottom <= head,
              '$text $tall: bottom ${block.area(height).bottom} past $head');
          block.dispose();
        }
      }
    }
    expect(problems, isEmpty, reason: problems.join('\n'));
  });
}
