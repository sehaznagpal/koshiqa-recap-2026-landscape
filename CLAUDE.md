## Recap UI rules

Apply these to every chapter. They live in the shared widgets:
`lib/recap/presentation/scenes/recap_stat_view.dart` (stat text block) and
`recap_item_card.dart` (item card). Use those rather than drawing text by hand.

### Text

- Fonts come only from the `RecapType` roles and sizes from `RecapLayout`, both
  in `lib/recap/constants/recap_type.dart`. No layout may depend on a font.
- Stat screens pick a `layout` on `RecapStat`, drawn by
  `scenes/recap_layouts.dart`: one thought, highlight, lockup, in scene, count.
- Text must never lose words. Check every line of the string is drawn when
  wrapping (split with `RecapInkLine.split`, never `getLineBoundary`).
- A finished line must make sense with everything still on screen beside it.
- Lead, hero and punchline always differ by size, colour and treatment. Never
  one ink for a whole screen.
- No two stat screens in a row share a layout.
- Never show the same idea twice, such as a sun beside a number acting as the
  sun.
- Gaps are optical: baseline to the next line's x-height or cap height,
  ignoring commas and descenders (`optical` on `RecapRow`). Usually 12 within a
  sentence and 32 before the punchline.
- Each screen has one hero. Supporting details are clearly smaller, not nearly
  the same size.
- Two screens in a row never use the same treatment, such as a filled block.
- Torty can talk while he walks. Never make people wait for talking and then
  walking.
- Walk frames never go above 18 a second.
- Lines about one stat sit in one tight group with one shared edge.
- No purple text or blocks. Chapter 1 uses navy, crimson and cream only.
- Heroes are large and need 3:1 contrast; other text 4.5:1.
- No number above 70, or 56 with more than 4 characters.
- Cards and plates never touch Torty, raised hands included.
- Walking and pickups are brisk. Only finished text gets a long hold.
- Text block centred between the top of the screen and the horizon, above any
  welcome board. No word alone on the last line. Numbers never wrap.
- No typewriter (except Torty's dialog), bounce or spin. Hold 1s after the last
  line.
- Solid blocks, strips and pills behind text are part of the layouts.
- No clouds, sun, kites or board behind text.
- Whenever Torty stops, his centre is at 24% of the screen width, fully
  visible, in every scene and behind every card (`RecapDimens.tortyX`). Fit
  boards and props around him (board right, Torty left, item between, nothing
  overlapping); never move the camera or Torty to make room.
- One story = one tap. Related lines play by themselves.
- Picked-up items get the item card. Normal stats never do.

### Stickers

- Always exported with a transparent background, keeping the white outline.
  All four corners of `assets/recap/recap_<item>.png` must be fully transparent.

### Torty's dialog

One shared widget, `recap_dialog.dart`. Never draw his words any other way.

- The box hugs its longest finished line, maximum 300 wide, 16px padding; text, tag, arrow and tail are laid out from the
  box, never from the screen.
- Types letter by letter: 40ms a letter, a 350ms pause after `.` `?` or `,`,
  a slim blinking cursor until it ends, a soft tick on every second letter.
  Line breaks come from the full sentence.
- Opens at the full size of the message and never grows. The bottom edge and
  tail stay just above his head; the TORTY tag rides the top edge.
- Opens and closes with a small quick scale from the tail.
- He keeps his expression: no mouth movement or new poses.
- The arrow, and the console arrow keys, only after the last letter, and the
  arrow only when a tap is needed. Otherwise hold the finished text 2.5s.

### Item card

- Same width and same top position on every card; height fits the content.
  28px inner padding, no empty areas.
- Every item gets its own treatment and animation. A box is optional. When
  there is one, it uses the pixel outline (`recapFrame`): stepped corners, a
  light inner border and a dark outer line, around the card's own fill.
- Order: item art breaking out of the top edge, centred; top line; hero; closing
  line; then any graphic, 28px below the text, as support.
- Words are centred on one card and left aligned on the next. The closing line
  is treated differently from the lead (a solid strip).
