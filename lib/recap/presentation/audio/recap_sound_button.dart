import 'package:flutter/material.dart';
import 'package:koshiqa/recap/constants/recap_strings.dart';
import 'package:koshiqa/recap/presentation/audio/recap_sound.dart';

/// Sound on or off, as a small pixel speaker in a 44px square.
class RecapSoundButton extends StatelessWidget {
  const RecapSoundButton(
      {super.key, required this.sound, required this.colour});

  final RecapSound sound;
  final Color colour;

  static const double target = 44;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: sound,
        builder: (context, _) => Semantics(
          button: true,
          label: sound.muted ? RecapStrings.soundOn : RecapStrings.soundOff,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: sound.toggle,
            child: CustomPaint(
              size: const Size.square(target),
              painter: _Speaker(colour, sound.muted),
            ),
          ),
        ),
      );
}

class _Speaker extends CustomPainter {
  _Speaker(this.colour, this.muted);

  final Color colour;
  final bool muted;

  /// Cells on a 9 by 7 grid: the speaker, then its waves or its cross.
  static const List<(int, int, int, int)> _body = [
    (0, 2, 2, 3), (2, 1, 1, 5), (3, 0, 1, 7), //
  ];
  static const List<(int, int, int, int)> _waves = [
    (5, 2, 1, 3), (7, 1, 1, 1), (8, 2, 1, 3), (7, 5, 1, 1), //
  ];
  static const List<(int, int, int, int)> _cross = [
    (5, 2, 1, 1), (7, 2, 1, 1), (6, 3, 1, 1), (5, 4, 1, 1), (7, 4, 1, 1), //
  ];

  @override
  void paint(Canvas canvas, Size size) {
    const cell = 2.0;
    final from = Offset((size.width - 9 * cell) / 2, (size.height - 7 * cell) / 2);
    final paint = Paint()
      ..color = colour
      ..isAntiAlias = false;
    for (final (x, y, w, h) in [..._body, ...muted ? _cross : _waves]) {
      canvas.drawRect(
          from + Offset(x * cell, y * cell) & Size(w * cell, h * cell), paint);
    }
  }

  @override
  bool shouldRepaint(_Speaker old) =>
      old.colour != colour || old.muted != muted;
}
