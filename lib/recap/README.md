# Recap 2026 (prototype)

Year-end recap told as stories: Torty walks between two stops, a welcome and the total steps, and collects a sneaker sticker.
Figma: https://www.figma.com/design/Q9pVKhRUXqvkMQLyT7H3KN/Recap-%7C-2026-Koshiqa

## Entry point
`RecapStoryScreen(firstName: ..., direction: ..., bodyFont: ...)`. The last two default to `RecapConfig`.

## API contract (proposed)
`GET recap/v1/summary` with `xUserId`, no body. Samples: `data/mock/recap_mock_data.dart`.
`percentile` is the share of Koshiqa walkers the user walked more than. 90 and above is a gold sticker, 50 and above silver, below that bronze. Zero or missing steps shows the empty state.

## Analytics
- `recap_page_viewed` {page}: each time a story page is shown
- `recap_closed`: close button

## Assets
`assets/recap/`: Torty walk, jump, LCD and portrait frames; sneakers in three tiers; sticker slot; sparkle; footprints; clouds; hills, skyline, trees, ground; milestone; platform; close icon. All are written by `tool/recap_art/export.py` (not delivered).

## Packages
provider, get_it, dartz, intl, flutter_svg, google_fonts, shimmer

## Fonts: need approval
Pixelify Sans, DotGothic16, Press Start 2P and Space Grotesk are not on the app's approved list. They load through `google_fonts`. Font files are sandbox-only.

## Handoff
Remove the direction toggle (`RecapVisualDirection`), the two unused scenes and their assets, and the Space Grotesk body font toggle.

## Mock-only and known gaps
- Data is mocked (`RecapConfig.useMockData`).
- The bottom-half line ("That's a lot of moving") is placeholder copy.
- The screen shows the `firstName` passed in, not the one in the response.
- Empty, error and loading designs are guesses.
- The other three sticker slots in direction B are empty until those screens exist.
