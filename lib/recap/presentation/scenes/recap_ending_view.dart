import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/constants/recap_console_dimens.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/constants/recap_highlights.dart';
import 'package:koshiqa/recap/constants/recap_strings.dart';
import 'package:koshiqa/recap/constants/recap_timings.dart';
import 'package:koshiqa/recap/constants/recap_type.dart';
import 'package:koshiqa/recap/domain/entities/recap_data_entity.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/art/recap_console_art.dart';
import 'package:koshiqa/recap/presentation/art/recap_stage.dart';
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_inventory.dart';

/// The share card: one template filled from [RecapHighlight.of]. It is laid
/// out in its Figma units, and the console screen and the shared image both
/// draw it from here.
class RecapEndingView {
  RecapEndingView(this.stage, this.data)
      : highlights = RecapHighlight.of(data);

  final RecapStage stage;
  final RecapDataEntity data;
  final List<RecapHighlight> highlights;

  /// The person's photo, if the app has one.
  ui.Image? photo;

  int _index = 0, _from = 0, _way = 1;
  double _changed = -10;

  RecapHighlight get _now => highlights[_index];

  String get label => [
        RecapStrings.pickHighlight,
        _now.label,
        _now.headline,
        _now.line,
      ].join(' ');

  // Choosing. A new pick simply takes over; nothing waits its turn.

  /// One along, [way] being 1 for the next and -1 for the one before.
  void step(int way) =>
      _show((_index + way) % highlights.length, way.sign);

  void _show(int index, int way) {
    if (index == _index) return;
    _from = _index;
    _index = index;
    _way = way;
    _changed = stage.world.clock;
  }

  double get _change => recapSpan(stage.world.clock - _changed, 0, 0.45);

  // Times.

  static const double _dropFrom = RecapTimings.cardFrom + 0.8;
  static const double _dropGap = 0.06, _dropFor = 0.25;

  /// Every item, in the order they were unlocked.
  late final List<RecapItem> _row = recapCollection(data);

  int get _tiles => _row.length;

  double get actionsAt => _dropFrom + _tiles * _dropGap + _dropFor;

  /// Whether an item lands between [from] and [to].
  bool pressed(double from, double to) {
    for (var i = 0; i < _tiles; i++) {
      final at = _dropFrom + i * _dropGap + _dropFor;
      if (from < at && to >= at) return true;
    }
    return false;
  }

  // Screen layout.

  static const Size _card = Size(322, 652);

  /// The card with its offset shadow.
  static const Size _outer = Size(328, 660);
  static const double _head = 46, _foot = 100;

  /// Where the card stands on the console screen, scaled evenly to fit.
  static (Offset, double) _place(double height) {
    final scale = min(
        1.0,
        min((RecapDimens.designWidth - 24) / _outer.width,
            (height - _head - _foot) / _outer.height));
    final room = height - _head - _foot - _outer.height * scale;
    return (
      Offset((RecapDimens.designWidth - _outer.width * scale) / 2,
          _head + room / 2),
      scale
    );
  }

  static Rect shareButton(double height) {
    final (at, scale) = _place(height);
    return Rect.fromLTWH((RecapDimens.designWidth - 200) / 2,
        at.dy + _outer.height * scale + 12, 200, 46);
  }

  static Rect watchLink(double height) => Rect.fromLTWH(
      (RecapDimens.designWidth - 160) / 2,
      shareButton(height).bottom + 8,
      160,
      26);

  /// The inventory, between the stat boxes and the foot: one row, or two of
  /// smaller slots.
  late final List<Rect> _slots = _tiles > 7
      ? recapItemSlots(_tiles,
          centre: 161, top: 499, side: 30, across: 4, down: 4)
      : recapItemSlots(_tiles, centre: 161, top: 508, side: 38, across: 4);

  /// A tap on the screen at [at]; an item jumps to its highlight.
  void tap(Offset at, double height) {
    final (origin, scale) = _place(height);
    final local = (at - origin) / scale;
    for (var i = 0; i < _tiles; i++) {
      if (!_slots[i].inflate(2).contains(local)) continue;
      var to = highlights
          .indexWhere((h) => h.item == _row[i] && h.count != null);
      if (to < 0) to = highlights.indexWhere((h) => h.item == _row[i]);
      if (to >= 0) _show(to, to > _index ? 1 : -1);
      return;
    }
  }

  // Drawing.

  static const Color _ink = Color(0xFF1E1A22);
  static const Color _paper = Color(0xFFF9ECD9);
  static const Color _shade = Color(0xFFE6B796);
  static const Color _soft = Color(0xFF7A5B4C);
  static const Color _body = Color(0xFF4A3A36);
  static const Color _footer = Color(0xFFFFD84D);

  static Color _darker(Color colour) =>
      Color.lerp(colour, const Color(0xFF000000), 0.24)!;

  Color get _colour => Color.lerp(highlights[_from].colour, _now.colour,
      Curves.easeInOut.transform(_change))!;

  /// A box with a step cut from each corner.
  static Path _stepped(Rect r, double step) => Path()
    ..addRect(Rect.fromLTRB(r.left + step, r.top, r.right - step, r.bottom))
    ..addRect(Rect.fromLTRB(r.left, r.top + step, r.right, r.bottom - step));

  void _box(Canvas canvas, Rect r,
      {double step = 4,
      double border = 3,
      Color fill = _paper,
      Color? shadow = _shade,
      Offset offset = const Offset(4, 5)}) {
    final paint = Paint()..isAntiAlias = false;
    if (shadow != null) {
      canvas.drawPath(
          _stepped(r.shift(offset), step), paint..color = shadow);
    }
    canvas.drawPath(_stepped(r, step), paint..color = _ink);
    canvas.drawPath(
        _stepped(r.deflate(border), step - 2), paint..color = fill);
  }

  static TextStyle _serif(double size) => RecapFonts.sora(size)
      .copyWith(
          fontWeight: FontWeight.w500,
          fontVariations: const [FontVariation('wght', 500)],
          letterSpacing: -size * 0.035,
          height: 1);

  static TextStyle _sans(double size, [int weight = 400]) => RecapFonts.work(size)
      .copyWith(
          fontWeight: FontWeight.values[weight ~/ 100 - 1],
          fontVariations: [FontVariation('wght', weight.toDouble())],
          letterSpacing: 0,
          height: 1.3);

  /// One line at [at], shrunk if it must be. [align] is -1, 0 or 1.
  void _text(Canvas canvas, String value, TextStyle style, Color colour,
      Offset at,
      {double max = 284, int align = -1, double alpha = 1}) {
    if (alpha <= 0) return;
    final painter = TextPainter(
        text: TextSpan(
            text: value,
            style: style.copyWith(color: colour.withValues(alpha: alpha))),
        maxLines: 1,
        textDirection: TextDirection.ltr)
      ..layout();
    final fit = min(1.0, max / painter.width);
    final wide = painter.width * fit;
    canvas.save();
    canvas.translate(
        at.dx - wide * (align + 1) / 2, at.dy + painter.height * (1 - fit) / 2);
    canvas.scale(fit);
    painter.paint(canvas, Offset.zero);
    canvas.restore();
    painter.dispose();
  }

  void _image(Canvas canvas, ui.Image image, Rect to, [double alpha = 1]) {
    canvas.drawImageRect(
        image,
        Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        to,
        Paint()
          ..filterQuality = FilterQuality.none
          ..isAntiAlias = false
          ..color = RecapColors.opaque.withValues(alpha: alpha.clamp(0, 1)));
  }

  void _item(Canvas canvas, RecapItem item, Offset centre, double side,
          [double alpha = 1]) =>
      _image(canvas, stage.art.items[item]!,
          Rect.fromCenter(center: centre, width: side, height: side), alpha);

  static const Rect _window = Rect.fromLTWH(20, 20, 282, 218);

  /// The backdrop, Torty and what he holds.
  void _picture(Canvas canvas, RecapHighlight h) {
    canvas.drawRect(
        _window,
        Paint()
          ..shader = ui.Gradient.linear(_window.topCenter,
              _window.bottomCenter, h.scene.theme.sky, RecapColors.skyStops));
    // The story's own land, its path 196 down the window.
    const scale = 286.4 / RecapDimens.designWidth;
    const height = 700.0;
    const view = Rect.fromLTWH(0, 0, RecapDimens.designWidth, height);
    canvas.save();
    canvas.translate(18, _window.top + 196 - RecapStage.feet(height) * scale);
    canvas.scale(scale);
    // Every land keeps its own colours but the snow, tinted by its sky.
    final own = !identical(h.scene.theme, RecapColors.winter);
    stage.depth.back(canvas, view, height, 0, h.scene.land, h.scene.theme,
        own: own ? 1 : 0);
    stage.depth.floor(canvas, view, height, 0, h.scene.land);
    canvas.restore();
    if (h.scene.moon) {
      stage.vector(
          canvas, 'night_moon', const Rect.fromLTWH(234, 34, 42, 42));
    }
    _image(canvas, stage.art.torty[h.pose.index],
        const Rect.fromLTWH(116, 118, 80, 100));
    if (h.holds) _item(canvas, h.item, const Offset(156, 84), 60);
  }

  void _avatar(Canvas canvas) {
    _box(canvas, const Rect.fromLTWH(18, 372, 40, 40));
    const inner = Rect.fromLTWH(22, 376, 32, 32);
    canvas.save();
    canvas.clipRect(inner);
    if (photo case final picture?) {
      final side = min(picture.width, picture.height).toDouble();
      canvas.drawImageRect(
          picture,
          Rect.fromCenter(
              center: Offset(picture.width / 2, picture.height / 2),
              width: side,
              height: side),
          inner,
          Paint()..filterQuality = FilterQuality.medium);
    } else {
      canvas.drawRect(
          inner,
          Paint()
            ..shader = ui.Gradient.linear(inner.topCenter, inner.bottomCenter,
                const [Color(0xFFF2B48C), Color(0xFFD98F68)]));
      final paint = Paint()..color = const Color(0xFF8A4B3A);
      canvas.drawCircle(const Offset(38, 388), 6.5, paint);
      canvas.drawOval(const Rect.fromLTWH(27, 396, 22, 24), paint);
    }
    canvas.restore();
  }

  void _stat(Canvas canvas, double x, (String, String)? stat) {
    if (stat == null) return;
    _box(canvas, Rect.fromLTWH(x, 428, 142, 62));
    _text(canvas, stat.$1, _serif(24).copyWith(height: 1.1), _ink,
        Offset(x + 13, 439),
        max: 118);
    _text(canvas, stat.$2, _sans(12), _soft, Offset(x + 13, 466), max: 118);
  }

  void _collected(Canvas canvas, double now) {
    final paint = Paint()..isAntiAlias = false;
    for (var i = 0; i < _tiles; i++) {
      final p = recapSpan(now, _dropFrom + i * _dropGap,
          _dropFrom + i * _dropGap + _dropFor);
      if (p <= 0) continue;
      canvas.save();
      canvas.translate(0, -18 * (1 - Curves.easeOutCubic.transform(p)));
      final slot = _slots[i];
      recapSlot(canvas, stage.art.items[_row[i]]!, slot, RecapSlot.active,
          alpha: p);
      final count = highlights
          .where((h) => h.item == _row[i] && h.count != null)
          .firstOrNull
          ?.count;
      if (count != null) {
        // Its number, on a dark tag at the corner.
        final style = _sans(9.5, 600).copyWith(height: 12 / 9.5);
        final measure = TextPainter(
            text: TextSpan(text: count, style: style),
            textDirection: TextDirection.ltr)
          ..layout();
        final wide = min(measure.width, 30.0) + 6;
        measure.dispose();
        canvas.drawRect(
            Rect.fromLTWH(slot.right - wide, slot.bottom - 12, wide, 12),
            paint..color = _ink.withValues(alpha: p));
        _text(canvas, count, style, RecapColors.opaque,
            Offset(slot.right - 3, slot.bottom - 12),
            align: 1, max: 30, alpha: p);
      }
      canvas.restore();
    }
  }

  /// The card in its own units, [now] seconds into the screen.
  void _paintCard(Canvas canvas, double now) {
    final h = _now;
    final old = highlights[_from];
    final p = _change;
    final paint = Paint()..isAntiAlias = false;
    canvas.drawPath(_stepped(const Rect.fromLTWH(6, 8, 322, 652), 6),
        paint..color = _darker(_colour));
    _box(canvas, Offset.zero & _card, step: 6, border: 4, shadow: null);
    final dot = Paint()..color = const Color(0x14A0704C);
    for (var y = 12.0; y < 640; y += 8) {
      for (var x = 12.0 + (y % 16 == 4 ? 4 : 0); x < 310; x += 8) {
        canvas.drawRect(Rect.fromLTWH(x, y, 1.5, 1.5), dot);
      }
    }

    // The picture, sliding the way that was pressed.
    _box(canvas, const Rect.fromLTWH(16, 16, 290, 226));
    canvas.save();
    canvas.clipRect(_window);
    final slide = Curves.easeInOutCubic.transform(p);
    if (slide < 1) {
      canvas.save();
      canvas.translate(-_way * slide * _window.width, 0);
      _picture(canvas, old);
      canvas.restore();
      canvas.translate(_way * (1 - slide) * _window.width, 0);
    }
    _picture(canvas, h);
    canvas.restore();

    // The words rise in.
    final up = Curves.easeOutCubic.transform(recapSpan(p, 0, 0.7));
    canvas.save();
    canvas.translate(0, 10 * (1 - up));
    _text(canvas, h.label, _sans(13, 500), _soft, const Offset(18, 251),
        alpha: up);
    _text(canvas, h.headline, _serif(46), _ink, const Offset(17, 278),
        max: 230, alpha: up);
    _text(canvas, h.line, _sans(14), _body, const Offset(18, 332),
        alpha: up);
    canvas.restore();

    // The item's square, flipping once.
    final flip = p < 1 ? cos(p * pi).abs() : 1.0;
    canvas.save();
    canvas.translate(281, 0);
    canvas.scale(max(0.04, flip), 1);
    canvas.translate(-281, 0);
    _box(canvas, const Rect.fromLTWH(256, 262, 50, 50),
        fill: RecapColors.opaque);
    _item(canvas, (p < 0.5 ? old : h).item, const Offset(281, 287), 38);
    canvas.restore();

    _avatar(canvas);
    _text(canvas, data.userName, _sans(15, 600), _ink, const Offset(68, 373),
        max: 236);
    final about = [
      if (data.medals > 0) RecapStrings.clubName,
      if (data.stateRank > 0 && data.homeState.isNotEmpty)
        '#${data.stateRank} in ${data.homeState}',
    ].join(', ');
    _text(canvas, about, _sans(12), _soft, const Offset(68, 393), max: 236);

    final number = NumberFormat.decimalPattern('en_IN');
    _stat(canvas, 16, (number.format(data.totalSteps), RecapStrings.steps));
    _stat(canvas, 164, (p < 0.5 ? old : h).second);

    _collected(canvas, now);

    _box(canvas, const Rect.fromLTWH(16, 566, 290, 56), fill: _footer);
    _text(canvas, RecapStrings.koshiqa, _sans(18, 600), _ink,
        const Offset(34, 582));
    _text(canvas, RecapStrings.recapYear, _serif(20), _ink,
        const Offset(290, 584),
        align: 1);
  }

  /// The background colour and its dots.
  void _ground(Canvas canvas, Rect area, double alpha) {
    canvas.drawRect(area, Paint()..color = _colour.withValues(alpha: alpha));
    final dot = Paint()
      ..color = RecapColors.opaque.withValues(alpha: 0.28 * alpha);
    var odd = false;
    for (var y = area.top + 6; y < area.bottom; y += 9) {
      for (var x = area.left + (odd ? 10 : 4); x < area.right; x += 12) {
        canvas.drawRect(Rect.fromLTWH(x, y, 2, 2), dot);
      }
      odd = !odd;
    }
  }

  /// The console screen, [t] seconds in: the card and, round it, the controls
  /// that never appear in the shared image.
  void paint(Canvas canvas, double t, double height) {
    final rise = Curves.easeOutCubic.transform(recapSpan(
        t, RecapTimings.cardFrom, RecapTimings.cardFrom + 0.6));
    if (rise <= 0) return;
    _ground(canvas, RecapDimens.screen(height), rise);
    final (at, scale) = _place(height);
    canvas.save();
    canvas.translate(at.dx, at.dy + (1 - rise) * height);
    canvas.scale(scale);
    _paintCard(canvas, t);
    canvas.restore();

    const middle = RecapDimens.designWidth / 2;
    _text(canvas, RecapStrings.pickHighlight, _sans(15, 600), _ink,
        Offset(middle, at.dy - 36),
        align: 0, alpha: rise);
    final count = highlights.length;
    final gap = min(12.0, 280 / count);
    for (var i = 0; i < count; i++) {
      canvas.drawCircle(
          Offset(middle + (i - (count - 1) / 2) * gap, at.dy - 9),
          i == _index ? 3.5 : 2.5,
          Paint()
            ..color =
                _ink.withValues(alpha: rise * (i == _index ? 1 : 0.35)));
    }

    final alpha = recapSpan(t, actionsAt - 0.2, actionsAt);
    if (alpha <= 0) return;
    final button = shareButton(height);
    canvas.drawPath(_stepped(button.shift(const Offset(0, 5)), 4),
        Paint()..color = _darker(_colour).withValues(alpha: alpha));
    canvas.drawPath(_stepped(button, 4),
        Paint()..color = _ink.withValues(alpha: alpha));
    _text(canvas, RecapStrings.share, _sans(18, 600), RecapColors.opaque,
        button.center - const Offset(0, 12),
        align: 0, alpha: alpha);
    _text(
        canvas,
        RecapStrings.watchAgain,
        _sans(13, 500).copyWith(decoration: TextDecoration.underline),
        _ink,
        watchLink(height).center - const Offset(0, 9),
        align: 0,
        alpha: alpha);
  }

  /// The 1080 by 1920 image that is shared: the finished card inside the
  /// console, the card's colour filling the sides.
  Future<ui.Image> export() async {
    final console = await RecapConsoleArt.load();
    const size = RecapDimens.shareImage;
    // Finished and still, whatever is moving on screen.
    final changed = _changed, from = _from;
    _changed = -10;
    _from = _index;

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawRect(Offset.zero & size, Paint()..color = _now.colour);
    final scale = size.height / RecapConsoleDimens.height;
    canvas.translate((size.width - RecapConsoleDimens.width * scale) / 2, 0);
    canvas.scale(scale);
    const opening = RecapConsoleDimens.opening;
    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(opening,
        const Radius.circular(RecapConsoleDimens.openingRadius)));
    _ground(canvas, opening, 1);
    canvas.translate(opening.left + 18, opening.top + 37);
    _paintCard(canvas, RecapTimings.forever);
    canvas.restore();
    _image(
        canvas,
        console.body,
        const Rect.fromLTWH(
            0, 0, RecapConsoleDimens.width, RecapConsoleDimens.height));
    _image(canvas, console.dpad, RecapConsoleDimens.dpad);
    _image(canvas, console.buttonO, RecapConsoleDimens.buttonO);

    _changed = changed;
    _from = from;
    final picture = recorder.endRecording();
    return picture
        .toImage(size.width.toInt(), size.height.toInt())
        .whenComplete(picture.dispose);
  }

  void dispose() {}
}
