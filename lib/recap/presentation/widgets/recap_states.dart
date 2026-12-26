import 'package:flutter/material.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/constants/recap_strings.dart';
import 'package:koshiqa/recap/constants/recap_type.dart';
import 'package:shimmer/shimmer.dart';

class RecapLoadingView extends StatelessWidget {
  const RecapLoadingView({super.key});

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: RecapColors.shimmerBase,
      highlightColor: RecapColors.shimmerHighlight,
      child: const Padding(
        padding: EdgeInsets.all(RecapDimens.pagePadding),
        child: Column(
          children: [
            Spacer(flex: 2),
            _Block(width: 220, height: 28),
            SizedBox(height: RecapDimens.pagePadding),
            _Block(width: 300, height: 200),
            Spacer(flex: 4),
            _Block(width: 204, height: 56),
            Spacer(),
          ],
        ),
      ),
    );
  }
}

class _Block extends StatelessWidget {
  const _Block({required this.width, required this.height});
  final double width, height;

  @override
  Widget build(BuildContext context) =>
      Container(width: width, height: height, color: RecapColors.shimmerBase);
}

/// Empty and error states, always with a way out.
class RecapMessageView extends StatelessWidget {
  const RecapMessageView({super.key, required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(RecapDimens.pagePadding),
        child: Column(
          children: [
            Text(message,
                style: RecapRole.support.style(RecapColors.ink),
                textAlign: TextAlign.center),
            const SizedBox(height: RecapDimens.pagePadding),
            if (onRetry != null)
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                    backgroundColor: RecapColors.button),
                onPressed: onRetry,
                child: Text(RecapStrings.retry,
                    style: RecapRole.support.style()),
              ),
            TextButton(
              onPressed: () => Navigator.maybePop(context),
              child: Text(RecapStrings.close,
                  style: RecapRole.support.style(RecapColors.ink)),
            ),
          ],
        ),
      ),
    );
  }
}
