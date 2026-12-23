import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:get_it/get_it.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/constants/recap_text_styles.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_key_sound.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_keys.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_playback_controller.dart';
import 'package:koshiqa/recap/presentation/motion/recap_odometer.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_box.dart';
import 'package:koshiqa/recap/presentation/widgets/recap_console.dart';
import 'package:koshiqa/sandbox/sandbox_art.dart';
import 'package:koshiqa/sandbox/sandbox_chapters.dart';
import 'package:koshiqa/sandbox/sandbox_scene_painter.dart';

/// SANDBOX ONLY: tells the index when a chapter closes over it.
final RouteObserver<ModalRoute<void>> sandboxRoutes =
    RouteObserver<ModalRoute<void>>();

/// The chapter last on screen, so the index knows which tile to shrink into.
int? sandboxLastChapter;

/// Items stay inside the shorter tiles.
const double sandboxTileArt = 40;

const String _title = 'RECAP 2026';
const String _subtitle = 'Pick a chapter';
const String _playAll = 'PLAY ALL';
const String _soon = 'SOON';

/// The reviewers' first page, inside the console.
class SandboxIndex extends StatefulWidget {
  const SandboxIndex({super.key});

  @override
  State<SandboxIndex> createState() => _SandboxIndexState();
}

class _SandboxIndexState extends State<SandboxIndex>
    with TickerProviderStateMixin, RouteAware {
  final RecapPlaybackController _playback = RecapPlaybackController();
  late final RecapKeys _keys =
      RecapKeys(playback: _playback, sound: GetIt.instance<RecapKeySound>());
  late final Ticker _ticker;
  Duration _last = Duration.zero;
  final ValueNotifier<double> _clock = ValueNotifier(0);

  /// Tiles rise in; a tile is pressed; it fills the screen.
  late final AnimationController _rise = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 650));
  late final AnimationController _press = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 100));
  late final AnimationController _expand = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 450));

  SandboxArt? _art;
  RecapOdometer? _header;
  int? _chosen;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((elapsed) {
      final delta = (elapsed - _last).inMicroseconds / 1e6;
      _last = elapsed;
      _clock.value += delta;
      _keys.tick(delta.clamp(0, 0.1));
    })
      ..start();
    SandboxArt.load().then((art) {
      if (!mounted) return;
      setState(() {
        _art = art;
        _header =
            RecapOdometer(_title, RecapTextStyles.title, maxWidth: 236);
      });
      _rise.forward();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    sandboxRoutes.subscribe(this, ModalRoute.of(context)!);
  }

  /// A chapter has closed: the scene shrinks back into its tile.
  @override
  void didPopNext() {
    setState(() => _chosen = sandboxLastChapter);
    _press.value = 0;
    if (_chosen == null) return;
    _expand.reverse(from: 1).then((_) {
      if (mounted) setState(() => _chosen = null);
    });
  }

  @override
  void dispose() {
    sandboxRoutes.unsubscribe(this);
    _ticker.dispose();
    _keys.dispose();
    _playback.dispose();
    _header?.dispose();
    _rise.dispose();
    _press.dispose();
    _expand.dispose();
    _clock.dispose();
    super.dispose();
  }

  Future<void> _pick(SandboxChapter chapter) async {
    if (_chosen != null) return;
    setState(() => _chosen = chapter.number);
    await _press.forward(from: 0);
    _keys.cue(RecapKey.a);
    await _expand.forward(from: 0);
    if (mounted) await Navigator.pushNamed(context, chapter.route);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: RecapColors.consoleOuter,
        body: RecapConsole(
          keys: _keys,
          screen: ColoredBox(
            color: RecapColors.background,
            child: _art == null ? const SizedBox.expand() : _page(_art!),
          ),
        ),
      );

  Widget _page(SandboxArt art) => LayoutBuilder(builder: (context, box) {
        const width = RecapDimens.designWidth;
        final height = box.maxHeight * width / box.maxWidth;
        final header = _header!;
        final body = header.height * RecapDimens.headerBody;
        final tilesTop = body + 52;
        final buttonTop = height - 44 - 66;
        const gap = 8.0;
        final count = sandboxChapters.length;
        final tile =
            min(80.0, (buttonTop - 10 - tilesTop - gap * (count - 1)) / count);
        Rect slot(int i) => Rect.fromLTWH(
            16, tilesTop + i * (tile + gap), width - 32, tile);
        return FittedBox(
          fit: BoxFit.fill,
          child: SizedBox(
            width: width,
            height: height,
            child: Stack(children: [
              Positioned.fill(
                child: CustomPaint(painter: _Backdrop(art, header)),
              ),
              Positioned(
                left: 0,
                right: 0,
                top: body + 20,
                child: Text(_subtitle,
                    textAlign: TextAlign.center,
                    textScaler: TextScaler.noScaling,
                    style: RecapTextStyles.bodySmall.copyWith(
                        color: RecapColors.openSky.ink,
                        fontWeight: FontWeight.w600)),
              ),
              for (var i = 0; i < sandboxChapters.length; i++)
                Positioned.fromRect(
                    rect: slot(i), child: _tile(art, sandboxChapters[i], i)),
              Positioned(
                left: (width - RecapDimens.button.width) / 2,
                top: buttonTop,
                child: Semantics(
                  button: true,
                  label: _playAll,
                  child: GestureDetector(
                    onTap: () {
                      _keys.cue(RecapKey.a);
                      sandboxLastChapter = null;
                      Navigator.pushNamed(context, sandboxPlayAll);
                    },
                    child: CustomPaint(
                        size: const Size(204, 60), painter: _Button(art)),
                  ),
                ),
              ),
              if (_chosen case final number?)
                AnimatedBuilder(
                  animation: _expand,
                  builder: (context, _) {
                    final open =
                        Curves.easeInOutCubic.transform(_expand.value);
                    if (open <= 0) return const SizedBox.shrink();
                    final rect = Rect.lerp(slot(number - 1),
                        Rect.fromLTWH(0, 0, width, height), open)!;
                    return Positioned.fromRect(
                      rect: rect,
                      child: CustomPaint(
                        painter: SandboxScenePainter(
                            art, sandboxChapters[number - 1].scene,
                            open: open),
                      ),
                    );
                  },
                ),
            ]),
          ),
        );
      });

  Widget _tile(SandboxArt art, SandboxChapter chapter, int i) {
    final open = sandboxSpan(chapter.number) != null;
    final theme = sandboxTheme(chapter.scene);
    final text = RecapTextStyles.bar.copyWith(color: theme.ink, fontSize: 28);
    final face = CustomPaint(
      painter: _Frame(theme),
      child: Stack(fit: StackFit.expand, children: [
        ClipPath(
          clipper: const _Inside(),
          child:
              CustomPaint(painter: SandboxScenePainter(art, chapter.scene)),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(children: [
            Text('${chapter.number}',
                style: text, textScaler: TextScaler.noScaling),
            const SizedBox(width: 12),
            Text(chapter.name,
                style: text, textScaler: TextScaler.noScaling),
            if (!open) ...[
              const SizedBox(width: 8),
              ColoredBox(
                color: theme.ink,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  child: Text(_soon,
                      textScaler: TextScaler.noScaling,
                      style: text.copyWith(
                          fontSize: 16, color: theme.sky.first)),
                ),
              ),
            ],
            const Spacer(),
            ValueListenableBuilder(
              valueListenable: _clock,
              builder: (context, clock, child) => Transform.translate(
                  offset: Offset(0, sin(clock * 2 + i) * 3), child: child),
              child: RawImage(
                  image: art.item(chapter.item),
                  width: min(46, sandboxTileArt),
                  height: min(46, sandboxTileArt),
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.none),
            ),
          ]),
        ),
      ]),
    );
    return Semantics(
      button: open,
      enabled: open,
      label: '${chapter.number} ${chapter.name}',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: open ? () => _pick(chapter) : null,
        child: AnimatedBuilder(
          animation: Listenable.merge([_rise, _press]),
          builder: (context, child) {
            // 40ms apart, 350ms each.
            final enter = Curves.easeOutCubic.transform(
                ((_rise.value * 650 - i * 40) / 350).clamp(0.0, 1.0));
            final down = _chosen == chapter.number ? _press.value : 0.0;
            return Opacity(
              opacity: enter * (open ? 1 : 0.45),
              child: Transform.translate(
                offset: Offset(0, (1 - enter) * 24 + down * 4),
                child: Transform.scale(scale: 1 - down * 0.03, child: child),
              ),
            );
          },
          child: face,
        ),
      ),
    );
  }
}

/// The dialog's pixel border.
class _Frame extends CustomPainter {
  const _Frame(this.theme);
  final RecapTheme theme;

  @override
  void paint(Canvas canvas, Size size) => recapBox(canvas, size,
      lip: theme.lip, border: theme.ink, fill: theme.sky.first);

  @override
  bool shouldRepaint(_Frame old) => false;
}

class _Inside extends CustomClipper<Path> {
  const _Inside();

  @override
  Path getClip(Size size) {
    final path = Path();
    for (final (x, y) in const [(3.0, 9.0), (6.0, 6.0), (9.0, 3.0)]) {
      path.addRect(Rect.fromLTRB(x, y, size.width - x, size.height - y));
    }
    return path;
  }

  @override
  bool shouldReclip(_Inside old) => false;
}

/// Open sky, the land and the title.
class _Backdrop extends CustomPainter {
  _Backdrop(this.art, this.header);
  final SandboxArt art;
  final RecapOdometer header;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    // Lower the land: only its top shows under the button.
    canvas.clipRect(Offset.zero & size);
    SandboxScenePainter(art, SandboxScene.openSky, open: 0.5)
        .paint(canvas, Size(size.width, size.height));
    canvas.restore();
    header.paint(canvas,
        centre: size.width / 2,
        top: 12 - header.height * RecapDimens.headerLead,
        theme: RecapColors.openSky);
  }

  @override
  bool shouldRepaint(_Backdrop old) => false;
}

/// The story's button, as drawn there.
class _Button extends CustomPainter {
  _Button(this.art);
  final SandboxArt art;

  @override
  void paint(Canvas canvas, Size size) {
    const theme = RecapColors.openSky;
    void part(String name, Rect to, Color colour) {
      final image = art.scene(name);
      canvas.drawImageRect(
          image,
          Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
          to,
          Paint()
            ..filterQuality = FilterQuality.none
            ..colorFilter = ColorFilter.mode(colour, BlendMode.srcIn));
    }

    part('button_lip', Rect.fromLTWH(0, 48, size.width, 12), theme.lip);
    part('button_ink', Rect.fromLTWH(0, 0, size.width, 56), theme.ink);
    final label = TextPainter(
      text: TextSpan(
          text: _playAll,
          style: RecapTextStyles.button.copyWith(color: theme.label)),
      textDirection: TextDirection.ltr,
    )..layout();
    label.paint(canvas,
        Offset((size.width - label.width) / 2, 27 - label.height / 2));
    label.dispose();
  }

  @override
  bool shouldRepaint(_Button old) => false;
}
