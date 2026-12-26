import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/presentation/audio/recap_sound.dart';
import 'package:koshiqa/recap/presentation/type/recap_part.dart';
import 'package:koshiqa/recap/constants/recap_type.dart';
import 'package:koshiqa/recap/presentation/art/recap_stage.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_heat_map.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_script.dart';
import 'package:koshiqa/recap/presentation/type/recap_block.dart';
import 'package:koshiqa/recap/presentation/type/recap_digits.dart';

/// A stat on screen: a block of words, or the heat maps.
class RecapStatView {
  RecapStatView(this.cue, this.stage, {double Function(double)? floor})
      : _block = cue.beat.stat!.heat == null
            ? RecapBlock(cue.beat.stat!.parts, floor: floor)
            : null,
        _heat = switch (cue.beat.stat!.heat) {
          final heat? => RecapHeatMap(heat),
          null => null,
        };

  final RecapCue cue;
  final RecapStage stage;
  final RecapBlock? _block;
  final RecapHeatMap? _heat;

  /// Where it stands, for what must keep out from behind it.
  Rect area(double height) =>
      _block?.area(height) ?? _heat!.area(height);

  /// Whether it is on screen at [time].
  bool shows(double time, double leaveAt) {
    final end = cue.until < leaveAt ? cue.until : leaveAt;
    return time >= cue.at &&
        cue.at < leaveAt &&
        time < end + RecapMotion.exit;
  }

  void paint(Canvas canvas, double time, double height, double leaveAt,
      {required RecapTone tone}) {
    if (!shows(time, leaveAt)) return;
    final end = cue.until < leaveAt ? cue.until : leaveAt;
    _landings(time - cue.at);
    _block?.paint(canvas, time - cue.at, height, tone,
        leaveAt: end - cue.at);
    final heat = _heat;
    if (heat == null) return;
    // The panel goes to the left as one.
    final gone = Curves.easeInCubic.transform(
        ((time - end) / RecapMotion.leave).clamp(0.0, 1.0));
    if (gone >= 1) return;
    canvas.save();
    if (gone > 0) {
      canvas.translate(-160 * gone, 0);
      canvas.saveLayer(
          null,
          Paint()
            ..color = const Color(0xFFFFFFFF).withValues(alpha: 1 - gone));
      heat.paint(canvas, time - cue.at, height, tone);
      canvas.restore();
    } else {
      heat.paint(canvas, time - cue.at, height, tone);
    }
    canvas.restore();
  }

  /// One note as each counting or growing number lands.
  void _landings(double since) {
    for (final part in cue.beat.stat!.parts) {
      final takes = switch (part.enter) {
        RecapEnter.countUp => RecapDigits.countLands,
        RecapEnter.rollIn => RecapDigits.daysLands,
        RecapEnter.grow => RecapDigits.growLands,
        _ => null,
      };
      if (takes == null) continue;
      RecapSound.current?.at(part, since, part.at + takes, 'number');
    }
  }

  void dispose() {
    _block?.dispose();
    _heat?.dispose();
  }
}
