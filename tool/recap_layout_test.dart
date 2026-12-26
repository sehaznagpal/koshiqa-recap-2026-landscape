// The highlight's height and overlaps at phone sizes, in the real fonts:
// flutter test tool/recap_layout_test.dart
import 'dart:io';
import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/constants/recap_type.dart';
import 'package:koshiqa/recap/data/mock/recap_mock_data.dart';
import 'package:koshiqa/recap/data/models/recap_model.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/art/recap_stage.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_inventory.dart';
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

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('plugins.flutter.io/path_provider'),
            (call) async => Directory.systemTemp.createTempSync().path);
    await RecapFonts.preload();
  });

  test('the inventory rows', () {
    expect({
      for (final n in [1, 5, 7, 8, 9, 10, 13, 14, 20]) n: recapItemRows(n)
    }, {
      1: [1],
      5: [5],
      7: [7],
      8: [4, 4],
      9: [5, 4],
      10: [5, 5],
      13: [7, 6],
      14: [7, 7],
      20: [7, 7],
    });
    expect(recapCollection(data), unorderedEquals(items));
    recapItemLimit = 9;
    expect(recapCollection(data).length, 9);
    recapItemLimit = null;
  });

  testWidgets('every item plays through', (tester) async {
    await tester.runAsync(() async {
      final art = await RecapArt.load();
      final stage = RecapStage(art);
      for (final limit in [null, 1, 9]) {
        recapItemLimit = limit;
        for (final item in items) {
          final show = RecapItemShow(item, data, stage, 1);
          final recorder = PictureRecorder();
          final canvas = Canvas(recorder);
          for (var s = -0.5; s < RecapItemShow.settled(item) + 1; s += 0.05) {
            show.paintItem(canvas, s,
                lies: const Offset(200, 500), at: const Offset(120, 500));
            show.paintStat(canvas, s, 615, 100, RecapTone.day);
            show.paintOver(canvas, s, 615, 100, head: 120);
          }
          recorder.endRecording().dispose();
          show.dispose();
        }
      }
      recapItemLimit = null;
    });
  });

  testWidgets('every highlight stands at one height and nothing overlaps',
      (tester) async {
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
        final index = recapCollection(data).indexOf(item);
        check(show.slot == index && index >= 0, '$item: slot ${show.slot}');
        final places = show.slots(height);
        check(places.length == 14, '$item: ${places.length} slots');
        final panel = places
            .reduce((a, b) => a.expandToInclude(b))
            .inflate(7);
        check(panel.top >= 42 && panel.left >= 0 && panel.right <= 346,
            '$item $tall: inventory $panel');
        check(panel.bottom <= stat.top,
            '$item $tall: inventory ${panel.bottom} over stat ${stat.top}');
        check(places.first.width >= 24, '$item $tall: slot ${places.first}');
        check(show.lines.length <= 3, '$item: ${show.lines}');
        check(show.lines.first.startsWith('You unlocked The') &&
            show.lines.first.endsWith('!'), '$item: ${show.lines}');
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
          // A drawing that gives way lets its title come nearer the name.
          final least = parts.any((p) => p.smallest != null) ? 46 : 60;
          check(block.area(height).top >= least * recapUnit,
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
