import 'package:flutter/painting.dart';
import 'package:koshiqa/recap/constants/recap_type.dart';

/// What stands behind a line: the coloured box of a main number, or the white
/// box of the few phrases that have one.
enum RecapFill { none, colour, white }

/// Which of the tone's inks a line takes. [glow] is the white of "30.4
/// billion" with its lantern light, and [deep] the heat map's purple.
enum RecapInkOf { main, soft, glow, deep }

/// How a line arrives. [rise] is the shared one; the rest are each screen's one
/// signature moment.
enum RecapEnter {
  rise,

  /// Word by word, like steps.
  words,

  /// Digits turning over, and the lighter, quicker turn.
  roll,
  quickRoll,

  /// Whole, on one soft spring.
  spring,

  /// The box sweeping open behind the phrase.
  sweep,

  /// Slower and softer, settling down into place.
  settle,

  /// From soft to sharp as its glow warms.
  blur,

  /// Alone in the middle first, then up to its place, softening, as the next
  /// thought comes.
  glide,

  /// Slow and calm, a line at a time.
  slow,

  /// The opening chapter's numbers, one clear move each: counting up, digits
  /// rolling into place, and the whole number growing.
  countUp,
  rollIn,
  grow,

  /// Fading in and up a little, as a number settles above it.
  fade,

  /// The number's page turning over inside its box.
  flip,
}

/// One line of a block, or a drawing that stands among them.
class RecapPart {
  const RecapPart(this.text, this.role,
      {this.at = 0,
      this.until = double.infinity,
      this.fill = RecapFill.none,
      this.ink = RecapInkOf.main,
      this.thought = false,
      this.enter = RecapEnter.rise,
      this.boxColour,
      this.onBoxColour,
      this.before,
      this.unit,
      this.gap})
      : boxed = false,
        smallest = null,
        art = null,
        artSize = Size.zero,
        shrinks = false;

  /// [art] paints from the top centre of its place, [since] its moment.
  const RecapPart.art(this.art, this.artSize,
      {this.at = 0,
      this.thought = false,
      this.text = '',
      this.shrinks = true,
      this.boxed = false,
      this.smallest,
      this.gap})
      : unit = null,
        before = null,
        role = RecapRole.label,
        fill = RecapFill.none,
        ink = RecapInkOf.main,
        enter = RecapEnter.rise,
        until = double.infinity,
        boxColour = null,
        onBoxColour = null;

  final String text;
  final RecapRole role;
  final double at, until;
  final RecapFill fill;
  final RecapInkOf ink;

  /// Set 32 from what is above, as a thought of its own.
  final bool thought;
  final RecapEnter enter;

  /// Where a screen's coloured box is not the tone's.
  final Color? boxColour, onBoxColour;

  /// What a flipping number turns over from.
  final String? before;

  /// A word inside a counted number's box, after its digits.
  final String? unit;

  /// The space above it, where it is not the usual one.
  final double? gap;

  /// A drawing with its own highlight box.
  final bool boxed;

  /// Set on a drawing that gives way to this share of itself before any gap
  /// does.
  final double? smallest;

  /// Whether a drawing may be made smaller on a short screen. Words never are.
  final bool shrinks;

  final void Function(Canvas canvas, double since)? art;
  final Size artSize;
}
