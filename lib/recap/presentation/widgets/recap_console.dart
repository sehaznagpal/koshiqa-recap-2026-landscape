import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:koshiqa/recap/constants/recap_console_dimens.dart';
import 'package:koshiqa/recap/constants/recap_strings.dart';
import 'package:koshiqa/recap/presentation/art/recap_console_art.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_keys.dart';
import 'package:koshiqa/recap/presentation/widgets/recap_console_layout.dart';
import 'package:koshiqa/recap/presentation/widgets/recap_console_painter.dart';

/// The handheld around the story's opening. As [zoom] goes to 1 the view goes
/// into its screen until the frame has left, and [screen] fills the phone.
class RecapConsole extends StatefulWidget {
  const RecapConsole(
      {super.key,
      required this.keys,
      required this.screen,
      required this.zoom});

  /// 0 in the console, 1 full screen.
  final ValueListenable<double> zoom;

  final RecapKeys keys;
  final Widget screen;

  @override
  State<RecapConsole> createState() => _RecapConsoleState();
}

class _RecapConsoleState extends State<RecapConsole> {
  RecapConsoleArt? _art = RecapConsoleArt.cached;

  /// The key under each finger.
  final Map<int, RecapKey> _fingers = {};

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
        return ValueListenableBuilder<double>(
          valueListenable: widget.zoom,
          child: widget.screen,
          builder: (context, value, screen) {
            final layout =
                RecapConsoleLayout(constraints.biggest, media.padding);
            final opening = layout.pixels(layout.opening);
            final whole = Offset.zero & constraints.biggest;
            final z = Curves.easeInOutCubic.transform(value);
            // The console grows evenly until its opening covers the phone.
            final cover = max(
                whole.width / opening.width, whole.height / opening.height);
            final grown = 1 + (cover * 1.001 - 1) * z;
            final centre = Offset.lerp(opening.center, whole.center, z)!;
            final hole = Rect.fromCenter(
                center: centre,
                width: opening.width * grown,
                height: opening.height * grown);
            return Stack(children: [
              Positioned.fromRect(
                rect: z >= 1 ? whole : hole.intersect(whole),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(
                      RecapConsoleDimens.openingRadius *
                          layout.scale *
                          (1 - z)),
                  // The console covers the safe areas; full screen does not.
                  child: MediaQuery(
                    data: media.copyWith(padding: media.padding * z),
                    child: screen!,
                  ),
                ),
              ),
              if (art != null && z < 1)
                Positioned.fill(
                  child: IgnorePointer(
                    child: Transform(
                      transform: Matrix4.identity()
                        ..translateByDouble(centre.dx, centre.dy, 0, 1)
                        ..scaleByDouble(grown, grown, 1, 1)
                        ..translateByDouble(
                            -opening.center.dx, -opening.center.dy, 0, 1),
                      child: RepaintBoundary(
                        child: CustomPaint(
                          painter: RecapConsolePainter(
                              art: art, keys: widget.keys, layout: layout),
                        ),
                      ),
                    ),
                  ),
                ),
              if (value == 0) ...[
                _touch(
                    layout, RecapConsoleDimens.dpadTouch, _direction(layout)),
                _touch(layout, RecapConsoleDimens.buttonOTouch,
                    (_) => RecapKey.o),
                ..._labels(layout),
              ],
            ]);
          },
        );
      }),
    );
  }

  /// Lines from the middle of the keys to the area's corners cut it in four,
  /// so every direction reaches an edge.
  RecapKey Function(Offset) _direction(RecapConsoleLayout layout) {
    final area = layout.pixels(layout.control(RecapConsoleDimens.dpadTouch));
    final centre =
        layout.pixels(layout.control(RecapConsoleDimens.dpad)).center -
            area.topLeft;
    return (at) {
      final d = at - centre;
      final x = d.dx / (d.dx < 0 ? centre.dx : area.width - centre.dx);
      final y = d.dy / (d.dy < 0 ? centre.dy : area.height - centre.dy);
      if (x.abs() > y.abs()) return x < 0 ? RecapKey.left : RecapKey.right;
      return y < 0 ? RecapKey.up : RecapKey.down;
    };
  }

  Widget _touch(RecapConsoleLayout layout, Rect design,
      RecapKey Function(Offset) keyAt) {
    var area = layout.pixels(layout.control(design));
    // Down to the very edge, past the home indicator.
    area = Rect.fromLTRB(area.left, area.top, area.right,
        area.bottom + layout.chin * layout.scale);
    void lift(PointerEvent event) {
      final key = _fingers.remove(event.pointer);
      if (key != null) widget.keys.lift(key);
    }

    return Positioned.fromRect(
      rect: area,
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (event) {
          final key = keyAt(event.localPosition);
          _fingers[event.pointer] = key;
          widget.keys.press(key, held: true);
        },
        onPointerUp: lift,
        onPointerCancel: lift,
      ),
    );
  }

  /// For screen readers, one button per key.
  Iterable<Widget> _labels(RecapConsoleLayout layout) {
    final pad = layout.pixels(layout.control(RecapConsoleDimens.dpad));
    final third = Size(pad.width / 3, pad.height / 3);
    Rect cell(int x, int y) =>
        pad.topLeft + Offset(x * third.width, y * third.height) & third;
    return [
      for (final (key, rect, label) in [
        (RecapKey.left, cell(0, 1), RecapStrings.keyLeft),
        (RecapKey.right, cell(2, 1), RecapStrings.keyRight),
        (RecapKey.up, cell(1, 0), RecapStrings.keyUp),
        (RecapKey.down, cell(1, 2), RecapStrings.keyDown),
        (
          RecapKey.o,
          layout.pixels(layout.control(RecapConsoleDimens.buttonO)),
          RecapStrings.buttonO
        ),
      ])
        Positioned.fromRect(
          rect: rect,
          child: Semantics(
            button: true,
            label: label,
            onTap: () => widget.keys.press(key),
          ),
        ),
    ];
  }
}
