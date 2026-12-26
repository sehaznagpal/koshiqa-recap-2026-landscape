import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:get_it/get_it.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/constants/recap_strings.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_key_sound.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_keys.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_playback_controller.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_story_controller.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_tiles.dart';
import 'package:koshiqa/recap/presentation/widgets/recap_console.dart';
import 'package:koshiqa/recap/presentation/widgets/recap_player.dart';
import 'package:koshiqa/recap/presentation/widgets/recap_states.dart';
import 'package:provider/provider.dart';

/// Public entry point of the recap.
class RecapScreen extends StatefulWidget {
  const RecapScreen(
      {super.key,
      required this.onShare,
      this.onButtonSound,
      this.playback,
      this.startChapter,
      this.photo});

  /// Plays a console button's click; silent without it.
  final RecapButtonSoundCallback? onButtonSound;

  /// Opens on this chapter, counting from 1, instead of the opening.
  final int? startChapter;

  /// The person's picture for the share card; without one, a silhouette.
  final ImageProvider? photo;

  /// Receives the share card as PNG bytes.
  final ValueChanged<Uint8List> onShare;

  /// Supplied only by the sandbox debug panel.
  final RecapPlaybackController? playback;

  @override
  State<RecapScreen> createState() => _RecapScreenState();
}

class _RecapScreenState extends State<RecapScreen>
    with SingleTickerProviderStateMixin {
  late final RecapPlaybackController _playback =
      widget.playback ?? RecapPlaybackController();
  late final RecapKeys _keys =
      RecapKeys(playback: _playback, onButtonSound: widget.onButtonSound);
  late final Ticker _ticker;

  /// The console, 0, or full screen, 1.
  late final ValueNotifier<double> _zoom = ValueNotifier(_skipsConsole ? 1 : 0);

  /// A chapter after the welcome opens full screen.
  bool get _skipsConsole => (widget.startChapter ?? 1) > 1;

  /// The whole phone, to take its picture for the turn.
  final GlobalKey _phone = GlobalKey();
  final ValueNotifier<double> _turned = ValueNotifier(0);
  RecapTiles? _tiles;
  bool _turning = false;
  Duration _last = Duration.zero;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((elapsed) {
      final delta = (elapsed - _last).inMicroseconds / 1e6;
      _last = elapsed;
      _keys.tick(delta.clamp(0, 0.1));
      _turned.value += _tiles?.back == null ? 0 : delta.clamp(0, 0.05);
      if (_turning) {
        if (_turned.value >= RecapTiles.lasts) _land();
        return;
      }
      // Watching again starts back in the console.
      final full = _skipsConsole || _keys.full;
      if (full &&
          _zoom.value == 0 &&
          _playback.index == 0 &&
          _keys.onTurn != null) {
        _turn();
      } else {
        _zoom.value = full ? 1 : 0;
      }
    })
      ..start();
  }

  Future<ui.Image> _picture(double density) async {
    // Only once the frame in hand has been painted.
    await WidgetsBinding.instance.endOfFrame;
    final phone =
        _phone.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    return phone.toImage(pixelRatio: density);
  }

  /// "Let's walk": the whole phone turns over into the next screen, which
  /// stands still until the last tile is down.
  Future<void> _turn() async {
    _turning = true;
    _playback.pause();
    final media = MediaQuery.of(context);
    try {
      if (!media.disableAnimations) {
        final front = await _picture(media.devicePixelRatio);
        if (!mounted) return front.dispose();
        final phone = _phone.currentContext!.findRenderObject()! as RenderBox;
        final button = _keys.buttonAt?.call();
        final from = button == null
            ? phone.size.center(Offset.zero)
            : phone.globalToLocal(button);
        _turned.value = 0;
        setState(() => _tiles =
            RecapTiles(front: front, back: null, since: _turned, from: from));
        await WidgetsBinding.instance.endOfFrame;
        if (!mounted) return;
        _zoom.value = 1;
        _keys.onTurn?.call();
        _playback.pause();
        final back = await _picture(media.devicePixelRatio);
        if (!mounted) return back.dispose();
        setState(() => _tiles =
            RecapTiles(front: front, back: back, since: _turned, from: from));
        return;
      }
    } catch (_) {
      // Without pictures of the screen, it simply changes.
    }
    if (!mounted) return;
    _zoom.value = 1;
    _keys.onTurn?.call();
    _land();
  }

  /// The last tile is down: the live screen is what it shows.
  void _land() {
    final tiles = _tiles;
    setState(() => _tiles = null);
    if (tiles != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        tiles.front.dispose();
        tiles.back?.dispose();
      });
    }
    _turning = false;
    _turned.value = 0;
    _playback.resume();
  }

  @override
  void dispose() {
    _tiles?.front.dispose();
    _tiles?.back?.dispose();
    _turned.dispose();
    _ticker.dispose();
    _keys.dispose();
    _zoom.dispose();
    if (widget.playback == null) _playback.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<RecapStoryController>(
      create: (_) => GetIt.instance<RecapStoryController>()..load(),
      child: Scaffold(
        backgroundColor: RecapColors.consoleOuter,
        body: Stack(fit: StackFit.expand, children: [
          RepaintBoundary(
            key: _phone,
            // Painted here too, so the picture has no see-through parts.
            child: ColoredBox(
              color: RecapColors.consoleOuter,
              child: RecapConsole(
                keys: _keys,
                zoom: _zoom,
                screen: ColoredBox(
                  color: RecapColors.background,
                  child: Consumer<RecapStoryController>(
                    builder: (context, controller, _) =>
                        switch (controller.state) {
                      RecapLoadState.loading => const RecapLoadingView(),
                      RecapLoadState.ready => RecapPlayer(
                          story: controller.story!,
                          art: controller.art!,
                          keys: _keys,
                          startChapter: widget.startChapter,
                          onShare: widget.onShare,
                          photo: widget.photo,
                        ),
                      RecapLoadState.empty => const RecapMessageView(
                          message: RecapStrings.emptyTitle),
                      RecapLoadState.error => RecapMessageView(
                          message:
                              controller.error ?? RecapStrings.errorGeneric,
                          onRetry: controller.load,
                        ),
                    },
                  ),
                ),
              ),
            ),
          ),
          // Nothing underneath can be touched while it turns.
          if (_tiles case final tiles?)
            AbsorbPointer(child: CustomPaint(painter: tiles)),
        ]),
      ),
    );
  }
}
