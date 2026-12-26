import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:koshiqa/recap/presentation/audio/recap_sound.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/constants/recap_console_dimens.dart';
import 'package:koshiqa/recap/data/mock/mock_recap_repository.dart';
import 'package:koshiqa/recap/domain/repositories/recap_analytics.dart';
import 'package:koshiqa/recap/domain/repositories/recap_repository.dart';
import 'package:koshiqa/recap/domain/usecases/build_recap_story_usecase.dart';
import 'package:koshiqa/recap/domain/usecases/fetch_recap_usecase.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_playback_controller.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_story_controller.dart';
import 'package:koshiqa/recap/presentation/screens/recap_screen.dart';
import 'package:koshiqa/recap/presentation/widgets/recap_console_layout.dart';
import 'package:koshiqa/recap/presentation/world/recap_world.dart';
import 'package:koshiqa/sandbox/sandbox_art.dart';
import 'package:koshiqa/sandbox/sandbox_chapters.dart';
import 'package:koshiqa/sandbox/sandbox_key_sound.dart';
import 'package:koshiqa/sandbox/sandbox_download_stub.dart'
    if (dart.library.js_interop) 'package:koshiqa/sandbox/sandbox_download_web.dart';

/// SANDBOX ONLY: the story, for one chapter or all of it, plus a debug panel.
class SandboxChapterPage extends StatefulWidget {
  const SandboxChapterPage({super.key, this.chapter});

  /// Null plays everything from the opening.
  final SandboxChapter? chapter;

  @override
  State<SandboxChapterPage> createState() => _SandboxChapterPageState();
}

class _SandboxChapterPageState extends State<SandboxChapterPage> {
  late RecapPlaybackController _playback = _controller();
  RecapMockScenario _user = RecapMockScenario.typical;
  bool _open = false;
  bool _leaving = false;

  /// Until the story is drawing, its first background covers the screen.
  bool _covered = true;

  /// The sky the chapter's first frame opens on.
  late final RecapTheme _sky = sandboxScript()
      .firstWhere(
          (spec) => spec.chapter == (widget.chapter?.number ?? 1) - 1)
      .seasons
      .first
      .$2
      .theme;

  @override
  void initState() {
    super.initState();
    final getIt = GetIt.instance;
    getIt.registerSingleton<RecapRepository>(
        MockRecapRepository(delay: Duration.zero, bestDay: sandboxDate));
    getIt.registerFactory(() => RecapStoryController(
          fetchRecap: getIt<FetchRecapUseCase>(),
          buildStory: getIt<BuildRecapStoryUseCase>(),
          analytics: getIt<RecapAnalytics>(),
          loadArt: () => sandboxLoadArt(widget.chapter?.number),
        ));
  }

  RecapPlaybackController _controller() {
    final playback = RecapPlaybackController();
    playback.addListener(() => _watch(playback));
    return playback;
  }

  void _watch(RecapPlaybackController playback) {
    if (playback.length == 0) return;
    if (_covered) setState(() => _covered = false);
    final timeline = playback.timeline!;
    if (_leaving || _open) return;
    final chapter = widget.chapter;
    var end = playback.length;
    if (chapter != null) end = sandboxSpan(chapter.number)?.$2 ?? end;
    // Back to the index once Torty has walked off.
    final done = playback.index >= end ||
        (playback.index == end - 1 &&
            playback.time >= playback.leaveAt + timeline.outro - 0.1);
    if (!done) return;
    _leaving = true;
    playback.pause();
    sandboxGoHome();
  }

  void _pick(RecapMockScenario user) {
    GetIt.instance.registerSingleton<RecapRepository>(
        MockRecapRepository(
            scenario: user, delay: Duration.zero, bestDay: sandboxDate));
    setState(() {
      _user = user;
      _playback = _controller();
    });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) => sandboxGoHome(),
      child: LayoutBuilder(builder: (context, box) {
        final console =
            RecapConsoleLayout(box.biggest, MediaQuery.paddingOf(context));
        // In a corner, clear of the tap hint.
        final spot = Rect.fromLTWH(
            box.maxWidth - 44, box.maxHeight - 44, 40, 40);
        return Stack(children: [
          RecapScreen(
            key: ValueKey(_playback),
            playback: _playback,
            startChapter: widget.chapter?.number,
            onShare: sandboxDownload,
            onButtonSound: GetIt.instance<SandboxKeySound>().play,
            sound: GetIt.instance<RecapSound>(),
          ),
          Positioned.fromRect(
            rect: widget.chapter == null
                ? console.pixels(console.opening)
                : Offset.zero & box.biggest,
            child: IgnorePointer(
              child: AnimatedOpacity(
                opacity: _covered ? 1 : 0,
                duration: const Duration(milliseconds: 250),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(
                        widget.chapter == null
                          ? RecapConsoleDimens.openingRadius * console.scale
                          : 0),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: _sky.sky,
                      stops: RecapColors.skyStops,
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (_open)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Material(
                color: Colors.black87,
                child: SafeArea(top: false, child: _panel()),
              ),
            )
          else
            Positioned.fromRect(
              rect: spot,
              child: Material(
                color: Colors.transparent,
                child: _toggle(Icons.bug_report),
              ),
            ),
        ]);
      }),
    );
  }

  Widget _toggle(IconData icon) => IconButton(
        padding: EdgeInsets.zero,
        iconSize: 20,
        icon: Icon(icon, color: Colors.white38),
        onPressed: () => setState(() => _open = !_open),
      );

  Widget _panel() => ListenableBuilder(
        listenable: _playback,
        builder: (context, _) => DefaultTextStyle(
          style: const TextStyle(color: Colors.white),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            _toggle(Icons.expand_more),
            Wrap(spacing: 4, children: [
              for (final user in RecapMockScenario.values)
                _chip(user.name, user == _user, () => _pick(user)),
            ]),
            Wrap(spacing: 4, children: [
              for (var i = 0; i < _playback.length; i++)
                _chip('scene ${i + 1}', i == _playback.index,
                    () => _playback.jumpTo(i)),
              _chip('replay', false, _playback.replay),
              _chip('0.25x', _playback.speed < 1,
                  () => _playback.speed = _playback.speed < 1 ? 1 : 0.25),
              _chip(_playback.paused ? 'play' : 'pause', false,
                  _playback.paused ? _playback.resume : _playback.pause),
            ]),
            Slider(value: _playback.progress, onChanged: _playback.scrub),
          ]),
        ),
      );

  Widget _chip(String label, bool selected, VoidCallback onTap) => ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
      );
}
