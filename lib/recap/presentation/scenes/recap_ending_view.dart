import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/constants/recap_strings.dart';
import 'package:koshiqa/recap/constants/recap_text_styles.dart';
import 'package:koshiqa/recap/constants/recap_timings.dart';
import 'package:koshiqa/recap/domain/entities/recap_data_entity.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/art/recap_stage.dart';
import 'package:koshiqa/recap/presentation/motion/recap_odometer.dart';
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';

/// Where an item is: its centre and size.
typedef _Spot = (Offset, double);

/// The ending: everything comes out of the shell, then becomes the share card.
/// The card is laid out on a 1080 by 1920 canvas, the same one that is
/// exported.
class RecapEndingView {
  RecapEndingView(this.stage, this.items, this.data)
      : _title = RecapOdometer(
            RecapStrings.titleLine, RecapTextStyles.title,
            maxWidth: 10000);

  final RecapStage stage;

  /// Everything found, in the order it was found.
  final List<RecapItem> items;
  final RecapDataEntity data;
  final RecapOdometer _title;

  static const Size card = RecapDimens.card;

  // On the land

  /// Where item [i] comes to rest around him, on screen.
  _Spot _landed(int i, double height) {
    final feet = RecapStage.feet(height);
    return i < 7
        ? (Offset(22 + i * 50.0, feet + 22), 34)
        : (Offset(146 + (i - 7) * 29.0, feet - 12), 28);
  }

  void _item(Canvas canvas, RecapItem item, Offset centre, double size) {
    final image = stage.art.items[item]!;
    canvas.drawImageRect(
        image,
        Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        Rect.fromCenter(center: centre, width: size, height: size),
        Paint()..filterQuality = FilterQuality.medium);
  }

  double _popAt(int i) =>
      RecapTimings.popFrom + i * RecapTimings.popStagger;

  /// How many are still in the shell.
  int inShell(double t) {
    var count = items.length;
    for (var i = 0; i < items.length; i++) {
      if (t >= _popAt(i)) count--;
    }
    return count;
  }

  /// He turns his back to empty the shell, then turns round again.
  RecapPose turning(double t) {
    final done = _popAt(items.length) + RecapTimings.popFlight;
    if (t < 0.25) return RecapPose.backQuarter;
    if (t < done) return RecapPose.back;
    if (t < done + 0.25) return RecapPose.backQuarter;
    return RecapPose.happy;
  }

  /// Items out of the shell in soft arcs, one after another.
  void paintUnpack(Canvas canvas, double t, double height) {
    final shell = Offset(RecapDimens.tortyLeft + 48,
        RecapStage.headTop(height) + 78);
    for (var i = 0; i < items.length; i++) {
      final at = _popAt(i);
      if (t < at) continue;
      final p = recapSpan(t, at, at + RecapTimings.popFlight);
      final (to, size) = _landed(i, height);
      final centre = Offset.lerp(shell, to, p)! + Offset(0, -sin(p * pi) * 90);
      _item(canvas, items[i], centre, size * (0.5 + 0.5 * p));
    }
  }

  // The card

  /// Where the card sits on the console screen: below the X, above the button.
  Rect cardRect(double height) {
    final room = height - 52 - RecapDimens.cardActions;
    final width = room * card.width / card.height;
    return Rect.fromLTWH(
        (RecapDimens.designWidth - width) / 2, 52, width, room);
  }

  /// The three shown large: trophy, crown and gloves, or what there is.
  List<RecapItem> get _top {
    final top = [
      for (final item in const [
        RecapItem.trophy,
        RecapItem.crown,
        RecapItem.gloves
      ])
        if (items.contains(item)) item,
    ];
    for (final item in items) {
      if (top.length >= 3) break;
      if (!top.contains(item)) top.add(item);
    }
    return top;
  }

  (String, String) _caption(RecapItem item) => switch (item) {
        RecapItem.trophy => (
            RecapStrings.cardNames[item.name]!,
            RecapStrings.streakDaysShort(data.streakDays)
          ),
        RecapItem.crown => (
            RecapStrings.cardNames[item.name]!,
            RecapStrings.stateShort(data.stateRank)
          ),
        RecapItem.gloves => (
            RecapStrings.cardNames[item.name]!,
            RecapStrings.matchesShort(data.matchesWon)
          ),
        _ => (RecapStrings.cardNames[item.name]!, ''),
      };

  /// Every item's place on the card.
  Map<RecapItem, _Spot> get _places {
    final places = <RecapItem, _Spot>{};
    final top = _top;
    // Middle one larger and higher; the crown takes it when there.
    final order = top.length == 3 && top.contains(RecapItem.crown)
        ? [
            ...top.where((i) => i != RecapItem.crown).take(1),
            RecapItem.crown,
            ...top.where((i) => i != RecapItem.crown).skip(1),
          ]
        : top;
    for (var i = 0; i < order.length; i++) {
      final middle = order.length == 3 ? i == 1 : order.length == 1;
      final x = card.width / 2 + (i - (order.length - 1) / 2) * 345;
      places[order[i]] = middle
          ? (Offset(x, 660), 280)
          : (Offset(x, 705), 230);
    }
    final rest = [
      for (final item in items)
        if (!top.contains(item)) item,
    ];
    if (rest.isEmpty) return places;
    final rows = (rest.length / 4).ceil();
    final size = rows == 3 ? 140.0 : (rows == 2 ? 180.0 : 200.0);
    final gap = rows == 3 ? 8.0 : 36.0;
    final tall = rows * size + (rows - 1) * gap;
    var y = 1175 - tall / 2 + size / 2;
    for (var row = 0; row < rows; row++) {
      final inRow = rest.skip(row * 4).take(4).toList();
      final pitch = size + (rows == 3 ? 80 : 40);
      for (var i = 0; i < inRow.length; i++) {
        final x = card.width / 2 + (i - (inRow.length - 1) / 2) * pitch;
        places[inRow[i]] = (Offset(x, y), size);
      }
      y += size + gap;
    }
    return places;
  }

  void _text(Canvas canvas, String value, TextStyle style, Offset at,
      {double max = 1000, double alpha = 1, bool centred = true}) {
    if (alpha <= 0 || value.isEmpty) return;
    final painter = TextPainter(
      text: TextSpan(
          text: value,
          style: style.copyWith(
              color: RecapColors.navy.withValues(alpha: alpha))),
      textDirection: TextDirection.ltr,
    )..layout();
    // Long names scale down, never wrap.
    final fit = min(1.0, max / painter.width);
    canvas.save();
    canvas.translate(at.dx - (centred ? painter.width * fit / 2 : 0), at.dy);
    canvas.scale(fit);
    painter.paint(canvas, Offset.zero);
    canvas.restore();
    painter.dispose();
  }

  void _art(Canvas canvas, String name, Rect to, [double alpha = 1]) =>
      stage.vector(canvas, name, to, alpha);

  void _background(Canvas canvas, double alpha) {
    if (alpha <= 0) return;
    final rect = Offset.zero & card;
    canvas.saveLayer(
        rect, Paint()..color = RecapColors.opaque.withValues(alpha: alpha));
    const theme = RecapColors.openSky;
    canvas.drawRect(
        rect,
        Paint()
          ..shader = ui.Gradient.linear(rect.topLeft, rect.bottomLeft,
              theme.sky, RecapColors.skyStops));
    _art(canvas, 'open_sun', const Rect.fromLTWH(850, 70, 160, 160));
    _art(canvas, 'open_cloud', const Rect.fromLTWH(60, 130, 256, 88));
    _art(canvas, 'open_cloud', const Rect.fromLTWH(-60, 940, 224, 77), 0.7);
    _art(canvas, 'open_cloud', const Rect.fromLTWH(900, 420, 224, 77), 0.8);

    final land = stage.art.vector['open_land']!;
    const feet = 1696.0;
    final unit = land.height / 3;
    final scale = (card.height - feet) / (unit - 20);
    final size = Size(land.width / 3 * scale, unit * scale);
    for (var x = 0.0; x < card.width; x += size.width) {
      stage.image(canvas, land,
          Rect.fromLTWH(x, feet - 20 * scale, size.width, size.height));
    }

    // A cream pixel frame with stepped corners.
    final cream = Paint()
      ..isAntiAlias = false
      ..color = RecapColors.cream;
    const e = 24.0;
    final w = card.width, h = card.height;
    for (final part in [
      Rect.fromLTWH(0, 0, w, e),
      Rect.fromLTWH(0, h - e, w, e),
      Rect.fromLTWH(0, 0, e, h),
      Rect.fromLTWH(w - e, 0, e, h),
      const Rect.fromLTWH(e, e, e, e),
      Rect.fromLTWH(w - 2 * e, e, e, e),
      Rect.fromLTWH(e, h - 2 * e, e, e),
      Rect.fromLTWH(w - 2 * e, h - 2 * e, e, e),
    ]) {
      canvas.drawRect(part, cream);
    }
    canvas.restore();
  }

  /// Draws the card in its own units. With no [t] it is the still image that is
  /// shared; otherwise it is forming, and the items come from [height]'s land.
  void paintCard(Canvas canvas, {double? t, double height = 0}) {
    final still = t == null;
    final now = t ?? 100;
    _background(canvas, recapSpan(now, 0, 0.8));

    double up(double from) => RecapTimings.textEnter
        .transform(recapSpan(now, from, from + 0.5));

    // Title
    final name = up(1.6);
    _text(
        canvas,
        RecapStrings.cardOwner(data.userName),
        RecapTextStyles.title.copyWith(fontSize: 96),
        Offset(card.width / 2, 232 + (1 - name) * 30),
        max: 900,
        alpha: name);
    final red = up(1.75);
    if (red > 0) {
      final fit = min(940 / _title.width,
          200 / (_title.height * RecapDimens.headerBody));
      canvas.save();
      canvas.translate(card.width / 2, 340 + (1 - red) * 40);
      canvas.scale(fit);
      _title.paint(canvas,
          centre: 0,
          top: -_title.height * RecapDimens.headerLead,
          theme: RecapColors.openSky,
          opacity: red);
      canvas.restore();
    }

    // Items
    final places = _places;
    final shown = still ? null : cardRect(height);
    final top = _top;
    for (var i = 0; i < items.length; i++) {
      final item = items[i];
      var (centre, size) = places[item]!;
      if (shown != null) {
        final fit = shown.width / card.width;
        final (at, side) = _landed(i, height);
        final from = (at - shown.topLeft) / fit;
        final p = Curves.easeInOutCubic.transform(
            recapSpan(now, 0.3 + i * 0.04, 1.3 + i * 0.04));
        final float = sin(stage.world.clock * 1.6 + i) * 6 * p;
        centre = Offset.lerp(from, centre, p)! +
            Offset(0, -sin(p * pi) * 120 + float);
        size = side / fit + (size - side / fit) * p;
      }
      _item(canvas, item, centre, size);
    }

    final words = up(2.1);
    for (final item in top) {
      final (centre, _) = places[item]!;
      final (label, stat) = _caption(item);
      _text(
          canvas,
          label,
          RecapTextStyles.title.copyWith(fontSize: 44),
          Offset(centre.dx, 825),
          max: 330,
          alpha: words);
      _text(
          canvas,
          stat,
          RecapTextStyles.bodyLarge.copyWith(fontSize: 30),
          Offset(centre.dx, 878),
          max: 330,
          alpha: words);
    }

    final totals = up(2.3);
    final number = NumberFormat.decimalPattern('en_IN');
    final style = RecapTextStyles.bodyLarge.copyWith(fontSize: 40);
    _text(canvas, RecapStrings.cardSteps(number.format(data.totalSteps)),
        style, const Offset(370, 1404),
        max: 440, alpha: totals);
    _text(canvas, RecapStrings.cardDays(data.activeDays), style,
        const Offset(760, 1404),
        max: 300, alpha: totals);
    _text(canvas, RecapStrings.brand, style, const Offset(820, 1590),
        alpha: totals);

    // Torty: the one on the land walks over to become the card's.
    var feet = const Offset(166, 1696);
    var tall = 240.0;
    var pose = RecapPose.cheer;
    if (shown != null) {
      final fit = shown.width / card.width;
      final from = (Offset(RecapDimens.tortyLeft + 48,
                  RecapStage.feet(height) + 3) -
              shown.topLeft) /
          fit;
      final p = Curves.easeInOutCubic.transform(recapSpan(now, 0.3, 1.3));
      feet = Offset.lerp(from, feet, p)!;
      tall = RecapDimens.torty.height / fit +
          (tall - RecapDimens.torty.height / fit) * p;
      if (p < 0.5) pose = RecapPose.happy;
    }
    stage.image(
        canvas,
        stage.art.torty[pose.index],
        Rect.fromLTWH(
            feet.dx - tall * 0.4, feet.dy - tall, tall * 0.8, tall));
  }

  /// The button and link under the card. They are not part of the image.
  void paintActions(Canvas canvas, double t, double height) {
    final alpha = recapSpan(t, 2.7, 3.1);
    if (alpha <= 0) return;
    const theme = RecapColors.openSky;
    final rect = shareButton(height);

    void part(String name, Rect to, Color colour) {
      final image = stage.art.vector[name]!;
      canvas.drawImageRect(
          image,
          Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
          to,
          Paint()
            ..filterQuality = FilterQuality.none
            ..color = RecapColors.opaque.withValues(alpha: alpha)
            ..colorFilter = ColorFilter.mode(colour, BlendMode.srcIn));
    }

    part('button_lip',
        Rect.fromLTWH(rect.left, rect.top + 44, rect.width, 12), theme.lip);
    part('button_ink', Rect.fromLTWH(rect.left, rect.top, rect.width, 52),
        theme.ink);

    void label(String value, TextStyle style, Offset centre) {
      final painter = TextPainter(
        text: TextSpan(text: value, style: style),
        textDirection: TextDirection.ltr,
      )..layout();
      painter.paint(
          canvas, centre - Offset(painter.width / 2, painter.height / 2));
      painter.dispose();
    }

    label(
        RecapStrings.share,
        RecapTextStyles.button.copyWith(
            fontSize: 32, color: theme.label.withValues(alpha: alpha)),
        Offset(rect.center.dx, rect.top + 25));
    label(
        RecapStrings.watchAgain,
        RecapTextStyles.bodySmall.copyWith(
            color: RecapColors.navy.withValues(alpha: alpha),
            decoration: TextDecoration.underline),
        watchLink(height).center);
  }

  static Rect shareButton(double height) => Rect.fromLTWH(
      (RecapDimens.designWidth - 240) / 2, height - 108, 240, 56);

  static Rect watchLink(double height) => Rect.fromLTWH(
      (RecapDimens.designWidth - 180) / 2, height - 44, 180, 36);

  /// The card as a PNG, still.
  Future<ui.Image> export() {
    final recorder = ui.PictureRecorder();
    paintCard(Canvas(recorder));
    final picture = recorder.endRecording();
    return picture
        .toImage(card.width.toInt(), card.height.toInt())
        .whenComplete(picture.dispose);
  }

  void dispose() => _title.dispose();
}
