import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_heat_map.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_highlight.dart';
import 'package:koshiqa/recap/presentation/art/recap_stage.dart';
import 'package:koshiqa/recap/constants/recap_type.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_layouts.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_script.dart';

/// A stat on screen: a plain stat, or the two heat maps.
class RecapStatView {
  RecapStatView(this.cue, this.stage, double textScale, {required int chapter})
      : _layout = cue.beat.stat!.layout == RecapStatLayout.count
            ? null
            : RecapTextLayout(cue.beat.stat!, stage, chapter, textScale),
        _heat = cue.beat.stat!.layout == RecapStatLayout.count
            ? RecapHeatMap(cue.beat.stat!)
            : null;

  final RecapCue cue;
  final RecapStage stage;
  final RecapTextLayout? _layout;
  final RecapHeatMap? _heat;

  void paint(Canvas canvas, double time, double height, double leaveAt,
      {Color? ink}) {
    if (time < cue.at || cue.at >= leaveAt) return;
    final exit = time - (cue.until < leaveAt ? cue.until : leaveAt);
    final leaves = _layout?.leaves ?? RecapLayout.exit;
    if (exit >= leaves) return;
    // He walks right, so the words leave to the left.
    final gone =
        Curves.easeInOutCubic.transform((exit / leaves).clamp(0.0, 1.0));
    if (gone > 0) {
      canvas.saveLayer(
          null,
          Paint()
            ..color = const Color(0xFFFFFFFF).withValues(alpha: 1 - gone));
      canvas.translate(-160 * gone, 0);
    }
    final since = time - cue.at;
    _layout?.paint(canvas, since, height, _inks(ink));
    _heat?.paint(canvas, since, height);
    if (gone > 0) canvas.restore();
  }

  /// Read against the sky it is on, or one that suits the ink the caller
  /// says it needs.
  RecapPlainInk _inks(Color? ink) {
    final hint = ink ?? cue.beat.stat!.ink;
    return hint == null
        ? RecapPlainInk.on(stage.world.theme.sky[1])
        : (hint.computeLuminance() > 0.4
            ? RecapPlainInk.dark
            : RecapPlainInk.light);
  }

  void dispose() {
    _layout?.dispose();
    _heat?.dispose();
  }
}
