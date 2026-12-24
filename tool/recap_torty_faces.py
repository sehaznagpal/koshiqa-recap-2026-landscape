"""Sandbox only. Torty's extra faces: the happy pose with only the eyes and
mouth redrawn, on the same 64x80 grid. Run: python3 tool/recap_torty_faces.py"""
import os
from PIL import Image

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
                   "assets", "recap")

def rgb(h): return tuple(int(h[i:i+2], 16) for i in (0, 2, 4)) + (255,)
SKIN, EYE, WHITE, MOUTH, TONGUE, GOLD = map(
    rgb, ("B4D83A", "2A1608", "FFFDF4", "64220F", "FF8464", "FFD562"))
EYES = (22, 36)  # left edge of each eye

base = Image.open(f"{OUT}/recap_torty_happy.png").convert("RGBA")
base = base.resize((64, 80), Image.NEAREST)

def face(name, draw):
    im = base.copy()
    def box(x, y, w, h, c):
        for j in range(y, y + h):
            for i in range(x, x + w):
                im.putpixel((i, j), c)
    # Wipe the old eyes and mouth.
    for x in EYES:
        box(x, 16, 6, 8, SKIN)
    box(28, 26, 8, 4, SKIN)
    draw(box)
    im.resize((256, 320), Image.NEAREST).save(f"{OUT}/recap_torty_{name}.png")

def suspicious(box):
    for x in EYES:
        box(x - 1, 18, 8, 2, EYE)      # heavy lid
        box(x, 20, 6, 2, WHITE)
        box(x + 3, 20, 3, 3, EYE)      # pupil to one side
    box(28, 27, 9, 2, MOUTH)

def starstruck(box):
    for x in EYES:
        box(x, 15, 6, 10, EYE)
        box(x - 1, 17, 8, 6, EYE)
        box(x, 16, 3, 3, WHITE)
        box(x + 3, 21, 2, 2, WHITE)
        box(x + 4, 16, 1, 3, GOLD)
        box(x + 3, 17, 3, 1, GOLD)
    box(27, 26, 10, 3, MOUTH)
    box(29, 29, 6, 2, MOUTH)
    box(29, 28, 6, 2, TONGUE)

def proud(box):
    for x in EYES:
        box(x + 1, 19, 4, 2, EYE)      # closed, curved up
        box(x, 21, 2, 2, EYE)
        box(x + 4, 21, 2, 2, EYE)
    box(29, 28, 5, 2, MOUTH)
    box(34, 26, 2, 2, MOUTH)

# Your pattern's faces.
TEAR = rgb("7FC4F5")

def arc(box, x, y, up):
    """A closed eye, curved up (glad) or down (asleep)."""
    box(x + 1, y, 4, 2, EYE)
    box(x, y + (2 if up else -2), 2, 2, EYE)
    box(x + 4, y + (2 if up else -2), 2, 2, EYE)

def yawn(box):
    for x in EYES:
        arc(box, x, 20, False)
    box(28, 25, 8, 7, MOUTH)
    box(27, 26, 10, 5, MOUTH)
    box(29, 29, 6, 2, TONGUE)

def curious(box):
    for x in EYES:
        box(x, 15, 6, 9, EYE)
        box(x + 2, 19, 2, 2, WHITE)
    box(30, 27, 4, 4, MOUTH)

def zapped(box):
    for x in EYES:
        box(x - 1, 14, 8, 11, EYE)
        box(x, 15, 6, 9, WHITE)
        box(x + 2, 18, 2, 3, EYE)
    for i in range(6):
        box(26 + i * 2, 27 + (i % 2) * 2, 2, 2, MOUTH)

def dizzy(box):
    for x in EYES:
        for i in range(6):
            box(x + i, 17 + i, 1, 2, EYE)
            box(x + 5 - i, 17 + i, 1, 2, EYE)
    box(26, 26, 12, 2, MOUTH)
    box(28, 28, 8, 2, MOUTH)
    box(31, 30, 4, 2, TONGUE)

def sniff(box):
    for x in EYES:
        arc(box, x, 19, False)
    box(30, 26, 4, 3, MOUTH)

def scrunch(box):
    for side, x in enumerate(EYES):
        for i in range(4):
            px = x + i if side == 0 else x + 5 - i
            box(px, 17 + i, 2, 2, EYE)
            box(px, 23 - i, 2, 2, EYE)
    for i in range(5):
        box(27 + i * 2, 28 - (i % 2) * 2, 2, 2, MOUTH)

def teary(box):
    for x in EYES:
        box(x, 16, 6, 8, EYE)
        box(x, 17, 3, 3, WHITE)
        box(x + 3, 21, 2, 2, WHITE)
        box(x - 1, 24, 8, 2, TEAR)
    box(29, 28, 6, 2, MOUTH)
    box(27, 30, 2, 1, MOUTH)
    box(35, 30, 2, 1, MOUTH)

def hug(box):
    for x in EYES:
        arc(box, x, 19, True)
    box(28, 27, 8, 2, MOUTH)
    box(30, 29, 4, 2, TONGUE)
    box(EYES[0] - 1, 24, 2, 4, TEAR)

def wink(box):
    box(EYES[0], 17, 6, 7, EYE)
    box(EYES[0] + 1, 18, 2, 2, WHITE)
    arc(box, EYES[1], 20, True)
    box(29, 28, 6, 2, MOUTH)

for name, draw in (("wink", wink), ("suspicious", suspicious), ("starstruck", starstruck),
                   ("proud", proud), ("yawn", yawn), ("curious", curious),
                   ("zapped", zapped), ("dizzy", dizzy), ("sniff", sniff),
                   ("scrunch", scrunch), ("teary", teary), ("hug", hug)):
    face(name, draw)
