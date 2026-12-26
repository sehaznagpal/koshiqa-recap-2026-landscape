import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_strings.dart';
import 'package:koshiqa/recap/constants/recap_timings.dart';
import 'package:koshiqa/recap/constants/recap_type.dart';
import 'package:koshiqa/recap/domain/entities/recap_data_entity.dart';
import 'package:koshiqa/recap/presentation/art/recap_art.dart';
import 'package:koshiqa/recap/presentation/art/recap_stage.dart';
import 'package:koshiqa/recap/presentation/audio/recap_sound.dart';
import 'package:koshiqa/recap/presentation/controllers/recap_keys.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_dialog.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_find.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_item_stat.dart';
import 'package:koshiqa/recap/presentation/scenes/recap_script.dart';
import 'package:koshiqa/recap/presentation/type/recap_block.dart';

/// The one thing that happens at every item, in every chapter: its stat enters
/// as any stat does, it floats up to him, he plays with it and Torty says what
/// he has unlocked.
///
/// Times are seconds since he arrived beside it.
class RecapItemShow {
  RecapItemShow(this.item, RecapDataEntity data, this.stage, double textScale,
      {this.plants = 2}) {
    _stat = RecapItemStat(item, data,
        tone: () => _tone, clock: () => stage.world.clock);
    _dialog = RecapDialog(
        RecapCue(RecapBeat.talk(said(item)), _says(item, plants),
            double.infinity),
        stage,
        textScale);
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

  /// Where it was as he played with it, and how he faced.
  Offset? _at;
  double _face = 1;

  /// From his arrival until it leaves the ground.
  static const double lifts = 0.15;

  /// Until the play is over.
  static double played(RecapItem item, [int plants = 2]) =>
      lifts + RecapPlay.done(item, plants: plants);

  static double _says(RecapItem item, int plants) => played(item, plants) + 0.2;

  /// Until all of it has happened and the screen can wait for its tap.
  static double settled(RecapItem item, [int plants = 2]) =>
      _says(item, plants) + recapTalkLength(said(item)) + RecapTimings.settled;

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
  void advance(
      double previous, double now, double leaveAt, RecapKeys keys) {
    bool crossed(double at) => previous < at && now >= at && at < leaveAt;
    if (crossed(lifts)) keys.cue(RecapKey.o);
    if (crossed(played(item, plants))) keys.buzz();
    _dialog.sound(previous, now, leaveAt, keys);
  }

  void paintStat(Canvas canvas, double s, double height, double leaveAt,
      RecapTone tone) {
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

  /// What goes over everything once the play is over: the item and what Torty
  /// says, [head] across the screen.
  void paintOver(Canvas canvas, double s, double height, double leaveAt,
      {required double head}) {
    final done = played(item, plants);
    final sound = RecapSound.current;
    if (s < leaveAt &&
        (sound?.crossed(('item', item), s, done) ?? false)) {
      sound!.collected(item.name);
    }
    final at = _at;
    if (at != null && s >= done && s < leaveAt) {
      stage.item(canvas, item, RecapPlay.end(item, at, _face),
          RecapPlay.side(item));
    }
    _dialog.paint(canvas, s, height, leaveAt, head: head);
  }

  void dispose() {
    _stat.dispose();
    _block.dispose();
    _dialog.dispose();
  }
}
