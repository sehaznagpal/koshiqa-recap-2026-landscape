import 'package:koshiqa/core/usecases/usecases.dart';
import 'package:koshiqa/recap/domain/entities/recap_data_entity.dart';
import 'package:koshiqa/recap/domain/entities/recap_sticker_type.dart';
import 'package:koshiqa/recap/domain/entities/recap_story_entity.dart';

class BuildRecapStoryParams {
  const BuildRecapStoryParams({
    required this.data,
    required this.builtFamilies,
  });

  final RecapDataEntity data;
  final Set<RecapMotionFamily> builtFamilies;
}

/// Turns a user's stats and stickers into the ordered list of scenes.
/// Pure: the same input always gives the same output.
class BuildRecapStoryUseCase extends UseCaseWithParamsNonFuture<
    RecapStoryEntity, BuildRecapStoryParams> {
  const BuildRecapStoryUseCase();

  static const int maxStickerScenes = 6;
  static const int maxShareStickers = 10;
  static const int stickerBackgrounds = 4;

  @override
  RecapStoryEntity call(BuildRecapStoryParams params) {
    final unique = <RecapStickerType, RecapEarnedStickerEntity>{
      for (final sticker in params.data.stickers) sticker.type: sticker,
    };
    final collection = unique.values.toList()
      ..sort((a, b) => a.type.index.compareTo(b.type.index));

    final played = collection
        .where((s) => params.builtFamilies.contains(s.type.family))
        .take(maxStickerScenes)
        .toList()
        .reversed
        .toList();
    _separateFamilies(played);

    return RecapStoryEntity(
      data: params.data,
      collection: collection,
      shareStickers: collection.take(maxShareStickers).toList(),
      scenes: [
        const RecapSceneSpec(RecapSceneKind.start),
        const RecapSceneSpec(RecapSceneKind.totalSteps),
        const RecapSceneSpec(RecapSceneKind.activeDays),
        const RecapSceneSpec(RecapSceneKind.bestDay),
        for (var i = 0; i < played.length; i++)
          RecapSceneSpec(
            RecapSceneKind.sticker,
            sticker: played[i],
            background: i % stickerBackgrounds,
          ),
        const RecapSceneSpec(RecapSceneKind.collection),
      ],
    );
  }

  /// Breaks up neighbours of the same family by pulling a different one
  /// forward. The last (rarest) sticker never moves.
  void _separateFamilies(List<RecapEarnedStickerEntity> list) {
    for (var i = 1; i < list.length - 1; i++) {
      final previous = list[i - 1].type.family;
      if (list[i].type.family != previous) continue;
      for (var j = i + 1; j < list.length - 1; j++) {
        if (list[j].type.family == previous) continue;
        final moved = list[i];
        list[i] = list[j];
        list[j] = moved;
        break;
      }
    }
  }
}
