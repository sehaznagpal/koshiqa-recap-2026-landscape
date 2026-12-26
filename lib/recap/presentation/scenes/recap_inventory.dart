import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/domain/entities/recap_data_entity.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_pattern_view.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_script.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_side_view.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_village_view.dart';

/// The inventory: the item grid the unlock and the share card both draw.

const int recapItemsMost = 14;

/// Set from the link, as ?items=9, to try other totals.
int? recapItemLimit;

final Expando<List<RecapItem>> _found = Expando();

/// The items to be found, in the order they are reached: each keeps its slot.
List<RecapItem> recapCollection(RecapDataEntity data) {
  final all = _found[data] ??= _collect(data);
  return all
      .take((recapItemLimit ?? recapItemsMost).clamp(0, recapItemsMost))
      .toList();
}

List<RecapItem> _collect(RecapDataEntity data) {
  final items = <RecapItem>{};
  final side = recapSideItems(data);
  for (final spec in recapScript(data)) {
    if (spec.trophy != null) items.add(RecapItem.trophy);
    if (spec.leg case (final journey, _)) {
      items.addAll([for (final pickup in journey.pickups) pickup.item]);
    }
    if (spec.pattern == RecapBeatOfDay.bolt) items.add(RecapItem.bolt);
    if (spec.pattern == RecapBeatOfDay.shoe) {
      items.add(RecapItem.shoe);
      if (data.comebacks > 0) items.add(RecapItem.bandage);
    }
    if (spec.side case final step? when step < side.length) {
      items.add(side[step]);
    }
    if (spec.village == RecapVillageBeat.torch) items.add(RecapItem.torch);
    if (spec.village == RecapVillageBeat.can) {
      items.add(RecapItem.wateringCan);
    }
  }
  return items.toList();
}

/// How many slots stand in each row: one row up to 7, then two split evenly,
/// the odd one on top.
List<int> recapItemRows(int count) {
  final n = min(count, recapItemsMost);
  if (n <= 0) return const [];
  return n <= 7 ? [n] : [(n + 1) ~/ 2, n ~/ 2];
}

/// Each slot's place, every row centred on [centre] across, from [top] down.
List<Rect> recapItemSlots(int count,
    {required double centre,
    required double top,
    required double side,
    double across = 6,
    double down = 6}) {
  return [
    for (final (row, n) in recapItemRows(count).indexed)
      for (var i = 0; i < n; i++)
        Rect.fromLTWH(
            centre - (n * side + (n - 1) * across) / 2 + i * (side + across),
            top + row * (side + down),
            side,
            side),
  ];
}

/// An item being unlocked, one already found, or one still to come.
enum RecapSlot { active, found, missing }

/// The art's size in a slot [side] wide.
double recapSlotArt(double side) => side * 32 / 38;

/// Its art sits a pixel above the middle of its slot.
Offset recapSlotCentre(Rect slot) => slot.center - const Offset(0, 1);

void recapSlot(Canvas canvas, ui.Image art, Rect slot, RecapSlot state,
    {double alpha = 1, bool lit = false}) {
  final paint = Paint()..isAntiAlias = false;
  void fill(Rect r, int colour) =>
      canvas.drawRect(r, paint..color = Color(colour).withValues(alpha: alpha));
  final side = slot.width;
  // The one being unlocked stands on a lighter slot.
  fill(slot,
      lit && state == RecapSlot.active ? 0xFFFFE9BC : 0xFFEBCB92);
  fill(Rect.fromLTWH(slot.left, slot.top, side, 2), 0xFFC99A5B);
  fill(Rect.fromLTWH(slot.left, slot.top, 2, side), 0xFFC99A5B);
  fill(Rect.fromLTWH(slot.left, slot.bottom - 2, side, 2), 0xFFFFF3D6);
  fill(Rect.fromLTWH(slot.right - 2, slot.top, 2, side), 0xFFFFF3D6);
  final shown = alpha *
      switch (state) {
        RecapSlot.active => 1.0,
        RecapSlot.found => 0.3,
        RecapSlot.missing => 0.2,
      };
  canvas.drawImageRect(
      art,
      Rect.fromLTWH(0, 0, art.width.toDouble(), art.height.toDouble()),
      Rect.fromCenter(
          center: recapSlotCentre(slot),
          width: recapSlotArt(side),
          height: recapSlotArt(side)),
      Paint()
        ..filterQuality = FilterQuality.none
        ..isAntiAlias = false
        ..color = const Color(0xFF000000).withValues(alpha: shown)
        ..colorFilter = switch (state) {
          RecapSlot.missing =>
            const ColorFilter.mode(Color(0xFF1E1A22), BlendMode.srcIn),
          RecapSlot.found => _muted,
          RecapSlot.active => null,
        });
  if (state != RecapSlot.found) return;
  // Flat glass over it, with light along its top and left.
  void glass(Rect r, Color colour) => canvas.drawRect(
      r, paint..color = colour.withValues(alpha: colour.a * alpha));
  final inside = slot.deflate(2);
  glass(inside, const Color(0x59F9ECD9));
  glass(Rect.fromLTWH(inside.left, inside.top, inside.width, 1),
      const Color(0xD9FFFFFF));
  glass(Rect.fromLTWH(inside.left, inside.top + 1, 1, inside.height - 1),
      const Color(0xD9FFFFFF));
}

/// Most of the colour taken out.
const ColorFilter _muted = ColorFilter.matrix([
  0.41, 0.54, 0.05, 0, 0, //
  0.16, 0.79, 0.05, 0, 0, //
  0.16, 0.54, 0.30, 0, 0, //
  0, 0, 0, 1, 0, //
]);

/// The panel that hugs [slots], in the share card's paper and ink.
void recapItemPanel(Canvas canvas, List<Rect> slots, {double alpha = 1}) {
  final hugged = slots.reduce((a, b) => a.expandToInclude(b)).inflate(4);
  final paint = Paint()..isAntiAlias = false;
  void stepped(Rect r, double step, int colour) {
    paint.color = Color(colour).withValues(alpha: alpha);
    canvas.drawPath(
        Path()
          ..addRect(
              Rect.fromLTRB(r.left + step, r.top, r.right - step, r.bottom))
          ..addRect(
              Rect.fromLTRB(r.left, r.top + step, r.right, r.bottom - step)),
        paint);
  }

  final box = hugged.inflate(3);
  stepped(box.shift(const Offset(3, 4)), 4, 0xFFE6B796);
  stepped(box, 4, 0xFF1E1A22);
  stepped(hugged, 2, 0xFFF9ECD9);
}
