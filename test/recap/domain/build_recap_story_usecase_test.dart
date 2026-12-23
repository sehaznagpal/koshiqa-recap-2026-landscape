import 'package:flutter_test/flutter_test.dart';
import 'package:koshiqa/recap/data/mock/mock_recap_repository.dart';
import 'package:koshiqa/recap/domain/entities/recap_data_entity.dart';
import 'package:koshiqa/recap/domain/entities/recap_sticker_type.dart';
import 'package:koshiqa/recap/domain/entities/recap_story_entity.dart';
import 'package:koshiqa/recap/domain/usecases/build_recap_story_usecase.dart';

Future<RecapDataEntity> _user(RecapMockScenario scenario) async =>
    (await MockRecapRepository(scenario: scenario, delay: Duration.zero)
            .fetchRecap())
        .getOrElse(() => throw StateError('mock'));

List<RecapStickerType> _played(RecapStoryEntity story) => [
      for (final scene in story.scenes)
        if (scene.sticker != null) scene.sticker!.type,
    ];

void main() {
  const build = BuildRecapStoryUseCase();
  final all = RecapMotionFamily.values.toSet();
  const built = {RecapMotionFamily.rush, RecapMotionFamily.comeback};

  RecapStoryEntity story(RecapDataEntity data, Set<RecapMotionFamily> f) =>
      build(BuildRecapStoryParams(data: data, builtFamilies: f));

  test('plays at most six, rarest last, all in the collection', () async {
    final data = await _user(RecapMockScenario.collector);
    final result = story(data, all);
    final played = _played(result);
    expect(played, hasLength(6));
    expect(played.last, RecapStickerType.skyHigh);
    expect(result.collection, hasLength(15));
    expect(result.shareStickers, hasLength(10));
  });

  test('adjacent stickers never share a background', () async {
    final result = story(await _user(RecapMockScenario.collector), all);
    final backgrounds = [
      for (final s in result.scenes)
        if (s.sticker != null) s.background,
    ];
    for (var i = 1; i < backgrounds.length; i++) {
      expect(backgrounds[i], isNot(backgrounds[i - 1]));
    }
  });

  test('separates neighbouring families where possible', () async {
    final played =
        _played(story(await _user(RecapMockScenario.collector), all));
    for (var i = 1; i < played.length; i++) {
      expect(played[i].family, isNot(played[i - 1].family));
    }
  });

  test('unbuilt families go straight to the collection', () async {
    final result = story(await _user(RecapMockScenario.typical), built);
    expect(_played(result),
        [RecapStickerType.lightningLegs, RecapStickerType.boomerang]);
    expect(result.collection, hasLength(4));
  });

  test('same input gives the same output', () async {
    final data = await _user(RecapMockScenario.collector);
    expect(_played(story(data, all)), _played(story(data, all)));
  });

  test('no stickers still ends on the collection', () async {
    final result = story(await _user(RecapMockScenario.noStickers), all);
    expect(result.scenes.last.kind, RecapSceneKind.collection);
    expect(_played(result), isEmpty);
  });
}
