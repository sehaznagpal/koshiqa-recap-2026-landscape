import 'package:koshiqa/recap/domain/entities/recap_entity.dart';
import 'package:koshiqa/recap/domain/entities/recap_sticker_entity.dart';

class RecapModel {
  final String firstName;
  final int totalSteps2026;
  final int percentile;
  final String stickerId;
  final String stickerLabel;

  const RecapModel({
    required this.firstName,
    required this.totalSteps2026,
    required this.percentile,
    required this.stickerId,
    required this.stickerLabel,
  });

  factory RecapModel.fromJson(dynamic json) {
    final root = json is Map ? json['data'] : null;
    final data = root is Map ? root : const {};
    final sticker = data['stepsSticker'];
    int number(Object? value) => value is num ? value.toInt() : 0;
    String text(Object? value) => value is String ? value : '';
    return RecapModel(
      firstName: text(data['firstName']),
      totalSteps2026: number(data['totalSteps2026']),
      percentile: number(data['percentile']).clamp(0, 99),
      stickerId: sticker is Map ? text(sticker['id']) : '',
      stickerLabel: sticker is Map ? text(sticker['label']) : '',
    );
  }

  /// Null when the user has no steps to recap.
  RecapEntity? toEntity() => totalSteps2026 <= 0
      ? null
      : RecapEntity(
          firstName: firstName,
          totalSteps2026: totalSteps2026,
          percentile: percentile,
          stepsSticker: RecapStickerEntity(id: stickerId, label: stickerLabel),
        );
}
