"""Assam's painted depth layers (misty hills, the Brahmaputra, Kaziranga
grass) and the medal sticker. Run: python3 tool/recap_assam_art.py"""
import math, os, random, struct, zlib

ART = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
                   "assets/recap")
W, H = 358, 726


def rgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) + (255,)


def save(name, grid, width, height, top=0, scale=1):
    raw = bytearray()
    for y in range(top, height):
        row = bytearray()
        for x in range(width):
            row += bytes(grid.get((x, y), (0, 0, 0, 0))) * scale
        raw += (b"\0" + row) * scale

    def chunk(t, d):
        return (struct.pack(">I", len(d)) + t + d +
                struct.pack(">I", zlib.crc32(t + d)))

    head = struct.pack(">IIBBBBB", width * scale, (height - top) * scale,
                       8, 6, 0, 0, 0)
    with open(os.path.join(ART, name), "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", head) +
                chunk(b"IDAT", zlib.compress(bytes(raw), 9)) + chunk(b"IEND", b""))


def box(g, x, y, w, h, c, wide=W):
    x, y = int(x) // 2 * 2, int(y) // 2 * 2
    for j in range(y, y + int(h)):
        for i in range(x, x + int(w)):
            if 0 <= j < H:
                g[i % wide, j] = c


def ridge(g, top, colour, lip, foot):
    for x in range(0, W, 2):
        y = int(top(x)) // 4 * 4
        box(g, x, y, 2, foot - y, colour)
        box(g, x, y, 2, 4, lip)


def waves(base, a, b):
    """Rolling hills that meet themselves where the tile repeats."""
    turn = 2 * math.pi / W
    return lambda x: (base + a * math.sin(x * turn * 2)
                      + b * math.sin(x * turn * 5 + 1))


def layers():
    # Misty blue-green hills, two ranges.
    far = {}
    ridge(far, waves(386, 26, 9), rgb("8fb8bd"), rgb("a9cdcd"), 580)
    ridge(far, waves(424, 18, 7), rgb("6fa3a2"), rgb("8ab9b5"), 580)
    for y in (446, 462):
        for x in range(0, W, 2):
            if (x // 34) % 3 != 2:
                box(far, x, y, 2, 4, (214, 232, 232, 150))
    save("recap_depth_assam_far.png", far, W, H, top=340)

    # The wide river and its near bank.
    mid, rng = {}, random.Random("river")
    box(mid, 0, 466, W, 6, rgb("4f8a6e"))
    box(mid, 0, 472, W, 76, rgb("6c9fb0"))
    box(mid, 0, 472, W, 8, rgb("9cc4cb"))
    box(mid, 0, 530, W, 18, rgb("5c8ea2"))
    for _ in range(70):
        box(mid, rng.randrange(W), rng.randrange(484, 544),
            rng.choice((8, 14, 22)), 2,
            rgb(rng.choice(("b9d9dc", "86b5c0", "4f7f95"))))
    box(mid, 0, 548, W, 6, rgb("c9b98a"))
    box(mid, 0, 554, W, 40, rgb("5d8f4a"))
    save("recap_depth_assam_mid.png", mid, W, H, top=462)

    # Tall Kaziranga grass, pale plumes on top.
    grass, rng = {}, random.Random("grass")
    for _ in range(46):
        x, tall = rng.randrange(W), rng.randrange(22, 56)
        dark, light = rng.choice((("4c7d3b", "7fae4f"), ("5f8f3f", "9cc25c"),
                                  ("7a9a45", "c2cf72")))
        for blade, lean in ((-6, -1), (-2, 0), (2, 0), (6, 1)):
            h = tall - rng.randrange(0, 14)
            for step in range(0, h, 4):
                box(grass, x + blade + lean * (step // 16) * 2, 600 - step,
                    2, 4, rgb(light if step > h * 0.6 else dark))
        if tall > 40:
            box(grass, x - 2, 598 - tall, 4, 8, rgb("e6ddb4"))
    box(grass, 0, 596, W, 12, rgb("4c7d3b"))
    save("recap_depth_assam_backprops.png", grass, W, H, top=530)


def medal():
    """On the item stickers' grid: 24 pixels to a cell, 54 cells tall."""
    wide, tall, g = 40, 54, {}

    def cell(x, y, c):
        if 0 <= x < wide and 0 <= y < tall:
            g[x, y] = rgb(c)

    # Ribbon: two bands crossing down to the ring.
    for y in range(1, 24):
        for x in range(12):
            left = 5 + y // 2 + x
            right = wide - 1 - left
            edge = x in (0, 11) or y == 1
            cell(left, y, "7f1f28" if edge else
                 "f6604a" if 3 < x < 8 else "c23a3a")
            cell(right, y, "163e75" if edge else
                 "a7d5ff" if 3 < x < 8 else "2464b4")
    cx, cy = 19.5, 36.0
    for y in range(tall):
        for x in range(wide):
            d = math.hypot(x - cx, y - cy)
            if d > 17:
                continue
            lit = (x - cx) + (y - cy)
            if d > 15.8:
                c = "7a4d0c"
            elif d > 12:
                c = "ffe27a" if lit < -8 else "c98a16" if lit > 10 else "f6b82c"
            elif d > 10.6:
                c = "a96f12"
            else:
                c = "ffd34d" if lit < 4 else "f0ad24"
            cell(x, y, c)
    star = [(20, 27), (23, 33), (29, 34), (24.5, 38.5), (26, 45), (20, 41.5),
            (14, 45), (15.5, 38.5), (11, 34), (17, 33)]
    for y in range(tall):
        for x in range(wide):
            inside = False
            for (ax, ay), (bx, by) in zip(star, star[1:] + star[:1]):
                if (ay > y + .5) != (by > y + .5):
                    if x + .5 < ax + (y + .5 - ay) * (bx - ax) / (by - ay):
                        inside = not inside
            if inside:
                cell(x, y, "fff4d2" if x + y < 58 else "ffe08a")
    # A glint on the rim.
    for x, y in ((8, 29), (9, 28), (9, 29), (10, 27), (11, 26), (8, 30)):
        cell(x, y, "fffdf0")
    save("recap_medal.png", g, wide, tall, scale=24)


layers()
medal()
