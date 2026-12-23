import 'dart:math';

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_colors.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/constants/recap_text_styles.dart';
import 'package:koshiqa/recap/constants/recap_timings.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/art/recap_stage.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_keys.dart';
import 'package:koshiqa/recap/presentation/motion/recap_odometer.dart';
import 'package:koshiqa/recap/presentation/motion/recap_text_image.dart';
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_dialog.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_hud.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_scene.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_script.dart';

/// Draws any entry of the script over the shared world.
class RecapScriptScene extends RecapScene {
  RecapScriptScene(this.spec, this.stage, this.hud,
      {required this.isLast,
      required this.carried,
      required this.chapterBefore,
      required this.chapterLength});

  final RecapScreenSpec spec;
  final RecapStage stage;
  final RecapHud hud;
  final bool isLast;

  /// Items already in the shell.
  final int carried;
  final double chapterBefore, chapterLength;

  List<RecapWords> _copy = const [];
  List<RecapOdometer> _headers = const [];
  List<RecapDialog> _dialogs = const [];
  RecapTextImage? _label;
  double _textScale = 0;
  double _previous = 0;

  @override
  RecapTimeline get timeline => RecapTimeline(
        intro: spec.intro,
        hold: spec.hold,
        outro: isLast ? 0 : RecapTimings.textLeave,
      );

  @override
  String get semanticsLabel => [
        for (final dialog in spec.dialogs) dialog.text,
        for (final copy in spec.copy) copy.text,
        for (final header in spec.headers) '${header.text}${header.suffix}',
      ].join(' ');

  /// Moves the world and the console keys along with the screen.
  void advance(double time, double dt, RecapKeys keys) {
    stage.world.advance(
      dt,
      sky: RecapScreenSpec.at(spec.seasons, time),
      falling: RecapScreenSpec.at(
          spec.seasons, time + RecapTimings.weatherLead),
      targetSpeed: RecapScreenSpec.at(spec.speeds, time),
    );
    keys.walking = stage.world.speed > 0;
    if (time < _previous) _previous = 0;
    for (final (at, key) in spec.cues) {
      if (_previous < at && time >= at) keys.cue(key);
    }
    _previous = time;
  }

  void _prepare(double textScale) {
    if (_textScale == textScale) return;
    _textScale = textScale;
    dispose();
    _copy = [
      for (final copy in spec.copy)
        RecapWords(
          copy.text,
          copy.style == RecapCopyStyle.large
              ? RecapTextStyles.bodyLarge
              : RecapTextStyles.bodySmall,
          maxWidth: RecapDimens.textWidth,
          textScale: textScale,
        ),
    ];
    _headers = [
      for (final header in spec.headers)
        RecapOdometer(
          header.text,
          header.big ? RecapTextStyles.title : RecapTextStyles.number,
          suffix: header.suffix,
          maxWidth: RecapDimens.headerWidth,
        ),
    ];
    _dialogs = [
      for (final dialog in spec.dialogs) RecapDialog(dialog, stage, textScale),
    ];
    if (spec.button case (final label, _)?) {
      _label = RecapTextImage(label, RecapTextStyles.button);
    }
  }

  @override
  void paint(Canvas canvas, RecapFrame frame) {
    _prepare(frame.textScale);
    final t = frame.time;
    final height = frame.height;
    final theme = stage.world.theme;
    final exitAt = frame.leaveAt;
    const centre = RecapDimens.designWidth / 2;

    stage.paint(canvas, height);
    stage.torty(canvas, height, _pose(t), lift: _lift(t) + _bob(t));
    stage.weather(canvas, height);

    for (var i = 0; i < _copy.length; i++) {
      _copy[i].paint(canvas, t,
          left: centre,
          top: spec.copy[i].top,
          at: spec.copy[i].at,
          color: theme.ink,
          exitAt: _earlier(spec.copy[i].until, exitAt));
    }
    for (var i = 0; i < _headers.length; i++) {
      final header = spec.headers[i];
      _headers[i].paint(canvas, t,
          centre: centre,
          top: header.top,
          at: header.at,
          theme: theme,
          value: _count(header, t),
          exitAt: exitAt);
    }
    _paintButton(canvas, t, exitAt, theme);
    for (final dialog in _dialogs) {
      dialog.paint(canvas, t, height, exitAt);
    }

    final item = spec.item;
    final found = item != null && t >= item.landAt;
    hud.paint(
      canvas,
      chapter: spec.chapter,
      fill: ((chapterBefore + t) / chapterLength).clamp(0.0, 1.0),
      count: carried + (found ? 1 : 0),
      pulse: item == null ? 0 : recapSpan(t, item.landAt, item.landAt + 0.45),
    );
    if (item != null) _paintItem(canvas, t, height, item);
  }

  double? _earlier(double? a, double? b) =>
      a == null || (b != null && b < a) ? b : a;

  double? _count(RecapHeader header, double t) {
    var value = header.countFrom;
    if (value == null) return null;
    for (final (start, end, target) in header.counts) {
      final progress =
          Curves.easeInOutCubic.transform(recapSpan(t, start, end));
      value = value! + (target - value) * progress;
    }
    return value;
  }

  double _lift(double t) {
    final at = spec.jumpAt;
    if (at == null) return 0;
    final p = recapSpan(t, at, at + RecapTimings.jump);
    return sin(p * pi) * RecapDimens.jumpHeight;
  }

  RecapPose? _emote(double t) {
    for (final (from, to, pose) in spec.emotes) {
      if (t >= from && t < to) return pose;
    }
    return null;
  }

  /// A step's bounce while an expression replaces the walk frames.
  double _bob(double t) => _emote(t) != null && stage.world.speed > 0
      ? (stage.world.scroll ~/ (RecapDimens.stride * 2)).isEven
          ? 0
          : 1.5
      : 0;

  RecapPose _pose(double t) {
    final world = stage.world;
    final emote = _emote(t);
    if (emote != null) return emote;
    if (world.speed > 0) {
      final stride = world.speed > RecapTimings.walkSpeed * 2
          ? RecapDimens.sprintStride
          : RecapDimens.stride;
      return RecapPose
          .values[RecapPose.walk0.index + (world.scroll ~/ stride) % 8];
    }
    if (world.still < RecapTimings.turnFrame) return RecapPose.side;
    if (world.still < RecapTimings.turnFrame * 2) return RecapPose.frontQuarter;
    final pose = spec.poses.isEmpty
        ? RecapPose.happy
        : RecapScreenSpec.at(spec.poses, t);
    if (pose == RecapPose.wave) {
      return (t / RecapTimings.waveFrame).floor().isEven
          ? RecapPose.wave
          : RecapPose.happy;
    }
    final blinking = world.clock % RecapTimings.blinkEvery < RecapTimings.blink;
    return pose == RecapPose.happy && blinking ? RecapPose.blink : pose;
  }

  void _paintButton(
      Canvas canvas, double t, double? exitAt, RecapTheme theme) {
    final button = spec.button;
    if (button == null) return;
    final enter = recapEnter(t, button.$2);
    final leave = recapLeave(t, exitAt);
    final alpha = enter * (1 - leave);
    if (alpha <= 0) return;
    final press = spec.pressAt;
    final down =
        press != null && t >= press && t < press + RecapTimings.pressDown;
    final left = (RecapDimens.designWidth - RecapDimens.button.width) / 2 -
        leave * RecapTimings.textDrift;
    final top =
        RecapDimens.buttonTop + (1 - enter) * RecapTimings.wordRise;

    void part(String name, Rect to, Color colour) {
      final image = stage.art.vector[name]!;
      canvas.drawImageRect(
        image,
        Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        to,
        Paint()
          ..filterQuality = FilterQuality.none
          ..color = RecapColors.opaque.withValues(alpha: alpha)
          ..colorFilter = ColorFilter.mode(colour, BlendMode.srcIn),
      );
    }

    part('button_lip', Rect.fromLTWH(left, top + 48, 204, 12), theme.lip);
    final sink = down ? 4.0 : 0.0;
    part('button_ink', Rect.fromLTWH(left, top + sink, 204, 56), theme.ink);
    final label = _label!;
    label.paint(
        canvas,
        Offset(left + (204 - label.width) / 2,
            top + sink + 27 - label.height / 2),
        theme.label,
        alpha);
  }

  void _paintItem(
      Canvas canvas, double t, double height, RecapItemSpec item) {
    if (t >= item.landAt) return;
    final place = _arrive(t, height, item);
    if (place == null) return;
    var (centre, size, turn) = place;
    final riseAt = item.riseAt;
    if (riseAt != null) {
      final rise = Curves.easeInOutCubic
          .transform(recapSpan(t, riseAt, riseAt + 1));
      final high = Offset(RecapDimens.designWidth / 2, item.riseY);
      centre = Offset.lerp(centre, high, rise)!;
      size += (item.riseSize - size) * rise;
      turn *= 1 - rise;
    }
    final fly =
        Curves.easeInCubic.transform(recapSpan(t, item.flyAt, item.landAt));
    if (fly > 0) {
      centre = Offset.lerp(centre, hud.shellCentre(carried), fly)! +
          Offset(sin(fly * pi) * -60, 0);
      size += (20 - size) * fly;
    }
    canvas.save();
    canvas.translate(centre.dx, centre.dy);
    canvas.rotate(turn);
    stage.image(canvas, stage.art.items[item.item]!,
        Rect.fromCenter(center: Offset.zero, width: size, height: size));
    canvas.restore();
  }

  /// Where the item is (centre, size, turn) before it rises, or null while it
  /// is out of sight.
  (Offset, double, double)? _arrive(
      double t, double height, RecapItemSpec item) {
    final feet = RecapStage.feet(height);
    final head = RecapStage.headTop(height);
    const torty = RecapDimens.tortyLeft + 48;
    switch (item.arrival) {
      case RecapArrival.ahead:
        // Waits on the land, arriving with it just as he gets there.
        final walking = recapSpan(t, 0, item.arriveAt);
        return (Offset(380 - 240 * walking, feet - 18), 36, 0);
      case RecapArrival.fall:
        final catchAt = spec.jumpAt! + RecapTimings.jump / 2;
        if (t < item.arriveAt) return null;
        final p = recapSpan(t, item.arriveAt, catchAt);
        final hands = Offset(torty, head - RecapDimens.jumpHeight);
        if (p >= 1) return (hands + Offset(0, -_lift(t) + 44), 40, 0);
        return (
          _curve(const Offset(330, -30), Offset(250, head - 190), hands, p),
          40,
          sin(p * pi * 3) * 0.25,
        );
      case RecapArrival.boomerang:
        final passAt = item.passAt!;
        final hands = Offset(torty + 24, feet - 56);
        if (t >= item.arriveAt) {
          final p = Curves.easeInOut
              .transform(recapSpan(t, item.arriveAt, item.arriveAt + 1.4));
          return (
            _curve(Offset(380, head - 20), Offset(190, head - 190), hands, p),
            44,
            (1 - p) * -pi * 6,
          );
        }
        if (t < passAt) return null;
        final p = recapSpan(t, passAt, passAt + 1.3);
        if (p >= 1) return null;
        return (
          _curve(Offset(-30, head + 50), Offset(170, head - 40),
              Offset(390, head - 20), p),
          44,
          p * pi * 6,
        );
      case RecapArrival.crown:
        if (t < item.arriveAt) return null;
        final p = Curves.easeOut
            .transform(recapSpan(t, item.arriveAt, item.arriveAt + 2.4));
        final rest = Offset(torty, head - 12);
        final from = Offset(torty, 40);
        return (
          Offset.lerp(from, rest, p)! + Offset(sin(p * pi * 3) * 24 * (1 - p), 0),
          52,
          sin(p * pi * 3) * 0.2 * (1 - p),
        );
    }
  }

  Offset _curve(Offset a, Offset control, Offset b, double t) =>
      Offset.lerp(
          Offset.lerp(a, control, t), Offset.lerp(control, b, t), t)!;

  @override
  void dispose() {
    for (final words in _copy) {
      words.dispose();
    }
    for (final header in _headers) {
      header.dispose();
    }
    for (final dialog in _dialogs) {
      dialog.dispose();
    }
    _label?.dispose();
    _label = null;
    _copy = const [];
    _headers = const [];
    _dialogs = const [];
  }
}
