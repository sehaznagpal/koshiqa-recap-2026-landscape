import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/constants/recap_strings.dart';
import 'package:koshiqa/recap/domain/entities/recap_story_entity.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_playback_controller.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_scene.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_scene_registry.dart';
import 'package:koshiqa/recap/presentation/widgets/recap_progress_bar.dart';
import 'package:koshiqa/recap/presentation/widgets/recap_stage_painter.dart';

/// Ticks the clock and turns gestures into playback.
class RecapPlayer extends StatefulWidget {
  const RecapPlayer({
    super.key,
    required this.story,
    required this.art,
    this.playback,
  });

  final RecapStoryEntity story;
  final RecapArt art;

  /// Supplied only by the sandbox debug panel.
  final RecapPlaybackController? playback;

  @override
  State<RecapPlayer> createState() => _RecapPlayerState();
}

class _RecapPlayerState extends State<RecapPlayer>
    with SingleTickerProviderStateMixin {
  late final RecapPlaybackController _playback =
      widget.playback ?? RecapPlaybackController();
  late final List<RecapScene> _scenes =
      RecapSceneRegistry.build(widget.story, widget.art);
  late final Ticker _ticker;
  Duration _last = Duration.zero;

  @override
  void initState() {
    super.initState();
    _playback.attach([for (final scene in _scenes) scene.timeline]);
    _ticker = createTicker((elapsed) {
      final delta = (elapsed - _last).inMicroseconds / 1e6;
      _last = elapsed;
      _playback.tick(delta.clamp(0, 0.1));
    })
      ..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    for (final scene in _scenes) {
      scene.dispose();
    }
    if (widget.playback == null) _playback.dispose();
    super.dispose();
  }

  bool _onButton(Offset position, Size size, double safeTop) {
    final scale = size.width / RecapDimens.designWidth;
    final button = _scenes[_playback.index].buttonRect(RecapFrame(
      height: size.height / scale,
      safeTop: safeTop / scale,
      textScale: 1,
    ));
    return button != null && button.contains(position / scale);
  }

  void _release() {
    for (final scene in _scenes) {
      scene.buttonDown = false;
    }
  }

  void _tap(Offset position, Size size, double safeTop) {
    _release();
    if (_onButton(position, size, safeTop)) {
      _playback.leave();
    } else if (position.dx < size.width / 3) {
      _playback.back();
    } else {
      _playback.forward();
    }
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final safeTop = media.padding.top;
    final textScale = media.textScaler
        .scale(1)
        .clamp(1.0, RecapDimens.maxTextScale)
        .toDouble();
    return LayoutBuilder(builder: (context, constraints) {
      final size = constraints.biggest;
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (d) => _scenes[_playback.index].buttonDown =
            _onButton(d.localPosition, size, safeTop),
        onTapUp: (d) => _tap(d.localPosition, size, safeTop),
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
                        safeTop: safeTop,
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
            top: safeTop + RecapDimens.chromePadding / 2,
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
