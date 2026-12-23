"""Sandbox only. Builds Torty's soft pixel views on the 64x80 grid of Figma
component 104:1706 (front poses come from Figma; side, back, three-quarter and
walk frames are drawn here to match). Run: python3 tool/recap_torty_sprites.py"""
import site, sys, math, os
sys.path.append(site.getusersitepackages())
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC, OUT = f"{ROOT}/tool/torty_source", f"{ROOT}/assets/recap"
W, H, SCALE = 66, 82, 8

def rgb(h): return tuple(int(h[i:i+2], 16) for i in (0, 2, 4)) + (255,)
SKIN, LIGHT, SHADE, DEEP = map(rgb, ("B4D83A", "D3EC72", "86B329", "5E8A1E"))
RIM, LINE, DARK = map(rgb, ("CC7A24", "96531A", "6E3C12"))
BELLY, BSIDE, BLINE = map(rgb, ("FFD562", "EBAC2A", "DE9F2C"))
OUTLINE, EYE, WHITE = rgb("1C140E"), rgb("2A1608"), rgb("FFFFFF")
CHEEK, MOUTH, NAIL = rgb("F0A23C"), rgb("66210F"), rgb("E4F7A6")

def mask(draw):
    m = Image.new("1", (W, H), 0); draw(ImageDraw.Draw(m)); return m

def ellipse(cx, cy, rx, ry):
    m = Image.new("1", (W, H), 0); px = m.load()
    for y in range(H):
        for x in range(W):
            if ((x+.5-cx)/rx)**2 + ((y+.5-cy)/ry)**2 <= 1: px[x, y] = 1
    return m

def poly(pts): return mask(lambda d: d.polygon(pts, fill=1))

def capsule(a, b, r):
    m = Image.new("1", (W, H), 0); px = m.load()
    ax, ay = a; bx, by = b; dx, dy = bx-ax, by-ay; L = dx*dx+dy*dy or 1
    for y in range(H):
        for x in range(W):
            t = max(0, min(1, ((x+.5-ax)*dx+(y+.5-ay)*dy)/L))
            if math.hypot(x+.5-ax-t*dx, y+.5-ay-t*dy) <= r: px[x, y] = 1
    return m

def union(*ms):
    out = Image.new("1", (W, H), 0)
    for m in ms: out.paste(1, (0, 0), m)
    return out

def on(m, x, y): return 0 <= x < W and 0 <= y < H and m.getpixel((x, y))

class Sprite:
    def __init__(self): self.im = Image.new("RGBA", (W, H), (0, 0, 0, 0))

    def part(self, m, fill, edge=None, shade=None, shade_from=(-1, -1)):
        """Fills a mask. [shade] darkens the pixels on the side away from the
        light; [edge] separates the part from what is already behind it."""
        px = self.im.load()
        sx, sy = shade_from
        for y in range(H):
            for x in range(W):
                if not on(m, x, y): continue
                c = fill
                if shade and (not on(m, x-sx*2, y) or not on(m, x, y-sy*2)):
                    c = shade
                px[x, y] = c
        if edge:
            for y in range(H):
                for x in range(W):
                    if on(m, x, y) or px[x, y][3] == 0: continue
                    if any(on(m, x+i, y+j) for i, j in ((1,0),(-1,0),(0,1),(0,-1))):
                        px[x, y] = edge

    def dot(self, x, y, w, h, c, clip=None):
        for j in range(y, y+h):
            for i in range(x, x+w):
                if 0 <= i < W and 0 <= j < H and (clip is None or on(clip, i, j)):
                    self.im.putpixel((i, j), c)

    def line(self, pts, c, clip, width=1):
        self.part(Image.composite(mask(lambda d: d.line(pts, fill=1, width=width)),
                                  Image.new("1", (W, H), 0), clip), c)

    def outline(self):
        px = self.im.load(); add = []
        for y in range(H):
            for x in range(W):
                if px[x, y][3]: continue
                if any(0 <= x+i < W and 0 <= y+j < H and px[x+i, y+j][3]
                       for i, j in ((1,0),(-1,0),(0,1),(0,-1))):
                    add.append((x, y))
        for p in add: px[p] = OUTLINE
        return self.im

GROUND = 79  # last filled row of the feet; the outline sits on row 80.

def side_leg(s, hip, foot_x, lift, far):
    fill, shade = (SHADE, DEEP) if far else (SKIN, SHADE)
    fy = GROUND - 3 - lift
    knee = ((hip[0]+foot_x)/2 + (2.5 if lift else .5), (hip[1]+fy)/2)
    leg = union(capsule(hip, knee, 4.6), capsule(knee, (foot_x, fy), 4.2),
                poly([(foot_x-4, fy-1), (foot_x+3, fy-1), (foot_x+7, fy+1),
                      (foot_x+7, fy+3), (foot_x-4, fy+3)]))
    s.part(leg, fill, edge=DEEP, shade=shade)
    for dx in (2, 5):
        s.dot(int(foot_x)+dx, fy+2, 2, 2, SHADE if far else NAIL, leg)

def side_arm(s, shoulder, hand, far):
    fill, shade = (SHADE, DEEP) if far else (SKIN, SHADE)
    elbow = ((shoulder[0]+hand[0])/2 - 1.5, (shoulder[1]+hand[1])/2)
    arm = union(capsule(shoulder, elbow, 3.6), capsule(elbow, hand, 3.2),
                ellipse(hand[0], hand[1]+.5, 3.8, 3.6))
    s.part(arm, fill, edge=DEEP, shade=shade)

def side_head(s, b, blink=False):
    neck = poly([(30, 29+b), (43, 30+b), (42, 41+b), (29, 41+b)])
    s.part(neck, SKIN, shade=SHADE)
    head = ellipse(39, 19+b, 17.4, 16.6)              # one smooth round
    s.part(head, SKIN, edge=DEEP, shade=SHADE)
    s.line([(29, 9+b), (33, 6+b)], LIGHT, head, 2)
    if blink:
        s.dot(43, 18+b, 6, 2, EYE)
    else:
        s.part(ellipse(46, 17.5+b, 3.1, 4.6), EYE)
        s.dot(46, 14+b, 2, 2, WHITE)
    s.dot(53, 22+b, 1, 1, DEEP)                       # nostril
    s.dot(40, 23+b, 4, 2, CHEEK)
    for x, y in ((48, 26), (49, 27), (50, 27), (51, 27), (52, 26)):
        s.dot(x, y+b, 1, 1, MOUTH)

def side_shell(s, b):
    """A dome from the base of the neck to just above the tail, deepest at
    mid back: flat where it meets the body, round behind."""
    dome = poly([(x, y+b) for x, y in (
        (31, 33), (26, 33), (20, 35), (15, 39), (11, 45), (10, 51),
        (11, 56), (15, 61), (21, 64), (28, 66), (33, 65), (35, 58),
        (36, 50), (35, 41))])
    s.part(dome, RIM, edge=OUTLINE, shade=LINE, shade_from=(1, -1))
    # Two lines split the back into three large plates, inside a margin row.
    for pts in ([(10, 46), (18, 43), (31, 42)], [(11, 56), (19, 55), (32, 54)],
                [(31, 34), (21, 39), (18, 43)], [(18, 43), (16, 49), (19, 55)],
                [(19, 55), (23, 61), (30, 66)]):
        s.line([(x, y+b) for x, y in pts], DARK, dome)
    s.line([(x, y+b) for x, y in ((18, 38), (22, 36), (27, 35))], BSIDE, dome, 2)
    # The lighter rim against the body.
    rim = [(31, 33+b), (35, 41+b), (36, 50+b), (35, 58+b), (33, 65+b), (26, 66+b)]
    s.line(rim, BSIDE, dome, 5)
    s.line([(x-3, y-(1 if y > 60+b else 0)) for x, y in rim], DARK, dome, 1)

def side(near=(0, 0), far=(0, 0), b=0, blink=False):
    """A leg is (foot offset from the hip, lift)."""
    s = Sprite()
    side_arm(s, (38, 42+b), (39+near[0]*.9, 57+b), True)
    side_leg(s, (33, 61+b), 33+far[0], far[1], True)
    s.part(poly([(17, 60+b), (10, 68+b), (15, 69+b), (23, 66+b)]), SHADE, edge=DEEP)
    body = union(capsule((34, 41+b), (34, 58+b), 8), ellipse(33, 61+b, 8, 6))
    s.part(body, SKIN, shade=SHADE)
    belly = poly([(37, 36+b), (42, 39+b), (45, 46+b), (45.5, 54+b),
                  (43, 61+b), (38, 66+b), (35, 66+b), (39, 58+b),
                  (40, 49+b), (39, 42+b)])
    s.part(belly, BELLY, edge=SHADE, shade=BSIDE, shade_from=(-1, -1))
    for y in (45, 53, 60):
        s.line([(38, y+b), (46, y+b)], BLINE, belly)
    side_leg(s, (33, 61+b), 33+near[0], near[1], False)
    side_shell(s, b)
    side_head(s, b, blink)
    side_arm(s, (34, 43+b), (35-near[0]*.9, 58+b), False)
    return s.outline()

# contact, down, passing, up, then the other leg. The planted foot moves back
# 3 art pixels a frame, so ground speed is 24 art pixels a cycle.
STANCE = [(6, 0), (3, 0), (0, 0), (-3, 0)]
SWING = [(-6, 0), (-3, 3), (0, 5), (3, 3)]
BOB = [0, 1, 0, -1]

def walk(i):
    cycle = STANCE + SWING
    return side(near=cycle[i], far=cycle[(i+4) % 8], b=BOB[i % 4])

def back_leg(s, x0, fill):
    leg = union(capsule((x0+5, 60), (x0+5, 74), 5.2),
                poly([(x0, 73), (x0+10, 73), (x0+10.5, GROUND), (x0-.5, GROUND)]))
    s.part(leg, fill, edge=DEEP, shade=SHADE)

def back_neck(s, cx):
    s.part(poly([(cx-8, 32), (cx+8, 32), (cx+8, 40), (cx-8, 40)]), SKIN, shade=SHADE)

def back_shell(s, cx, rx):
    shell = ellipse(cx, 52, rx, 18.5)
    s.part(shell, BSIDE, edge=OUTLINE, shade=RIM, shade_from=(-1, -1))
    inner = ellipse(cx, 52, rx-3, 15.5)
    s.part(inner, RIM, edge=DARK, shade=LINE, shade_from=(-1, -1))
    a, b = int(cx-rx*.3), int(cx+rx*.3)
    s.line([(a, 36), (a-1, 45), (a-1, 59), (a, 68)], DARK, inner)
    s.line([(b, 36), (b+1, 45), (b+1, 59), (b, 68)], DARK, inner)
    for y in (46, 58):
        s.line([(a, y), (b, y)], DARK, inner)
    for y0, y1 in ((45, 43), (59, 61)):
        s.line([(a, y0), (int(cx-rx), y1)], DARK, inner)
        s.line([(b, y0), (int(cx+rx), y1)], DARK, inner)
    s.line([(a+2, 39), (a+5, 38)], BSIDE, inner, 2)

def back_head(s, cx, turned=False):
    head = ellipse(cx, 20, 18, 17)
    s.part(head, SKIN, edge=DEEP, shade=SHADE, shade_from=(1, -1))
    s.line([(int(cx)-12, 10), (int(cx)-8, 6)], LIGHT, head, 2)
    if turned:
        s.part(ellipse(cx+14, 18, 2, 3.6), EYE)
        s.dot(int(cx)+11, 23, 4, 2, CHEEK)

def back():
    s = Sprite()
    for sign in (-1, 1):
        arm = union(capsule((33+sign*13, 41), (33+sign*19, 50), 4),
                    capsule((33+sign*19, 50), (33+sign*17, 60), 3.8))
        s.part(arm, SKIN, edge=DEEP, shade=SHADE)
    back_leg(s, 19, SKIN); back_leg(s, 37, SKIN)
    back_neck(s, 33); back_shell(s, 33, 18)
    s.part(poly([(28.5, 66), (37.5, 66), (33, 76)]), SHADE, edge=OUTLINE)
    back_head(s, 33)
    return s.outline()

def back_quarter():
    s = Sprite()
    arm = union(capsule((45, 41), (50, 51), 4), capsule((50, 51), (47, 60), 3.8))
    s.part(arm, SHADE, edge=DEEP, shade=DEEP)
    back_leg(s, 36, SHADE); back_leg(s, 22, SKIN)
    body = capsule((38, 42), (38, 60), 9); s.part(body, SKIN, shade=SHADE)
    s.part(poly([(17, 63), (10, 73), (15, 74), (26, 68)]), SHADE, edge=OUTLINE)
    back_neck(s, 34); back_shell(s, 29, 17)
    back_head(s, 34, turned=True)
    arm = union(capsule((20, 41), (13, 50), 4), capsule((13, 50), (15, 60), 3.8))
    s.part(arm, SKIN, edge=DEEP, shade=SHADE)
    return s.outline()

def front_quarter():
    s = Sprite()
    arm = union(capsule((45, 42), (49, 51), 3.6), capsule((49, 51), (45, 59), 3.4))
    s.part(arm, SHADE, edge=DEEP, shade=DEEP)
    back_leg(s, 35, SHADE)
    shell = ellipse(26, 52, 16, 18)
    s.part(shell, RIM, edge=OUTLINE, shade=LINE, shade_from=(1, -1))
    s.line([(19, 37), (14, 45), (14, 59), (20, 68)], DARK, shell)
    s.line([(9, 45), (22, 44)], DARK, shell); s.line([(9, 58), (22, 58)], DARK, shell)
    s.part(poly([(16, 62), (9, 71), (14, 72), (23, 68)]), SHADE, edge=DEEP)
    body = union(capsule((35, 42), (35, 59), 10.5), ellipse(35, 61, 11, 7))
    s.part(body, SKIN, shade=SHADE)
    belly = ellipse(38, 52.5, 9, 14.5)
    s.part(belly, BELLY, edge=BSIDE, shade=BSIDE)
    s.line([(39, 38), (40, 52), (39, 67)], BLINE, belly, 2)
    for y in (47, 57): s.line([(28, y), (48, y)], BLINE, belly)
    back_leg(s, 22, SKIN)
    for x in (23, 26, 29, 37, 40, 43): s.dot(x+1, 77, 2, 2, NAIL)
    s.part(poly([(28, 32), (44, 32), (43, 39), (29, 39)]), SKIN, shade=SHADE)
    head = ellipse(35, 20, 17.5, 16.5)
    s.part(head, SKIN, edge=DEEP, shade=SHADE)
    s.line([(24, 10), (28, 6)], LIGHT, head, 2)
    for cx, rx in ((31.5, 3.2), (46, 2.6)):
        s.part(ellipse(cx, 18, rx, 4.6), EYE); s.dot(int(cx), 14, 2, 2, WHITE)
    s.dot(39, 23, 1, 1, DEEP); s.dot(43, 23, 1, 1, DEEP)
    s.dot(24, 23, 4, 2, CHEEK); s.dot(48, 23, 3, 2, CHEEK)
    s.part(poly([(37, 26), (45, 26), (43, 29), (39, 29)]), MOUTH)
    s.dot(40, 28, 3, 2, rgb("FF8463"))
    arm = union(capsule((24, 42), (19, 51), 4), capsule((19, 51), (24, 59), 3.6))
    s.part(arm, SKIN, edge=DEEP, shade=SHADE)
    return s.outline()

def front(name):
    im = Image.open(f"{SRC}/soft_{name}.png").convert("RGBA")
    bg = im.getpixel((0, 0))
    im = im.resize((im.width//4, im.height//4), Image.NEAREST)
    im.putdata([(0, 0, 0, 0) if p == bg else p for p in im.getdata()])
    return im

def fit(im):
    """Same canvas for every view, soles on the same row."""
    box = im.getbbox()
    out = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    out.paste(im, (0, GROUND + 2 - box[3]))
    return out

def views():
    happy = front("happy")
    laugh = happy.copy()
    face = front("laugh").crop((17, 9, 50, 32))
    laugh.paste(face, (17, 9))
    blink = happy.copy(); d = ImageDraw.Draw(blink)
    for x0, x1 in ((20, 33), (33, 47)):
        dark = [(x, y) for x in range(x0, x1) for y in range(11, 23)
                if sum(blink.getpixel((x, y))[:3]) < 130]
        if not dark: continue
        xs, ys = [p[0] for p in dark], [p[1] for p in dark]
        d.rectangle([min(xs), min(ys), max(xs), max(ys)], fill=SKIN)
        mid = (min(ys)+max(ys))//2
        d.rectangle([min(xs), mid, max(xs), mid+1], fill=EYE)
    out = {"front": fit(happy), "front_blink": fit(blink), "front_laugh": fit(laugh),
           "front_quarter": front_quarter(), "side": side(), "side_blink": side(blink=True),
           "back_quarter": back_quarter(), "back": back()}
    for i in range(8): out[f"walk{i}"] = walk(i)
    return out

if __name__ == "__main__":
    all_views = views()
    for name, im in all_views.items():
        im.resize((W*SCALE, H*SCALE), Image.NEAREST).save(
            f"{OUT}/recap_torty_{name}.webp", lossless=True, method=6)
    if len(sys.argv) > 1:
        order = ["front", "front_quarter", "side", "back_quarter", "back",
                 "front_blink", "front_laugh", "side_blink"]
        sheet = Image.new("RGB", (8*W*5, 2*H*5 + 30), (160, 211, 236))
        d = ImageDraw.Draw(sheet)
        for i, n in enumerate(order + [f"walk{i}" for i in range(8)]):
            big = all_views[n].resize((W*5, H*5), Image.NEAREST)
            x, y = (i % 8) * W*5, (i//8) * (H*5 + 15)
            sheet.paste(big, (x, y), big); d.text((x+8, y+H*5), n, fill=(30, 20, 60))
        for row in (0, 1):
            gy = row*(H*5+15) + (GROUND+2)*5
            d.line([(0, gy), (sheet.width, gy)], fill=(90, 47, 94), width=2)
        sheet.save(sys.argv[1])
