import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:koshiqa/recap/presentation/audio/recap_sound.dart';
import 'package:koshiqa/recap/presentation/audio/recap_sound_button.dart';
import 'package:koshiqa/recap/presentation/world/recap_world.dart';
import 'package:koshiqa/recap/constants/recap_type.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/constants/recap_strings.dart';
import 'package:koshiqa/recap/constants/recap_timings.dart';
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

  /// What is on the game screen, for the tap hint to read its ground.
  final GlobalKey _screen = GlobalKey();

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
    widget.keys.buttonAt = () {
      final scene = _scenes[_playback.index];
      final button = scene.button;
      final box = _screen.currentContext?.findRenderObject() as RenderBox?;
      if (scene.spec.pressAt == null ||
          !_playback.ready ||
          button == null ||
          box == null) {
        return null;
      }
      final scale = box.size.width / RecapDimens.designWidth;
      final at = button.shift(Offset(0, RecapDimens.safeTop));
      return Rect.fromPoints(box.localToGlobal(at.topLeft * scale),
          box.localToGlobal(at.bottomRight * scale));
    };
    widget.keys.onLift = () => _scenes.first.lifted = true;
    widget.keys.onTurn = () {
      _playback.jumpTo(1);
      _scenes[1].arrive(widget.keys);
    };
    widget.keys.onTick = (dt) {
      _scenes[_playback.index].advance(
          _playback.time, _playback.leaveAt, dt, widget.keys,
          resting: _playback.ready, leaving: _playback.leaving);
      widget.keys.ready = _playback.ready;
      _surroundings(_scenes[_playback.index]);
      // Total stats opens on the welcome, so it starts in the console too.
      widget.keys.full =
          (widget.startChapter ?? 1) > 1 || _playback.index > 0;
      // Back for watching again.
      if (_playback.index > 0) _scenes.first.lifted = false;
      final view = _onCard ? _scenes[_playback.index].ending : null;
      widget.keys.onPick =
          view != null && _playback.time >= view.actionsAt ? view.step : null;
    };
  }

  /// The weather to be heard is the weather on screen.
  void _surroundings(RecapScriptScene scene) {
    final sound = RecapSound.current;
    if (sound == null) return;
    final world = scene.stage.world;
    double of(List<RecapSeason> seasons) =>
        seasons.fold(0.0, (sum, season) => sum + world.share(season));
    // Side stuff paints its own sky, which lightens as he climbs.
    final dark = of(const [RecapSeason.midnight, RecapSeason.dusk]);
    final high = scene.spec.side != null &&
        scene.spec.side! > 0 &&
        !scene.darkSky;
    sound.surroundings({
      'amb_snow': of(const [RecapSeason.winter]),
      'amb_rain': of(const [RecapSeason.monsoon]),
      'amb_autumn': of(const [RecapSeason.autumn]),
      'amb_breeze': of(const [
            RecapSeason.openSky,
            RecapSeason.spring,
            RecapSeason.blossom,
            RecapSeason.golden,
          ]) +
          (high ? dark : 0),
      'amb_night': high ? 0 : dark,
    });
  }

  @override
  void dispose() {
    widget.keys.onTick = null;
    widget.keys.onConfirm = null;
    widget.keys.buttonAt = null;
    widget.keys.onTurn = null;
    widget.keys.onLift = null;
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

  /// Whether this touch has already started the walk.
  bool _taken = false;

  void _confirm() {
    if (_onCard) {
      _share();
      return;
    }
    _playback.next();
  }

  /// Top right, level with the chapter's name under the progress bar.
  Rect _soundSpot(Size size, double scale, double safeTop) => Rect.fromCenter(
      center: Offset(size.width - 26 * scale,
          safeTop + (24 + RecapRole.label.cap / 2) * recapUnit * scale),
      width: RecapSoundButton.target,
      height: RecapSoundButton.target);

  /// The chapter name's colour, or what it would be where there is none.
  Color _nameColour() {
    final scene = _scenes[_playback.index];
    final light = scene.progress(_playback.time)?.light ?? scene.darkSky;
    return light ? const Color(0xFFFFFFFF) : const Color(0xFF0E2A4A);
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

  Widget _action(Rect rect, double scale, double top, String label,
          VoidCallback onTap) =>
      Positioned.fromRect(
        rect: Rect.fromLTRB(rect.left * scale, rect.top * scale + top,
            rect.right * scale, rect.bottom * scale + top),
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
    // The first screen is laid out while the welcome is still up.
    if (_scenes.length > 1 && _scenes.first.spec.pressAt != null) {
      _scenes[1].warm(textScale);
    }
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
              child: Listener(
                onPointerDown: (event) {
                  // The sound button is its own tap.
                  _taken = false;
                  if (RecapSound.current != null &&
                      _soundSpot(size, scale, media.padding.top)
                          .contains(event.localPosition)) {
                    _taken = true;
                    return;
                  }
                  _taken = widget.keys.buttonAt?.call() != null;
                  if (_taken) widget.keys.press(RecapKey.right);
                },
                child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                // The card waits for the user; a stray tap does nothing there.
                onTapUp: (details) {
                  if (_taken) return;
                  if (!_onCard) {
                    // With the keys gone, the left quarter goes back.
                    final back = widget.keys.full &&
                        details.localPosition.dx < size.width / 4;
                    widget.keys.press(back ? RecapKey.left : RecapKey.right);
                    return;
                  }
                  final top = media.padding.top;
                  _scenes[_playback.index].ending!.tap(
                      (details.localPosition - Offset(0, top)) / scale,
                      (size.height - top) / scale);
                },
                onHorizontalDragEnd: (details) {
                  final speed = details.primaryVelocity ?? 0;
                  if (_onCard && speed != 0) {
                    widget.keys.press(speed < 0 ? RecapKey.right : RecapKey.left);
                  }
                },
                onLongPressStart: (_) {
                  if (!_taken) _playback.pause();
                },
                onLongPressEnd: (_) {
                  if (!_taken) _playback.resume();
                },
                child: Stack(children: [
                  Positioned.fill(
                    child: RepaintBoundary(
                      key: _screen,
                      child: ListenableBuilder(
                        listenable: _playback,
                        builder: (context, _) {
                          final index = _playback.index;
                          final still = media.disableAnimations;
                          RecapMotion.calm = still;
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
                                  safeTop: media.padding.top,
                                  stillIndex: still ? index : null,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: _TapHint.above * scale + media.padding.bottom,
                    // A tap on the words is a tap on the screen.
                    child: IgnorePointer(
                      child: _TapHint(
                        playback: _playback,
                        scenes: _scenes,
                        screen: _screen,
                        scale: scale,
                        bottomInset: media.padding.bottom,
                        still: media.disableAnimations,
                      ),
                    ),
                  ),
                  if (RecapSound.current case final sound?)
                    Positioned.fromRect(
                      rect: _soundSpot(size, scale, media.padding.top),
                      child: ListenableBuilder(
                        listenable: _playback,
                        builder: (context, _) => RecapSoundButton(
                            sound: sound, colour: _nameColour()),
                      ),
                    ),
                  Positioned.fill(
                    child: ListenableBuilder(
                      listenable: _playback,
                      builder: (context, _) {
                        final top = media.padding.top;
                        final height = (size.height - top) / scale;
                        return Stack(children: [
                          if (_onCard &&
                              _playback.time >=
                                  _scenes[_playback.index]
                                      .ending!
                                      .actionsAt) ...[
                            _action(RecapEndingView.shareButton(height), scale,
                                top, RecapStrings.share, _share),
                            _action(RecapEndingView.watchLink(height), scale,
                                top, RecapStrings.watchAgain, _watchAgain),
                          ],
                        ]);
                      },
                    ),
                  ),
                ]),
              ))));
    });
  }
}

/// "Tap to continue", over every chapter, while the story waits for a tap.
class _TapHint extends StatefulWidget {
  const _TapHint({
    required this.playback,
    required this.scenes,
    required this.screen,
    required this.scale,
    required this.bottomInset,
    required this.still,
  });

  /// From the foot of the game screen, in design units.
  static const double above = 12;

  final RecapPlaybackController playback;
  final List<RecapScriptScene> scenes;
  final GlobalKey screen;
  final double scale, bottomInset;

  /// Reduced motion: no fading or breathing.
  final bool still;

  @override
  State<_TapHint> createState() => _TapHintState();
}

class _TapHintState extends State<_TapHint>
    with SingleTickerProviderStateMixin {
  static const Color _navy = RecapTone.navy;
  static const double _faintest = 0.7, _readable = 4.5;

  late final Ticker _ticker;

  /// The beat being waited on.
  (int, double)? _beat;
  double _now = 0, _since = 0, _left = 0, _leftAt = 0, _opacity = 0;
  double? _shownAt;
  bool _reading = false;
  Color _ink = RecapTone.white;
  Color? _shadow;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick)..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  TextStyle get _style => RecapFonts.work(
      RecapRole.label.size * recapUnit * widget.scale);

  void _tick(Duration elapsed) {
    _now = elapsed.inMicroseconds / 1e6;
    final playback = widget.playback;
    final spec = widget.scenes[playback.index].spec;
    // The title has its own button, and the share card its own too.
    final waiting =
        playback.ready && spec.pressAt == null && spec.ending == null;
    var opacity = 0.0;
    if (waiting) {
      final beat = (playback.index, playback.time);
      if (beat != _beat) {
        _beat = beat;
        _since = _now;
        _shownAt = null;
        }
      final shownAt = _shownAt;
      if (shownAt != null) {
        opacity = _breath(_now - shownAt);
      } else if (!_reading && _now - _since >= RecapTimings.hintWait) {
        _readGround(beat);
      }
      _left = opacity;
      _leftAt = _now;
    } else {
      _beat = null;
      _shownAt = null;
      opacity = widget.still
          ? 0
          : _left * (1 - (_now - _leftAt) / RecapTimings.hintOut).clamp(0, 1);
    }
    if (opacity != _opacity) setState(() => _opacity = opacity);
  }

  /// In over its fade, then slowly down to 70% and back.
  double _breath(double since) {
    if (widget.still) return 1;
    if (since < RecapTimings.hintIn) return since / RecapTimings.hintIn;
    final turn =
        (since - RecapTimings.hintIn) / RecapTimings.hintBreath * 2 * pi;
    return (1 + _faintest) / 2 + (1 - _faintest) / 2 * cos(turn);
  }

  /// Picks the ink from the pixels the words will lie on.
  Future<void> _readGround((int, double) beat) async {
    _reading = true;
    var ink = RecapTone.white;
    Color? shadow = _navy;
    try {
      final boundary = widget.screen.currentContext!.findRenderObject()!
          as RenderRepaintBoundary;
      final painter = TextPainter(
          text: TextSpan(text: RecapStrings.tapToContinue, style: _style),
          textDirection: TextDirection.ltr)
        ..layout();
      final words = painter.size;
      painter.dispose();
      final image = await boundary.toImage();
      final data = await image.toByteData();
      final across = image.width, down = image.height;
      image.dispose();
      if (data != null) {
        final bottom =
            down - _TapHint.above * widget.scale - widget.bottomInset;
        final left = (across - words.width) / 2;
        final ground = <Color>[
          for (var y = bottom - words.height; y < bottom; y += 2)
            for (var x = left; x < left + words.width; x += 2)
              if (x >= 0 && x < across && y >= 0 && y < down)
                _pixel(data, (y.floor() * across + x.floor()) * 4),
        ];
        if (ground.isNotEmpty) {
          final navy = _contrastOn(_navy, ground);
          final cream = _contrastOn(RecapTone.white, ground);
          ink = navy > cream ? _navy : RecapTone.white;
          shadow = max(navy, cream) >= _readable
              ? null
              : (ink == _navy ? RecapTone.white : _navy);
        }
      }
    } catch (_) {
      // Unread ground keeps cream over a navy shadow.
    }
    _reading = false;
    if (!mounted || beat != _beat) return;
    setState(() {
      _ink = ink;
      _shadow = shadow;
      _shownAt = _now;
    });
  }

  static Color _pixel(ByteData data, int at) => Color.fromARGB(
      255, data.getUint8(at), data.getUint8(at + 1), data.getUint8(at + 2));

  /// The contrast [ink] keeps at its faintest over all but the worst
  /// twentieth of [ground], so a passing petal does not decide it.
  static double _contrastOn(Color ink, List<Color> ground) {
    final found = [
      for (final under in ground)
        _ratio(Color.lerp(under, ink, _faintest)!, under),
    ]..sort();
    return found[found.length ~/ 20];
  }

  static double _ratio(Color a, Color b) {
    final x = a.computeLuminance(), y = b.computeLuminance();
    return (max(x, y) + 0.05) / (min(x, y) + 0.05);
  }

  @override
  Widget build(BuildContext context) {
    final shadow = _shadow;
    return ExcludeSemantics(
      excluding: _opacity == 0,
      child: Opacity(
        opacity: _opacity.clamp(0, 1),
        child: Text(
          RecapStrings.tapToContinue,
          textAlign: TextAlign.center,
          textScaler: TextScaler.noScaling,
          style: _style.copyWith(
            color: _ink,
            shadows: shadow == null
                ? null
                : [
                    Shadow(
                        color: shadow,
                        offset: Offset(0, widget.scale),
                        blurRadius: 2 * widget.scale),
                  ],
          ),
        ),
      ),
    );
  }
}
