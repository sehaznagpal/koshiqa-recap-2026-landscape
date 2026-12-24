"""Recolours the open land's depth layers for winter and for spring.
Run: python3 tool/recap_season_art.py"""
import os, random, struct, zlib

ART = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
                   "assets/recap")
LAYERS = ("far", "mid", "haze", "path", "front", "backprops")


def load(layer):
    data = open(os.path.join(ART, f"recap_depth_open_{layer}.png"), "rb").read()
    i, body = 8, b""
    while i < len(data):
        n = struct.unpack(">I", data[i:i + 4])[0]
        kind, chunk = data[i + 4:i + 8], data[i + 8:i + 8 + n]
        if kind == b"IHDR":
            w, h = struct.unpack(">II", chunk[:8])
        if kind == b"IDAT":
            body += chunk
        i += 12 + n
    raw, row = zlib.decompress(body), w * 4 + 1
    grid = {}
    for y in range(h):
        for x in range(w):
            p = raw[y * row + 1 + x * 4:y * row + 5 + x * 4]
            if p[3]:
                grid[x, y] = (tuple(p[:3]), p[3])
    return w, h, grid


def save(name, w, h, grid):
    raw = bytearray()
    for y in range(h):
        raw.append(0)
        for x in range(w):
            v = grid.get((x, y))
            raw += bytes(v[0]) + bytes([v[1]]) if v else bytes(4)

    def chunk(t, d):
        return (struct.pack(">I", len(d)) + t + d +
                struct.pack(">I", zlib.crc32(t + d)))

    head = struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)
    with open(os.path.join(ART, f"recap_depth_{name}.png"), "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", head) +
                chunk(b"IDAT", zlib.compress(bytes(raw), 9)) + chunk(b"IEND", b""))


def rgb(value):
    return tuple(int(value[i:i + 2], 16) for i in (0, 2, 4))


def ramp(colour, dark, light):
    """Keeps the drawing's light and shade, between two new colours."""
    r, g, b = colour
    t = (0.3 * r + 0.59 * g + 0.11 * b) / 255
    t = min(1, max(0, (t - 0.25) / 0.7))
    return tuple(round(a + (b - a) * t) for a, b in zip(rgb(dark), rgb(light)))


def tops(grid, depth):
    """The pixels within [depth] of an open top edge."""
    return [(x, y) for (x, y) in grid
            if y >= depth and (x, y - depth) not in grid]


# Path and front edge, colour by colour.
SNOW = {"d9b27c": "e6eefa", "bf9560": "c6d6ee", "f6ddae": "ffffff",
        "ebcb98": "d8e4f5", "5fa653": "ffffff", "35703f": "d3e0f3",
        "2c5a3e": "b8caea", "3f7d46": "c2d3ee", "4c9550": "cbdaf1",
        "fff6dc": "ffffff", "f6c945": "eef4ff", "f79ab8": "b8caea"}
BLOOM = {"d9b27c": "dcb684", "5fa653": "8ccc62", "35703f": "4f9a4c",
         "2c5a3e": "3d8048", "3f7d46": "5aa84f", "4c9550": "69b556",
         "f6c945": "ffd5e2", "fff6dc": "ffffff"}

PETALS = [rgb("f2a0be"), rgb("ffd5e2"), rgb("e57ea6")]


def blossom(grid, w, h, seed, clusters, depth):
    """Flower clusters just under the top of whatever is drawn."""
    rng = random.Random(seed)
    edges = sorted(tops(grid, 4))
    for _ in range(clusters if edges else 0):
        x, y = rng.choice(edges)
        x, y = x // 2 * 2, (y + rng.randrange(0, depth)) // 2 * 2
        colour = rng.choice(PETALS)
        for dx, dy, bw, bh in ((0, 2, 8, 4), (2, 0, 4, 8)):
            for j in range(y + dy, min(h, y + dy + bh)):
                for i in range(x + dx, min(w, x + dx + bw)):
                    if (i, j) in grid:
                        grid[i, j] = (colour, grid[i, j][1])


for layer in LAYERS:
    w, h, grid = load(layer)
    for season in ("snow", "bloom"):
        out = dict(grid)
        snow = season == "snow"
        if layer in ("path", "front"):
            table = SNOW if snow else BLOOM
            for k, (c, a) in grid.items():
                key = bytes(c).hex()
                if key in table:
                    out[k] = (rgb(table[key]), a)
        elif layer == "haze":
            tint = rgb("eef4ff" if snow else "fdf0f6")
            out = {k: (tint, a) for k, (_, a) in grid.items()}
        else:
            dark, light = {
                ("far", True): ("8fabd6", "d6e4f6"),
                ("mid", True): ("6485bc", "d4e2f5"),
                ("backprops", True): ("5b76a8", "c3d3ee"),
                ("far", False): ("b7b4e0", "eee3f2"),
                ("mid", False): ("8f8cc4", "ecdfee"),
                ("backprops", False): ("7a6f8e", "cfd9b8"),
            }[layer, snow]
            out = {k: (ramp(c, dark, light), a) for k, (c, a) in grid.items()}
        if snow and layer in ("far", "mid", "backprops"):
            deep = 4 if layer == "far" else 6
            for k in tops(grid, deep):
                out[k] = (rgb("ffffff"), grid[k][1])
        if not snow and layer == "mid":
            blossom(out, w, h, "mid", 260, 28)
        if not snow and layer == "backprops":
            blossom(out, w, h, "props", 14, 6)
        save(f"{season}_{layer}", w, h, out)
