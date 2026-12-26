import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:get_it/get_it.dart';
import 'package:koshiqa/recap/presentation/audio/recap_sound.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/constants/recap_strings.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_key_sound.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_keys.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_playback_controller.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_story_controller.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_doors.dart';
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
      this.photo,
      this.sound});

  /// Weather, footsteps and effects; silent without it.
  final RecapSound? sound;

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

  /// The whole phone, to take its picture for the crossfade.
  final GlobalKey _phone = GlobalKey();

  /// Seconds since "Let's walk" was touched.
  final ValueNotifier<double> _turned = ValueNotifier(0);
  RecapDoors? _doors;

  /// With reduced motion, the welcome as it was, fading away.
  ui.Image? _was;
  bool _turning = false, _covered = false;
  Duration _last = Duration.zero;

  static const double _fade = 0.3;

  /// The screen now up, so one being replaced cannot silence its successor.
  static Object? _heard;

  /// Fades out while the app or tab is hidden.
  late final AppLifecycleListener _life;

  @override
  void initState() {
    super.initState();
    RecapSound.current = widget.sound;
    _heard = this;
    widget.sound?.away(false);
    _life = AppLifecycleListener(
      onHide: () => widget.sound?.away(true),
      onShow: () => widget.sound?.away(false),
    );
    _ticker = createTicker((elapsed) {
      final delta = (elapsed - _last).inMicroseconds / 1e6;
      _last = elapsed;
      _keys.tick(delta.clamp(0, 0.1));
      widget.sound?.tick(delta.clamp(0, 0.1));
      if (_turning) {
        _turnOn(delta.clamp(0, 0.05));
        return;
      }
      // Watching again starts back in the console.
      _zoom.value = _skipsConsole || _keys.full ? 1 : 0;
    })
      ..start();
    _keys.onStart = _start;
  }

  /// Takes the press that starts the walk, and any made while it plays.
  bool _start(RecapKey key) {
    if (_turning) return true;
    if (key != RecapKey.right && key != RecapKey.o) return false;
    final button = _keys.buttonAt?.call();
    final phone = _phone.currentContext?.findRenderObject() as RenderBox?;
    if (button == null || phone == null) return false;
    widget.sound?.play('walk_click');
    _turning = true;
    _covered = false;
    _turned.value = 0;
    if (MediaQuery.of(context).disableAnimations) {
      _crossfade();
    } else {
      // The welcome stands still under the growing button.
      _keys.onLift?.call();
      _playback.pause();
      setState(() => _doors = RecapDoors(
          button: Rect.fromPoints(phone.globalToLocal(button.topLeft),
              phone.globalToLocal(button.bottomRight)),
          since: _turned));
    }
    return true;
  }

  Future<void> _crossfade() async {
    _playback.pause();
    try {
      final phone =
          _phone.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final was = await phone.toImage(
          pixelRatio: MediaQuery.of(context).devicePixelRatio);
      if (!mounted) return was.dispose();
      setState(() => _was = was);
    } catch (_) {
      // Without a picture of the screen, it simply changes.
    }
    if (mounted) _swap();
  }

  /// Out of sight, the welcome gives way to the first screen.
  void _swap() {
    widget.sound?.play('walk_whoosh');
    _covered = true;
    _zoom.value = 1;
    _keys.full = true;
    _keys.onTurn?.call();
    _playback.pause();
  }

  void _turnOn(double delta) {
    if (_doors == null) {
      if (!_covered) return;
      _turned.value += delta;
      if (_turned.value >= _fade) _land();
      return;
    }
    _turned.value += delta;
    if (!_covered && _turned.value >= RecapDoors.covered) _swap();
    if (_turned.value >= RecapDoors.clear) _playback.resume();
    if (_turned.value >= RecapDoors.lasts) _land();
  }

  void _land() {
    final was = _was;
    setState(() {
      _doors = null;
      _was = null;
    });
    if (was != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => was.dispose());
    }
    _turning = false;
    _turned.value = 0;
    _playback.resume();
  }

  @override
  void dispose() {
    _life.dispose();
    if (_heard == this) widget.sound?.away(true);
    _was?.dispose();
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
        body: Listener(
          // The first touch anywhere lets sound begin.
          onPointerDown: (_) => widget.sound?.start(),
          child: Stack(fit: StackFit.expand, children: [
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
          // Nothing underneath can be touched while it plays.
          if (_doors case final doors?)
            AbsorbPointer(child: CustomPaint(painter: doors)),
          if (_was case final was?)
            AbsorbPointer(
              child: ValueListenableBuilder<double>(
                valueListenable: _turned,
                builder: (context, t, _) => Opacity(
                    opacity: (1 - t / _fade).clamp(0, 1),
                    child: RawImage(image: was, fit: BoxFit.fill)),
              ),
            ),
        ]),
        ),
      ),
    );
  }
}
