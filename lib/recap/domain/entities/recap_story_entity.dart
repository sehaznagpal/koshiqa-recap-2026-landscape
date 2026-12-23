import 'package:koshiqa/recap/domain/entities/recap_data_entity.dart';

enum RecapSceneKind {
  start,
  totalSteps,
  activeDays,
  bestDay,
  sticker,
  collection,
}

class RecapSceneSpec {
  const RecapSceneSpec(this.kind, {this.sticker, this.background = 0});

  final RecapSceneKind kind;
  final RecapEarnedStickerEntity? sticker;

  /// Index into the sticker sky palette. Adjacent sticker scenes differ.
  final int background;
}

class RecapStoryEntity {
  const RecapStoryEntity({
    required this.data,
    required this.scenes,
    required this.collection,
    required this.shareStickers,
  });

  final RecapDataEntity data;
  final List<RecapSceneSpec> scenes;

  /// Every earned sticker, by priority.
  final List<RecapEarnedStickerEntity> collection;
  final List<RecapEarnedStickerEntity> shareStickers;
}
