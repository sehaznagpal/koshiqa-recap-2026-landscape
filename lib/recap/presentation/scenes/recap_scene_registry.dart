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
    final found = [
      for (final spec in script)
        if (spec.moment case final moment?) moment.item,
    ];
    for (var i = 0; i < script.length; i++) {
      final spec = script[i];
      // Each chapter has its own segments, one per screen.
      bool own(int j) => script[j].chapter == spec.chapter;
      final all = [for (var j = 0; j < script.length; j++) if (own(j)) j];
      scenes.add(RecapScriptScene(spec, stage, hud,
          data: story.data,
          found: found,
          carried: carried,
          segment: all.indexOf(i),
          segments: all.length));
      if (spec.moment != null) carried++;
    }
    return scenes;
  }
}
