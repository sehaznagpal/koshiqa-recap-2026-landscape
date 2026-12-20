import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get_it/get_it.dart';
import 'package:koshiqa/recap/config/recap_config.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/constants/recap_fonts.dart';
import 'package:koshiqa/recap/constants/recap_strings.dart';
import 'package:koshiqa/recap/constants/recap_visual_direction.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_journey.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_story_controller.dart';
import 'package:koshiqa/recap/presentation/widgets/recap_arcade_scene.dart';
import 'package:koshiqa/recap/presentation/widgets/recap_handheld_scene.dart';
import 'package:koshiqa/recap/presentation/widgets/recap_progress_bar.dart';
import 'package:koshiqa/recap/presentation/widgets/recap_scene.dart';
import 'package:koshiqa/recap/presentation/widgets/recap_states.dart';
import 'package:koshiqa/recap/presentation/widgets/recap_world_scene.dart';
import 'package:provider/provider.dart';

class RecapStoryScreen extends StatelessWidget {
  const RecapStoryScreen({
    super.key,
    required this.firstName,
    this.direction = RecapConfig.direction,
    this.bodyFont = RecapConfig.bodyFont,
  });

  final String firstName;
  final RecapVisualDirection direction;
  final RecapBodyFont bodyFont;

  @override
  Widget build(BuildContext context) =>
      ChangeNotifierProvider<RecapStoryController>(
        create: (_) => GetIt.instance<RecapStoryController>()..load(),
        child: _RecapStoryView(
          firstName: firstName,
          direction: direction,
          bodyFont: bodyFont,
        ),
      );
}

class _RecapStoryView extends StatefulWidget {
  const _RecapStoryView({
    required this.firstName,
    required this.direction,
    required this.bodyFont,
  });

  final String firstName;
  final RecapVisualDirection direction;
  final RecapBodyFont bodyFont;

  @override
  State<_RecapStoryView> createState() => _RecapStoryViewState();
}

class _RecapStoryViewState extends State<_RecapStoryView> {
  RecapJourney? _journey;
  int _page = 0;

  @override
  void dispose() {
    _journey?.dispose();
    super.dispose();
  }

  /// The walk starts when the data arrives, not while loading.
  RecapJourney _journeyFor(int page) {
    final journey = _journey ??= RecapJourney(
      speed: widget.direction == RecapVisualDirection.handheld
          ? RecapDimens.calmSpeed
          : RecapDimens.walkSpeed,
    );
    if (page != _page) {
      _page = page;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) journey.goTo(page);
      });
    }
    return journey;
  }

  void _onTap(BuildContext context, Offset position) {
    final controller = context.read<RecapStoryController>();
    final width = context.size?.width ?? 0;
    if (position.dx < width * RecapDimens.backZone) {
      controller.previous();
    } else if (!(_journey?.skipTyping() ?? false)) {
      controller.next();
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<RecapStoryController>();
    final (background, ink) = switch (widget.direction) {
      RecapVisualDirection.world => (
          RecapColorsA.sky.first,
          RecapColorsA.title
        ),
      RecapVisualDirection.arcade => (RecapColorsB.navy, RecapColorsB.light),
      RecapVisualDirection.handheld => (
          RecapColorsC.backdrop,
          RecapColorsC.light
        ),
    };
    return AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          backgroundColor: background,
          body: Builder(
            builder: (context) => GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: (details) => _onTap(context, details.localPosition),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _content(controller, background, ink),
                  SafeArea(
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(
                          RecapDimens.gapLg,
                          RecapDimens.gapSm,
                          RecapDimens.gapSm,
                          0,
                        ),
                        child: RecapProgressBar(
                          color: ink,
                          count: RecapStoryController.pageCount,
                          current: controller.page,
                          onClose: () {
                            controller.close();
                            Navigator.maybePop(context);
                          },
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ));
  }

  Widget _content(
    RecapStoryController controller,
    Color background,
    Color ink,
  ) {
    final style = RecapFonts.body(widget.bodyFont, 18, ink);
    switch (controller.state) {
      case RecapLoadState.loading:
        return SafeArea(
          minimum: const EdgeInsets.only(top: RecapDimens.progressArea),
          child: RecapLoadingView(ink: ink),
        );
      case RecapLoadState.empty:
        return RecapMessageView(
          message: RecapStrings.emptyTitle,
          style: style,
          fill: background,
        );
      case RecapLoadState.error:
        return RecapMessageView(
          message: RecapStrings.errorGeneric,
          style: style,
          fill: background,
          onRetry: controller.load,
        );
      case RecapLoadState.ready:
        final journey = _journeyFor(controller.page);
        return ListenableBuilder(
          listenable: journey,
          builder: (_, __) {
            final data = RecapSceneData(
              journey: journey,
              page: controller.page,
              recap: controller.recap!,
              firstName: widget.firstName,
              bodyFont: widget.bodyFont,
              stepsCollected: controller.stepsCollected,
              onStart: controller.next,
              onStepsCollected: controller.collectSteps,
            );
            return switch (widget.direction) {
              RecapVisualDirection.world => RecapWorldScene(data: data),
              RecapVisualDirection.arcade => RecapArcadeScene(data: data),
              RecapVisualDirection.handheld => RecapHandheldScene(data: data),
            };
          },
        );
    }
  }
}
