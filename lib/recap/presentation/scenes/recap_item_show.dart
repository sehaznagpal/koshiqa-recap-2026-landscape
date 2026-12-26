import 'dart:math';

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_dimens.dart';
import 'package:koshiqa/recap/constants/recap_strings.dart';
import 'package:koshiqa/recap/constants/recap_timings.dart';
import 'package:koshiqa/recap/constants/recap_type.dart';
import 'package:koshiqa/recap/domain/entities/recap_data_entity.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/art/recap_stage.dart';
import 'package:koshiqa/recap/presentation/audio/recap_sound.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_keys.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_dialog.dart';
import 'package:koshiqa/recap/presentation/motion/recap_words.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_find.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_inventory.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_item_stat.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_rays.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_script.dart';
import 'package:koshiqa/recap/presentation/type/recap_block.dart';

/// The one thing that happens at every item, in every chapter: its stat enters
/// as any stat does, it floats up to him, he plays with it, it pops up and
/// flies into the inventory and Torty says what he has unlocked.
///
/// Times are seconds since he arrived beside it.
class RecapItemShow {
  RecapItemShow(this.item, RecapDataEntity data, this.stage, double textScale,
      {this.plants = 2}) {
    _stat = RecapItemStat(item, data,
        tone: () => _tone, clock: () => stage.world.clock);
    _dialog = RecapDialog(
        RecapCue(
            RecapBeat.talk(said(item)), _says(item, plants), double.infinity),
        stage,
        textScale,
        wide: 280,
        strong: RecapStrings.cardFound[item.name]?.$1);
    final all = recapCollection(data);
    _items = all;
    _slot = all.indexOf(item);
    // Down to just above what he says.
    _block = RecapBlock(_stat.parts,
        floor: (height) =>
            _dialog.area(height).top - RecapSpace.x4 * recapUnit);
  }

  final RecapItem item;
  final RecapStage stage;
  final int plants;
  late final RecapItemStat _stat;
  late final RecapDialog _dialog;
  late final RecapBlock _block;
  RecapTone _tone = RecapTone.day;

  late final List<RecapItem> _items;

  /// Its slot, or -1 if this total has no room for it.
  late final int _slot;

  /// Where it was as he played with it, and how he faced.
  Offset? _at;
  double _face = 1;

  /// From his arrival until it leaves the ground.
  static const double lifts = 0.15;

  /// Until the play is over.
  static double played(RecapItem item, [int plants = 2]) =>
      lifts + RecapPlay.done(item, plants: plants);

  // Seconds from the end of the play: it rises and holds, the inventory drops,
  // it flies to its slot and lands, and the inventory goes back up.
  static const double _popped = 0.5, _drops = 0.5, _down = 0.9;
  static const double _flies = 1.0, _lands = 1.6, _landed = 1.9;
  static const double _goes = 3.1, _gone = 3.5;

  /// The item's size as it pops, and where the inventory's slots start.
  static const double _large = 96, _inventoryTop = 49;

  static double _says(RecapItem item, int plants) =>
      played(item, plants) + _landed;

  int get slot => _slot;

  /// What Torty says, line by line.
  List<String> get lines => _dialog.lines;

  /// When it is in its slot.
  double get collectedAt => played(item, plants) + _lands;

  /// Until all of it has happened and the screen can wait for its tap.
  static double settled(RecapItem item, [int plants = 2]) => max(
      _says(item, plants) + recapTalkLength(said(item)) + RecapTimings.settled,
      played(item, plants) + _gone);

  /// What Torty says of it.
  static String said(RecapItem item) {
    final (name, why) = RecapStrings.cardFound[item.name] ?? const ('', '');
    return '${RecapStrings.unlocked(name)}\n$why';
  }

  String get label => '${_stat.label} ${said(item).replaceAll('\n', ' ')}';

  /// Where the words stand, for what must keep out from behind them.
  Rect area(double height) => _block.area(height);

  /// Where its highlight and its bubble stand.
  (Rect, Rect) places(double height) =>
      (_block.rect(_block.hero, height), _dialog.area(height));

  /// Buzzes, chimes and types as [now] passes each moment.
  void advance(double previous, double now, double leaveAt, RecapKeys keys) {
    bool crossed(double at) => previous < at && now >= at && at < leaveAt;
    if (crossed(lifts)) keys.cue(RecapKey.o);
    if (crossed(collectedAt)) keys.buzz();
    _dialog.sound(previous, now, leaveAt, keys);
  }

  void paintStat(
      Canvas canvas, double s, double height, double leaveAt, RecapTone tone) {
    if (s < 0 || s > leaveAt + RecapMotion.exit) return;
    _tone = tone;
    _block.paint(canvas, s, height, tone, leaveAt: leaveAt);
  }

  /// The item itself: waiting at [lies], floating up to him standing at [at],
  /// and in its play.
  void paintItem(Canvas canvas, double s,
      {required Offset lies,
      required Offset at,
      double face = 1,
      List<Offset> pourAt = const []}) {
    if (s >= 0) {
      _at = at;
      _face = face;
    }
    RecapPlay.paint(canvas, stage, item,
        g: s - lifts,
        lies: lies,
        at: at,
        face: face,
        plants: plants,
        pourAt: pourAt);
  }

  /// The inventory's slots, small enough to stay above the stat.
  List<Rect> slots(double height) {
    final rows = recapItemRows(_items.length).length;
    if (rows == 0) return const [];
    final room = area(height).top - 7 - 4 - _inventoryTop - (rows - 1) * 6;
    return recapItemSlots(_items.length,
        centre: RecapDimens.designWidth / 2,
        top: _inventoryTop,
        side: min(38, room / rows));
  }

  /// What goes over everything once the play is over: the item on its way to
  /// the inventory and what Torty says, [head] across the screen.
  void paintOver(Canvas canvas, double s, double height, double leaveAt,
      {required double head}) {
    final sound = RecapSound.current;
    if (s < leaveAt &&
        (sound?.crossed(('item', item), s, collectedAt) ?? false)) {
      sound!.collected(item.name);
    }
    _unlock(canvas, s - played(item, plants), height, s < leaveAt);
    _dialog.paint(canvas, s, height, leaveAt, head: head);
  }

  /// The item [u] seconds after its play, and the inventory with it.
  void _unlock(Canvas canvas, double u, double height, bool here) {
    final at = _at;
    if (at == null || u < 0 || !here) return;
    final from = RecapPlay.end(item, at, _face);
    void draw(Offset centre, double side) {
      canvas.save();
      canvas.translate(centre.dx, centre.dy);
      if (_face < 0) canvas.scale(-1, 1);
      stage.sprite(canvas, stage.art.items[item]!,
          Rect.fromCenter(center: Offset.zero, width: side, height: side));
      canvas.restore();
    }

    // No slot for it in this total: it stays where the play left it.
    if (_slot < 0) return draw(from, RecapPlay.side(item));
    final calm = RecapMotion.calm;
    final shown = calm
        ? recapSpan(u, 0, 0.4) * (1 - recapSpan(u, _goes, _gone))
        : Curves.easeOutCubic.transform(recapSpan(u, _drops, _down)) *
            (1 - Curves.easeInCubic.transform(recapSpan(u, _goes, _gone)));
    final places = slots(height);
    final slot = places[_slot];
    final pop =
        Offset(at.dx.clamp(56.0, RecapDimens.designWidth - 56), at.dy - 178);
    final rise = Curves.easeInOutCubic.transform(recapSpan(u, 0, _popped));
    final fly = Curves.easeInOutCubic.transform(recapSpan(u, _flies, _lands));
    var centre = Offset.lerp(from, pop, rise)!;
    var side = RecapPlay.side(item) + (_large - RecapPlay.side(item)) * rise;
    if (fly > 0) {
      final to = recapSlotCentre(slot);
      final bend = Offset(pop.dx, to.dy + (pop.dy - to.dy) * 0.35);
      centre = Offset.lerp(
          Offset.lerp(pop, bend, fly), Offset.lerp(bend, to, fly), fly)!;
      side = _large + (recapSlotArt(slot.width) - _large) * fly;
    }
    final flying = !calm && u < _lands;
    if (flying) {
      recapRays(canvas, centre, item,
          t: stage.world.clock, alpha: recapSpan(u, 0, 0.3) * (1 - fly));
    }
    if (shown > 0) {
      RecapSound.current?.cardOpen();
      canvas.save();
      // Down from the top like a toast, and back.
      final bottom = places.last.bottom + 12;
      if (!calm) canvas.translate(0, -bottom * (1 - shown));
      final alpha = calm ? shown : 1.0;
      recapItemPanel(canvas, places, alpha: alpha);
      for (var i = 0; i < places.length; i++) {
        recapSlot(
            canvas,
            stage.art.items[_items[i]]!,
            places[i],
            i < _slot
                ? RecapSlot.found
                : (i == _slot && !flying
                    ? RecapSlot.active
                    : RecapSlot.missing),
            alpha: alpha,
            lit: true);
      }
      if (!calm) _glow(canvas, slot, recapSpan(u, _lands, _landed));
      canvas.restore();
    }
    if (flying) draw(centre, side);
  }

  /// Its slot lights up once, with a few pixel sparkles.
  void _glow(Canvas canvas, Rect slot, double p) {
    if (p <= 0 || p >= 1) return;
    final light = sin(pi * p);
    final reach = slot.width;
    canvas.drawCircle(
        slot.center,
        reach,
        Paint()
          ..shader = RadialGradient(colors: [
            const Color(0xFFFFE27A).withValues(alpha: 0.7 * light),
            const Color(0x00FFE27A),
          ]).createShader(Rect.fromCircle(center: slot.center, radius: reach)));
    final paint = Paint()
      ..isAntiAlias = false
      ..color = const Color(0xFFFFD562).withValues(alpha: 1 - p * p);
    for (var i = 0; i < 6; i++) {
      final a = i * pi / 3 + 0.4;
      final spot =
          slot.center + Offset(cos(a), sin(a)) * reach * (0.55 + 0.45 * p);
      canvas.drawRect(
          Rect.fromCenter(center: spot, width: 6, height: 2), paint);
      canvas.drawRect(
          Rect.fromCenter(center: spot, width: 2, height: 6), paint);
    }
  }

  void dispose() {
    _stat.dispose();
    _block.dispose();
    _dialog.dispose();
  }
}
