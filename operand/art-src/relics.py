"""Relic art (docs/07-mechanics-and-assets.md): one 40x40 pixel sprite per Relic, drawn in code with
the pixelstudio library (tools/pixelstudio.py, from pixel-art-studio, MIT) and its craft rules:
hue-shifted ramps, shifted-shape cel shading toward a top-left light, selective outlines per
material, clusters not speckle. Designs are written on a 32-unit grid and drawn at 40 px (the
shapes are scaled before they are rasterised, never the image), so they fill the inner face of the
game's hexagon token without touching its rim (checked below).

    python3 art-src/relics.py            # writes godot/art/relics/<id>.png for every design
    python3 art-src/relics.py unit factor  # only these
"""
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "tools"))
from pixelstudio import Sprite, ramp  # noqa: E402

OUT = os.path.join(HERE, "..", "godot", "art", "relics")
K, N = 1.25, 40
INK = "#343A46"
BLUE = ramp("#2F8FE8", 5)
NAVY = ramp("#3A64D8", 5)
GOLD = ramp("#F2B544", 5, hue_shift=18)
CREAM = ramp("#F3EFE4", 5, hue_shift=10, dark=0.32, light=0.6)
RED = ramp("#F0544A", 5)
GREEN = ramp("#3DBB87", 5)
SLATE = ramp("#5A6E78", 5, hue_shift=8)
STEEL = ramp("#8A9AA2", 5, hue_shift=6)
PURPLE = ramp("#8B64D6", 5)
ORANGE = ramp("#F5971C", 5)
PINK = ramp("#F08AA8", 5)
BROWN = ramp("#8A5A3C", 5, hue_shift=10)
STONE = ramp("#9A8E80", 5, hue_shift=8)


class Big(Sprite):
    """A 40 px sprite addressed on a 32-unit grid."""

    def __init__(self):
        super().__init__(N, N)

    @staticmethod
    def k(v):
        return int(round(v * K))

    def px(self, x, y, c, only=None):
        x0, y0 = self.k(x), self.k(y)
        return Sprite.rect(self, x0, y0, max(x0, self.k(x + 1) - 1), max(y0, self.k(y + 1) - 1), c, only=only)

    def rect(self, x0, y0, x1, y1, c, fill=True, only=None):
        return Sprite.rect(self, self.k(x0), self.k(y0), self.k(x1 + 1) - 1, self.k(y1 + 1) - 1, c, fill=fill, only=only)

    def line(self, x0, y0, x1, y1, c, only=None):
        return Sprite.line(self, self.k(x0), self.k(y0), self.k(x1), self.k(y1), c, only=only)

    def polygon(self, pts, c, fill=True, only=None):
        return Sprite.polygon(self, [(self.k(x), self.k(y)) for x, y in pts], c, fill=fill, only=only)

    def circle(self, cx, cy, r, c, fill=False, only=None):
        return Sprite.circle(self, self.k(cx), self.k(cy), max(1, self.k(r)), c, fill=fill, only=only)

    def ellipse(self, x0, y0, x1, y1, c, fill=True, only=None):
        return Sprite.ellipse(self, self.k(x0), self.k(y0), self.k(x1), self.k(y1), c, fill=fill, only=only)

    def raw(self, x, y, c):
        return Sprite.px(self, x, y, c)


def selout(s, R):
    """Outline the current layer in its darkest shade; the lit (top and left) side one step lighter."""
    s.outline(R[0], where="inside")
    im = s._img()
    p = im.load()
    dark = tuple(int(R[0][i:i + 2], 16) for i in (1, 3, 5))
    for y in range(s.h):
        for x in range(s.w):
            if p[x, y][3] and p[x, y][:3] == dark:
                if (y == 0 or p[x, y - 1][3] == 0) or (x == 0 or p[x - 1, y][3] == 0):
                    Sprite.px(s, x, y, R[1])


def shade(s, draw, R, light=3):
    """Shifted-shape shading: the form in R[1], then lighter copies shifted toward the top-left
    light, clipped to the silhouette."""
    draw(0, 0, R[1], None)
    draw(-1, -1, R[2], "opaque")
    if light >= 3:
        draw(-2, -2, R[3], "opaque")


def part(s, name):
    s.layer(name)
    s.use(layer=name)


# ── Game vocabulary: digit tiles as on the grid ────────────────────────────────
# The grid prints odd digits blue and even digits red (ui/kit.gd ODD/EVEN), on cream cells.
ODD, EVEN = "#2F5FC4", "#CF3F36"
FONT = {  # 5x7, bold enough to read at 1x
    "0": ["01110", "11011", "11011", "11011", "11011", "11011", "01110"],
    "1": ["00110", "01110", "00110", "00110", "00110", "00110", "01111"],
    "2": ["01110", "11011", "00011", "00110", "01100", "11000", "11111"],
    "3": ["11110", "00011", "00011", "01110", "00011", "00011", "11110"],
    "4": ["00110", "01110", "11010", "11010", "11111", "00010", "00010"],
    "5": ["11111", "11000", "11110", "00011", "00011", "11011", "01110"],
    "6": ["01110", "11000", "11000", "11110", "11011", "11011", "01110"],
    "7": ["11111", "00011", "00110", "00110", "01100", "01100", "01100"],
    "8": ["01110", "11011", "11011", "01110", "11011", "11011", "01110"],
    "9": ["01110", "11011", "11011", "01111", "00011", "00011", "01110"],
    "+": ["00000", "00100", "00100", "11111", "00100", "00100", "00000"],
    "x": ["00000", "10001", "11011", "01110", "11011", "10001", "00000"],
}


def glyph(s, x, y, ch, c, scale=1):
    """A font glyph at native pixel (x, y), top-left; integer scale only."""
    for j, row in enumerate(FONT[ch]):
        for i, b in enumerate(row):
            if b == "1":
                Sprite.rect(s, x + i * scale, y + j * scale, x + i * scale + scale - 1, y + j * scale + scale - 1, c)


def digit_col(d):
    return ODD if int(d) % 2 else EVEN


def tile(s, x, y, ch, w=11, h=13, col=None, R=CREAM):
    """A grid cell at native pixels: cream face, shaded bottom-right, dark outline, digit centred."""
    part(s, "tile%d_%d" % (x, y))
    Sprite.rect(s, x, y, x + w - 1, y + h - 1, R[1])
    Sprite.rect(s, x, y, x + w - 2, y + h - 2, R[3])
    Sprite.rect(s, x + 1, y + 1, x + w - 3, y + 1, R[4])
    for cx, cy in [(x, y), (x + w - 1, y), (x, y + h - 1), (x + w - 1, y + h - 1)]:
        Sprite.px(s, cx, cy, None)
    s.outline(INK, where="outside")
    if col is None:
        col = digit_col(ch) if ch.isdigit() else INK
    glyph(s, x + (w - 5) // 2, y + (h - 7) // 2, ch, col)


DESIGNS = {}


def design(fn):
    DESIGNS[fn.__name__] = fn
    return fn


# ── Operators ───────────────────────────────────────────────────────────────────

@design
def unit(s):
    # Unit Vector (+4 Mult): a red arrow of unit length leaving its origin dot
    part(s, "arrow")
    def arrow(dx, dy, c, only):
        s.rect(7 + dx, 13 + dy, 18 + dx, 18 + dy, c, only=only)
        s.polygon([(17 + dx, 6 + dy), (29 + dx, 15 + dy), (29 + dx, 16 + dy), (17 + dx, 25 + dy)], c, only=only)
    shade(s, arrow, RED)
    s.rect(8, 14, 17, 14, RED[4], only="opaque")
    selout(s, RED)
    part(s, "origin")
    s.circle(4, 15.5, 3, INK, fill=True); s.circle(4, 15.5, 2, CREAM[3], fill=True); s.px(3, 14, "#FFFFFF")


@design
def factor(s):
    def cross(dx, dy, c, only):
        s.polygon([(4 + dx, 4 + dy), (10 + dx, 4 + dy), (28 + dx, 22 + dy), (28 + dx, 28 + dy), (22 + dx, 28 + dy), (4 + dx, 10 + dy)], c, only=only)
        s.polygon([(28 + dx, 4 + dy), (28 + dx, 10 + dy), (10 + dx, 28 + dy), (4 + dx, 28 + dy), (4 + dx, 22 + dy), (22 + dx, 4 + dy)], c, only=only)
    shade(s, cross, GOLD)
    selout(s, GOLD)
    for x, y in [(8, 6), (24, 6)]:
        s.px(x, y, GOLD[4])


@design
def summand(s):
    # a plus sign built from red bricks, mortar lines between the courses
    def plus(dx, dy, c, only):
        s.rect(12 + dx, 4 + dy, 20 + dx, 28 + dy, c, only=only)
        s.rect(4 + dx, 12 + dy, 28 + dx, 20 + dy, c, only=only)
    shade(s, plus, RED)
    for y in (8, 12, 16, 20, 24):
        s.rect(4, y, 28, y, RED[0], only="opaque")
    for x, y0 in [(16, 4), (12, 8), (20, 8), (8, 12), (16, 12), (24, 12), (12, 16), (20, 16), (8, 16), (16, 20), (12, 24), (20, 24)]:
        s.rect(x, y0 + 1, x, y0 + 3, RED[0], only="opaque")
    selout(s, RED)


@design
def subtrahend(s):
    # a bold minus sign: a riveted navy steel bar
    def bar(dx, dy, c, only):
        s.rect(2 + dx, 10 + dy, 30 + dx, 21 + dy, c, only=only)
    shade(s, bar, NAVY)
    s.rect(3, 11, 28, 11, NAVY[4], only="opaque")
    for x in (5, 26):
        s.rect(x, 15, x + 1, 16, NAVY[0]); s.px(x, 15, NAVY[3])
    for x, y in [(2, 10), (30, 10), (2, 21), (30, 21)]:
        s.px(x, y, None)
    selout(s, NAVY)


@design
def divisor(s):
    # a division sign: a thick purple bar with a gold gem above and below
    part(s, "bar")
    def bar(dx, dy, c, only):
        s.rect(3 + dx, 13 + dy, 29 + dx, 19 + dy, c, only=only)
    shade(s, bar, PURPLE)
    for x, y in [(3, 13), (29, 13), (3, 19), (29, 19)]:
        s.px(x, y, None)
    selout(s, PURPLE)
    part(s, "gems")
    for cy in (5, 27):
        def gem(dx, dy, c, only, cy=cy):
            s.polygon([(16 + dx, cy - 5 + dy), (21 + dx, cy + dy), (16 + dx, cy + 5 + dy), (11 + dx, cy + dy)], c, only=only)
        shade(s, gem, GOLD)
    selout(s, GOLD)


# ── Patterns ────────────────────────────────────────────────────────────────────

def die(s, x0, y0, size, pips, R=CREAM, pip=INK):
    def body(dx, dy, c, only):
        s.rect(x0 + dx, y0 + dy, x0 + size + dx, y0 + size + dy, c, only=only)
    shade(s, body, R)
    for x, y in [(x0, y0), (x0 + size, y0), (x0, y0 + size), (x0 + size, y0 + size)]:
        s.px(x, y, None)
    selout(s, R)
    q = size / 4.0
    spots = {1: [(2, 2)], 2: [(1, 1), (3, 3)], 3: [(1, 1), (2, 2), (3, 3)], 4: [(1, 1), (3, 1), (1, 3), (3, 3)],
             5: [(1, 1), (3, 1), (2, 2), (1, 3), (3, 3)], 6: [(1, 1), (3, 1), (1, 2), (3, 2), (1, 3), (3, 3)]}[pips]
    for i, j in spots:
        s.rect(x0 + i * q - 1, y0 + j * q - 1, x0 + i * q + 1, y0 + j * q + 1, pip)


@design
def doublet(s):
    # Doublet (+8 Mult for Evens or Odds): three even cells, 2-4-8, fanned like a hand, red as even digits print
    for x, y, d in [(3, 15), (14, 11), (25, 15)] and [(3, 15, "2"), (14, 11, "4"), (25, 15, "8")]:
        tile(s, x, y, d, w=12, h=14)
    part(s, "spark")
    for x, y in [(19, 4), (35, 9)]:
        Sprite.rect(s, x, y - 2, x, y + 2, RED[3]); Sprite.rect(s, x - 2, y, x + 2, y, RED[3]); Sprite.px(s, x, y, "#FFFFFF")


@design
def triplet(s):
    # Runner: a red running shoe with speed lines
    part(s, "shoe")
    def shoe(dx, dy, c, only):
        s.polygon([(5 + dx, 13 + dy), (13 + dx, 11 + dy), (17 + dx, 16 + dy), (27 + dx, 19 + dy), (29 + dx, 23 + dy),
                   (28 + dx, 25 + dy), (5 + dx, 25 + dy)], c, only=only)
    shade(s, shoe, RED)
    selout(s, RED)
    part(s, "sole")
    s.rect(4, 25, 29, 27, CREAM[3]); s.rect(4, 27, 29, 27, CREAM[1])
    for x in (8, 11, 14):
        s.line(x, 16, x + 2, 15, CREAM[4])
    part(s, "speed")
    for y, x0 in [(14, 0), (19, 0), (24, 1)]:
        s.rect(x0, y, x0 + 2, y, BLUE[3])


@design
def double_doublet(s):
    # Stepper (+10 Mult for a Step): cells 1-3-5 climbing stone stairs in equal steps
    part(s, "stairs")
    def stairs(dx, dy, c, only):
        for i in range(3):
            x0 = 2 + i * 12
            Sprite.rect(s, x0 + dx, 30 - i * 7 + dy, x0 + 11 + dx, 36 + dy, c, only=only)
    stairs(0, 0, STONE[1], None); stairs(-1, -1, STONE[2], "opaque"); stairs(-2, -2, STONE[3], "opaque")
    for i in range(3):
        Sprite.rect(s, 3 + i * 12, 30 - i * 7, 12 + i * 12, 30 - i * 7, STONE[4], only="opaque")
    selout(s, STONE)
    for i, d in enumerate("135"):
        tile(s, 2 + i * 12, 18 - i * 7, d, w=11, h=12)


@design
def successor(s):
    # Successor (+20 Mult if the line scores as a Run): n becomes n + 1, a 4 then a 5 joined by a red arrow
    tile(s, 1, 13, "4", w=12, h=14)
    tile(s, 27, 13, "5", w=12, h=14)
    part(s, "arrow")
    def arrow(dx, dy, c, only):
        Sprite.rect(s, 14 + dx, 18 + dy, 20 + dx, 21 + dy, c, only=only)
        Sprite.polygon(s, [(20 + dx, 14 + dy), (25 + dx, 19 + dy), (25 + dx, 20 + dy), (20 + dx, 25 + dy)], c, only=only)
    arrow(0, 0, RED[1], None); arrow(-1, -1, RED[3], "opaque")
    selout(s, RED)


@design
def monotone(s):
    # Monotone (+10 Mult for a pure Form): one operator, three times, + + +, in red
    for i in range(3):
        tile(s, 1 + i * 13, 13, "+", w=12, h=14, col=RED[1])
    part(s, "rail")
    Sprite.rect(s, 2, 29, 37, 30, RED[2]); Sprite.rect(s, 2, 29, 37, 29, RED[3])


@design
def mirror(s):
    # Mirror (+50 Chips for Evens or Odds): a hand mirror; the glass shows an 8, the same either way round
    part(s, "handle")
    def handle(dx, dy, c, only):
        s.rect(14 + dx, 22 + dy, 18 + dx, 30 + dy, c, only=only)
    shade(s, handle, BROWN, light=2)
    selout(s, BROWN)
    part(s, "frame")
    def frame(dx, dy, c, only):
        s.ellipse(6 + dx, 1 + dy, 26 + dx, 24 + dy, c, only=only)
    shade(s, frame, GOLD)
    selout(s, GOLD)
    part(s, "glass")
    s.ellipse(9, 4, 23, 21, BLUE[3]); s.ellipse(9, 4, 21, 19, CREAM[4])
    glyph(s, 15, 10, "8", EVEN, scale=1)
    Sprite.line(s, 13, 7, 14, 6, "#FFFFFF"); Sprite.line(s, 12, 9, 12, 9, "#FFFFFF")


@design
def trident(s):
    # Sprinter: a stopwatch
    part(s, "button")
    s.rect(14, 2, 18, 4, STEEL[2]); s.rect(15, 2, 17, 2, STEEL[4]); s.outline(STEEL[0], where="inside")
    part(s, "case")
    def case(dx, dy, c, only):
        s.circle(16 + dx, 17 + dy, 12, c, fill=True, only=only)
    shade(s, case, GOLD)
    selout(s, GOLD)
    part(s, "face")
    s.circle(16, 17, 9, CREAM[2], fill=True); s.circle(15, 16, 8, CREAM[4], fill=True)
    s.line(16, 17, 16, 10, INK); s.line(16, 17, 21, 19, RED[1])
    for a in range(0, 360, 90):
        x = 16 + 7.5 * math.cos(math.radians(a)); y = 17 + 7.5 * math.sin(math.radians(a))
        s.px(x, y, INK)


@design
def bipartite(s):
    # Strider (+80 Chips for a Step): drafting dividers pacing out equal gaps along a blue line
    part(s, "line")
    s.rect(1, 27, 31, 28, BLUE[2]); s.rect(1, 27, 31, 27, BLUE[3])
    for x in (4, 16, 28):
        s.rect(x, 24, x, 30, BLUE[1])
    s.outline(BLUE[0], where="outside")
    part(s, "hop")
    for cx in (10, 22):                      # the arcs of the strides already paced
        for k in range(25):
            a = math.radians(180 + k * 7.5)
            Sprite.px(s, Big.k(cx + 6 * math.cos(a)), Big.k(26 + 6 * math.sin(a)), BLUE[3])
    part(s, "legs")
    def legs(dx, dy, c, only):
        s.polygon([(14 + dx, 5 + dy), (18 + dx, 5 + dy), (28.5 + dx, 25 + dy), (27.5 + dx, 26 + dy), (26 + dx, 25 + dy), (14 + dx, 8 + dy)], c, only=only)
        s.polygon([(14 + dx, 5 + dy), (18 + dx, 5 + dy), (18 + dx, 8 + dy), (6 + dx, 25 + dy), (4.5 + dx, 26 + dy), (3.5 + dx, 25 + dy)], c, only=only)
    shade(s, legs, STEEL, light=2)
    selout(s, STEEL)
    part(s, "hinge")
    s.circle(16, 5, 3.5, GOLD[2], fill=True); s.circle(15, 4, 1.5, GOLD[4], fill=True)
    s.outline(GOLD[0], where="outside")


@design
def induction(s):
    # Induction: three black dominoes, each tipped further than the last, white pips
    def rot(px_, py_, ox, oy, a):
        ca, sa = math.cos(a), math.sin(a)
        return (ox + (px_ - ox) * ca - (py_ - oy) * sa, oy + (px_ - ox) * sa + (py_ - oy) * ca)
    for i, (x0, ang) in enumerate([(23, 0), (13, 18), (2, 32)]):
        part(s, "d%d" % i)
        a = math.radians(ang)
        ox, oy = x0 + 7, 29                      # each tips right on its bottom-right corner
        corners = [rot(x, y, ox, oy, a) for x, y in [(x0, 7), (x0 + 7, 7), (x0 + 7, 29), (x0, 29)]]

        def dom(dx, dy, c, only, corners=corners):
            s.polygon([(x + dx, y + dy) for x, y in corners], c, only=only)
        shade(s, dom, SLATE)
        selout(s, SLATE)
        lx0, ly0 = rot(x0 + 1, 18, ox, oy, a); lx1, ly1 = rot(x0 + 6, 18, ox, oy, a)
        s.line(lx0, ly0, lx1, ly1, CREAM[3])
        for yy in (12, 24):
            px_, py_ = rot(x0 + 3.5, yy, ox, oy, a)
            s.rect(px_ - 0.5, py_ - 0.5, px_ + 0.5, py_ + 0.5, "#FFFFFF")


@design
def homogeneous(s):
    # Homogeneous (+80 Chips for a pure Form): a cairn of three like stones, each cut with the same ×
    for i, (cx, cy) in enumerate([(16, 24), (16, 16), (16, 8.5)]):
        part(s, "s%d" % i)
        w = [9, 8, 6.5][i]

        def stone(dx, dy, c, only, cx=cx, cy=cy, w=w):
            s.ellipse(cx - w + dx, cy - 4 + dy, cx + w + dx, cy + 4 + dy, c, only=only)
        shade(s, stone, SLATE)
        selout(s, SLATE)
        X, Y = Big.k(cx) - 2, Big.k(cy) - 2
        for t in range(5):
            Sprite.px(s, X + t, Y + t, CREAM[4]); Sprite.px(s, X + 4 - t, Y + t, CREAM[4])


@design
def half_line(s):
    # Half-Line: a wooden ruler snapped in two, a jagged break between the halves
    for i, pts in enumerate([
        [(2, 14), (14, 12), (16, 15), (14, 18), (15, 21), (2, 23)],
        [(17, 11), (30, 7), (30, 16), (19, 20), (17, 17), (19, 14)],
    ]):
        part(s, "r%d" % i)

        def ruler(dx, dy, c, only, pts=pts):
            s.polygon([(x + dx, y + dy) for x, y in pts], c, only=only)
        shade(s, ruler, GOLD)
        selout(s, GOLD)
    for x in (4, 7, 10, 13):
        s.line(x, 15 - (x - 2) / 6.0, x, 17 - (x - 2) / 6.0, GOLD[0])
    for x in (20, 23, 26, 29):
        s.line(x, 11 - (x - 17) / 3.2, x, 13 - (x - 17) / 3.2, GOLD[0])


# ── Money and Rewrites ──────────────────────────────────────────────────────────

@design
def negative_balance(s):
    # Negative Balance: an empty purse with a red minus tag
    part(s, "purse")
    def purse(dx, dy, c, only):
        s.polygon([(5 + dx, 12 + dy), (27 + dx, 12 + dy), (29 + dx, 26 + dy), (3 + dx, 26 + dy)], c, only=only)
    shade(s, purse, BROWN)
    s.rect(5, 12, 27, 14, BROWN[0], only="opaque")
    selout(s, BROWN)
    part(s, "clasp")
    s.rect(14, 8, 18, 12, GOLD[2]); s.rect(15, 8, 17, 9, GOLD[4]); s.outline(GOLD[0], where="inside")
    part(s, "tag")
    s.circle(24, 22, 5, RED[2], fill=True); s.circle(23, 21, 4, RED[3], fill=True)
    s.outline(RED[0], where="outside")
    s.rect(21, 22, 26, 23, "#FFFFFF")


@design
def reserve(s):
    # Reserve: a pink eraser block, set aside
    def eraser(dx, dy, c, only):
        s.polygon([(4 + dx, 14 + dy), (20 + dx, 8 + dy), (28 + dx, 14 + dy), (28 + dx, 20 + dy), (12 + dx, 26 + dy), (4 + dx, 20 + dy)], c, only=only)
    shade(s, eraser, PINK)
    s.polygon([(4, 20), (12, 26), (12, 20), (4, 14)], PINK[1], only="opaque")
    s.line(12, 20, 28, 14, PINK[0], only="opaque")
    s.rect(14, 15, 24, 18, BLUE[2], only="opaque")
    s.line(14, 15, 24, 15, BLUE[4], only="opaque")
    selout(s, PINK)


@design
def limit(s):
    # Limit (+15 Mult at 0 Rewrites): the eraser worn down to a stub, crumbs, and a red 0
    part(s, "stub")
    def stub(dx, dy, c, only):
        s.polygon([(1 + dx, 18 + dy), (11 + dx, 13 + dy), (17 + dx, 17 + dy), (17 + dx, 23 + dy), (7 + dx, 28 + dy), (1 + dx, 24 + dy)], c, only=only)
    shade(s, stub, PINK)
    s.polygon([(1, 24), (7, 28), (7, 22), (1, 18)], PINK[1], only="opaque")
    s.line(7, 22, 17, 17, PINK[0], only="opaque")
    selout(s, PINK)
    part(s, "crumbs")
    for x, y in [(3, 30), (10, 31), (15, 29)]:
        s.rect(x, y, x + 1, y + 1, PINK[2]); s.px(x, y, PINK[3])
    tile(s, 23, 10, "0", w=13, h=15)


@design
def octave(s):
    # Octave (scored 8s may make a Tool): a big 8 cell with a steel wrench across its corner
    part(s, "cell")
    x, y, w, h = 4, 3, 22, 26
    Sprite.rect(s, x, y, x + w - 1, y + h - 1, CREAM[1]); Sprite.rect(s, x, y, x + w - 2, y + h - 2, CREAM[3])
    Sprite.rect(s, x + 1, y + 1, x + w - 3, y + 1, CREAM[4])
    for cx, cy in [(x, y), (x + w - 1, y), (x, y + h - 1), (x + w - 1, y + h - 1)]:
        Sprite.px(s, cx, cy, None)
    s.outline(INK, where="outside")
    glyph(s, x + 6, y + 6, "8", EVEN, scale=2)
    part(s, "wrench")
    def wrench(dx, dy, c, only):
        s.polygon([(13 + dx, 29 + dy), (25 + dx, 17 + dy), (27 + dx, 19 + dy), (15 + dx, 31 + dy)], c, only=only)
        s.circle(27 + dx, 17 + dy, 4, c, fill=True, only=only)
    shade(s, wrench, STEEL)
    s.rect(27, 13, 31, 16, None)
    selout(s, STEEL)


@design
def random_variable(s):
    # Random Variable: a red die tumbling, three faces showing, motion lines behind it
    part(s, "lines")
    for y, x0 in [(9, 0), (15, 1), (21, 0)]:
        s.rect(x0, y, x0 + 4, y, CREAM[3])
    part(s, "die")
    s.polygon([(17, 3), (29, 9), (17, 15), (5, 9)], RED[4])                 # top face (lit)
    s.polygon([(5, 9), (17, 15), (17, 29), (5, 23)], RED[2])                # left face
    s.polygon([(17, 15), (29, 9), (29, 23), (17, 29)], RED[1])              # right face (shadow)
    selout(s, RED)
    for x, y in [(17, 8.5)]:
        s.rect(x - 1, y - 0.5, x + 1, y + 0.5, "#FFFFFF")
    for x, y in [(8, 14), (13, 22)]:
        s.rect(x, y, x + 1, y + 1, "#FFFFFF")
    for x, y in [(20, 14), (23, 18), (26, 22)]:
        s.rect(x, y, x + 1, y + 1, CREAM[3])


@design
def minimum(s):
    # Minimum (2× the lowest pending digit to Mult): a 1 cell resting at the bottom of a green valley
    part(s, "valley")
    def v(dx, dy, c, only):
        s.polygon([(1 + dx, 6 + dy), (6 + dx, 6 + dy), (16 + dx, 22 + dy), (26 + dx, 6 + dy), (31 + dx, 6 + dy), (31 + dx, 28 + dy), (1 + dx, 28 + dy)], c, only=only)
    shade(s, v, GREEN, light=2)
    s.polygon([(16, 22), (26, 6), (31, 6), (31, 10), (17, 27)], GREEN[1], only="opaque")
    selout(s, GREEN)
    tile(s, 15, 15, "1", w=11, h=13)


@design
def entropy(s):
    # Entropy: the shuffle sign, two crossing arrows
    for i, (pts, head) in enumerate([
        ([(3, 9), (11, 9), (21, 21), (25, 21)], [(24, 17), (29, 21), (24, 25)]),
        ([(3, 21), (11, 21), (21, 9), (25, 9)], [(24, 5), (29, 9), (24, 13)]),
    ]):
        part(s, "a%d" % i)
        R = [BLUE, ORANGE][i]
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            for w in (-1, 0, 1):
                s.line(x0, y0 + w, x1, y1 + w, R[2])
        s.polygon(head, R[2])
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            s.line(x0, y0 - 1, x1, y1 - 1, R[4])
        s.outline(R[0], where="outside")


@design
def prime_chip(s):
    # Prime Chip (+30 Chips per prime digit): a blue chip with a prime 7 stamped in gold
    def chip(dx, dy, c, only):
        s.circle(16 + dx, 16 + dy, 13, c, fill=True, only=only)
    shade(s, chip, BLUE)
    for a in range(0, 360, 45):
        x = 16 + 11 * math.cos(math.radians(a)); y = 16 + 11 * math.sin(math.radians(a))
        s.rect(x - 1, y - 1, x + 1, y + 1, CREAM[4], only="opaque")
    s.circle(16, 16, 8, BLUE[1], only="opaque")
    selout(s, BLUE)
    part(s, "seven")
    glyph(s, 15, 13, "7", GOLD[4], scale=2)
    s.rect(12, 10, 19, 10, GOLD[3], only="opaque")
    s.outline(BLUE[0], where="outside")


# ── Build ───────────────────────────────────────────────────────────────────────

RAD, FACE = 39.6, 0.74     # the game's Relic token hexagon (ui/token_view.gd _draw_relic)


def inside_face(x, y):
    r = RAD * FACE
    x, y = abs(x), abs(y)
    return x <= r * math.cos(math.pi / 6) and y <= r - x * math.tan(math.pi / 6)


def check(s):
    """[pixels over the hexagon rim, isolated pixels, half-transparent pixels]"""
    im = s.composite()
    p = im.load()
    rim = 0
    for y in range(N):
        for x in range(N):
            if p[x, y][3] and not all(inside_face(cx - N / 2, cy - N / 2) for cx, cy in ((x, y), (x + 1, y), (x, y + 1), (x + 1, y + 1))):
                rim += 1
    st = s.stats(print_=False)
    return rim, len(st["isolated_px"]), st["semi_alpha_px"], st["colors_used"]


def main(names):
    os.makedirs(OUT, exist_ok=True)
    bad = []
    for name in names or DESIGNS:
        s = Big()
        DESIGNS[name](s)
        rim, iso, semi, cols = check(s)
        s.composite().save(os.path.join(OUT, name + ".png"))
        flag = "" if rim == 0 and semi == 0 else "  <-- FIX"
        print(f"{name:22s} colours {cols:2d}  rim {rim}  isolated {iso}  semi-alpha {semi}{flag}")
        if flag:
            bad.append(name)
    return bad


if __name__ == "__main__":
    sys.exit(1 if main(sys.argv[1:]) else 0)
