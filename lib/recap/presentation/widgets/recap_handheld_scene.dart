import 'package:flutter/material.dart';
import 'package:koshiqa/recap/constants/recap_assets.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/constants/recap_fonts.dart';
import 'package:koshiqa/recap/constants/recap_strings.dart';
import 'package:koshiqa/recap/presentation/widgets/recap_console_painters.dart';
import 'package:koshiqa/recap/presentation/widgets/recap_pixel_box.dart';
import 'package:koshiqa/recap/presentation/widgets/recap_rolling_number.dart';
import 'package:koshiqa/recap/presentation/widgets/recap_scene.dart';
import 'package:koshiqa/recap/presentation/widgets/recap_scroller.dart';
import 'package:koshiqa/recap/presentation/widgets/recap_sneaker.dart';
import 'package:koshiqa/recap/presentation/widgets/recap_torty.dart';

/// Direction C: the whole screen is a handheld console.
class RecapHandheldScene extends StatelessWidget {
  const RecapHandheldScene({super.key, required this.data});
  final RecapSceneData data;

  @override
  Widget build(BuildContext context) {
    final journey = data.journey;
    final size = MediaQuery.sizeOf(context);
    final padding = MediaQuery.paddingOf(context);
    final controls = size.height < 700 ? 116.0 : 160.0;
    final pressed = journey.hasAdvanced && journey.ticksOnPage < 4;

    return CustomPaint(
      painter: const RecapCheckerPainter(),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          RecapDimens.gapMd,
          padding.top + RecapDimens.progressArea,
          RecapDimens.gapMd,
          padding.bottom + RecapDimens.gapSm,
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: RecapPixelBox(
                fill: RecapColorsC.shell,
                border: RecapColorsC.outline,
                padding: const EdgeInsets.all(RecapDimens.gapMd),
                child: Column(
                  children: [
                    Expanded(
                      child: RecapPixelBox(
                        fill: RecapColorsC.bezel,
                        border: RecapColorsC.outline,
                        padding: const EdgeInsets.all(RecapDimens.gapMd),
                        child: _RecapLcd(
                          data: data,
                          unit: size.height < 700 ? 3 : RecapDimens.px,
                        ),
                      ),
                    ),
                    SizedBox(
                      height: controls,
                      width: double.infinity,
                      child: CustomPaint(
                        painter: RecapControlsPainter(pressed: pressed),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (data.page == 1 && data.stepsCollected)
              Positioned(
                right: RecapDimens.gapXl + RecapDimens.gapSm,
                bottom: controls - RecapDimens.gapLg,
                child: RecapSneakerDrop(
                  tier: data.recap.stepsTier,
                  label: data.recap.stepsSticker.label,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _RecapLcd extends StatelessWidget {
  const _RecapLcd({required this.data, required this.unit});
  final RecapSceneData data;
  final double unit;

  @override
  Widget build(BuildContext context) {
    const u = RecapDimens.px;
    final journey = data.journey;
    final idle = (journey.tick ~/ 12).isOdd ? 4 : 0;
    return ColoredBox(
      color: RecapColorsC.light,
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                RecapDimens.gapLg,
                RecapDimens.gapXl,
                RecapDimens.gapLg,
                RecapDimens.gapSm,
              ),
              child: data.page == 0
                  ? _RecapLcdWelcome(data: data)
                  : _RecapLcdSteps(data: data),
            ),
          ),
          RecapTorty(
            frames: const [...RecapAssets.lcdWalk, RecapAssets.lcdIdle],
            frame: journey.walking ? (journey.tick ~/ 3) % 4 : idle,
            unit: unit,
          ),
          const ColoredBox(
            color: RecapColorsC.dark,
            child: SizedBox(height: u / 2, width: double.infinity),
          ),
          SizedBox(
            height: RecapDimens.footprintSize * u,
            width: double.infinity,
            child: CustomPaint(
              painter: RecapTicksPainter(journey.distance),
            ),
          ),
          LayoutBuilder(
            builder: (_, constraints) => Align(
              alignment: Alignment.centerLeft,
              child: RecapFootprints(
                asset: RecapAssets.footprintLcd,
                distance: journey.distance,
                length:
                    constraints.maxWidth / 2 - RecapDimens.tortyCols * unit / 3,
              ),
            ),
          ),
          const SizedBox(height: RecapDimens.gapSm),
        ],
      ),
    );
  }
}

class _RecapLcdWelcome extends StatelessWidget {
  const _RecapLcdWelcome({required this.data});
  final RecapSceneData data;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Text(
            RecapStrings.welcomeTitle(data.firstName),
            textAlign: TextAlign.center,
            style: RecapFonts.body(data.bodyFont, 22, RecapColorsC.dark),
          ),
          const SizedBox(height: RecapDimens.gapLg),
          Text(
            RecapStrings.welcomeBody,
            textAlign: TextAlign.center,
            style: RecapFonts.body(data.bodyFont, 15, RecapColorsC.mid),
          ),
        ],
      );
}

class _RecapLcdSteps extends StatelessWidget {
  const _RecapLcdSteps({required this.data});
  final RecapSceneData data;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          SizedBox(
            width: double.infinity,
            child: Center(
              child: RecapRollingNumber(
                value: data.recap.totalSteps2026,
                style: RecapFonts.thin(48, RecapColorsC.dark),
                onDone: data.onStepsCollected,
              ),
            ),
          ),
          Text(
            RecapStrings.stepsSuffix,
            style: RecapFonts.body(data.bodyFont, 18, RecapColorsC.dark),
          ),
          const SizedBox(height: RecapDimens.gapLg),
          Text(
            data.percentileLine,
            textAlign: TextAlign.center,
            style: RecapFonts.body(data.bodyFont, 15, RecapColorsC.mid),
          ),
        ],
      );
}
