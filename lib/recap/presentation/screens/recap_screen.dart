import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get_it/get_it.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/constants/recap_strings.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_playback_controller.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_story_controller.dart';
import 'package:koshiqa/recap/presentation/widgets/recap_player.dart';
import 'package:koshiqa/recap/presentation/widgets/recap_states.dart';
import 'package:provider/provider.dart';

/// Public entry point of the recap.
class RecapScreen extends StatelessWidget {
  const RecapScreen({super.key, required this.onShare, this.playback});

  /// Receives the share card as PNG bytes.
  final ValueChanged<Uint8List> onShare;

  /// Supplied only by the sandbox debug panel.
  final RecapPlaybackController? playback;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<RecapStoryController>(
      create: (_) => GetIt.instance<RecapStoryController>()..load(),
      child: Scaffold(
        backgroundColor: RecapColors.background,
        body: Consumer<RecapStoryController>(
          builder: (context, controller, _) => switch (controller.state) {
            RecapLoadState.loading => const RecapLoadingView(),
            RecapLoadState.ready => RecapPlayer(
                story: controller.story!,
                art: controller.art!,
                playback: playback,
              ),
            RecapLoadState.empty =>
              const RecapMessageView(message: RecapStrings.emptyTitle),
            RecapLoadState.error => RecapMessageView(
                message: controller.error ?? RecapStrings.errorGeneric,
                onRetry: controller.load,
              ),
          },
        ),
      ),
    );
  }
}
