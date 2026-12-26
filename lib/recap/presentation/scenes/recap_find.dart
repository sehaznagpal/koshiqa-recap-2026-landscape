import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/art/recap_stage.dart';
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_item_card.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_rays.dart';

/// Where an item's middle is as it rests with its foot at [ground].
Offset recapResting(double x, double ground) => Offset(x, ground - 28);

/// The light behind the item that waits, painted before him. [s] is seconds
/// since its card appeared, negative while it waits, and [since] how long it
/// has been its turn.
void recapFindRays(Canvas canvas, RecapStage stage,
        {required double s, required Offset lies, required double since}) =>
    recapRays(canvas, lies + const Offset(0, 30),
        t: stage.world.clock,
        sky: stage.world.theme.sky[1],
        shown: recapSpan(since, 0, 0.5),
        taken: s >= RecapCard.grab ? s - RecapCard.grab : -1);

/// The item on the ground and then in his hands, painted after him. Once it
/// leaves them the card draws it.
void recapFindItem(Canvas canvas, RecapStage stage, RecapItem item,
    {required double s, required Offset lies, required Offset hands}) {
  if (s >= RecapCard.takes) return;
  final up = Curves.easeInOutCubic
      .transform(recapSpan(s, RecapCard.grab, RecapCard.grab + 0.35));
  if (up <= 0) {
    stage.depth.shadow(canvas, lies.dx, lies.dy + 30, 60);
  }
  stage.item(canvas, item, Offset.lerp(lies, hands, up)!);
}
