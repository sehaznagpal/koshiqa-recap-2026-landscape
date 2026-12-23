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

/// One square of the album: an item (null is Torty's) on a plain sky.
class _Tile {
  const _Tile(this.item, this.sky, [this.side = 1, this.cx = 0.5, this.cy = 0.5]);
  final RecapItem? item;
  final RecapTheme? sky;

  /// The share of the image its art fills and where the art's middle is, so
  /// every sticker looks the same size.
  final double side, cx, cy;
}

/// The share card, a page of a sticker album. It is laid out on a 920 by 1480
/// page, the same one that is exported.
class RecapEndingView {
  RecapEndingView(this.stage, this.data, {required this.fromIndex})
      : _title = RecapOdometer(RecapStrings.titleLine,
            RecapTextStyles.title.copyWith(fontSize: 130),
            maxWidth: _inner);

  final RecapStage stage;
  final RecapDataEntity data;
  final RecapOdometer _title;

  /// Opened on the ending alone, so the shell holds only what the card shows.
  bool fromIndex;

  static const Size card = RecapDimens.card;
  static const double _inner = 824;
  static const Size _tileSize = Size(264, 290);
  static const double _tileGap = 20;
  static const double _art = 180;

  static final List<_Tile> _tiles = [
    const _Tile(RecapItem.trophy, RecapColors.openSky, 0.926, 0.499, 0.499),
    const _Tile(RecapItem.crown, RecapColors.midnight, 0.963, 0.499, 0.49),
    const _Tile(RecapItem.gloves, RecapColors.spring, 0.963, 0.499, 0.481),
    const _Tile(RecapItem.flame, RecapColors.winter, 0.944, 0.499, 0.49),
    const _Tile(null, null),
    const _Tile(RecapItem.boomerang, RecapColors.lilac, 0.944, 0.509, 0.509),
    const _Tile(RecapItem.clock, RecapColors.monsoon, 0.963, 0.499, 0.499),
    _Tile(RecapItem.bolt, RecapColors.golden.first, 0.944, 0.509, 0.49),
    const _Tile(RecapItem.seed, RecapColors.autumn, 0.944, 0.499, 0.509),
  ];

  /// The stickers, in the order they fly in.
  static final List<int> _stickers = [
    for (var i = 0; i < _tiles.length; i++)
      if (_tiles[i].item != null) i,
  ];

  static int get stickerCount => _stickers.length;

  Rect _tile(int i) {
    final wide = _tileSize.width * 3 + _tileGap * 2;
    return Offset((card.width - wide) / 2 + (i % 3) * (_tileSize.width + _tileGap),
            270 + (i ~/ 3) * (_tileSize.height + _tileGap)) &
        _tileSize;
  }

  // Times

  double _leaves(int order) =>
      RecapTimings.stickersFrom + order * RecapTimings.stickerStagger;
  double _lands(int order) => _leaves(order) + RecapTimings.stickerFlight;
  double get _full => _lands(stickerCount - 1);
  double get _tortyAt => _full + 0.4;
  double get _wordsAt => _tortyAt + 0.5;
  double get _shineAt => _wordsAt + 0.5;
  double get actionsAt => _shineAt + 0.6;

  /// Whether a sticker is pressed on between [from] and [to].
  bool pressed(double from, double to) {
    for (var order = 0; order < stickerCount; order++) {
      final at = _lands(order);
      if (from < at && to >= at) return true;
    }
    return false;
  }

  /// What the shell still holds, out of [start].
  int inShell(double t, int start) {
    var gone = 0;
    for (var order = 0; order < stickerCount; order++) {
      if (t >= _leaves(order)) gone++;
    }
    return (start * (stickerCount - gone) / stickerCount).round();
  }

  /// The top bar, gone once the page is full.
  double barAlpha(double t) => 1 - recapSpan(t, _full + 0.2, _full + 0.6);

  // Screen layout

  /// Where the card sits on the console screen: below the X, above the button.
  Rect cardRect(double height) {
    final room = height - 52 - RecapDimens.cardActions;
    final width = room * card.width / card.height;
    return Rect.fromLTWH(
        (RecapDimens.designWidth - width) / 2, 52, width, room);
  }

  static Rect shareButton(double height) => Rect.fromLTWH(
      (RecapDimens.designWidth - 240) / 2,
      height - RecapDimens.cardActions + 14,
      240,
      56);

  static Rect watchLink(double height) => Rect.fromLTWH(
      (RecapDimens.designWidth - 180) / 2,
      shareButton(height).bottom + 14,
      180,
      24);

  // Drawing

  void _image(Canvas canvas, ui.Image image, Rect to, [double alpha = 1]) {
    canvas.drawImageRect(
        image,
        Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        to,
        Paint()
          ..filterQuality = FilterQuality.medium
          ..color = RecapColors.opaque.withValues(alpha: alpha));
  }

  /// A sticker's picture, its art [size] across and centred on [centre].
  void _sticker(Canvas canvas, _Tile tile, Offset centre, double size) {
    final side = size / tile.side;
    _image(
        canvas,
        stage.art.items[tile.item]!,
        Rect.fromLTWH(centre.dx - side * tile.cx, centre.dy - side * tile.cy,
            side, side));
  }

  Offset _artCentre(int i) => _tile(i).topCenter + const Offset(0, 130);

  /// A box with two pixel steps cut from each corner.
  Path _stepped(Rect r, double s) => Path()
    ..addPolygon([
      Offset(r.left + 2 * s, r.top),
      Offset(r.right - 2 * s, r.top),
      Offset(r.right - 2 * s, r.top + s),
      Offset(r.right - s, r.top + s),
      Offset(r.right - s, r.top + 2 * s),
      Offset(r.right, r.top + 2 * s),
      Offset(r.right, r.bottom - 2 * s),
      Offset(r.right - s, r.bottom - 2 * s),
      Offset(r.right - s, r.bottom - s),
      Offset(r.right - 2 * s, r.bottom - s),
      Offset(r.right - 2 * s, r.bottom),
      Offset(r.left + 2 * s, r.bottom),
      Offset(r.left + 2 * s, r.bottom - s),
      Offset(r.left + s, r.bottom - s),
      Offset(r.left + s, r.bottom - 2 * s),
      Offset(r.left, r.bottom - 2 * s),
      Offset(r.left, r.top + 2 * s),
      Offset(r.left + s, r.top + 2 * s),
      Offset(r.left + s, r.top + s),
      Offset(r.left + 2 * s, r.top + s),
    ], true);

  void _text(Canvas canvas, String value, TextStyle style, Offset centre,
      {double max = _inner, double alpha = 1, Color? colour}) {
    if (alpha <= 0) return;
    final painter = TextPainter(
      text: TextSpan(
          text: value,
          style: style.copyWith(
              color: (colour ?? RecapColors.navy).withValues(alpha: alpha))),
      textDirection: TextDirection.ltr,
    )..layout();
    // Long names scale down, never wrap.
    final fit = min(1.0, max / painter.width);
    canvas.save();
    canvas.translate(centre.dx, centre.dy);
    canvas.scale(fit);
    painter.paint(canvas, Offset(-painter.width / 2, -painter.height / 2));
    canvas.restore();
    painter.dispose();
  }

  /// Draws the page in its own units. With no [t] it is finished and still.
  void paintCard(Canvas canvas, {double? t}) {
    final now = t ?? RecapTimings.forever;
    final page = _stepped(Offset.zero & card, 10);
    canvas.drawPath(
        page.shift(const Offset(0, 14)),
        Paint()
          ..color = RecapColors.dim.withValues(alpha: 0.22)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18));
    canvas.drawPath(page, Paint()..color = RecapColors.ink);
    final paper = _stepped((Offset.zero & card).deflate(6), 10);
    canvas.drawPath(paper, Paint()..color = RecapColors.paper);

    // Title
    _text(
        canvas,
        RecapStrings.cardOwner(data.userName),
        RecapTextStyles.title.copyWith(fontSize: 72),
        const Offset(460, 90));
    canvas.save();
    canvas.translate(card.width / 2, 138);
    _title.paint(canvas,
        centre: 0,
        top: -_title.height * RecapDimens.headerLead,
        theme: RecapColors.openSky);
    canvas.restore();

    // Tiles
    for (var i = 0; i < _tiles.length; i++) {
      final tile = _tiles[i];
      final rect = _tile(i);
      final sky = tile.sky;
      final fill = Paint()..color = RecapColors.paperShade;
      if (sky != null) {
        fill.shader = ui.Gradient.linear(
            rect.topCenter, rect.bottomCenter, sky.sky, RecapColors.skyStops);
      }
      canvas.drawPath(_stepped(rect, 6), fill);
    }

    // Stickers, pressed flat as they land.
    for (var order = 0; order < stickerCount; order++) {
      final i = _stickers[order];
      final tile = _tiles[i];
      final at = _lands(order);
      if (now < at) continue;
      final press = 1.12 -
          0.12 *
              Curves.easeOutCubic.transform(
                  recapSpan(now, at, at + RecapTimings.stickerPress));
      _sticker(canvas, tile, _artCentre(i), _art * press);
      _text(
          canvas,
          RecapStrings.cardNames[tile.item!.name]!,
          RecapTextStyles.title.copyWith(fontSize: 40),
          Offset(_tile(i).center.dx, _tile(i).bottom - 38),
          max: _tileSize.width - 16,
          alpha: recapSpan(now, at, at + 0.3),
          colour: (tile.sky?.isNight ?? false)
              ? RecapColors.opaque
              : RecapColors.navy);
    }

    // Torty, last, in the middle.
    final pop = recapSpan(now, _tortyAt, _tortyAt + 0.35);
    if (pop > 0) {
      final middle = _tile(4);
      final up = Curves.easeOutCubic.transform(pop);
      final tall = 240.0 * (0.6 + 0.4 * up);
      final feet = middle.bottom - 24 + (1 - up) * 40;
      canvas.save();
      canvas.clipPath(_stepped(middle, 6));
      _image(
          canvas,
          stage.art.torty[RecapPose.cheer.index],
          Rect.fromLTWH(middle.center.dx - tall * 0.4, feet - tall,
              tall * 0.8, tall),
          pop);
      canvas.restore();
    }

    final words = recapSpan(now, _wordsAt, _wordsAt + 0.4);
    _text(
        canvas,
        RecapStrings.cardTotals(
            NumberFormat.decimalPattern('en_IN').format(data.totalSteps),
            data.activeDays),
        RecapTextStyles.bodyLarge.copyWith(fontSize: 40),
        const Offset(460, 1255),
        alpha: words);
    if (words > 0) {
      canvas.save();
      canvas.clipPath(paper);
      canvas.drawRect(Rect.fromLTWH(0, card.height - 150, card.width, 150),
          Paint()..color = RecapColors.ink.withValues(alpha: words));
      canvas.restore();
      _text(
          canvas,
          RecapStrings.brandBand,
          RecapTextStyles.title.copyWith(fontSize: 88, letterSpacing: 14),
          Offset(467, card.height - 75),
          alpha: words,
          colour: RecapColors.paper);
    }

    // One soft shine across the page.
    final shine = recapSpan(now, _shineAt, _shineAt + 0.8);
    if (t != null && shine > 0 && shine < 1) {
      final x = -500 + shine * (card.width + 1000);
      canvas.save();
      canvas.clipPath(paper);
      canvas.drawRect(
          Offset.zero & card,
          Paint()
            ..shader = ui.Gradient.linear(
                Offset(x - 160, 0), Offset(x + 160, 120), [
              RecapColors.opaque.withValues(alpha: 0),
              RecapColors.opaque.withValues(alpha: 0.45),
              RecapColors.opaque.withValues(alpha: 0),
            ], const [0, 0.5, 1]));
      canvas.restore();
    }
  }

  /// The card sliding up, with the stickers on their way to it.
  void paintForming(
      Canvas canvas, double t, double height, Offset shell) {
    final rise = Curves.easeOutCubic.transform(recapSpan(
        t, RecapTimings.cardFrom, RecapTimings.cardFrom + 0.6));
    if (rise <= 0) return;
    final rect = cardRect(height).translate(0, (1 - rise) * height);
    final fit = rect.width / card.width;
    canvas.save();
    canvas.translate(rect.left, rect.top);
    canvas.scale(fit);
    paintCard(canvas, t: t);
    canvas.restore();

    for (var order = 0; order < stickerCount; order++) {
      final p = recapSpan(t, _leaves(order), _lands(order));
      if (p <= 0 || p >= 1) continue;
      final i = _stickers[order];
      final to = rect.topLeft + _artCentre(i) * fit;
      final eased = Curves.easeInOut.transform(p);
      _sticker(
          canvas,
          _tiles[i],
          Offset.lerp(shell, to, eased)! + Offset(0, -sin(p * pi) * 50),
          20 + (_art * 1.12 * fit - 20) * eased);
    }
  }

  /// The button and link under the card. They are not part of the image.
  void paintActions(Canvas canvas, double t, double height) {
    final alpha = recapSpan(t, actionsAt, actionsAt + 0.4);
    if (alpha <= 0) return;
    const theme = RecapColors.openSky;
    final rise = (1 - Curves.easeOutCubic.transform(alpha)) * 20;
    final rect = shareButton(height).translate(0, rise);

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
    _text(canvas, RecapStrings.share,
        RecapTextStyles.button.copyWith(fontSize: 32), rect.center.translate(0, -3),
        alpha: alpha, colour: theme.label);
    _text(
        canvas,
        RecapStrings.watchAgain,
        RecapTextStyles.bodySmall
            .copyWith(fontSize: 16, decoration: TextDecoration.underline),
        watchLink(height).center.translate(0, rise),
        alpha: alpha);
  }

  /// The 1080 by 1920 image that is shared: the card on an open sky.
  Future<ui.Image> export() {
    const size = RecapDimens.shareImage;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawRect(
        Offset.zero & size,
        Paint()
          ..shader = ui.Gradient.linear(Offset.zero, Offset(0, size.height),
              RecapColors.openSky.sky, RecapColors.skyStops));
    final cloud = stage.art.vector['open_cloud']!;
    for (final rect in const [
      Rect.fromLTWH(-60, 90, 320, 110),
      Rect.fromLTWH(760, 40, 280, 96),
      Rect.fromLTWH(820, 1740, 320, 110),
      Rect.fromLTWH(-90, 1710, 280, 96),
    ]) {
      _image(canvas, cloud, rect);
    }
    canvas.translate(
        (size.width - card.width) / 2, (size.height - card.height) / 2);
    paintCard(canvas);
    final picture = recorder.endRecording();
    return picture
        .toImage(size.width.toInt(), size.height.toInt())
        .whenComplete(picture.dispose);
  }

  void dispose() => _title.dispose();
}
