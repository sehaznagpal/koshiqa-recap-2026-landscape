import 'package:koshiqa/recap/domain/entities/recap_sticker_type.dart';
import 'package:koshiqa/recap/domain/entities/recap_story_entity.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/art/recap_stage.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_hud.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_script.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_script_scene.dart';

/// Turns the script into scenes sharing one world and one top bar.
abstract final class RecapSceneRegistry {
  /// Sticker chapters are not in the script yet.
  static Set<RecapMotionFamily> get builtFamilies => const {};

  static List<RecapScriptScene> build(RecapStoryEntity story, RecapArt art) {
    final stage = RecapStage(art);
    final hud = RecapHud(stage, story.data.userName);
    final script = recapScript(story.data);
    final scenes = <RecapScriptScene>[];
    var carried = 0;
    for (var i = 0; i < script.length; i++) {
      final spec = script[i];
      // The chapter's segment fills across all of its screens.
      var before = 0.0, length = 0.0;
      for (var j = 0; j < script.length; j++) {
        if (script[j].chapter != spec.chapter) continue;
        final seconds = script[j].intro + script[j].hold;
        length += seconds;
        if (j < i) before += seconds;
      }
      scenes.add(RecapScriptScene(spec, stage, hud,
          isLast: i == script.length - 1,
          carried: carried,
          chapterBefore: before,
          chapterLength: length));
      if (spec.item != null) carried++;
    }
    return scenes;
  }
}
