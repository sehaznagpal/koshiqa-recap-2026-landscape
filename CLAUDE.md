## Recap UI rules

Apply these to every chapter. They live in the shared widgets:
`lib/recap/presentation/scenes/recap_stat_view.dart` (stat text block) and
`recap_item_card.dart` (item card). Chapters 5 and 6 use `recap_sky_group.dart`
(a centred column). Use those rather than drawing text by hand.

### All chapters

- A text group's position is set once, from its finished layout. It never
  shifts or re-centres when a later line arrives.
- A small word never sits on the baseline beside a big number, except "31,240
  steps.", "12K Club.", "62 days." and "64 days,". Use STACK (the word, 32,
  centred under the number, 70, visible gap 12) or MIDDLE (the word, 32, beside
  the number, vertically centred on the number's height).
- The next thing starts only when the previous action has visibly finished.
- A chapter opened on its own starts in its own sky and light, never in plain
  blue first.

### Chapters 1 and 2: motion

1. Never hold an empty gap for something that comes later. What is visible
   always looks like a finished, correctly spaced layout. If something arrives
   between two things, they glide apart (0.4s, easeInOutCubic).
2. Boxes open sized to what is in them. Only the rocket, yo-yo, crown and
   backpack cards grow: the bottom edge glides down 0.4s and the new line
   appears in the new space (the closing line 32 above it on the rocket and
   crown, 24 on the yo-yo). Everywhere else every line is there from the start.
3. Movements share one easing. Nothing pops, jumps or
   blinks. No bounce on text.
4. Torty walks right, so text always leaves to the left.
5. Snow, rain, petals and leaves are painted behind text, never over it.
6. Text stays in open sky: the lowest line ends at least 16 above the tallest
   building, tree or board behind it. Move the whole group up to fit.

### Journeys and side stuff

- Journeys between places are one continuous camera move. No expanding circles,
  blurs or cuts.
- An item is drawn once. If the art is already a pair, never duplicate it.
- To enter a place, Torty walks into it and passes behind its front edge. The
  place stands still and the camera follows him in (`recap_tunnel.dart`).
- Backgrounds never slide in as walls or curtains.
- In side stuff the camera only moves vertically and Torty zigzags between
  platforms. This is the exception to the 24% rule: everything tied to him
  follows where he is, and he and his item are mirrored on the right.

### Text

- Jokes and asides stay small, one line, never their own beat.
- Counts finish within 1s.
- Dates and labels belong on the graphic they describe, not in an extra
  sentence.
- Never say in text what the animation has just shown.
- Anything Torty says in the first person goes in his dialog box, not in the
  stat text.

- Fonts come only from the `RecapType` roles and sizes from `RecapLayout`, both
  in `lib/recap/constants/recap_type.dart`. No layout may depend on a font.
- Stat screens pick a `layout` on `RecapStat`, drawn by
  `scenes/recap_layouts.dart`: one thought, highlight, lockup, in scene, count.
- Text must never lose words. Check every line of the string is drawn when
  wrapping (split with `RecapInkLine.split`, never `getLineBoundary`).
- A finished line must make sense with everything still on screen beside it.
- Lead, hero and punchline, where there are these, differ by size, colour and
  treatment. Never one ink for a whole screen, except in Contests (see below).
- A screen doesn't need a punchline. Fewer words are better than an extra line.
- Supporting text sits close to its group and shares its edge.
- Words are never larger than 32. Only bare numbers use 56 or 70.
- No italics, numbered lists or stair-stepped text.
- When the entry is simple, the exit can be the interesting part. Exits take
  0.6s at most.
- No two stat screens in a row share a layout.
- Never show the same idea twice, such as a sun beside a number acting as the
  sun.
- Gaps are optical: baseline to the next line's x-height or cap height,
  ignoring commas and descenders (`optical` on `RecapRow`). Usually 12 within a
  sentence (18 in Contests) and 32 before the punchline.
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
- No typewriter (except Torty's dialog), bounce or spin, except an item doing
  what it does (the yo-yo spins). The crown floats down without bouncing. Hold 1s after the last
  line.
- Solid blocks, strips and pills behind text are part of the layouts. In
  Contests only "It's okay." has one.
- No clouds, sun, kites or board behind text.
- Whenever Torty stops, his centre is at 24% of the screen width, fully
  visible, in every scene and behind every card (`RecapDimens.tortyX`). Fit
  boards and props around him (board right, Torty left, item between, nothing
  overlapping); never move the camera or Torty to make room.
- One story = one tap. Related lines play by themselves.
- The hour screen (chapter 3) shows the real sky at that hour, India time:
  sunrise 5-8, high sun 8-16, sunset 16-19, rising moon and stars 19-5.
- Picked-up items get the item card. Normal stats never do. The torch and the
  watering can have no card: they are shown being used.

### Contests (chapter 2)

- Uses chapter 1's fonts, navy text and centred layouts. No maroon text
  anywhere. Crimson is the only accent, never on Hyderabad's sky (the first
  contest's date sticker excepted).
- No blocks, strips, side bars or underlines on text in this chapter, except
  the crimson block behind "It's okay.".
- Items are shown doing what they do: a rocket launches, a yo-yo is played
  with.
- Closing lines use `RecapType.aside` (upright body face, 18) on one line.
  The rocket card's is the exception: display face, 26, gold.
- "You managed it all." (chapter 1) is always deep crimson `8A0E2E`, with no
  contrast fallback. Rolling month names are 20, semi-bold, the same crimson.

### Community and Koshiqa (chapters 5 and 6)

- Text is one centred column, sentence case, with no slow counting. It sits high
  in open sky and ends at least 24 above the rooftops, hills or Torty. These
  screens are all set the same way, and ignore the horizon centring rule.
- Two different landscapes are never on screen together, except the contest
  lands joined by their bridges.
- To move between other places, tilt up to the sky and come down at the next
  one, or go through the tunnel: street, up to the night, down onto the hill;
  hill, up to the morning, down onto chapter 1's open path.
- New ground is always drawn in the same pixel style as the existing lands. No
  flat shapes.
- Torty faces us whenever he stands still at the end of a screen.
- Never draw limbs on Torty. Use his poses.
- An effect must visibly cause the result: the flame touches, then it lights.
  The water falls, then it grows.
- Scatter stars, lanterns and trees randomly with a minimum distance, never by
  formula.
- Lights and props stay in their place. Nothing glows or slides along with
  Torty.
- No crowds, silhouettes or extra characters.
- Water, smoke and similar effects always start from a clearly visible object,
  away from Torty's body.
- Both hill screens carry a tiny "Koshiqa, 2026" at the very top, level with
  the middle of the moon (13, 70%), with at least 72 clear under it. No logo.
- The night sky is Figma `Q9pVKhRUXqvkMQLyT7H3KN` node `188:1415`: a plain
  navy to royal blue gradient, small square stars, the crescent top right and
  two flat stepped clouds that never pass behind text. Lanterns are the only
  warm colour, spread over the whole sky, none directly behind letters.
- On the hill, "30.4" is soft pink `FFB3D1`, the lead cream, and "billion
  steps." navy on a pink block (padding 6 by 3). "30.4" breathes a soft warm
  halo. On the trees' screen "24,664" is crimson and the other lines navy.

### Share card

- One template (`recap_ending_view.dart`) driven by a list of highlights
  (`constants/recap_highlights.dart`). New highlights only add an entry.
- It matches the Figma "Illustrated card". It only scales evenly: never
  squashed or cut.
- Text is live and shrinks to fit on one line. It never wraps.
- Controls never appear in the shared image (1080 by 1920, the finished card
  inside the console).

### Stickers

- Always exported with a transparent background, keeping the white outline.
  All four corners of `assets/recap/recap_<item>.png` must be fully transparent.

### Tap hint

The tap hint is one shared overlay in the player. Scenes never draw their own.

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
  line; then any graphic, 28px below the text, as support. On a growing card
  the closing line may sit below the graphic (the rocket), and the crown is
  worn on the top edge. An item being used
  may move inside the card (the yo-yo hangs in its own space above the text).
- The crown is its card's star: about 130 wide on the top edge, with sun rays
  from behind it over the sky and behind the card, never inside it.
- Words are centred on one card and left aligned on the next. The closing line
  is treated differently from the lead (a solid strip). Contests cards are
  always centred, with no strip.
