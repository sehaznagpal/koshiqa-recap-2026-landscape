"""The watering can sticker, kept under the seed's name.
Run: python3 tool/recap_can_art.py"""
import os, struct, zlib

ART = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
                   "assets/recap")
GRID, CELL = 54, 24

BLUE, BLUE_DARK = (46, 156, 232), (20, 82, 156)
BLUE_LIGHT, BLUE_SHADE = (124, 204, 255), (32, 122, 200)
YELLOW, YELLOW_DARK = (255, 202, 58), (181, 112, 20)
YELLOW_LIGHT, WHITE = (255, 232, 150), (255, 255, 255)


def inside(x, y):
    """Which part of the can the cell (x, y) belongs to."""
    cx, cy = x + 0.5, y + 0.5
    # The body, with soft corners.
    dx = max(17 - cx, 0, cx - 31)
    dy = max(27 - cy, 0, cy - 39)
    body = dx * dx + dy * dy <= 16
    # A round handle at the back and a lip on top.
    ring = (cx - 13) ** 2 / 81 + (cy - 29) ** 2 / 100
    hole = (cx - 13) ** 2 / 25 + (cy - 29) ** 2 / 36
    handle = ring <= 1 and hole > 1 and not body
    lip = 17 <= cx <= 31 and 20 <= cy <= 23
    # The long spout, rising to its rose.
    ax, ay, bx, by = 33, 36, 45, 22
    t = max(0, min(1, ((cx - ax) * (bx - ax) + (cy - ay) * (by - ay)) /
                   ((bx - ax) ** 2 + (by - ay) ** 2)))
    spout = (cx - ax - t * (bx - ax)) ** 2 + (cy - ay - t * (by - ay)) ** 2 <= 7
    u = ((cx - 45.5) * 0.76 + (cy - 21.5) * -0.65)
    v = ((cx - 45.5) * 0.65 + (cy - 21.5) * 0.76)
    rose = u * u / 7 + v * v / 30 <= 1
    if rose:
        return "rose"
    if body and 30 <= cy <= 35:
        return "band"
    if body or handle or lip or spout:
        return "blue"
    return None


def around(cells, x, y):
    return [cells.get((x + i, y + j)) for i, j in
            ((1, 0), (-1, 0), (0, 1), (0, -1))]


def draw():
    parts = {(x, y): p for x in range(GRID) for y in range(GRID)
             if (p := inside(x, y))}
    grid = {}
    for (x, y), part in parts.items():
        edge = None in around(parts, x, y)
        if part == "band":
            colour = YELLOW_DARK if edge else (
                YELLOW_LIGHT if y == 31 and x < 26 else YELLOW)
        elif edge:
            colour = BLUE_DARK
        elif part == "rose":
            colour = YELLOW if x > 44 else BLUE_LIGHT
        elif 16 <= x <= 18 and 24 <= y <= 29:
            colour = BLUE_LIGHT
        elif x >= 31 and y >= 27 and x < 35 or y >= 40:
            colour = BLUE_SHADE
        else:
            colour = BLUE
        grid[x, y] = colour
    # The white sticker border.
    for _ in range(2):
        rim = [(x, y) for x in range(GRID) for y in range(GRID)
               if (x, y) not in grid and any(around(grid, x, y))]
        for cell in rim:
            grid[cell] = WHITE
    return grid


def save(path, grid):
    side = GRID * CELL
    raw = bytearray()
    for y in range(GRID):
        row = bytearray([0])
        for x in range(GRID):
            c = grid.get((x, y))
            row += (bytes(c) + b"\xff" if c else bytes(4)) * CELL
        raw += row * CELL

    def chunk(t, d):
        return (struct.pack(">I", len(d)) + t + d +
                struct.pack(">I", zlib.crc32(t + d)))

    head = struct.pack(">IIBBBBB", side, side, 8, 6, 0, 0, 0)
    with open(path, "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", head) +
                chunk(b"IDAT", zlib.compress(bytes(raw), 9)) +
                chunk(b"IEND", b""))


if __name__ == "__main__":
    can = draw()
    corners = ((0, 0), (GRID - 1, 0), (0, GRID - 1), (GRID - 1, GRID - 1))
    assert not any(c in can for c in corners)
    save(os.path.join(ART, "recap_seed.png"), can)
