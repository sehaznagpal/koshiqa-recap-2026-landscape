import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/constants/recap_console_dimens.dart';
import 'package:koshiqa/recap/constants/recap_strings.dart';
import 'package:koshiqa/recap/presentation/art/recap_console_art.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_keys.dart';
import 'package:koshiqa/recap/presentation/widgets/recap_console_layout.dart';
import 'package:koshiqa/recap/presentation/widgets/recap_console_painter.dart';

/// The handheld around the story. It never moves; [screen] changes inside it.
class RecapConsole extends StatefulWidget {
  const RecapConsole({super.key, required this.keys, required this.screen});

  final RecapKeys keys;
  final Widget screen;

  @override
  State<RecapConsole> createState() => _RecapConsoleState();
}

class _RecapConsoleState extends State<RecapConsole> {
  RecapConsoleArt? _art = RecapConsoleArt.cached;

  @override
  void initState() {
    super.initState();
    if (_art == null) {
      RecapConsoleArt.load().then((art) {
        if (mounted) setState(() => _art = art);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final art = _art;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: LayoutBuilder(builder: (context, constraints) {
        final layout = RecapConsoleLayout(constraints.biggest, media.padding);
        final opening = layout.pixels(layout.opening);
        return Stack(children: [
          Positioned.fromRect(
            rect: opening,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(
                  RecapConsoleDimens.openingRadius * layout.scale),
              // The console covers the safe areas, so the screen has none.
              child: MediaQuery(
                data: media.removePadding(
                  removeLeft: true,
                  removeTop: true,
                  removeRight: true,
                  removeBottom: true,
                ),
                child: widget.screen,
              ),
            ),
          ),
          if (art != null)
            Positioned.fill(
              child: IgnorePointer(
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: RecapConsolePainter(
                        art: art, keys: widget.keys, layout: layout),
                  ),
                ),
              ),
            ),
          _dpad(layout),
          _button(layout, RecapConsoleDimens.buttonA, RecapKey.a,
              RecapStrings.buttonA),
          _button(layout, RecapConsoleDimens.buttonB, RecapKey.b,
              RecapStrings.buttonB),
        ]);
      }),
    );
  }

  /// The left and right halves are keys; a narrow strip above and below the
  /// centre is up and down.
  Widget _dpad(RecapConsoleLayout layout) {
    final centre = layout.control(RecapConsoleDimens.dpad).center;
    const reach = RecapConsoleDimens.dpadReach;
    const spine = RecapConsoleDimens.dpadSpine;
    Widget zone(Rect rect, RecapKey key, String label) => Positioned.fromRect(
          rect: layout.pixels(rect.shift(centre)),
          child: _zone(key, label),
        );
    return Positioned.fill(
      child: Stack(children: [
        zone(const Rect.fromLTRB(-reach, -reach, 0, reach), RecapKey.left,
            RecapStrings.keyLeft),
        zone(const Rect.fromLTRB(0, -reach, reach, reach), RecapKey.right,
            RecapStrings.keyRight),
        zone(const Rect.fromLTRB(-spine, -reach, spine, -spine), RecapKey.up,
            RecapStrings.keyUp),
        zone(const Rect.fromLTRB(-spine, spine, spine, reach), RecapKey.down,
            RecapStrings.keyDown),
      ]),
    );
  }

  Widget _button(
          RecapConsoleLayout layout, Rect design, RecapKey key, String label) =>
      Positioned.fromRect(
        rect: layout.pixels(
            layout.control(design).inflate(RecapConsoleDimens.buttonReach)),
        child: _zone(key, label),
      );

  Widget _zone(RecapKey key, String label) => Semantics(
        button: true,
        label: label,
        onTap: () => widget.keys.press(key),
        child: Listener(
          key: ValueKey(key),
          behavior: HitTestBehavior.opaque,
          onPointerDown: (_) => widget.keys.press(key),
          child: const ColoredBox(color: RecapColors.clear),
        ),
      );
}
