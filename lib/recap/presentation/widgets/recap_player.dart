import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:koshiqa/recap/constants/recap_type.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/constants/recap_strings.dart';
import 'package:koshiqa/recap/domain/entities/recap_story_entity.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_keys.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_playback_controller.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_ending_view.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_scene_registry.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_script.dart';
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
    required this.onShare,
    this.photo,
  });

  final RecapStoryEntity story;
  final RecapArt art;
  final RecapKeys keys;
  final int? startChapter;
  final ValueChanged<Uint8List> onShare;

  /// The person's picture for the share card, from the app.
  final ImageProvider? photo;

  @override
  State<RecapPlayer> createState() => _RecapPlayerState();
}

class _RecapPlayerState extends State<RecapPlayer> {
  RecapPlaybackController get _playback => widget.keys.playback;
  late final List<RecapScriptScene> _scenes = RecapSceneRegistry.build(
      widget.story, widget.art,
      startChapter: widget.startChapter);

  ImageStream? _photo;
  ImageStreamListener? _listener;

  void _loadPhoto() {
    final provider = widget.photo;
    if (provider == null) return;
    final listener = ImageStreamListener((info, _) {
      for (final scene in _scenes) {
        scene.ending?.photo = info.image;
      }
    }, onError: (_, __) {});
    _listener = listener;
    _photo = provider.resolve(ImageConfiguration.empty)..addListener(listener);
  }

  @override
  void initState() {
    super.initState();
    _loadPhoto();
    final chapter = widget.startChapter;
    var start = 0;
    if (chapter != null) {
      start = max(
          0, _scenes.indexWhere((scene) => scene.spec.chapter == chapter - 1));
    }
    // The world is already in the first season shown.
    _scenes.first.stage.world.startIn(_scenes[start].spec.seasons.first.$2);
    _playback
        .attach([for (final scene in _scenes) scene.timeline], start: start);
    widget.keys.onConfirm = _confirm;
    widget.keys.onTick = (dt) {
      _scenes[_playback.index].advance(
          _playback.time, _playback.leaveAt, dt, widget.keys,
          resting: _playback.ready, leaving: _playback.leaving);
      widget.keys.ready = _playback.ready;
      final view = _onCard ? _scenes[_playback.index].ending : null;
      widget.keys.onPick =
          view != null && _playback.time >= view.actionsAt ? view.step : null;
    };
  }

  @override
  void dispose() {
    widget.keys.onTick = null;
    widget.keys.onConfirm = null;
    widget.keys.ready = false;
    widget.keys.onPick = null;
    if (_listener case final listener?) _photo?.removeListener(listener);
    for (final scene in _scenes) {
      scene.dispose();
      scene.ending?.dispose();
    }
    super.dispose();
  }

  bool get _onCard => _scenes[_playback.index].spec.ending == RecapEnding.card;

  bool _sharing = false;

  void _confirm() {
    if (_onCard) {
      _share();
      return;
    }
    _playback.next();
  }

  void _watchAgain() => _playback.jumpTo(0);

  Future<void> _share() async {
    final view = _scenes[_playback.index].ending;
    if (_sharing || view == null) return;
    _sharing = true;
    widget.keys.cue(RecapKey.o);
    final image = await view.export();
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    _sharing = false;
    if (bytes != null && mounted) widget.onShare(bytes.buffer.asUint8List());
  }

  Widget _action(Rect rect, double scale, String label, VoidCallback onTap) =>
      Positioned.fromRect(
        rect: Rect.fromLTRB(rect.left * scale, rect.top * scale,
            rect.right * scale, rect.bottom * scale),
        child: Semantics(
          button: true,
          label: label,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
          ),
        ),
      );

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
      return CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.arrowRight): () =>
                widget.keys.press(RecapKey.right),
            const SingleActivator(LogicalKeyboardKey.arrowLeft): () =>
                widget.keys.press(RecapKey.left),
          },
          child: Focus(
              autofocus: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                // The card waits for the user; a stray tap does nothing there.
                onTapUp: (details) {
                  if (!_onCard) {
                    widget.keys.press(RecapKey.right);
                    return;
                  }
                  _scenes[_playback.index].ending!.tap(
                      details.localPosition / scale, size.height / scale);
                },
                onHorizontalDragEnd: (details) {
                  final speed = details.primaryVelocity ?? 0;
                  if (_onCard && speed != 0) {
                    widget.keys.press(speed < 0 ? RecapKey.right : RecapKey.left);
                  }
                },
                onLongPressStart: (_) => _playback.pause(),
                onLongPressEnd: (_) => _playback.resume(),
                child: Stack(children: [
                  Positioned.fill(
                    child: ListenableBuilder(
                      listenable: _playback,
                      builder: (context, _) {
                        final index = _playback.index;
                        final still = media.disableAnimations;
                        RecapType.calm = still;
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
                  Positioned.fill(
                    child: ListenableBuilder(
                      listenable: _playback,
                      builder: (context, _) {
                        final height = size.height / scale;
                        return Stack(children: [
                          if (_onCard &&
                              _playback.time >=
                                  _scenes[_playback.index]
                                      .ending!
                                      .actionsAt) ...[
                            _action(RecapEndingView.shareButton(height), scale,
                                RecapStrings.share, _share),
                            _action(RecapEndingView.watchLink(height), scale,
                                RecapStrings.watchAgain, _watchAgain),
                          ],
                        ]);
                      },
                    ),
                  ),
                ]),
              )));
    });
  }
}
