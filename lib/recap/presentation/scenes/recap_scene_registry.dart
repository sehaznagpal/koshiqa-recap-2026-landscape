import 'package:koshiqa/recap/domain/entities/recap_sticker_type.dart';
import 'package:koshiqa/recap/domain/entities/recap_story_entity.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/art/recap_stage.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_pattern_view.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_script.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_script_scene.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_side_view.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_village_view.dart';

/// Turns the script into scenes sharing one world.
abstract final class RecapSceneRegistry {
  /// Sticker chapters are not in the script yet.
  static Set<RecapMotionFamily> get builtFamilies => const {};

  static List<RecapScriptScene> build(RecapStoryEntity story, RecapArt art,
      {int? startChapter}) {
    final stage = RecapStage(art);
    final script = recapScript(story.data);
    final scenes = <RecapScriptScene>[];
    var carried = 0;
    final walk = [
      for (final spec in script)
        if (spec.leg case (final journey, _)) journey,
    ].firstOrNull;
    // A chapter with no screens has no segment on the bar.
    final chapters = [
      ...{
        for (final spec in script)
          if (spec.chapter < 6) spec.chapter
      }
    ];
    for (var i = 0; i < script.length; i++) {
      final spec = script[i];
      // Each chapter has its own segments, one per screen.
      bool own(int j) => script[j].chapter == spec.chapter;
      final all = [for (var j = 0; j < script.length; j++) if (own(j)) j];
      scenes.add(RecapScriptScene(spec, stage,
          data: story.data,
          carried: carried,
          segment: all.indexOf(i),
          segments: all.length,
          chapters: chapters,
          behind:
              spec.chapter == 2 || spec.chapter == 3 ? walk : null));
      if (spec.trophy != null ||
          spec.village == RecapVillageBeat.torch ||
          spec.village == RecapVillageBeat.can) {
        carried++;
      }
      if (spec.side case final step?
          when step < recapSideItems(story.data).length) {
        carried++;
      }
      carried += switch (spec.pattern) {
        RecapBeatOfDay.bolt => 1,
        RecapBeatOfDay.shoe => 2,
        _ => 0,
      };
    }
    return scenes;
  }
}
