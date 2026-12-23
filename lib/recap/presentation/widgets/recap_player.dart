import 'dart:math';

import 'package:flutter/material.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/constants/recap_strings.dart';
import 'package:koshiqa/recap/domain/entities/recap_story_entity.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_keys.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_playback_controller.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_scene_registry.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_script_scene.dart';
import 'package:koshiqa/recap/presentation/widgets/recap_stage_painter.dart';

/// The story inside the console's screen.
class RecapPlayer extends StatefulWidget {
  const RecapPlayer({
    super.key,
    required this.story,
    required this.art,
    required this.keys,
    this.startChapter,
  });

  final RecapStoryEntity story;
  final RecapArt art;
  final RecapKeys keys;
  final int? startChapter;

  @override
  State<RecapPlayer> createState() => _RecapPlayerState();
}

class _RecapPlayerState extends State<RecapPlayer> {
  RecapPlaybackController get _playback => widget.keys.playback;
  late final List<RecapScriptScene> _scenes =
      RecapSceneRegistry.build(widget.story, widget.art);

  @override
  void initState() {
    super.initState();
    final chapter = widget.startChapter;
    var start = 0;
    if (chapter != null) {
      start = max(
          0, _scenes.indexWhere((scene) => scene.spec.chapter == chapter - 1));
      // The world is already in that chapter's first season.
      _scenes.first.stage.world
          .startIn(_scenes[start].spec.seasons.first.$2);
    }
    _playback.attach([for (final scene in _scenes) scene.timeline],
        start: start);
    widget.keys.onTick = (dt) =>
        _scenes[_playback.index]
        .advance(_playback.time, _playback.leaveAt, dt, widget.keys);
  }

  @override
  void dispose() {
    widget.keys.onTick = null;
    widget.keys.walking = false;
    for (final scene in _scenes) {
      scene.dispose();
    }
    _scenes.first.hud.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final textScale = media.textScaler
        .scale(1)
        .clamp(1.0, RecapDimens.maxTextScale)
        .toDouble();
    return LayoutBuilder(builder: (context, constraints) {
      final size = constraints.biggest;
      final scale = size.width / RecapDimens.designWidth;
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => widget.keys.press(RecapKey.right),
        onLongPressStart: (_) => _playback.pause(),
        onLongPressEnd: (_) => _playback.resume(),
        child: Stack(children: [
          Positioned.fill(
            child: ListenableBuilder(
              listenable: _playback,
              builder: (context, _) {
                final index = _playback.index;
                final still = media.disableAnimations;
                return RepaintBoundary(
                  key: ValueKey(still ? index : -1),
                  child: Semantics(
                    label: _scenes[index].semanticsLabel,
                    child: CustomPaint(
                      size: size,
                      painter: RecapStagePainter(
                        scenes: _scenes,
                        playback: _playback,
                        textScale: textScale,
                        stillIndex: still ? index : null,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          Positioned(
            right: RecapDimens.closeRight * scale,
            top: RecapDimens.barTop * scale,
            width: RecapDimens.closeSize * scale,
            height: RecapDimens.closeSize * scale,
            child: ListenableBuilder(
              listenable: _playback,
              builder: (context, _) => IconButton(
                padding: EdgeInsets.zero,
                iconSize: 22 * scale,
                tooltip: RecapStrings.close,
                onPressed: () => Navigator.maybePop(context),
                icon: Icon(Icons.close,
                    color: _scenes.first.stage.world.theme.bar),
              ),
            ),
          ),
        ]),
      );
    });
  }
}
