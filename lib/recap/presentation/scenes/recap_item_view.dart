import 'dart:math';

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
import 'package:koshiqa/recap/presentation/scenes/recap_script.dart';

/// The new item moment: how the item arrives, the panel that opens behind it
/// and its flight into the shell.
class RecapItemView {
  RecapItemView(this.moment, this.stage, double textScale)
      : _kicker = RecapTextImage(RecapStrings.newItem, RecapTextStyles.bar),
        _name = RecapOdometer(moment.name, RecapTextStyles.number,
            maxWidth: _textWidth - 10),
        _stat = RecapWords(moment.stat, RecapTextStyles.bodyLarge,
            maxWidth: _textWidth, textScale: textScale),
        _message = RecapWords(moment.message, RecapTextStyles.bodySmall,
            maxWidth: _textWidth, textScale: textScale);

  final RecapMoment moment;
  final RecapStage stage;
  final RecapTextImage _kicker;
  final RecapOdometer _name;
  final RecapWords _stat, _message;

  static const double _textWidth = 270;
  static const double _centre = RecapDimens.designWidth / 2;
  static const Offset _big = Offset(_centre, RecapDimens.itemCentre);

  /// How dark the world behind is, 0 to 1.
  double dim(double t) =>
      recapSpan(t, moment.grab, moment.grab + RecapTimings.dim) -
      recapSpan(t, moment.close, moment.close + RecapTimings.modalClose);

  void paintPanel(Canvas canvas, double t, double height) {
    final shown = recapEnter(t, moment.open, RecapTimings.modalOpen) *
        (1 -
            Curves.easeIn.transform(recapSpan(
                t, moment.close, moment.close + RecapTimings.modalClose)));
    if (shown <= 0) return;
    final theme = stage.world.theme;
    final rect = Rect.fromLTRB(
        RecapDimens.modalSide,
        RecapDimens.modalTop,
        RecapDimens.designWidth - RecapDimens.modalSide,
        RecapStage.headTop(height) - RecapDimens.modalGap);

    canvas.save();
    canvas.translate(_big.dx, _big.dy);
    canvas.scale(shown);
    canvas.translate(-_big.dx, -_big.dy);
    canvas.save();
    canvas.translate(rect.left, rect.top);
    recapBox(canvas, rect.size,
        lip: theme.lip, border: theme.lip, fill: theme.panel);
    canvas.restore();

    canvas.save();
    canvas.clipRect(rect.deflate(6));
    _rays(canvas, t);
    canvas.restore();

    double beat(int i) =>
        recapEnter(t, moment.beat(i), RecapTimings.beatEnter);
    double rise(int i) => (1 - beat(i)) * 12;

    var y = _big.dy + RecapDimens.itemBig / 2 + 10;
    _kicker.paint(canvas, Offset(_centre - _kicker.width / 2, y + rise(0)),
        moment.color, beat(0));
    y += _kicker.height + 2;
    _name.paint(canvas,
        centre: _centre,
        top: y - _name.height * RecapDimens.headerLead + rise(1),
        theme: RecapTheme(
          sky: theme.sky,
          ink: theme.ink,
          lip: theme.lip,
          label: theme.label,
          dialog: theme.dialog,
          header: theme.panelText,
          headerDepth: moment.color.withValues(alpha: 1),
          headerShine: theme.panelText,
        ),
        opacity: beat(1));
    y += _name.height * RecapDimens.headerBody + 20;
    _stat.paint(canvas, t,
        left: _centre,
        top: y + rise(2),
        at: moment.beat(2),
        color: theme.panelText,
        opacity: beat(2),
        whole: true);
    y += _stat.height + 8;
    _message.paint(canvas, t,
        left: _centre,
        top: y + rise(3),
        at: moment.beat(3),
        color: theme.panelText,
        opacity: beat(3) * 0.85,
        whole: true);
    canvas.restore();
  }

  /// Soft rays turning slowly, brighter on each beat.
  void _rays(Canvas canvas, double t) {
    var pulse = 0.0;
    for (var i = 0; i < 4; i++) {
      final since = t - moment.beat(i);
      if (since >= 0) pulse = max(pulse, 1 - recapSpan(since, 0, 0.18));
    }
    final paint = Paint()
      ..color = moment.color.withValues(alpha: 0.14 + 0.18 * pulse);
    const count = 12, reach = 260.0;
    for (var i = 0; i < count; i++) {
      final from = stage.world.clock * 0.25 + i * 2 * pi / count;
      final to = from + pi / count;
      canvas.drawPath(
          Path()
            ..moveTo(_big.dx, _big.dy)
            ..lineTo(_big.dx + cos(from) * reach, _big.dy + sin(from) * reach)
            ..lineTo(_big.dx + cos(to) * reach, _big.dy + sin(to) * reach)
            ..close(),
          paint);
    }
  }

  void paintItem(Canvas canvas, double t, double height, Offset shell) {
    if (t >= moment.land) return;
    final place = _place(t, height);
    if (place == null) return;
    var (centre, size, turn) = place;
    final grow = Curves.easeOutCubic.transform(
        recapSpan(t, moment.open, moment.open + RecapTimings.modalOpen));
    if (grow > 0) {
      final floating =
          _big + Offset(0, sin((t - moment.open) * 2.5) * 4 * grow);
      centre = Offset.lerp(centre, floating, grow)!;
      size += (RecapDimens.itemBig - size) * grow;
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
    stage.image(canvas, stage.art.items[moment.item]!,
        Rect.fromCenter(center: Offset.zero, width: size, height: size));
    canvas.restore();
    _sparkles(canvas, t, centre);
  }

  /// One burst from the item on the last beat.
  void _sparkles(Canvas canvas, double t, Offset from) {
    final p = recapSpan(
        t, moment.beat(3), moment.beat(3) + RecapTimings.sparkle);
    if (p <= 0 || p >= 1) return;
    final reach = 50 + 80 * Curves.easeOutCubic.transform(p);
    for (var i = 0; i < 10; i++) {
      final angle = i * pi / 5 + 0.3;
      final size = i.isEven ? 22.0 : 14.0;
      final at = from + Offset(cos(angle), sin(angle)) * reach;
      if (at.dy < RecapDimens.barBottom) continue;
      stage.vector(canvas, 'sparkle',
          Rect.fromCenter(center: at, width: size, height: size), 1 - p);
    }
  }

  /// Where the item is (centre, size, turn) until it flies to the panel, or
  /// null while it is out of sight.
  (Offset, double, double)? _place(double t, double height) {
    final feet = RecapStage.feet(height);
    final head = RecapStage.headTop(height);
    const torty = RecapDimens.tortyLeft + 48;
    final overhead = Offset(torty, head - 18);
    final held = Curves.easeOutCubic
        .transform(recapSpan(t, moment.grab, moment.grab + 0.18));
    switch (moment.arrival) {
      case RecapArrival.ahead:
        // Lies on the land and comes to him as he walks, then he picks it up.
        final near = recapSpan(t, 0, moment.notice + 0.4);
        final ground = Offset(230 - 110 * near, feet - 16);
        return (
          Offset.lerp(ground, overhead, held)!,
          36 + 8 * held,
          0,
        );
      case RecapArrival.fall:
        if (t < 0.2) return null;
        final p = recapSpan(t, 0.2, moment.grab);
        return (
          _curve(const Offset(300, 70), Offset(240, head - 170), overhead, p),
          44,
          sin(p * pi * 3) * 0.25,
        );
      case RecapArrival.boomerang:
        final pass = moment.pass!;
        if (t >= moment.notice) {
          final p = Curves.easeInOut
              .transform(recapSpan(t, moment.notice, moment.grab));
          return (
            _curve(Offset(380, head - 20), Offset(190, head - 170), overhead,
                p),
            44,
            (1 - p) * -pi * 6,
          );
        }
        final p = recapSpan(t, pass, pass + 0.5);
        if (p <= 0 || p >= 1) return null;
        return (
          _curve(Offset(-30, head + 50), Offset(170, head - 10),
              Offset(390, head + 10), p),
          44,
          p * pi * 6,
        );
      case RecapArrival.crown:
        final p =
            Curves.easeOut.transform(recapSpan(t, 0.2, moment.notice));
        if (p <= 0) return null;
        final rest = Offset(torty, head - 12);
        return (
          Offset.lerp(const Offset(torty, 76), rest, p)! +
              Offset(sin(p * pi * 3) * 24 * (1 - p), 0),
          52,
          sin(p * pi * 3) * 0.2 * (1 - p),
        );
    }
  }

  Offset _curve(Offset a, Offset control, Offset b, double t) =>
      Offset.lerp(
          Offset.lerp(a, control, t), Offset.lerp(control, b, t), t)!;

  /// How Torty takes it, or null when he is just walking.
  RecapPose? pose(double t) {
    final noticed = moment.notice;
    if (t < noticed || t >= moment.walkOn) return null;
    if (t < noticed + RecapTimings.curious) return RecapPose.thinking;
    if (t < moment.grab) return RecapPose.happy;
    if (moment.wave) {
      if (t < moment.open) return RecapPose.happy;
      return (t / RecapTimings.waveFrame).floor().isEven
          ? RecapPose.wave
          : RecapPose.happy;
    }
    return RecapPose.cheer;
  }

  void dispose() {
    _kicker.dispose();
    _name.dispose();
    _stat.dispose();
    _message.dispose();
  }
}
