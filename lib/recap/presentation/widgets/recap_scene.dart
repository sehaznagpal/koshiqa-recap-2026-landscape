import 'package:koshiqa/recap/constants/recap_fonts.dart';
import 'package:koshiqa/recap/domain/entities/recap_entity.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_journey.dart';
import 'package:koshiqa/recap/constants/recap_strings.dart';

/// What every direction needs to draw the two stops.
class RecapSceneData {
  const RecapSceneData({
    required this.journey,
    required this.page,
    required this.recap,
    required this.firstName,
    required this.bodyFont,
    required this.stepsCollected,
    required this.onStart,
    required this.onStepsCollected,
  });

  final RecapJourney journey;
  final int page;
  final RecapEntity recap;
  final String firstName;
  final RecapBodyFont bodyFont;
  final bool stepsCollected;
  final void Function() onStart, onStepsCollected;

  String get percentileLine => recap.isTopHalf
      ? RecapStrings.topHalf(recap.percentile)
      : RecapStrings.moving(firstName);
}
