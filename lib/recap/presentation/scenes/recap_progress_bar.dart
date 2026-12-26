import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_strings.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/constants/recap_type.dart';
import 'package:koshiqa/recap/presentation/type/recap_line.dart';

/// Where the story has got to: the chapters there are, the one on screen and
/// how far through it, and whether the bar is light to read on that sky.
class RecapProgress {
  const RecapProgress(
      {required this.chapters,
      required this.chapter,
      required this.fill,
      required this.light});

  final List<int> chapters;
  final int chapter;
  final double fill;
  final bool light;
}

/// A segment a chapter, the current one filling, with its name under it.
/// Drawn from the foot of the safe area, on the 390 wide design.
void recapProgressBar(Canvas canvas, RecapProgress progress) {
  const unit = RecapDimens.designWidth / 390;
  const left = 16.0, wide = 358.0, gap = 4.0, top = 12.0, tall = 4.0;
  final colour =
      progress.light ? const Color(0xFFFFFFFF) : const Color(0xFF0E2A4A);
  final count = progress.chapters.length;
  final each = (wide - gap * (count - 1)) / count;
  final now = progress.chapters.indexOf(progress.chapter);
  canvas.save();
  canvas.scale(unit);
  for (var i = 0; i < count; i++) {
    final x = left + i * (each + gap);
    final track = Paint()..color = colour.withValues(alpha: 0.28);
    canvas.drawRect(Rect.fromLTWH(x, top, each, tall), track);
    final filled = i < now ? 1.0 : (i == now ? progress.fill : 0.0);
    if (filled <= 0) continue;
    canvas.drawRect(
        Rect.fromLTWH(x, top, each * filled, tall), Paint()..color = colour);
  }
  canvas.restore();
  // The chapter's name, in the label role.
  final name = RecapSet(
      RecapStrings.chapterNames[progress.chapter], RecapRole.label,
      colour: colour);
  canvas.save();
  canvas.scale(recapUnit);
  name.paint(canvas, left * unit / recapUnit + name.width / 2, 24);
  canvas.restore();
  name.dispose();
}
