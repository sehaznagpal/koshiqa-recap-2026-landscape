import 'package:koshiqa/recap/domain/entities/recap_sticker_type.dart';
import 'package:koshiqa/recap/domain/entities/recap_story_entity.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/art/recap_stage.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_scene.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_start_scene.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_total_steps_scene.dart';

typedef RecapSceneBuilder = RecapScene Function(
    RecapStage stage, RecapStoryEntity story, RecapSceneSpec spec);

/// The one place a new scene or motion family is added.
abstract final class RecapSceneRegistry {
  static final Map<RecapSceneKind, RecapSceneBuilder> _scenes = {
    RecapSceneKind.start: (stage, story, spec) => RecapStartScene(stage),
    RecapSceneKind.totalSteps: (stage, story, spec) =>
        RecapTotalStepsScene(stage, story.data.totalSteps),
  };

  static final Map<RecapMotionFamily, RecapSceneBuilder> _families = {};

  static Set<RecapMotionFamily> get builtFamilies => _families.keys.toSet();

  /// Scenes for the story, leaving out any not built yet.
  static List<RecapScene> build(RecapStoryEntity story, RecapArt art) {
    final stage = RecapStage(art);
    return [
      for (final spec in story.scenes)
        if (spec.kind == RecapSceneKind.sticker
                ? _families[spec.sticker!.type.family]
                : _scenes[spec.kind]
            case final builder?)
          builder(stage, story, spec),
    ];
  }
}
