import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:koshiqa/recap/constants/recap_assets.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/constants/recap_fonts.dart';
import 'package:koshiqa/recap/constants/recap_strings.dart';
import 'package:koshiqa/recap/presentation/widgets/recap_pixel_art.dart';
import 'package:koshiqa/recap/presentation/widgets/recap_pixel_box.dart';
import 'package:koshiqa/recap/presentation/widgets/recap_rolling_number.dart';
import 'package:koshiqa/recap/presentation/widgets/recap_scene.dart';
import 'package:koshiqa/recap/presentation/widgets/recap_sneaker.dart';
import 'package:koshiqa/recap/presentation/widgets/recap_torty.dart';

/// Direction B: a climb up floating platforms under a night sky.
class RecapArcadeScene extends StatelessWidget {
  const RecapArcadeScene({super.key, required this.data});
  final RecapSceneData data;

  static const int _slots = 4;
  static const double _slotArea = 72;

  @override
  Widget build(BuildContext context) {
    const u = RecapDimens.px;
    final journey = data.journey;
    final size = MediaQuery.sizeOf(context);
    final padding = MediaQuery.paddingOf(context);
    final unit = RecapDimens.unitFor(size.height);
    final climbed = journey.distance / RecapDimens.segment;
    final camera = (climbed * RecapDimens.climb).round() * u;
    final base = padding.bottom + _slotArea;
    final hop = journey.walking
        ? (math.sin(journey.progress * math.pi) * 10).round() * u
        : 0.0;

    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: RecapColorsB.sky,
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final height = constraints.maxHeight;
          double centre(num stop) =>
              width / 2 + math.cos(stop * math.pi) * -10 * u;
          final tortyWidth = RecapDimens.tortyCols * unit;
          const platformWidth = RecapDimens.platformCols * u;
          const platformHeight = RecapDimens.platformRows * u;
          return Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              Positioned.fill(
                child: CustomPaint(painter: _RecapSkyPainter(journey.tick)),
              ),
              for (var i = 0; i < 5; i++)
                Positioned(
                  left: (i * 137 - journey.tick ~/ (3 + i % 2) * u)
                              .remainder(width + 80) %
                          (width + 80) -
                      80,
                  top: (i * height / 4 + camera / 2) % (height + 40) - 40,
                  child: const RecapPixelArt(
                    RecapAssets.cloudNight,
                    cols: RecapDimens.cloudCols,
                    rows: RecapDimens.cloudRows,
                    unit: u,
                  ),
                ),
              for (var stop = 0; stop <= data.page; stop++)
                Positioned(
                  left: centre(stop) - platformWidth / 2,
                  bottom: base + stop * RecapDimens.climb * u - camera,
                  child: const RecapPixelArt(
                    RecapAssets.platform,
                    cols: RecapDimens.platformCols,
                    rows: RecapDimens.platformRows,
                    unit: u,
                  ),
                ),
              for (var stop = 0; stop <= data.page; stop++)
                for (var step = 0; step < 3; step++)
                  if (stop < data.page || !journey.walking)
                    Positioned(
                      left:
                          centre(stop) - platformWidth / 2 + u * (2 + step * 7),
                      bottom: base +
                          stop * RecapDimens.climb * u -
                          camera +
                          platformHeight +
                          (step.isEven ? 0 : u),
                      child: const RecapPixelArt(
                        RecapAssets.footprintLcd,
                        cols: RecapDimens.footprintSize,
                        rows: RecapDimens.footprintSize,
                        unit: u,
                      ),
                    ),
              Positioned(
                left: centre(climbed) - tortyWidth / 2,
                bottom: base + platformHeight - u + hop,
                child: RecapTorty(
                  frames: const [...RecapAssets.walk, RecapAssets.jump],
                  frame: journey.walking
                      ? 4
                      : (journey.tick ~/ 8).isOdd
                          ? 2
                          : 0,
                  unit: unit,
                ),
              ),
              if (data.page == 1 && data.stepsCollected)
                Positioned(
                  left: centre(1) + u * 6,
                  bottom: base +
                      platformHeight +
                      (RecapDimens.tortyRows - 10) * unit,
                  child: RecapSneakerDrop(
                    tier: data.recap.stepsTier,
                    label: data.recap.stepsSticker.label,
                    unit: 4,
                  ),
                ),
              Positioned(
                left: RecapDimens.gapXl,
                right: RecapDimens.gapXl,
                top: padding.top + RecapDimens.progressArea,
                child: data.page == 0
                    ? _RecapArcadeWelcome(data: data)
                    : _RecapArcadeSteps(data: data),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: padding.bottom + RecapDimens.gapMd,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < _slots; i++)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: RecapDimens.px,
                        ),
                        child: RecapPixelArt(
                          i == 0 && data.stepsCollected
                              ? recapSneakerAsset(data.recap.stepsTier)
                              : RecapAssets.stickerSlot,
                          cols: RecapDimens.sneakerCols,
                          rows: RecapDimens.sneakerRows,
                          unit: 3,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _RecapArcadeWelcome extends StatelessWidget {
  const _RecapArcadeWelcome({required this.data});
  final RecapSceneData data;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          const SizedBox(height: RecapDimens.gapLg),
          Text(
            RecapStrings.arcadeTitle,
            textAlign: TextAlign.center,
            style: RecapFonts.gameWord(40, RecapColorsB.light),
          ),
          const SizedBox(height: RecapDimens.gapMd),
          Text(
            RecapStrings.arcadeReady,
            textAlign: TextAlign.center,
            style: RecapFonts.body(data.bodyFont, 18, RecapColorsB.light),
          ),
          const SizedBox(height: RecapDimens.gapXl),
          RecapPixelButton(
            label: RecapStrings.startButton,
            fill: RecapColorsB.blue,
            border: RecapColorsB.light,
            style: RecapFonts.heavy(16, RecapColorsB.light),
            onTap: data.onStart,
          ),
        ],
      );
}

class _RecapArcadeSteps extends StatelessWidget {
  const _RecapArcadeSteps({required this.data});
  final RecapSceneData data;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Text(
            RecapStrings.levelClear,
            textAlign: TextAlign.center,
            style: RecapFonts.gameWord(48, RecapColorsB.light),
          ),
          const SizedBox(height: RecapDimens.gapMd),
          SizedBox(
            width: double.infinity,
            child: Center(
              child: RecapRollingNumber(
                value: data.recap.totalSteps2026,
                style: RecapFonts.heavy(48, RecapColorsB.light),
                onDone: data.onStepsCollected,
              ),
            ),
          ),
          Text(
            RecapStrings.stepsSuffix,
            style: RecapFonts.body(data.bodyFont, 20, RecapColorsB.light),
          ),
          const SizedBox(height: RecapDimens.gapSm),
          Text(
            data.percentileLine,
            textAlign: TextAlign.center,
            style: RecapFonts.body(data.bodyFont, 16, RecapColorsB.light),
          ),
        ],
      );
}

/// Stars that twinkle and a halftone grain.
class _RecapSkyPainter extends CustomPainter {
  const _RecapSkyPainter(this.tick);
  final int tick;

  @override
  void paint(Canvas canvas, Size size) {
    const u = RecapDimens.px;
    final paint = Paint()..color = RecapColorsB.grain;
    var row = 0;
    for (var y = 0.0; y < size.height; y += u * 2, row++) {
      for (var x = row.isEven ? 0.0 : u; x < size.width; x += u * 2) {
        canvas.drawRect(Rect.fromLTWH(x, y, u / 2, u / 2), paint);
      }
    }
    final random = math.Random(7);
    paint.color = RecapColorsB.light;
    for (var i = 0; i < 36; i++) {
      final x = (random.nextDouble() * size.width / u).floor() * u;
      final y = (random.nextDouble() * size.height * 0.7 / u).floor() * u;
      if ((tick ~/ 5 + i) % 7 == 0) continue;
      canvas.drawRect(Rect.fromLTWH(x, y, u / 2, u / 2), paint);
    }
  }

  @override
  bool shouldRepaint(_RecapSkyPainter old) => old.tick ~/ 5 != tick ~/ 5;
}
