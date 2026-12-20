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
import 'package:koshiqa/recap/presentation/widgets/recap_scroller.dart';
import 'package:koshiqa/recap/presentation/widgets/recap_sneaker.dart';
import 'package:koshiqa/recap/presentation/widgets/recap_torty.dart';
import 'package:koshiqa/recap/presentation/widgets/recap_typed_text.dart';

/// Direction A: a side-scrolling walk, narrated by Torty.
class RecapWorldScene extends StatelessWidget {
  const RecapWorldScene({super.key, required this.data});
  final RecapSceneData data;

  @override
  Widget build(BuildContext context) {
    final journey = data.journey;
    final size = MediaQuery.sizeOf(context);
    final padding = MediaQuery.paddingOf(context);
    final line = data.page == 0
        ? '${RecapStrings.welcomeTitle(data.firstName)} '
            '${RecapStrings.welcomeBody}'
        : data.percentileLine;
    journey.typedLength = line.length;

    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: RecapColorsA.sky,
          stops: [0, 0.5, 0.8],
        ),
      ),
      child: Column(
        children: [
          Expanded(
            child: _RecapWorldStage(
              data: data,
              unit: RecapDimens.unitFor(size.height),
              top: padding.top + RecapDimens.progressArea,
            ),
          ),
          ColoredBox(
            color: RecapColorsA.soil,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                RecapDimens.gapMd,
                0,
                RecapDimens.gapMd,
                padding.bottom + RecapDimens.gapMd,
              ),
              child: _RecapDialogue(data: data, line: line),
            ),
          ),
        ],
      ),
    );
  }
}

class _RecapWorldStage extends StatelessWidget {
  const _RecapWorldStage({
    required this.data,
    required this.unit,
    required this.top,
  });

  final RecapSceneData data;
  final double unit, top;

  @override
  Widget build(BuildContext context) {
    const u = RecapDimens.px;
    final journey = data.journey;
    final distance = journey.distance;
    // The grass surface sits two units down the ground strip.
    const surface = (RecapDimens.groundShown - 2) * u;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final tortyX = (width * 0.3 / u).round() * u;
        final stopX = (width * 0.68 / u).round() * u;
        final milestoneX = stopX + (RecapDimens.segment - distance) * u;
        final bob = !journey.walking && (journey.tick ~/ 6).isOdd ? u : 0.0;
        return Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            for (final (dx, dy, speed) in [
              (0.05, 0.34, 1),
              (0.62, 0.46, 2),
            ])
              Positioned(
                left: (width * dx -
                                (journey.tick ~/ (8 ~/ speed) + distance ~/ 8) *
                                    u)
                            .remainder(width + 80) %
                        (width + 80) -
                    80,
                top: constraints.maxHeight * dy,
                child: const RecapPixelArt(
                  RecapAssets.cloud,
                  cols: RecapDimens.cloudCols,
                  rows: RecapDimens.cloudRows,
                  unit: u,
                ),
              ),
            _layer(RecapAssets.hills, RecapDimens.hillRows, distance ~/ 6,
                surface + u * 8),
            _layer(RecapAssets.skyline, RecapDimens.skylineRows, distance ~/ 3,
                surface + u * 4),
            _layer(RecapAssets.trees, RecapDimens.treeRows, distance ~/ 2,
                surface),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: RecapScroller(
                asset: RecapAssets.ground,
                rows: RecapDimens.groundRows,
                shownRows: RecapDimens.groundShown,
                offset: distance,
              ),
            ),
            Positioned(
              left: milestoneX,
              bottom: surface - u,
              child: const RecapPixelArt(
                RecapAssets.milestone,
                cols: RecapDimens.milestoneCols,
                rows: RecapDimens.milestoneRows,
                unit: u,
              ),
            ),
            Positioned(
              left: 0,
              bottom: surface - u * 6,
              child: RecapFootprints(
                asset: RecapAssets.footprint,
                distance: distance,
                length: tortyX + u * 2,
              ),
            ),
            Positioned(
              left: tortyX,
              bottom: surface - u + bob,
              child: RecapTorty(
                frames: RecapAssets.walk,
                frame: journey.walking ? (journey.tick ~/ 2) % 4 : 0,
                unit: unit,
              ),
            ),
            Positioned(
              left: RecapDimens.gapLg,
              right: RecapDimens.gapLg,
              top: top,
              child:
                  data.page == 0 ? const _RecapYear() : _RecapHero(data: data),
            ),
          ],
        );
      },
    );
  }

  Widget _layer(String asset, int rows, int offset, double bottom) =>
      Positioned(
        left: 0,
        right: 0,
        bottom: bottom,
        child: RecapScroller(asset: asset, rows: rows, offset: offset),
      );
}

class _RecapYear extends StatelessWidget {
  const _RecapYear();

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: RecapDimens.gapXl),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            RecapStrings.year,
            style: RecapFonts.heavy(64, RecapColorsA.title).copyWith(
              shadows: const [
                Shadow(color: RecapColorsA.ink, offset: Offset(6, 6)),
              ],
            ),
          ),
        ),
      );
}

class _RecapHero extends StatelessWidget {
  const _RecapHero({required this.data});
  final RecapSceneData data;

  @override
  Widget build(BuildContext context) {
    final shadow = [
      const Shadow(color: RecapColorsA.ink, offset: Offset(3, 3)),
    ];
    return Column(
      children: [
        const SizedBox(height: RecapDimens.gapLg),
        SizedBox(
          width: double.infinity,
          child: Center(
            child: RecapRollingNumber(
              value: data.recap.totalSteps2026,
              style: RecapFonts.heavy(48, RecapColorsA.title)
                  .copyWith(shadows: shadow),
              onDone: data.onStepsCollected,
            ),
          ),
        ),
        const SizedBox(height: RecapDimens.gapSm),
        Text(
          RecapStrings.stepsSuffix,
          style: RecapFonts.body(data.bodyFont, 20, RecapColorsA.title)
              .copyWith(shadows: shadow, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: RecapDimens.gapLg),
        if (data.stepsCollected) ...[
          Text(
            RecapStrings.itemGet,
            style: RecapFonts.gameWord(32, RecapColorsA.title)
                .copyWith(shadows: shadow),
          ),
          const SizedBox(height: RecapDimens.gapSm),
          RecapSneakerDrop(
            tier: data.recap.stepsTier,
            label: data.recap.stepsSticker.label,
            unit: 6,
          ),
        ],
      ],
    );
  }
}

class _RecapDialogue extends StatelessWidget {
  const _RecapDialogue({required this.data, required this.line});
  final RecapSceneData data;
  final String line;

  @override
  Widget build(BuildContext context) {
    final journey = data.journey;
    final typed = journey.typedCount >= line.length;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Column(
          children: [
            const RecapPixelBox(
              fill: RecapColorsA.portrait,
              border: RecapColorsA.ink,
              padding: EdgeInsets.all(RecapDimens.px),
              child: RecapPixelArt(
                RecapAssets.portrait,
                cols: RecapDimens.portraitCols,
                rows: RecapDimens.portraitRows,
                unit: 3,
              ),
            ),
            const SizedBox(height: RecapDimens.px),
            RecapPixelBox(
              fill: RecapColorsA.namePlate,
              border: RecapColorsA.ink,
              padding: const EdgeInsets.symmetric(
                horizontal: RecapDimens.gapSm,
                vertical: RecapDimens.gapSm,
              ),
              child: Text(
                RecapStrings.narrator,
                style: RecapFonts.heavy(8, RecapColorsA.ink),
              ),
            ),
          ],
        ),
        const SizedBox(width: RecapDimens.gapSm),
        Expanded(
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 112),
            child: RecapPixelBox(
              fill: RecapColorsA.box,
              border: RecapColorsA.ink,
              padding: const EdgeInsets.all(RecapDimens.gapMd),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  RecapTypedText(
                    text: line,
                    count: journey.typedCount,
                    style: RecapFonts.body(
                      data.bodyFont,
                      16,
                      RecapColorsA.ink,
                    ),
                  ),
                  if (data.page == 0)
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: data.onStart,
                      child: Padding(
                        padding: const EdgeInsets.only(top: RecapDimens.gapMd),
                        child: Opacity(
                          opacity: typed && (journey.tick ~/ 6).isEven ? 1 : 0,
                          child: Text(
                            RecapStrings.start,
                            textAlign: TextAlign.right,
                            style: RecapFonts.heavy(10, RecapColorsA.accent),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
