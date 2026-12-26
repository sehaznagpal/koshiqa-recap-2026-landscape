import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:get_it/get_it.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/constants/recap_strings.dart';
import 'package:koshiqa/recap/constants/recap_timings.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_key_sound.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_keys.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_playback_controller.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_story_controller.dart';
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
      RecapKeys(
      playback: _playback, onButtonSound: widget.onButtonSound);
  late final Ticker _ticker;

  /// From the console, 0, into its screen, 1.
  late final ValueNotifier<double> _zoom =
      ValueNotifier(_skipsConsole ? 1 : 0);

  /// A chapter after the welcome opens full screen.
  bool get _skipsConsole => (widget.startChapter ?? 1) > 1;
  static const double _zoomFor = RecapTimings.intoScreen;
  Duration _last = Duration.zero;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((elapsed) {
      final delta = (elapsed - _last).inMicroseconds / 1e6;
      _last = elapsed;
      _keys.tick(delta.clamp(0, 0.1));
      // Watching again starts back in the console.
      _zoom.value = _skipsConsole
          ? 1
          : (_keys.full
              ? (_zoom.value + delta.clamp(0, 0.1) / _zoomFor).clamp(0, 1)
              : 0);
    })
      ..start();
  }

  @override
  void dispose() {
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
        body: RecapConsole(
          keys: _keys,
          zoom: _zoom,
          screen: ColoredBox(
            color: RecapColors.background,
            child: Consumer<RecapStoryController>(
              builder: (context, controller, _) => switch (controller.state) {
                RecapLoadState.loading => const RecapLoadingView(),
                RecapLoadState.ready => RecapPlayer(
                    story: controller.story!,
                    art: controller.art!,
                    keys: _keys,
                    startChapter: widget.startChapter,
                    onShare: widget.onShare,
                    photo: widget.photo,
                  ),
                RecapLoadState.empty =>
                  const RecapMessageView(message: RecapStrings.emptyTitle),
                RecapLoadState.error => RecapMessageView(
                    message: controller.error ?? RecapStrings.errorGeneric,
                    onRetry: controller.load,
                  ),
              },
            ),
          ),
        ),
      ),
    );
  }
}
