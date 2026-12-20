import 'package:flutter/material.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/constants/recap_strings.dart';
import 'package:koshiqa/recap/presentation/widgets/recap_pixel_box.dart';
import 'package:shimmer/shimmer.dart';

class RecapLoadingView extends StatelessWidget {
  const RecapLoadingView({super.key, required this.ink});
  final Color ink;

  @override
  Widget build(BuildContext context) => Shimmer.fromColors(
        baseColor: ink.withValues(alpha: 0.2),
        highlightColor: ink.withValues(alpha: 0.5),
        child: Padding(
          padding: const EdgeInsets.all(RecapDimens.gapXl),
          child: Column(
            children: [
              for (final height in const [72.0, 40.0])
                Padding(
                  padding: const EdgeInsets.only(bottom: RecapDimens.gapLg),
                  child: SizedBox(
                    height: height,
                    width: double.infinity,
                    child: ColoredBox(color: ink),
                  ),
                ),
              const Spacer(),
              SizedBox(
                width: RecapDimens.tortyCols * RecapDimens.px,
                height: RecapDimens.tortyRows * 3,
                child: ColoredBox(color: ink),
              ),
            ],
          ),
        ),
      );
}

class RecapMessageView extends StatelessWidget {
  const RecapMessageView({
    super.key,
    required this.message,
    required this.style,
    required this.fill,
    this.onRetry,
  });

  final String message;
  final TextStyle style;
  final Color fill;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final ink = style.color!;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(RecapDimens.gapXl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, style: style, textAlign: TextAlign.center),
            if (onRetry != null) ...[
              const SizedBox(height: RecapDimens.gapLg),
              RecapPixelButton(
                label: RecapStrings.retry,
                fill: fill,
                border: ink,
                style: style,
                onTap: onRetry!,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
