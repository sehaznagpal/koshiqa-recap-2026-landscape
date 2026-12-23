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
    return [
      for (var i = 0; i < script.length; i++)
        RecapScriptScene(script[i], stage, hud,
            isLast: i == script.length - 1),
    ];
  }
}
