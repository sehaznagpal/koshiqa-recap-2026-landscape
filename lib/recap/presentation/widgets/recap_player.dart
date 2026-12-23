import 'dart:math';

import 'package:flutter/material.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/constants/recap_strings.dart';
import 'package:koshiqa/recap/constants/recap_text_styles.dart';
import 'package:koshiqa/recap/domain/entities/recap_story_entity.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_keys.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_playback_controller.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_scene.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_scene_registry.dart';
import 'package:koshiqa/recap/presentation/widgets/recap_progress_bar.dart';
import 'package:koshiqa/recap/presentation/widgets/recap_stage_painter.dart';

/// The story inside the console's screen.
class RecapPlayer extends StatefulWidget {
  const RecapPlayer({
    super.key,
    required this.story,
    required this.art,
    required this.keys,
  });

  final RecapStoryEntity story;
  final RecapArt art;
  final RecapKeys keys;

  @override
  State<RecapPlayer> createState() => _RecapPlayerState();
}

class _RecapPlayerState extends State<RecapPlayer> {
  RecapPlaybackController get _playback => widget.keys.playback;
  late final List<RecapScene> _scenes =
      RecapSceneRegistry.build(widget.story, widget.art);

  @override
  void initState() {
    super.initState();
    _playback.attach([for (final scene in _scenes) scene.timeline]);
    widget.keys.skyNow = () => max(
        _scenes[_playback.index].golden(_playback.time), _playback.carriedSky);
  }

  @override
  void dispose() {
    widget.keys.skyNow = () => 0;
    for (final scene in _scenes) {
      scene.dispose();
    }
    super.dispose();
  }

  /// Keeps the scene's text clear of the progress bar and close button.
  double _safeTop(double scale) =>
      max(0, RecapDimens.chromeHeight / scale - RecapDimens.chromeClearance);

  bool _onButton(Offset position, Size size) {
    final scale = size.width / RecapDimens.designWidth;
    final button = _scenes[_playback.index].buttonRect(RecapFrame(
      height: size.height / scale,
      safeTop: _safeTop(scale),
      textScale: 1,
    ));
    return button != null && button.contains(position / scale);
  }

  void _release() {
    for (final scene in _scenes) {
      scene.buttonDown = false;
    }
  }

  void _tap(Offset position, Size size) {
    _release();
    final left = !_onButton(position, size) && position.dx < size.width / 3;
    widget.keys.press(left ? RecapKey.left : RecapKey.right);
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final userScale = media.textScaler
        .scale(1)
        .clamp(1.0, RecapDimens.maxTextScale)
        .toDouble();
    return LayoutBuilder(builder: (context, constraints) {
      final size = constraints.biggest;
      final scale = size.width / RecapDimens.designWidth;
      final safeTop = _safeTop(scale);
      // Body text never renders below the minimum on a narrow screen.
      final textScale = max(
          userScale,
          RecapDimens.minBodySize /
              (RecapTextStyles.support.fontSize! * scale));
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (d) => _scenes[_playback.index].buttonDown =
            _onButton(d.localPosition, size),
        onTapUp: (d) => _tap(d.localPosition, size),
        onTapCancel: _release,
        onLongPressStart: (_) => _playback.pause(),
        onLongPressEnd: (_) => _playback.resume(),
        child: Stack(children: [
          Positioned.fill(
            child: ListenableBuilder(
              listenable: _playback,
              builder: (context, _) {
                final index = _playback.index;
                final still = media.disableAnimations;
                final stage = RepaintBoundary(
                  key: ValueKey(still ? index : -1),
                  child: Semantics(
                    label: _scenes[index].semanticsLabel,
                    child: CustomPaint(
                      size: size,
                      painter: RecapStagePainter(
                        scenes: _scenes,
                        playback: _playback,
                        safeTop: safeTop * scale,
                        textScale: textScale,
                        stillIndex: still ? index : null,
                      ),
                    ),
                  ),
                );
                return still
                    ? AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        child: stage,
                      )
                    : stage;
              },
            ),
          ),
          Positioned(
            left: RecapDimens.chromePadding,
            right: RecapDimens.chromePadding,
            top: RecapDimens.chromePadding / 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                SizedBox(
                  width: double.infinity,
                  height: RecapDimens.progressHeight,
                  child: CustomPaint(painter: RecapProgressPainter(_playback)),
                ),
                IconButton(
                  tooltip: RecapStrings.close,
                  onPressed: () => Navigator.maybePop(context),
                  icon: const Icon(
                    Icons.close,
                    color: RecapColors.chromeIcon,
                    shadows: [
                      Shadow(color: RecapColors.chromeShadow, blurRadius: 4),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ]),
      );
    });
  }
}
