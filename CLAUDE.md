## Recap UI rules

Apply these to every chapter. They live in the shared widgets:
`lib/recap/presentation/scenes/recap_stat_view.dart` (stat text block) and
`recap_item_card.dart` (item card). Use those rather than drawing text by hand.

### Text

- Type lives only in `lib/recap/constants/recap_type.dart`: six chapters, three
  roles (Subheading, Display, Body). No text styles inside screens.
- One Display per screen, never above 72; numbers shrink to fit, never wrap.
- Text block centred, starting 60px down, 32px side margins. Body max 3 lines,
  no word alone on the last line.
- Display motion per chapter is in `recap_headline.dart`. No typewriter (except
  Torty's dialog), bounce or spin.
- No boxes or outlines behind text; switch dark/light to suit the sky.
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
