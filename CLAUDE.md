## Recap UI rules

### Type system (this wins over any older rule below)

- Every text has a `RecapRole` from `lib/recap/constants/recap_type.dart`
  (sizes in the 358 wide Figma units); every gap comes from `RecapSpace`.
  Stat text is a list of `RecapPart`s laid out by
  `presentation/type/recap_block.dart`; single lines use `RecapSet`. Never
  lay out a `TextPainter` by hand. The share card keeps its Figma art.
- Everything is centred, its middle 30% down, at most 312 wide.
- Highlights are only: the main number's coloured box; a white box for "with
  one step.", "your first contest.", "It's okay.", "What a year, Meera.",
  "came right back" and "everything"; and no box for "30.4 billion" (glow)
  and "the best in you" (deep purple).
- Torty stands in the centre on stat screens, and at 24% for item moments and
  Side stuff. His bubble is centred above him, with no name tag or arrow.
- Text rises from behind a mask (500ms, cubic .22 1 .36 1, 70ms apart), boxes
  open on a soft spring, exits slide left in 280ms, and each screen has one
  signature move (`RecapEnter`). Cards use the shared rise only.
- No cloud, sun, star or weather behind words or the chapter's name.

### All chapters

- A text group's position is set once, from its finished layout. It never
  shifts or re-centres when a later line arrives.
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

- Text must never lose words. Check every line of the string is drawn when
  wrapping (`RecapSet` splits it).
- A finished line must make sense with everything still on screen beside it.
- A screen doesn't need a punchline. Fewer words are better than an extra line.
- No italics, numbered lists or stair-stepped text.
- When the entry is simple, the exit can be the interesting part. Exits take
  0.6s at most.
- Never show the same idea twice, such as a sun beside a number acting as the
  sun.
- Each screen has one hero. Supporting details are clearly smaller, not nearly
  the same size.
- Neighbouring screens have different signature moves.
- Torty can talk while he walks. Never make people wait for talking and then
  walking.
- Walk frames never go above 18 a second.
- Walking and pickups are brisk. Only finished text gets a long hold.
- No typewriter (except Torty's dialog), bounce or spin, except an item doing
  what it does (the yo-yo spins). The crown floats down without bouncing. Hold 1s after the last
  line.
- No clouds, sun, kites or board behind text.
- One story = one tap. Related lines play by themselves.
- The hour screen (chapter 3) shows the real sky at that hour, India time:
  sunrise 5-8, high sun 8-16, sunset 16-19, rising moon and stars 19-5.
- Picked-up items get the item card. Normal stats never do. The torch and the
  watering can have no card: they are shown being used.

### Contests (chapter 2)

- Items are shown doing what they do: a rocket launches, a yo-yo is played
  with.

### Community and Koshiqa (chapters 5 and 6)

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
- Both hill screens carry "Koshiqa, 2026" at the very top.
- The night sky is Figma `Q9pVKhRUXqvkMQLyT7H3KN` node `188:1415`: a plain
  navy to royal blue gradient, small square stars, the crescent top right and
  two flat stepped clouds that never pass behind text. Lanterns are the only
  warm colour, spread over the whole sky, none directly behind letters.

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

### Sound

- All sound goes through `presentation/audio/recap_sound.dart`; the audio
  package sits behind `RecapAudioEngine` in one sandbox file.
- Volumes, ducking and files: `assets/recap/sounds/recap_sounds.json`. Rebuild
  the files with `tool/recap_sounds.py` and list them in `SOUND_CREDITS.md`.
- Sounds are triggered by the animation that makes them, never by a timer.
- No sound for text appearing, dialog typing or "Tap to continue".

### Tap hint

The tap hint is one shared overlay in the player. Scenes never draw their own.

### Torty's dialog

One shared widget, `recap_dialog.dart`. Never draw his words any other way.

- The box hugs its longest finished line, 16px padding.
- Types letter by letter: 40ms a letter, a 350ms pause after `.` `?` or `,`,
  a slim blinking cursor until it ends. Typing is silent.
  Line breaks come from the full sentence.
- Opens at the full size of the message and never grows. The tail stays
  16 above his head.
- Opens and closes with a small quick scale from the tail.
- He keeps his expression: no mouth movement or new poses.

### Item card

- Same width and top on every card; height fits the content, 28px top and
  bottom, 24 at the sides, everything centred.
- Every item gets its own treatment and animation. A box is optional. When
  there is one, it uses the pixel outline (`recapFrame`): stepped corners, a
  light inner border and a dark outer line, around the card's own fill.
- Order: lead, hero, closing line, graphic, item, "You found:" and name,
  reason, "Together" line.
- The crown is its card's star: about 130 wide on the top edge, with sun rays
  from behind it over the sky and behind the card, never inside it.
