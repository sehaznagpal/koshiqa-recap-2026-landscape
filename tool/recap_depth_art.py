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


if __name__ == "__main__":
    figma(sys.argv[1])
