import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_type.dart';
import 'package:koshiqa/recap/presentation/art/recap_stage.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_layouts.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_script.dart';

/// A stat on screen, set by the layout it asks for.
class RecapStatView {
  RecapStatView(this.cue, this.stage, double textScale, {required int chapter})
      : _type = RecapType.of(chapter),
        _layout = RecapTextLayout(cue.beat.stat!, stage, chapter, textScale);

  final RecapCue cue;
  final RecapStage stage;
  final RecapType _type;
  final RecapTextLayout _layout;

  void paint(Canvas canvas, double time, double height, double leaveAt,
      {Color? ink}) {
    final exit = _exit(time, leaveAt);
    if (exit == null) return;
    _layout.paint(canvas, time - cue.at, height, exit, _inks(ink));
  }

  /// Whatever of it stands behind the land.
  void paintBehind(Canvas canvas, double time, double height, double leaveAt,
      {Color? ink}) {
    final exit = _exit(time, leaveAt);
    if (exit == null) return;
    _layout.paintBehind(canvas, time - cue.at, height, exit, _inks(ink));
  }

  /// Seconds since it began to leave, or null if it is not on screen.
  double? _exit(double time, double leaveAt) {
    if (time < cue.at || cue.at >= leaveAt) return null;
    final since = time - (cue.until < leaveAt ? cue.until : leaveAt);
    return since >= RecapLayout.leave ? null : since;
  }

  /// Read against the sky it is on, or one that suits the ink the caller
  /// says it needs.
  RecapInks _inks(Color? ink) {
    final hint = ink ?? cue.beat.stat!.ink;
    final sky = hint == null
        ? stage.world.theme.sky[1]
        : (hint.computeLuminance() > 0.4
            ? const Color(0xFF171A52)
            : const Color(0xFFE8B8D0));
    return RecapInks(sky, _type);
  }

  void dispose() => _layout.dispose();
}
