## Recap UI rules

Apply these to every chapter. They live in the shared widgets:
`lib/recap/presentation/scenes/recap_stat_view.dart` (stat text block) and
`recap_item_card.dart` (item card). Use those rather than drawing text by hand.

### Text

- Every screen has at most: top line, hero, closing line. All centred.
- Top line: Space Grotesk Medium 20px. Closing line: Regular 16px.
- Number hero on the open scene: slanted pixel number, one fixed size
  everywhere, including percentages (the size at which "43,12,480" fills about
  84% of the screen width). No auto-scaling.
- Statement hero: Space Grotesk Bold 40px, always this size.
- Card hero: Space Grotesk Bold, numbers 64px, statements 36px.
- Gaps: 14px top line to hero, 14px hero to closing line, measured from the
  visible letters, not the font's line height.
- The top line starts at the same height on every screen.
- Balance line breaks. Never leave a single word alone on the last line.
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

- Fixed width, 16px padding; text, tag, arrow and tail are laid out from the
  box, never from the screen.
- Types word by word: 180ms a word, a 350ms pause after `.` `?` or `,`, each
  word a quick fade with no bounce. Line breaks come from the full sentence.
- Starts one line tall and grows upwards a line at a time (150ms). The bottom
  edge and tail stay just above his head; the TORTY tag rides the top edge.
- Opens and closes with a small quick scale from the tail.
- He keeps his expression: no mouth movement or new poses.
- The arrow, and the console arrow keys, only after the last word, and the
  arrow only when a tap is needed. Otherwise hold the finished text 2.5s.

### Item card

- Same width and same top position on every card; height fits the content.
  28px inner padding, no empty areas.
- Every item gets its own treatment and animation. A box is optional. When
  there is one, it uses the pixel outline (`recapFrame`): stepped corners, a
  light inner border and a dark outer line, around the card's own fill.
- Order: item art breaking out of the top edge, centred; top line; hero; closing
  line; then any graphic, 28px below the text, as support.
