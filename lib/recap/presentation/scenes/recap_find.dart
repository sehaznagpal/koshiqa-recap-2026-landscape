import 'dart:math';

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/presentation/audio/recap_sound.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/art/recap_stage.dart';
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_item_card.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_rays.dart';

/// Where an item's middle is as it rests with its foot at [ground].
Offset recapResting(double x, double ground) => Offset(x, ground - 28);

/// The bars of light behind an item still to be picked up, painted before it
/// and before him. [g] is seconds since he took it, negative while it waits.
void recapFindRays(Canvas canvas, RecapStage stage, RecapItem item,
        {required Offset lies, double g = -1, double alpha = 1}) =>
    recapRays(canvas, lies, item,
        t: stage.world.clock, taken: g >= 0 ? g : -1, alpha: alpha);

/// What he does with each item between taking it and its card opening. Times
/// are seconds since he took hold of it, and places are from his middle at his
/// feet, mirrored where [face] is -1.
abstract final class RecapPlay {
  /// From where it lay into his hands.
  static const double lift = 0.35;

  /// How long the play lasts once it is up.
  static double span(RecapItem item) => switch (item) {
        RecapItem.yoyo => 1.6,
        RecapItem.bolt => 1.4,
        RecapItem.bingo => 2.1,
        RecapItem.whistle => 1.4,
        RecapItem.clock => 1.5,
        RecapItem.rocket => 1.4,
        RecapItem.trophy => 1.1,
        RecapItem.queencrown || RecapItem.crown => 1.3,
        RecapItem.bandage || RecapItem.backpack => 1.3,
        RecapItem.torch => 2.2,
        RecapItem.wateringCan => 2.0,
        _ => 0.6,
      };

  /// When the card opens.
  static double card(RecapItem item, {int plants = 2}) =>
      lift +
      (item == RecapItem.wateringCan ? watering(plants) : span(item));

  /// When the water reaches plant [i] of [count], once the can is up: a second
  /// apart, and all of them within four.
  static double plantAt(int i, int count) =>
      0.7 + i * (count < 2 ? 0 : min(1.0, 4 / (count - 1)));

  /// Until the last plant has grown.
  static double watering(int plants) =>
      plants < 1 ? span(RecapItem.wateringCan) : plantAt(plants - 1, plants) + 1.4;

  static Offset _from(Offset at, double dx, double dy, double face) =>
      at + Offset(dx * face, dy);

  static Offset _hands(Offset at, double face) => _from(at, 30, -44, face);

  /// His raised hand in the torch pose.
  static Offset _raised(Offset at, double face) => _from(at, -38, -88, face);

  /// Where a crown's middle is as it rests: its base over the top 5 of his
  /// head, clear of his eyes.
  static const double _worn = -138;

  /// Where it is as the card takes it.
  static Offset end(RecapItem item, Offset at, [double face = 1]) =>
      switch (item) {
        RecapItem.yoyo => _raised(at, face),
        RecapItem.rocket => _from(at, 30, -150, face),
        RecapItem.trophy => _from(at, 0, -142, face),
        RecapItem.queencrown || RecapItem.crown => _from(at, 0, _worn, face),
        RecapItem.bandage => _from(at, 0, -40, face),
        RecapItem.backpack => _from(at, -36, -50, face),
        _ => _hands(at, face),
      };

  /// The heart of the flame as he holds the torch up.
  static Offset flame(Offset at) => _from(at, -44, -119, 1);

  /// His face while he has it, or null once it has gone to the card.
  static RecapPose? pose(RecapItem item, double g) {
    if (g >= card(item) + RecapCard.takes + 0.15) return null;
    if (g >= card(item)) {
      return switch (item) {
        RecapItem.yoyo => RecapPose.torchUp,
        RecapItem.rocket || RecapItem.trophy => RecapPose.cheer,
        RecapItem.queencrown || RecapItem.crown => RecapPose.laugh,
        _ => RecapPose.hold,
      };
    }
    final u = g - lift;
    if (u < 0) return RecapPose.happy;
    return switch (item) {
      RecapItem.yoyo => RecapPose.torchUp,
      RecapItem.bolt => u < 0.25
          ? RecapPose.curious
          : (u < 1 ? RecapPose.zapped : RecapPose.dizzy),
      RecapItem.bingo => u < 0.45
          ? RecapPose.wink
          : (u < 1
              ? RecapPose.curious
              : (u < 1.9 ? RecapPose.dizzy : RecapPose.laugh)),
      RecapItem.whistle => u < 0.2
          ? RecapPose.curious
          : (u < 1 ? RecapPose.blink : RecapPose.laugh),
      RecapItem.clock => u < 0.3
          ? RecapPose.yawn
          : (u < 1 ? RecapPose.zapped : RecapPose.happy),
      RecapItem.rocket => u < 0.6 ? RecapPose.curious : RecapPose.cheer,
      RecapItem.trophy => u < 0.35
          ? RecapPose.hold
          : (u < 0.8 ? RecapPose.starstruck : RecapPose.laugh),
      RecapItem.queencrown || RecapItem.crown => u < 0.5
          ? RecapPose.curious
          : (u < 0.9 ? RecapPose.happy : RecapPose.laugh),
      RecapItem.bandage => u < 0.6 ? RecapPose.teary : RecapPose.hug,
      RecapItem.backpack => u < 0.8 ? RecapPose.hug : RecapPose.happy,
      RecapItem.torch =>
        u < 0.2 || u > 1.95 ? RecapPose.hold : RecapPose.torchUp,
      RecapItem.wateringCan => RecapPose.hold,
      _ => RecapPose.laugh,
    };
  }

  /// A shake or hop of his whole body: across, up, and a lean.
  static (double, double, double) body(RecapItem item, double g) {
    final u = g - lift;
    if (u < 0 || u > span(item)) return (0, 0, 0);
    double hop(double from, double to, double high) =>
        high * sin(pi * recapSpan(u, from, to));
    switch (item) {
      case RecapItem.bolt:
        if (u >= 0.25 && u < 1) {
          return (sin(u * 60) * 3, hop(0.25, 0.65, 8), 0);
        }
        // Shaking it off.
        final left = 1 - recapSpan(u, 1, 1.4);
        return (0, 0, u < 1 ? 0 : 0.09 * sin((u - 1) * 30) * left);
      case RecapItem.clock:
        return (0, hop(0.35, 0.65, 8), 0);
      case RecapItem.whistle:
        return (0, hop(1, 1.35, 14), 0);
      default:
        return (0, 0, 0);
    }
  }

  /// The item from the ground, through his hands and the play, until the card
  /// takes it.
  static void paint(Canvas canvas, RecapStage stage, RecapItem item,
      {required double g,
      required Offset lies,
      required Offset at,
      double face = 1,
      int plants = 2,
      List<Offset> pourAt = const []}) {
    if (g >= card(item, plants: plants) + RecapCard.takes) return;
    _sounds(item, g, plants);
    void draw(Offset centre,
        {double side = 60, double turn = 0, bool flip = false}) {
      canvas.save();
      canvas.translate(centre.dx, centre.dy);
      canvas.rotate(turn);
      if (flip || face < 0) canvas.scale(-1, 1);
      stage.item(canvas, item, Offset.zero, side);
      canvas.restore();
    }

    if (g < 0) {
      stage.depth.shadow(canvas, lies.dx, lies.dy + 30, 60);
      draw(lies);
      return;
    }
    final hands = _hands(at, face);
    final first = item == RecapItem.yoyo ? _raised(at, face) : hands;
    if (g < lift) {
      draw(Offset.lerp(
          lies, first, Curves.easeInOutCubic.transform(g / lift))!);
      return;
    }
    if (g >= card(item, plants: plants)) {
      draw(end(item, at, face),
          side: item == RecapItem.backpack ? 52 : 60);
      return;
    }
    final u = g - lift;
    double ease(double from, double to) =>
        Curves.easeInOut.transform(recapSpan(u, from, to));
    final paint = Paint()..isAntiAlias = false;
    void pixel(Offset centre, double w, double h, Color colour) =>
        canvas.drawRect(
            Rect.fromCenter(center: centre, width: w, height: h),
            paint..color = colour);

    switch (item) {
      case RecapItem.yoyo:
        // Twice down the string, spinning, and snapped back up.
        final p = (u % 0.8) / 0.8;
        final down = p < 0.6
            ? Curves.easeIn.transform(p / 0.6)
            : 1 - Curves.easeOut.transform((p - 0.6) / 0.4);
        final hand = _raised(at, face);
        final top = hand.dy + 14;
        final spot = Offset(hand.dx, top + (at.dy - 16 - top) * down);
        canvas.drawLine(
            hand,
            spot,
            Paint()
              ..strokeWidth = 1.5
              ..color = const Color(0xFF14235C));
        draw(spot, side: 30 + 30 * ease(1.4, 1.6), turn: u * 16);
      case RecapItem.bolt:
        draw(hands);
        if (u >= 0.25 && u < 1) {
          final middle = _from(at, 0, -62, face);
          final p = (u * 4) % 1;
          for (var i = 0; i < 7; i++) {
            final a = i * 2 * pi / 7 + (u * 3).floor() * 0.6;
            final spark =
                middle + Offset(cos(a), sin(a)) * (50 + 14 * p);
            pixel(spark, 8, 3, const Color(0xFFFFD562));
            pixel(spark, 3, 8, const Color(0xFFFFD562));
          }
        }
      case RecapItem.bingo:
        draw(hands);
        _dart(canvas, at, face, u);
      case RecapItem.whistle:
        final mouth = _from(at, 14, -68, face);
        draw(Offset.lerp(hands, mouth, ease(0, 0.2) - ease(1.05, 1.3))!);
        for (var i = 0; i < 3; i++) {
          final p = recapSpan(u, 0.25 + i * 0.2, 0.75 + i * 0.2);
          if (p <= 0 || p >= 1) continue;
          canvas.drawArc(
              Rect.fromCircle(center: mouth, radius: 30 + 26 * p),
              face > 0 ? -0.7 : pi - 0.7,
              1.4,
              false,
              Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = 3
                ..color =
                    const Color(0xFFFFF7D6).withValues(alpha: 1 - p));
        }
      case RecapItem.clock:
        final ringing = u > 0.3 && u < 1.2;
        final spot = hands + Offset(ringing ? sin(u * 60) * 4 : 0, 0);
        if (ringing) {
          final stroke = Paint()
            ..strokeWidth = 3
            ..color = const Color(0xFFFFD562);
          for (var i = 0; i < 5; i++) {
            final a = -pi * (0.1 + i * 0.2);
            final way = Offset(cos(a), sin(a));
            canvas.drawLine(spot + way * 34, spot + way * 46, stroke);
          }
        }
        draw(spot, turn: ringing ? 0.1 * sin(u * 45) : 0);
      case RecapItem.rocket:
        // The art leans 45 degrees: stood upright to fly.
        final upright = ease(0.1, 0.5) - ease(1.2, 1.4);
        final flown =
            Curves.easeInCubic.transform(recapSpan(u, 0.6, span(item)));
        final shake = u > 0.2 && u < 0.6 ? sin(u * 90) * 2 : 0.0;
        final spot = Offset.lerp(hands, end(item, at, face), flown)! +
            Offset(shake, 0);
        for (var i = 0; i < 6 && u > 0.3; i++) {
          final age = recapSpan(u, 0.3 + i * 0.08, 0.9 + i * 0.08);
          if (age <= 0 || age >= 1) continue;
          final way = i.isEven ? -1.0 : 1.0;
          pixel(
              hands + Offset(way * (6 + 26 * age), 30 - 8 * age),
              6 + 8 * age,
              6 + 8 * age,
              const Color(0xFFCDD6FF).withValues(alpha: 0.7 * (1 - age)));
        }
        if (u > 0.3) {
          final tick = (stage.world.clock * 14).floor().isEven;
          const fire = [
            Color(0xFFFFE27A),
            Color(0xFFFF9B3D),
            Color(0xFFE5484D),
          ];
          for (var i = 0; i < 3; i++) {
            final wide = 10.0 - i * 3 + (tick ? 2 : 0);
            pixel(spot + Offset(0, 30 + i * 7), wide, wide,
                fire[i].withValues(alpha: upright.clamp(0, 1)));
          }
        }
        draw(spot, turn: -pi / 4 * upright * face);
      case RecapItem.trophy:
        draw(Offset.lerp(hands, end(item, at, face), ease(0, 0.45))!);
      case RecapItem.queencrown || RecapItem.crown:
        // Up over him, gently down onto his head, and one small dip.
        final over = _from(at, 0, _worn - 26, face);
        final rise = Offset.lerp(hands, over, ease(0, 0.45))!;
        final dip = 2 * sin(pi * recapSpan(u, 1.05, 1.25));
        draw(Offset.lerp(rise, end(item, at, face), ease(0.55, 1.05))! +
            Offset(0, (dip / 2).round() * 2));
      case RecapItem.bandage:
        draw(Offset.lerp(hands, end(item, at, face), ease(0, 0.35))!);
      case RecapItem.backpack:
        // A hug, then onto his back.
        final chest = _from(at, 0, -40, face);
        final hug = Offset.lerp(hands, chest, ease(0, 0.3))!;
        draw(Offset.lerp(hug, end(item, at, face), ease(0.8, 1.2))!,
            side: 60 - 8 * ease(0.8, 1.2));
      case RecapItem.torch:
        final up = ease(0, 0.35) - ease(1.9, 2.2);
        final held = _from(at, -44, -104, face);
        final spot = Offset.lerp(hands, held, up)!;
        final heart = spot - const Offset(0, 15);
        final clock = stage.world.clock;
        final flicker = 0.5 + 0.5 * sin(clock * 7);
        canvas.drawCircle(
            heart,
            30 + 3 * flicker,
            Paint()
              ..shader = RadialGradient(colors: [
                const Color(0xFFFFB04A).withValues(alpha: 0.55 * up),
                const Color(0x00FFB04A),
              ]).createShader(
                  Rect.fromCircle(center: heart, radius: 33)));
        draw(spot);
        // The flame sways a pixel or two.
        final sway = (sin(clock * 5) * 2).roundToDouble();
        pixel(heart + Offset(sway, -12), 6, 8 + 2 * flicker,
            const Color(0xFFFFB02E).withValues(alpha: up.clamp(0, 1)));
        pixel(heart + Offset(-sway / 2, -6), 6, 6,
            const Color(0xFFFFF3B0).withValues(alpha: up.clamp(0, 1)));
      case RecapItem.wateringCan:
        final done = watering(plants);
        // Poured until the last has had its share.
        final stop = plants < 1 ? 1.4 : plantAt(plants - 1, plants) + 0.5;
        final out = ease(0, 0.3) - ease(done - 0.3, done);
        final held = _from(at, 40, -54, face);
        final spot = Offset.lerp(hands, held, out)!;
        final tilt = 0.55 * (ease(0.3, 0.5) - ease(stop + 0.1, stop + 0.3));
        draw(spot, turn: tilt);
        final pour = ease(0.45, 0.6) - ease(stop, stop + 0.15);
        if (pour <= 0) return;
        final rose = spot +
            Offset(60 * (0.33 * cos(tilt) + 0.22 * sin(tilt)),
                60 * (0.33 * sin(tilt) - 0.22 * cos(tilt)));
        // The water moves along to each plant in turn.
        var onto = pourAt.isEmpty ? _from(at, 74, -30, face) : pourAt.first;
        for (var i = 1; i < pourAt.length; i++) {
          final from = plantAt(i, plants);
          onto = Offset.lerp(onto, pourAt[i], ease(from - 0.3, from))!;
        }
        for (var i = 0; i < 30; i++) {
          final p = (stage.world.clock * 1.8 + i / 30) % 1;
          final spread = ((i * 7) % 11 - 5) * 1.4 * p;
          canvas.drawOval(
              Rect.fromCenter(
                  center: Offset(
                      rose.dx + (onto.dx - rose.dx) * p + spread,
                      rose.dy + (onto.dy - rose.dy) * p * p),
                  width: 3.5,
                  height: 5.5),
              Paint()
                ..color =
                    const Color(0xFF9FD8FF).withValues(alpha: 0.9 * pour));
        }
      default:
        draw(hands);
    }
  }

  /// Each item's action, [u] seconds after it is up.
  static const Map<RecapItem, (double, String)> _actions = {
    RecapItem.yoyo: (0, 'yoyo'),
    RecapItem.bolt: (0.25, 'bolt'),
    RecapItem.bingo: (1, 'dart'),
    RecapItem.whistle: (0.2, 'whistle'),
    RecapItem.clock: (0.3, 'clock'),
    RecapItem.rocket: (0.55, 'rocket'),
    RecapItem.trophy: (0.3, 'trophy'),
    RecapItem.queencrown: (1.05, 'crown'),
    RecapItem.crown: (1.05, 'crown'),
    RecapItem.bandage: (0.55, 'heart'),
    RecapItem.backpack: (0.8, 'backpack'),
    RecapItem.torch: (0.2, 'flame'),
    RecapItem.wateringCan: (0.45, 'water'),
  };

  /// The pop as it reaches his hand, then what it does.
  static void _sounds(RecapItem item, double g, int plants) {
    final sound = RecapSound.current;
    if (sound == null) return;
    sound.at(item, g, 0.02, 'item_pop');
    if (_actions[item] case (final at, final id)) {
      sound.at(item, g - lift, at, id);
    }
    if (item != RecapItem.wateringCan) return;
    for (var i = 0; i < plants; i++) {
      sound.at(item, g - lift, plantAt(i, plants) + 0.4, 'sprout');
    }
  }

  /// A toy dart: shot up out of sight, it drops back, sticks to his head by its
  /// rubber tip, wobbles and falls off.
  static void _dart(Canvas canvas, Offset feet, double face, double since) {
    if (since < 0 || since > 2.1) return;
    final head = feet + const Offset(0, -112);
    final hand = feet + Offset(26 * face, -60);
    Offset tip;
    var turn = 0.0;
    if (since < 0.45) {
      final p = Curves.easeOut.transform(recapSpan(since, 0.1, 0.45));
      tip = hand - Offset(0, (feet.dy + 80) * p);
      turn = pi;
    } else if (since < 0.7) {
      return;
    } else if (since < 1) {
      final p = Curves.easeIn.transform(recapSpan(since, 0.7, 1));
      tip = Offset(head.dx, -40 + (head.dy + 40) * p);
    } else if (since < 1.8) {
      tip = head;
      turn = 0.35 * sin((since - 1) * 18) * exp(-(since - 1) * 3);
    } else {
      final p = Curves.easeIn.transform(recapSpan(since, 1.8, 2.1));
      tip = head + Offset(40 * face * p, 60 * p);
      turn = face * p * 2;
    }
    canvas.save();
    canvas.translate(tip.dx, tip.dy);
    canvas.rotate(turn);
    final paint = Paint()..color = const Color(0xFFE5484D);
    // The cup, the shaft and two flights.
    canvas.drawArc(const Rect.fromLTWH(-9, -7, 18, 14), pi, pi, true, paint);
    canvas.drawRect(const Rect.fromLTWH(-2, -28, 4, 22),
        paint..color = const Color(0xFFFFF4DF));
    paint.color = const Color(0xFF1668E3);
    canvas.drawRect(const Rect.fromLTWH(-8, -32, 6, 10), paint);
    canvas.drawRect(const Rect.fromLTWH(2, -32, 6, 10), paint);
    canvas.restore();
  }
}
