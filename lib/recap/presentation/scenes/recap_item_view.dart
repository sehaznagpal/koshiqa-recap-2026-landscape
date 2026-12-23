import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/constants/recap_strings.dart';
import 'package:koshiqa/recap/constants/recap_text_styles.dart';
import 'package:koshiqa/recap/constants/recap_timings.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/art/recap_stage.dart';
import 'package:koshiqa/recap/presentation/motion/recap_odometer.dart';
import 'package:koshiqa/recap/presentation/motion/recap_text_image.dart';
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_box.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_climb_view.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_script.dart';

/// The new item moment: how the item arrives, the panel that opens behind it
/// and its flight into the shell.
class RecapItemView {
  RecapItemView(this.moment, this.stage, double textScale, {this.climb, this.ahead = 0})
      : _tag = RecapTextImage(RecapStrings.newItem, RecapTextStyles.tag),
        _name = RecapOdometer(moment.name, RecapTextStyles.number,
            maxWidth: _textWidth - 10),
        _stat = RecapWords(moment.stat, RecapTextStyles.bodyLarge,
            maxWidth: _textWidth, textScale: textScale),
        _message = RecapWords(moment.message, RecapTextStyles.bodySmall,
            maxWidth: _textWidth, textScale: textScale);

  final RecapMoment moment;
  final RecapStage stage;

  /// Set on the cloud bars, where he and the item are elsewhere.
  final RecapClimbView? climb;

  /// How far ahead of his usual place he is.
  final double ahead;

  /// His middle and the top of his head.
  (double, double) _torty(double height) =>
      climb?.anchor(height) ??
      (RecapDimens.tortyLeft + 48 + ahead, RecapStage.headTop(height));
  final RecapTextImage _tag;
  final RecapOdometer _name;
  final RecapWords _stat, _message;

  static const double _width =
      RecapDimens.designWidth - RecapDimens.modalSide * 2;
  static const double _textWidth = _width - RecapDimens.modalPadding * 2;
  static const double _centre = RecapDimens.designWidth / 2;

  double get _nameHeight => _name.height * RecapDimens.headerBody;

  /// The panel hugs its content, centred between the top bar and Torty, and
  /// shrinks only if it cannot fit.
  (Rect, double) _panel(double height) {
    final full = RecapDimens.modalPadding * 2 +
        RecapDimens.itemBig +
        RecapDimens.itemGap +
        _nameHeight +
        RecapDimens.statGap +
        _stat.height +
        RecapDimens.messageGap +
        _message.height;
    final head = _torty(height).$2;
    final room = head - RecapDimens.barBottom - 24;
    final fit = min(1.0, room / full);
    final middle = (RecapDimens.barBottom + head) / 2;
    return (
      Rect.fromCenter(
          center: Offset(_centre, middle), width: _width, height: full),
      fit,
    );
  }

  /// Where the item rests in the panel.
  Offset _home(double height) {
    final (rect, fit) = _panel(height);
    final top = rect.top +
        RecapDimens.modalPadding +
        RecapDimens.itemBig / 2;
    return Offset(_centre, rect.center.dy + (top - rect.center.dy) * fit);
  }

  /// How much of it all is left once the screen is being skipped.
  double _stay(double t, double leaveAt) => 1 - recapLeave(t - leaveAt);

  /// How dark the world behind is, 0 to 1.
  double dim(double t, double leaveAt) {
    var dark = recapSpan(t, moment.grab, moment.grab + RecapTimings.dim) -
        recapSpan(t, moment.close, moment.close + RecapTimings.modalClose);
    // The sky darkens once, gently, before the bolt.
    if (moment.arrival == RecapArrival.bolt) {
      final p = recapSpan(t, moment.notice - 1.4, moment.notice + 0.4);
      dark = max(dark, sin(p * pi) * 0.9);
    }
    return dark * _stay(t, leaveAt);
  }

  /// One soft glow where the bolt lands.
  void _glow(Canvas canvas, double t, Offset centre, double stay) {
    final p = recapSpan(t, moment.notice, moment.notice + RecapTimings.boltGlow);
    if (p <= 0 || p >= 1) return;
    const reach = 80.0;
    final colour = moment.color.withValues(alpha: 0.45 * sin(p * pi) * stay);
    canvas.drawCircle(
        centre,
        reach,
        Paint()
          ..shader = ui.Gradient.radial(
              centre, reach, [colour, colour.withValues(alpha: 0)]));
  }

  /// It starts beyond the edge, so its glow is seen before it is.
  double _torchX(double t) =>
      420 - 266 * recapSpan(t, 0, moment.notice);

  void _warmth(Canvas canvas, Offset centre, double stay) {
    const reach = 110.0;
    canvas.drawCircle(
        centre,
        reach,
        Paint()
          ..shader = ui.Gradient.radial(centre, reach, [
            moment.color.withValues(alpha: 0.5 * stay),
            moment.color.withValues(alpha: 0),
          ]));
  }

  /// Three hops away, each landing bigger.
  (Offset, double, double) _flame(double t, double feet) {
    const hops = [1.6, 3.7, 5.8];
    const sizes = [34.0, 43.0, 53.0, RecapDimens.itemFound];
    var from = 228.0, since = t, size = sizes[0], lift = 0.0, x = 0.0;
    var done = 0;
    while (done < hops.length && t >= hops[done] + RecapTimings.flameHop) {
      done++;
    }
    if (done > 0) {
      from = 236;
      since = t - hops[done - 1] - RecapTimings.flameHop;
      size = sizes[done];
    }
    // It waits on the ground, which carries it towards him until he stops.
    final still = max(0.0, t - moment.notice);
    x = from - RecapTimings.walkSpeed * (since - still);
    if (done < hops.length && t >= hops[done]) {
      final p = (t - hops[done]) / RecapTimings.flameHop;
      final start = from -
          RecapTimings.walkSpeed *
              (done == 0
                  ? hops[0]
                  : hops[done] - hops[done - 1] - RecapTimings.flameHop);
      x = start + (236 - start) * p;
      lift = sin(p * pi) * 40;
      size = sizes[done] + (sizes[done + 1] - sizes[done]) * p;
    }
    // A small, quick waver: size only, never brightness.
    final waver = 1 + 0.05 * sin(t * 14);
    final tall = size * waver;
    return (Offset(x, feet - tall / 2 + 2 - lift), tall, 0);
  }

  void paintPanel(Canvas canvas, double t, double height, double leaveAt) {
    final shown = recapEnter(t, moment.open, RecapTimings.modalOpen) *
        (1 -
            Curves.easeInOut.transform(recapSpan(
                t, moment.close, moment.close + RecapTimings.modalClose))) *
        _stay(t, leaveAt);
    if (shown <= 0) return;
    final theme = stage.world.theme;
    final (rect, fit) = _panel(height);
    final item = _home(height);

    canvas.save();
    canvas.translate(item.dx, item.dy);
    canvas.scale(shown);
    canvas.translate(-item.dx, -item.dy);
    canvas.translate(rect.center.dx, rect.center.dy);
    canvas.scale(fit);
    canvas.translate(-rect.center.dx, -rect.center.dy);

    canvas.save();
    canvas.translate(rect.left, rect.top);
    recapBox(canvas, rect.size,
        lip: theme.lip, border: RecapColors.cream, fill: RecapColors.navy);
    canvas.restore();

    final art =
        Offset(_centre, rect.top + RecapDimens.modalPadding +
            RecapDimens.itemBig / 2);
    _rays(canvas, art);

    double beat(int i) =>
        recapEnter(t, moment.beat(i), RecapTimings.beatEnter);
    double rise(int i) => (1 - beat(i)) * 12;

    // The tag on the top border, as on Torty's dialog.
    final tag = Rect.fromLTWH(rect.left + 15, rect.top - 12, _tag.width + 18, 27);
    canvas.drawRect(
        tag, Paint()..color = theme.ink.withValues(alpha: beat(0)));
    _tag.paint(canvas, Offset(tag.left + 9, tag.top), theme.dialog, beat(0));

    var y = art.dy + RecapDimens.itemBig / 2 + RecapDimens.itemGap;
    _name.paint(canvas,
        centre: _centre,
        top: y - _name.height * RecapDimens.headerLead + rise(1),
        theme: RecapTheme(
          sky: theme.sky,
          ink: theme.ink,
          lip: theme.lip,
          label: theme.label,
          dialog: theme.dialog,
          header: RecapColors.opaque,
          headerDepth: moment.depth,
          headerShine: RecapColors.opaque,
        ),
        opacity: beat(1));
    y += _nameHeight + RecapDimens.statGap;
    _stat.paint(canvas, t,
        left: _centre,
        top: y + rise(2),
        at: moment.beat(2),
        color: RecapColors.opaque,
        opacity: beat(2),
        whole: true);
    y += _stat.height + RecapDimens.messageGap;
    _message.paint(canvas, t,
        left: _centre,
        top: y + rise(3),
        at: moment.beat(3),
        color: RecapColors.opaque,
        opacity: beat(3) * 0.9,
        whole: true);
    canvas.restore();
  }

  /// Faint rays turning slowly around the item, gone before the name.
  void _rays(Canvas canvas, Offset centre) {
    const reach = RecapDimens.raysReach;
    final paint = Paint()
      ..shader = ui.Gradient.radial(centre, reach, [
        moment.color.withValues(alpha: 0.1),
        moment.color.withValues(alpha: 0.1),
        moment.color.withValues(alpha: 0),
      ], const [0, 0.6, 1]);
    const count = 12;
    for (var i = 0; i < count; i++) {
      final from = stage.world.clock * 0.25 + i * 2 * pi / count;
      final to = from + pi / count;
      canvas.drawPath(
          Path()
            ..moveTo(centre.dx, centre.dy)
            ..lineTo(
                centre.dx + cos(from) * reach, centre.dy + sin(from) * reach)
            ..lineTo(centre.dx + cos(to) * reach, centre.dy + sin(to) * reach)
            ..close(),
          paint);
    }
  }

  void paintItem(Canvas canvas, double t, double height, Offset shell,
      double leaveAt) {
    final stay = _stay(t, leaveAt);
    if (t >= moment.land || stay <= 0) return;
    final place = _place(t, height);
    if (place == null) return;
    var (centre, size, turn) = place;
    if (moment.arrival == RecapArrival.bolt) _glow(canvas, t, centre, stay);
    if (moment.arrival == RecapArrival.torch && t < moment.open) {
      _warmth(canvas, centre, stay);
    }
    final grow = Curves.easeOutCubic.transform(
        recapSpan(t, moment.open, moment.open + RecapTimings.modalOpen));
    if (grow > 0) {
      final fit = _panel(height).$2;
      final floating = _home(height) +
          Offset(0, sin((t - moment.open) * 2.5) * 4 * grow);
      centre = Offset.lerp(centre, floating, grow)!;
      size += (RecapDimens.itemBig * fit - size) * grow;
      turn *= 1 - grow;
    }
    final fly =
        Curves.easeInCubic.transform(recapSpan(t, moment.fly, moment.land));
    if (fly > 0) {
      centre =
          Offset.lerp(centre, shell, fly)! + Offset(sin(fly * pi) * -60, 0);
      size += (20 - size) * fly;
    }
    canvas.save();
    canvas.translate(centre.dx, centre.dy);
    canvas.rotate(turn);
    final flip = climb?.flip(t) ?? 1;
    canvas.scale(1, flip);
    stage.image(canvas, stage.art.items[moment.item]!,
        Rect.fromCenter(center: Offset.zero, width: size, height: size), stay);
    canvas.restore();
    if (t < moment.grab) _glint(canvas, t, centre, size, stay);
    _sparkles(canvas, t, centre);
  }

  /// A soft flash every second, so it is noticed from far away.
  void _glint(
      Canvas canvas, double t, Offset centre, double size, double stay) {
    final p = (t % RecapTimings.glintEvery) / RecapTimings.glint;
    if (p >= 1) return;
    final shine = sin(p * pi);
    final side = 14 + 12 * shine;
    stage.vector(
        canvas,
        'sparkle',
        Rect.fromCenter(
            center: centre + Offset(size * 0.3, -size * 0.3),
            width: side,
            height: side),
        shine * stay);
  }

  /// One burst from the item on the last beat.
  void _sparkles(Canvas canvas, double t, Offset from) {
    final p = recapSpan(
        t, moment.beat(3), moment.beat(3) + RecapTimings.sparkle);
    if (p <= 0 || p >= 1) return;
    final reach = 60 + 60 * Curves.easeOutCubic.transform(p);
    for (var i = 0; i < 10; i++) {
      final angle = i * pi / 5 + 0.3;
      final size = i.isEven ? 22.0 : 14.0;
      final at = from + Offset(cos(angle), sin(angle)) * reach;
      // Never over the top bar or down among the words.
      if (at.dy < RecapDimens.barBottom || at.dy > from.dy + 60) continue;
      stage.vector(canvas, 'sparkle',
          Rect.fromCenter(center: at, width: size, height: size), 1 - p);
    }
  }

  /// Where the item is (centre, size, turn) until it flies to the panel, or
  /// null while it is out of sight.
  (Offset, double, double)? _place(double t, double height) {
    final feet = RecapStage.feet(height);
    final (torty, head) = _torty(height);
    const found = RecapDimens.itemFound;
    final overhead = Offset(torty, head - 24);
    switch (moment.arrival) {
      case RecapArrival.clock ||
            RecapArrival.bingo ||
            RecapArrival.gloves ||
            RecapArrival.whistle ||
            RecapArrival.backpack:
        final place = climb!.arrive(t, height);
        if (place == null) return null;
        final (centre, size, turn) = place;
        final held = _held(t);
        return (
          Offset.lerp(centre, overhead, held)!,
          size + (found - size) * held,
          turn * (1 - held),
        );
      case RecapArrival.ahead:
        // Lies on the land, nearing as he walks, until he picks it up.
        final near = recapSpan(t, 0, moment.notice);
        final ground =
            Offset(330 - 176 * near + ahead, feet - found / 2 + 2);
        return (Offset.lerp(ground, overhead, _held(t))!, found, 0);
      case RecapArrival.torch:
        final ground = Offset(_torchX(t), feet - found / 2 + 2);
        return (Offset.lerp(ground, overhead, _held(t))!, found, 0);
      case RecapArrival.fall:
        if (t < 0.2) return null;
        final p = recapSpan(t, 0.2, moment.grab);
        return (
          _curve(const Offset(300, 70), Offset(240, head - 170), overhead, p),
          found,
          sin(p * pi * 3) * 0.25,
        );
      case RecapArrival.boomerang:
        // Well above his head, both ways.
        if (t >= moment.notice) {
          final p = Curves.easeInOut
              .transform(recapSpan(t, moment.notice, moment.grab));
          return (
            _curve(Offset(390, head - 90), Offset(190, head - 170), overhead,
                p),
            56,
            (1 - p) * -pi * 6,
          );
        }
        final pass = moment.pass!;
        final p = recapSpan(t, pass, pass + 0.6);
        if (p <= 0 || p >= 1) return null;
        return (
          _curve(Offset(-30, head - 50), Offset(170, head - 90),
              Offset(390, head - 50), p),
          56,
          p * pi * 6,
        );
      case RecapArrival.crown:
        final p = Curves.easeOut.transform(recapSpan(t, 0.2, moment.notice));
        if (p <= 0) return null;
        final rest = Offset(torty, head - 14);
        return (
          Offset.lerp(Offset(torty, 80), rest, p)! +
              Offset(sin(p * pi * 3) * 24 * (1 - p), 0),
          56,
          sin(p * pi * 3) * 0.2 * (1 - p),
        );
      case RecapArrival.bolt:
        final from = moment.notice - RecapTimings.boltDrop;
        if (t < from) return null;
        final p = Curves.easeIn.transform(recapSpan(t, from, moment.notice));
        final ground = Offset(166, feet - found / 2 + 2);
        final high = Offset(ground.dx, 90);
        return (
          Offset.lerp(Offset.lerp(high, ground, p), overhead, _held(t))!,
          found,
          0,
        );
      case RecapArrival.flame:
        final (centre, size, turn) = _flame(t, feet);
        final held = _held(t);
        return (
          Offset.lerp(centre, overhead, held)!,
          size + (found - size) * held,
          turn,
        );
      case RecapArrival.bandage:
        final from = moment.notice + 0.2;
        if (t < from) return null;
        final landed = moment.notice + moment.startle;
        final p = Curves.easeInOut.transform(recapSpan(t, from, landed));
        final hands = Offset(torty + 26, feet - 56);
        final down = Offset.lerp(Offset(hands.dx + 40, 90), hands, p)! +
            Offset(sin(p * pi * 3) * 22 * (1 - p), 0);
        return (
          Offset.lerp(down, overhead, _held(t))!,
          56,
          sin(p * pi * 3) * 0.25 * (1 - p),
        );
    }
  }

  /// 0 where it lies, 1 once lifted over his head.
  double _held(double t) => Curves.easeInOutCubic
      .transform(recapSpan(t, moment.grab, moment.grab + 0.3));

  Offset _curve(Offset a, Offset control, Offset b, double t) =>
      Offset.lerp(
          Offset.lerp(a, control, t), Offset.lerp(control, b, t), t)!;

  /// How Torty takes it, or null when he is just walking.
  RecapPose? pose(double t) {
    final noticed = moment.notice;
    if (t < noticed || t >= moment.walkOn) return null;
    final wondering = noticed + moment.startle;
    if (t < wondering) return RecapPose.worried;
    if (t < wondering + moment.curious) return RecapPose.thinking;
    if (t < moment.grab) return RecapPose.happy;
    if (moment.wave && t >= moment.open) {
      return (t / RecapTimings.waveFrame).floor().isEven
          ? RecapPose.wave
          : RecapPose.happy;
    }
    return RecapPose.cheer;
  }

  /// The small dip of a stumble.
  double dip(double t) => moment.arrival == RecapArrival.bandage
      ? -RecapDimens.stumbleDip *
          sin(pi *
              recapSpan(t, moment.notice, moment.notice + RecapTimings.stumble))
      : 0;

  void dispose() {
    _tag.dispose();
    _name.dispose();
    _stat.dispose();
    _message.dispose();
  }
}
