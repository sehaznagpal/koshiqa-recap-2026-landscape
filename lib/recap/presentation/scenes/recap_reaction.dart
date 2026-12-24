import 'package:koshiqa/recap/presentation/art/recap_art.dart';

/// How he is moving.
enum RecapGait { walk, run, stand }

/// An expression held from [from] to [to] on the journey's clock.
class RecapAct {
  const RecapAct(this.from, this.to, this.pose,
      {this.leaf = false, this.shrug = false});

  final double from, to;
  final RecapPose pose;

  /// Holding a leaf over his head.
  final bool leaf;

  /// Shoulders up and down.
  final bool shrug;
}
