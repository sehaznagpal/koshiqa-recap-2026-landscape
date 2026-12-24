"""Pre-renders the depth layers as PNGs. The three Figma scenes are read from
their exported SVGs; the others are drawn here on the same 2 px grid.
Run: python3 tool/recap_depth_art.py <folder of <scene>_<layer>.svg>"""
import math, os, random, re, struct, sys, zlib

W, H, SPLIT = 358, 726, 656
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
                   "assets/recap")
LINE = "#2B1E33"
TINT = "#808080"  # recoloured in the app


def read(path):
    g = {}
    pattern = r'<path[^>]*? d="([^"]*)" fill="(#[0-9A-Fa-f]{6}|white)"([^>]*)>'
    for d, fill, rest in re.findall(pattern, open(path).read()):
        o = re.search(r'opacity="([\d.]+)"', rest)
        a = round(255 * float(o[1])) if o else 255
        fill = "#FFFFFF" if fill == "white" else fill
        for r in re.findall(r"M([\d.]+) ([\d.]+)H([\d.]+)V([\d.]+)H", d):
            x0, y0, x1, y1 = (int(float(v)) for v in r)
            for y in range(y0, y1):
                for x in range(x0, x1):
                    g[x, y] = (fill, a)
    return g


def png(name, g, top=None, bottom=H, left=0, right=W):
    if top is None:
        top = min((y for _, y in g), default=bottom - 1)
    raw = bytearray()
    for y in range(top, bottom):
        raw.append(0)
        for x in range(left, right):
            v = g.get((x, y))
            raw += bytes.fromhex(v[0][1:]) + bytes([v[1]]) if v else bytes(4)

    def chunk(t, d):
        return (struct.pack(">I", len(d)) + t + d +
                struct.pack(">I", zlib.crc32(t + d)))

    head = struct.pack(">IIBBBBB", right - left, bottom - top, 8, 6, 0, 0, 0)
    with open(os.path.join(OUT, f"recap_depth_{name}.png"), "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", head) +
                chunk(b"IDAT", zlib.compress(bytes(raw), 9)) + chunk(b"IEND", b""))


def props(scene, g):
    """One image to each thing, split where the columns are empty."""
    columns = sorted({x for x, _ in g})
    groups = []
    for x in columns:
        if groups and x - groups[-1][1] <= 6:
            groups[-1][1] = x
        else:
            groups.append([x, x])
    groups = sorted(groups, key=lambda s: s[0] - s[1])[:2]
    for i, (a, b) in enumerate(groups):
        own = {k: v for k, v in g.items() if a <= k[0] <= b}
        png(f"{scene}_prop{i}", own, left=a, right=b + 1, bottom=610)


def ground(scene, g):
    png(f"{scene}_path", {k: v for k, v in g.items() if k[1] < SPLIT},
        bottom=SPLIT)
    png(f"{scene}_front", {k: v for k, v in g.items() if k[1] >= SPLIT},
        top=SPLIT)


def figma(folder):
    for scene in ("open", "hyd", "hood"):
        layer = lambda n: read(os.path.join(folder, f"{scene}_{n}.svg"))
        for n in ("far", "mid", "haze"):
            png(f"{scene}_{n}", layer(n))
        ground(scene, layer("ground"))
        props(scene, layer("props"))


# The lands Figma does not have, on the same 2 px grid.

def box(g, x, y, w, h, c, a=255):
    x, y = int(x) // 2 * 2, int(y) // 2 * 2
    for j in range(y, y + int(h)):
        for i in range(x, x + int(w)):
            if 0 <= i < W and 0 <= j < H:
                g[i, j] = (c, a)


def ridge(g, top, c=TINT, foot=584):
    for x in range(0, W, 2):
        y = int(top(x)) // 4 * 4
        box(g, x, y, 2, foot - y, c)


def fade(g, start=520, end=584):
    for (x, y), (c, a) in list(g.items()):
        if y > start:
            g[x, y] = (c, round(a * (1 - 0.65 * (y - start) / (end - start))))


def outline(g):
    edge = {(x + dx, y + dy) for x, y in g
            for dx, dy in ((2, 0), (-2, 0), (0, 2), (0, -2))}
    for x, y in edge - set(g):
        if 0 <= x < W and 0 <= y < H:
            g[x, y] = (LINE, 255)
    return g


def path(scene, base, lip, fleck):
    g, rng = {}, random.Random(scene)
    box(g, 0, 576, W, 80, base)
    box(g, 0, 576, W, 6, lip)
    for _ in range(70):
        box(g, rng.randrange(0, W), rng.randrange(588, 650), rng.choice((4, 8)), 2,
            rng.choice((lip, fleck)))
    png(f"{scene}_path", g, bottom=SPLIT)


def front(scene, border, dark, tuft, tufts):
    g, rng = {}, random.Random(scene + "front")
    box(g, 0, SPLIT, W, H - SPLIT, dark)
    box(g, 0, SPLIT, W, 8, border)
    box(g, 0, SPLIT, W, 2, LINE)
    for i in range(tufts):
        x = i * W // tufts + rng.randrange(0, 12)
        y = SPLIT + rng.randrange(-6, 34)
        for row, half in enumerate((4, 8, 12, 10)):
            box(g, x - half, y + row * 4, half * 2, 4, tuft if row < 3 else border)
    png(f"{scene}_front", g, top=SPLIT - 8)


def prop(scene, index, g):
    g = outline(g)
    xs = [x for x, _ in g]
    box_left, box_right = min(xs), max(xs) + 1
    g.update({(x, 606): ("#2B1F33", 77) for x in range(box_left, box_right)})
    g.update({(x, 607): ("#2B1F33", 77) for x in range(box_left, box_right)})
    png(f"{scene}_prop{index}", g, left=box_left, right=box_right, bottom=610)


def haze(scene, like):
    png(f"{scene}_haze", like)


def drawn(like):
    wave = lambda base, a, p, q=0: lambda x: base + a * math.sin(x * p + q)

    # Assam: misty hills, stepped tea rows, a stilt hut.
    far, mid = {}, {}
    ridge(far, lambda x: 380 + 34 * math.sin(x * 0.026) + 16 * math.sin(x * 0.07))
    png("assam_far", far)
    for row in range(5):
        for x in range(0, W, 16):
            box(mid, x, 468 + row * 22 - (x // 16 % 2) * 4, 14, 16, TINT)
    box(mid, 0, 560, W, 24, TINT)
    for x in (232, 262, 292):
        box(mid, x, 440, 4, 40, TINT)
    box(mid, 224, 412, 80, 30, TINT)
    for i in range(6):
        box(mid, 216 + i * 8, 410 - i * 6, 96 - i * 16, 6, TINT)
    fade(mid)
    png("assam_mid", mid)
    haze("assam", like)
    path("assam", "#7A5A48", "#96725A", "#5E4438")
    front("assam", "#3F7D46", "#2C5A3E", "#5FA653", 11)

    # Madhya Pradesh: flat sandstone, a fort, sal trees.
    far, mid = {}, {}
    ridge(far, lambda x: 372 if 30 < x < 150 else (412 if 150 <= x < 250 else 440))
    for x in range(52, 132, 16):
        box(far, x, 356, 8, 16, TINT)
    box(far, 76, 340, 28, 32, TINT)
    png("mp_far", far)
    for x, top in ((28, 440), (96, 470), (182, 452), (256, 478), (326, 446)):
        box(mid, x - 3, top + 40, 6, 584 - top - 40, TINT)
        for row, half in enumerate((10, 18, 24, 26, 22, 16)):
            box(mid, x - half, top + row * 10, half * 2, 10, TINT)
    ridge(mid, wave(548, 6, 0.05))
    fade(mid)
    png("mp_mid", mid)
    haze("mp", like)
    path("mp", "#C98F4E", "#DDAA66", "#A8713A")
    front("mp", "#C9A24E", "#8A5A30", "#D9B45A", 16)
    stone = {}
    box(stone, 300, 578, 22, 28, "#B9B0BC")
    box(stone, 304, 570, 14, 8, "#D98A4A")
    prop("mp", 0, stone)

    # Your pattern: low hills and a line of trees.
    far, mid = {}, {}
    ridge(far, wave(448, 26, 0.022))
    png("pattern_far", far)
    for i, x in enumerate(range(10, W, 30)):
        top = 486 + (i * 13 % 28)
        box(mid, x - 2, top + 24, 4, 584 - top - 24, TINT)
        for row, half in enumerate((6, 12, 14, 10)):
            box(mid, x - half, top + row * 8, half * 2, 8, TINT)
    ridge(mid, wave(552, 6, 0.04, 2))
    fade(mid)
    png("pattern_mid", mid)
    haze("pattern", like)
    path("pattern", "#B98766", "#D3A67E", "#936650")
    front("pattern", "#7A6A3E", "#4E3A40", "#9A8A4A", 12)
    bench = {}
    for y, h in ((572, 6), (584, 6)):
        box(bench, 40, y, 52, h, "#B87A34")
    box(bench, 44, 590, 6, 16, "#74401A")
    box(bench, 82, 590, 6, 16, "#74401A")
    prop("pattern", 0, bench)
    lamp = {}
    box(lamp, 204, 532, 6, 74, "#4C6E78")
    box(lamp, 196, 514, 22, 18, "#FFD57A")
    box(lamp, 194, 510, 26, 4, "#4C6E78")
    prop("pattern", 1, lamp)

    # The Koshiqa hilltop: mountains, then the slope the lanterns rise from.
    far, mid = {}, {}
    ridge(far, lambda x: 344 + min(abs(x - 90), abs(x - 270) + 30) * 0.9)
    png("hill_far", far)
    ridge(mid, lambda x: 478 + x * 0.2 + 6 * math.sin(x * 0.07))
    fade(mid)
    png("hill_mid", mid)
    haze("hill", like)
    path("hill", "#4A4562", "#726C8B", "#362A55")
    front("hill", "#2C4A4E", "#1D2440", "#35606A", 12)
    lantern = {}
    box(lantern, 286, 570, 22, 26, "#F3923C")
    box(lantern, 290, 574, 14, 18, "#FFD57A")
    box(lantern, 290, 596, 14, 8, "#C75A1C")
    prop("hill", 0, lantern)


if __name__ == "__main__":
    figma(sys.argv[1])
    drawn(read(os.path.join(sys.argv[1], "open_haze.svg")))
