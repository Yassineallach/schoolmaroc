"""Relic art (docs/07-mechanics-and-assets.md): one 44x44 pixel sprite per Relic, drawn in code with
the pixelstudio library (tools/pixelstudio.py, from pixel-art-studio, MIT) and its craft rules:
hue-shifted ramps, shifted-shape cel shading toward a top-left light, selective outlines per
material, clusters not speckle. Designs are written on a 32-unit grid and drawn at 40 px (the
shapes are scaled before they are rasterised, never the image) inside a 44 px canvas, centred, so
they fill the inner face of the game's hexagon token without touching its rim (checked below;
quality limits in tools/relic-audit.py).

Every picture shows the Relic's EFFECT, not just its name: what triggers it and what it pays,
in the game's own vocabulary --
  cells and digits for Patterns and digits (odd digits blue, even red, as the grid prints them),
  red for Mult, blue for Chips, gold coins for $, a red "×N" (mult_label) or × sign for multipliers,
  the pink eraser for a Rewrite, the red puck for a Play, the loop arrow (retrigger) for a retrigger,
  the wrench for a Tool, the violet star for an Anomaly, a small hexagon for a Relic,
  Gilded gold / Iron steel / Zero grey / Crystal cyan for special cells.
A name pun is fine only when the effect is shown as well.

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
W, XO = 44, 2      # canvas 44 x 44 (the face is ~50 px wide and ~58 px tall); designs drawn 2 px in from each side
H, YO = 44, 2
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
        super().__init__(W, H)

    # Every primitive lands XO px to the right, so a design's 40 px frame sits inside the wider canvas
    # with room on both sides; polygons and ellipses rasterise into a scratch image and are shifted
    # the same way when stamped.
    lost = 0       # pixels a design tried to draw off the canvas (cut off): counted as a failure

    def _put(self, im, x, y, c, only=None):
        if not (0 <= x + XO < self.w and 0 <= y + YO < self.h) and c[3]:
            self.lost += 1
        Sprite._put(self, im, x + XO, y + YO, c, only)

    def _stamp(self, tmp, only):
        im = self._img()
        tp = tmp.load()
        for y in range(self.h):
            for x in range(self.w):
                if tp[x, y][3] > 0:
                    if not (0 <= x + XO < self.w and 0 <= y + YO < self.h):
                        self.lost += 1
                    Sprite._put(self, im, x + XO, y + YO, tp[x, y], only)

    @staticmethod
    def k(v):
        # The 32-unit grid maps onto 40 px, zoomed per design (ZOOM) about the grid centre.
        return int(round(16 * K + (v - 16) * K * Big.zoom))

    zoom = 1.0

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
        return Sprite.circle(self, self.k(cx), self.k(cy), max(1, int(round(r * K * Big.zoom))), c, fill=fill, only=only)

    def ellipse(self, x0, y0, x1, y1, c, fill=True, only=None):
        return Sprite.ellipse(self, self.k(x0), self.k(y0), self.k(x1), self.k(y1), c, fill=fill, only=only)

    def raw(self, x, y, c):
        return Sprite.px(self, x, y, c)


def selout(s, R):
    """Outline the current layer in its darkest shade; the lit (top and left) side one step lighter."""
    d0, lit = R[0], R[1]
    rgb = tuple(int(d0[i:i + 2], 16) for i in (1, 3, 5))
    if 0.2126 * rgb[0] + 0.7152 * rgb[1] + 0.0722 * rgb[2] > 120:   # a pale material: outline in ink
        d0, lit = INK, R[0]
    s.outline(d0, where="inside")
    im = s._img()
    p = im.load()
    dark = tuple(int(d0[i:i + 2], 16) for i in (1, 3, 5))
    for y in range(s.h):
        for x in range(s.w):
            if p[x, y][3] and p[x, y][:3] == dark:
                if (y == 0 or p[x, y - 1][3] == 0) or (x == 0 or p[x - 1, y][3] == 0):
                    p[x, y] = s._c(lit)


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
    "x": ["00000", "10001", "01010", "00100", "01010", "10001", "00000"],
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
    if ch:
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
        s.rect(7 + dx, 12 + dy, 18 + dx, 19 + dy, c, only=only)
        s.polygon([(16 + dx, 4 + dy), (29 + dx, 15 + dy), (29 + dx, 16 + dy), (16 + dx, 27 + dy)], c, only=only)
    shade(s, arrow, RED)
    s.rect(8, 13, 17, 13, RED[4], only="opaque")
    selout(s, RED)
    part(s, "origin")
    s.circle(4, 15.5, 3, INK, fill=True); s.circle(4, 15.5, 2, CREAM[3], fill=True); s.px(3, 14, "#FFFFFF")


@design
def factor(s):
    def cross(dx, dy, c, only):
        s.polygon([(4 + dx, 4 + dy), (10 + dx, 4 + dy), (28 + dx, 22 + dy), (28 + dx, 28 + dy), (22 + dx, 28 + dy), (4 + dx, 10 + dy)], c, only=only)
        s.polygon([(28 + dx, 4 + dy), (28 + dx, 10 + dy), (10 + dx, 28 + dy), (4 + dx, 28 + dy), (4 + dx, 22 + dy), (22 + dx, 4 + dy)], c, only=only)
    shade(s, cross, RED)
    selout(s, RED)
    for x, y in [(8, 6), (24, 6)]:
        s.px(x, y, RED[4])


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
    # Subtrahend (+6 Mult per −): a bold minus sign, a riveted red bar
    def bar(dx, dy, c, only):
        s.rect(2 + dx, 10 + dy, 30 + dx, 21 + dy, c, only=only)
    shade(s, bar, RED)
    s.rect(3, 11, 28, 11, RED[4], only="opaque")
    for x in (5, 26):
        s.rect(x, 15, x + 1, 16, RED[0]); s.px(x, 15, RED[3])
    for x, y in [(2, 10), (30, 10), (2, 21), (30, 21)]:
        s.px(x, y, None)
    selout(s, RED)


@design
def divisor(s):
    # a division sign: a thick purple bar with a gold gem above and below
    part(s, "bar")
    def bar(dx, dy, c, only):
        s.rect(3 + dx, 13 + dy, 29 + dx, 19 + dy, c, only=only)
    shade(s, bar, RED)
    for x, y in [(3, 13), (29, 13), (3, 19), (29, 19)]:
        s.px(x, y, None)
    selout(s, RED)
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
    # Runner (+16 Mult if the line contains a Run): a red running shoe racing over the Run 3-4-5
    part(s, "shoe")
    def shoe(dx, dy, c, only):
        s.polygon([(6 + dx, 5 + dy), (13 + dx, 3 + dy), (17 + dx, 8 + dy), (26 + dx, 10 + dy), (28 + dx, 14 + dy),
                   (27 + dx, 16 + dy), (6 + dx, 16 + dy)], c, only=only)
    shade(s, shoe, RED)
    selout(s, RED)
    part(s, "sole")
    s.rect(5, 16, 28, 18, CREAM[3]); s.rect(5, 18, 28, 18, CREAM[1])
    s.outline(INK, where="inside")
    part(s, "speed")
    for y, x0 in [(6, 1), (10, 0), (14, 1)]:
        s.rect(x0, y, x0 + 2, y + 0.6, RED[2])
    for i, d in enumerate("345"):
        tile(s, 3 + i * 12, 26, d, w=11, h=13)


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
    s.outline(RED[0], where="outside")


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
    shade(s, frame, BLUE)
    selout(s, BLUE)
    part(s, "glass")
    s.ellipse(9, 4, 23, 21, BLUE[3]); s.ellipse(9, 4, 21, 19, CREAM[4])
    glyph(s, Big.k(15.5) - 2, Big.k(12) - 3, "8", EVEN, scale=1)
    Sprite.line(s, 13, 7, 14, 6, "#FFFFFF"); Sprite.line(s, 12, 9, 12, 9, "#FFFFFF")


@design
def trident(s):
    # Sprinter (+100 Chips if the line contains a Run): a blue stopwatch timing the Run 3-4-5
    part(s, "button")
    s.rect(14.5, 0.5, 17.5, 2.5, STEEL[2]); s.outline(STEEL[0], where="outside")
    part(s, "case")
    def case(dx, dy, c, only):
        s.circle(16 + dx, 10 + dy, 7, c, fill=True, only=only)
    shade(s, case, BLUE)
    selout(s, BLUE)
    part(s, "face")
    s.circle(16, 10, 4.8, CREAM[4], fill=True)
    s.line(16, 10, 16, 6.5, INK); s.line(16, 10, 19, 11, BLUE[1])
    for i, d in enumerate("345"):
        tile(s, 4 + i * 11, 24, d, w=10, h=12)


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
    # Induction (+100 Chips if the line is a Sequence): blue dominoes falling in order, showing 1, 2, 3
    def rot(px_, py_, ox, oy, a):
        ca, sa = math.cos(a), math.sin(a)
        return (ox + (px_ - ox) * ca - (py_ - oy) * sa, oy + (px_ - ox) * sa + (py_ - oy) * ca)
    pips = {1: [(3.5, 12.5)], 2: [(2, 10), (5, 15)], 3: [(2, 9.5), (3.5, 12.5), (5, 15.5)]}
    for i, (x0, ang, n) in enumerate([(23, 0, 3), (13, 18, 2), (2, 32, 1)]):
        part(s, "d%d" % i)
        a = math.radians(ang)
        ox, oy = x0 + 7, 29
        corners = [rot(x, y, ox, oy, a) for x, y in [(x0, 7), (x0 + 7, 7), (x0 + 7, 29), (x0, 29)]]

        def dom(dx, dy, c, only, corners=corners):
            s.polygon([(x + dx, y + dy) for x, y in corners], c, only=only)
        shade(s, dom, NAVY)
        selout(s, NAVY)
        lx0, ly0 = rot(x0 + 1, 19, ox, oy, a); lx1, ly1 = rot(x0 + 6, 19, ox, oy, a)
        s.line(lx0, ly0, lx1, ly1, NAVY[4])
        for px0, py0 in pips[n]:
            px_, py_ = rot(x0 + px0, py0, ox, oy, a)
            Sprite.rect(s, Big.k(px_) - 1, Big.k(py_) - 1, Big.k(px_), Big.k(py_), "#FFFFFF")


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
    # Half-Line (+12 Mult if the line has 3 or fewer cells): a line of three cells, cut off, the rest left behind
    for i, d in enumerate("251"):
        tile(s, 0 + i * 10, 12, d, w=9, h=12)
    part(s, "rest")
    for x in (32,):
        Sprite.rect(s, x, 12, x + 7, 23, STEEL[1]); Sprite.rect(s, x + 1, 13, x + 6, 22, STEEL[4])
    part(s, "cut")
    for y in range(8, 29, 3):
        Sprite.rect(s, 30, y, 30, y + 1, RED[1])
    part(s, "bar")
    Sprite.rect(s, 0, 28, 28, 30, RED[2]); Sprite.rect(s, 0, 28, 28, 28, RED[3]); s.outline(RED[0], where="outside")


# ── Money and Rewrites ──────────────────────────────────────────────────────────

@design
def negative_balance(s):
    # Negative Balance (money may go down to −$20): an emptied clasp purse with a red minus tag
    part(s, "purse")
    def purse(dx, dy, c, only):
        s.polygon([(6 + dx, 12 + dy), (26 + dx, 12 + dy), (29 + dx, 20 + dy), (28 + dx, 26 + dy), (24 + dx, 29 + dy),
                   (8 + dx, 29 + dy), (4 + dx, 26 + dy), (3 + dx, 20 + dy)], c, only=only)
    shade(s, purse, BROWN)
    s.rect(9, 20, 23, 20, BROWN[1], only="opaque")
    selout(s, BROWN)
    part(s, "clasp")
    s.rect(6, 10, 26, 12, GOLD[2]); s.rect(6, 10, 26, 10, GOLD[4])
    for cx in (14, 18):
        s.circle(cx, 8, 1.8, GOLD[3], fill=True)
    s.outline(GOLD[0], where="outside")
    part(s, "tag")
    def tg(dx, dy, c, only):
        s.circle(24 + dx, 23 + dy, 5.5, c, fill=True, only=only)
    shade(s, tg, RED)
    selout(s, RED)
    s.rect(21, 22.5, 27, 23.8, "#FFFFFF")


@design
def reserve(s):
    # Reserve (+30 Chips per Rewrite still in hand): two spare erasers set aside beside a stack of blue chips
    eraser(s, 1, 4, name="e1")
    eraser(s, 1, 16, name="e2")
    part(s, "chips")
    for i in range(4):
        y = 28 - i * 2.8
        s.ellipse(20, y - 2, 30, y + 1.5, BLUE[1]); s.ellipse(20, y - 2.4, 30, y + 0.8, BLUE[3])
        s.rect(22, y - 1, 23, y - 1, CREAM[4])
    s.outline(BLUE[0], where="outside")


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
        s.rect(x0, y, x0 + 3, y + 0.6, RED[1])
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
    # Minimum (2× the lowest pending digit to Mult): a 1 cell at the bottom of a green valley, doubled into Mult
    part(s, "valley")
    def v(dx, dy, c, only):
        s.polygon([(1 + dx, 6 + dy), (6 + dx, 6 + dy), (16 + dx, 22 + dy), (26 + dx, 6 + dy), (31 + dx, 6 + dy), (31 + dx, 28 + dy), (1 + dx, 28 + dy)], c, only=only)
    shade(s, v, GREEN, light=2)
    s.polygon([(16, 22), (26, 6), (31, 6), (31, 10), (17, 27)], GREEN[1], only="opaque")
    selout(s, GREEN)
    tile(s, 15, 15, "1", w=11, h=13)
    mult_label(s, 15, 4, "x2")


@design
def entropy(s):
    # Entropy (1 free reroll per shop): the shuffle-reroll sign, and a coin struck out: it costs nothing
    for i, (pts, head) in enumerate([
        ([(3, 6), (11, 6), (21, 18), (25, 18)], [(24, 14), (29, 18), (24, 22)]),
        ([(3, 18), (11, 18), (21, 6), (25, 6)], [(24, 2), (29, 6), (24, 10)]),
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
    coin(s, 16, 25, 4, label=None, name="price")
    part(s, "free")
    thick(s, [(12, 28.5), (20, 21)], RED[2], w=(0, 1))
    s.outline(RED[0], where="outside")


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

# ── Batch 2: shared props ───────────────────────────────────────────────────────

FONT["$"] = ["00100", "01111", "10100", "01110", "00101", "11110", "00100"]


def coin(s, cx, cy, r, label="$", name=None):
    """A gold coin (32-unit centre and radius) with a stamped label."""
    part(s, name or "coin%d_%d" % (cx, cy))
    def c_(dx, dy, c, only):
        s.circle(cx + dx, cy + dy, r, c, fill=True, only=only)
    shade(s, c_, GOLD)
    s.circle(cx, cy, r - 1.6, GOLD[1], only="opaque")
    selout(s, GOLD)
    if label:
        glyph(s, Big.k(cx) - 2, Big.k(cy) - 3, label, GOLD[0])


def hexagon(s, cx, cy, r, R, name):
    """A small Relic token: a pointy-top hexagon in ramp R with a lighter face."""
    part(s, name)
    def pts(rr, dx=0, dy=0):
        return [(cx + rr * math.cos(math.radians(a)) + dx, cy + rr * math.sin(math.radians(a)) + dy) for a in range(-90, 270, 60)]
    s.polygon(pts(r), R[1]); s.polygon(pts(r, -0.6, -0.6), R[2], only="opaque")
    s.polygon(pts(r * 0.62), R[4], only="opaque"); s.polygon(pts(r * 0.62, 0.5, 0.5), R[3], only="opaque")
    selout(s, R)


def big_cell(s, x, y, w, h, ch, col, scale=2, name="cell"):
    """A large grid cell at native pixels with a scaled digit."""
    part(s, name)
    Sprite.rect(s, x, y, x + w - 1, y + h - 1, CREAM[1]); Sprite.rect(s, x, y, x + w - 2, y + h - 2, CREAM[3])
    Sprite.rect(s, x + 1, y + 1, x + w - 3, y + 1, CREAM[4])
    for cx, cy in [(x, y), (x + w - 1, y), (x, y + h - 1), (x + w - 1, y + h - 1)]:
        Sprite.px(s, cx, cy, None)
    s.outline(INK, where="outside")
    gw, gh = 5 * scale, 7 * scale
    glyph(s, x + (w - 1 - gw) // 2, y + (h - 1 - gh) // 2, ch, col, scale=scale)


def curve(s, f, x0, x1, R, name, step=0.05):
    """A 2 px thick plotted curve in 32-unit coordinates, outlined."""
    part(s, name)
    pts = []
    x = x0
    while x <= x1:
        pts.append((x, f(x))); x += step
    for (a, b), (c, d) in zip(pts, pts[1:]):
        Sprite.line(s, Big.k(a), Big.k(b), Big.k(c), Big.k(d), R[2])
        Sprite.line(s, Big.k(a), Big.k(b) + 1, Big.k(c), Big.k(d) + 1, R[2])
        Sprite.line(s, Big.k(a), Big.k(b) - 1, Big.k(c), Big.k(d) - 1, R[3])
    s.outline(R[0], where="outside")


def mini_grid(s, cells, x0=4, y0=4, size=10, gap=1):
    """A 3x3 patch of grid cells. cells[(c, r)] = (kind, digit), kind 'cream', 'lit' or 'empty'."""
    for (c, r), (kind, d) in cells.items():
        x, y = x0 + c * (size + gap), y0 + r * (size + gap)
        part(s, "g%d%d" % (c, r))
        if kind == "empty":
            Sprite.rect(s, x, y, x + size - 1, y + size - 1, BLUE[1]); Sprite.rect(s, x + 1, y + 1, x + size - 2, y + size - 2, BLUE[4])
            Sprite.rect(s, x + 3, y + 3, x + size - 4, y + size - 4, "#FFFFFF")
            continue
        R = GOLD if kind == "lit" else CREAM
        Sprite.rect(s, x, y, x + size - 1, y + size - 1, R[1]); Sprite.rect(s, x, y, x + size - 2, y + size - 2, R[3])
        Sprite.rect(s, x + 1, y + 1, x + size - 3, y + 1, R[4])
        s.outline(INK, where="inside")
        if d:
            glyph(s, x + (size - 5) // 2, y + (size - 7) // 2, d, digit_col(d))


# ── Batch 2 designs ─────────────────────────────────────────────────────────────

@design
def set_theory(s):
    # Set Theory (+3 Mult per Relic owned): your Relics gathered inside set braces { }
    for i, (cx, cy, R) in enumerate([(11, 11, BLUE), (21, 11, PURPLE), (16, 21, GREEN)]):
        hexagon(s, cx, cy, 6, R, "h%d" % i)
    part(s, "braces")
    for sx in (1, -1):
        x = 16 - sx * 14
        pts = [(x + sx * 3, 3), (x + sx * 1.5, 4.5), (x + sx * 1.5, 14), (x, 16), (x + sx * 1.5, 18), (x + sx * 1.5, 27.5), (x + sx * 3, 29)]
        for (a, b), (c, d) in zip(pts, pts[1:]):
            for w in (0, 1):
                Sprite.line(s, Big.k(a) + w * sx, Big.k(b), Big.k(c) + w * sx, Big.k(d), RED[2])
    s.outline(RED[0], where="outside")


@design
def patience(s):
    # Patience ($2 per Rewrite left if none were used): a full hourglass, untouched, a coin waiting beside
    part(s, "glass")
    s.polygon([(9, 5), (23, 5), (17, 16), (23, 27), (9, 27), (15, 16)], BLUE[4])
    s.polygon([(10, 6), (22, 6), (17, 13), (15, 13)], GOLD[3])
    s.rect(10, 6, 22, 6, GOLD[4])
    s.outline(BLUE[1], where="outside")
    part(s, "frame")
    for y in (2, 27):
        def bar(dx, dy, c, only, y=y):
            s.rect(6 + dx, y + dy, 26 + dx, y + 3 + dy, c, only=only)
        shade(s, bar, BROWN, light=2)
    s.rect(7, 5, 8, 27, BROWN[2]); s.rect(24, 5, 25, 27, BROWN[1])
    selout(s, BROWN)
    coin(s, 26, 24, 5)


@design
def half_life(s):
    # Half-Life (+12 Mult, may decay): a flask half full of glowing red, half of it already gone
    part(s, "flask")
    def flask(dx, dy, c, only):
        s.rect(12 + dx, 2 + dy, 19 + dx, 12 + dy, c, only=only)
        s.polygon([(12 + dx, 11 + dy), (19 + dx, 11 + dy), (28 + dx, 27 + dy), (26 + dx, 30 + dy), (5 + dx, 30 + dy), (3 + dx, 27 + dy)], c, only=only)
    flask(0, 0, BLUE[3], None)
    flask(-1, -1, BLUE[4], "opaque")
    s.polygon([(7.5, 19), (23.5, 19), (28, 27), (26, 30), (5, 30), (3, 27)], RED[3], only="opaque")
    s.polygon([(7.5, 19), (23.5, 19), (24.5, 21), (6.5, 21)], RED[4], only="opaque")
    s.polygon([(20, 22), (26, 22), (28, 27), (26, 30), (18, 30)], RED[2], only="opaque")
    s.rect(11, 1, 20, 3, STEEL[3])
    s.outline(SLATE[0], where="inside")
    part(s, "bubbles")
    s.circle(12, 25, 1.5, RED[4], fill=True)
    s.rect(15, 14, 16, 15, RED[3])
    s.rect(16, 7, 17, 8, RED[3])


@design
def isotope(s):
    # Isotope (×3 Mult, may decay): an atom, a red nucleus and three electron orbits, ×3
    part(s, "orbits")
    for a in (0, 60, 120):
        t = math.radians(a)
        for k in range(240):
            u = math.radians(k * 1.5)
            x, y = 13.5 * math.cos(u), 5 * math.sin(u)
            X = 16 + x * math.cos(t) - y * math.sin(t); Y = 16 + x * math.sin(t) + y * math.cos(t)
            Sprite.px(s, Big.k(X), Big.k(Y), BLUE[2])
    s.outline(BLUE[0], where="outside")
    part(s, "electrons")
    for a in (0, 60, 120):
        t = math.radians(a)
        x, y = 13.5 * math.cos(math.radians(a + 50)), 5 * math.sin(math.radians(a + 50))
        X = 16 + x * math.cos(t) - y * math.sin(t); Y = 16 + x * math.sin(t) + y * math.cos(t)
        s.circle(X, Y, 1.8, GOLD[3], fill=True)
    s.outline(GOLD[0], where="outside")
    part(s, "nucleus")
    def nuc(dx, dy, c, only):
        s.circle(16 + dx, 16 + dy, 5, c, fill=True, only=only)
    shade(s, nuc, RED)
    selout(s, RED)
    mult_label(s, 29, 33, "x3")


@design
def even_function(s):
    # Even Function (+4 Mult per even cell): y = x², the same either side of the axis, in even red
    part(s, "axes")
    s.rect(3, 27, 29, 27, SLATE[1]); s.rect(16, 3, 16, 29, SLATE[1])
    curve(s, lambda x: 26 - (x - 16) ** 2 / 6.5, 4, 28, RED, "curve")
    tile(s, 4, 7, "2", w=11, h=13)
    tile(s, 25, 7, "4", w=11, h=13)


@design
def odd_function(s):
    # Odd Function (+31 Chips per odd cell): y = x³, turning through the origin, in odd blue
    part(s, "axes")
    s.rect(2, 16, 30, 16, SLATE[1]); s.rect(16, 2, 16, 30, SLATE[1])
    curve(s, lambda x: 16 - ((x - 16) / 9.5) ** 3 * 11, 6.5, 25.5, BLUE, "curve")
    tile(s, 2, 25, "3", w=11, h=13)
    tile(s, 27, 2, "5", w=11, h=13)


@design
def identity(s):
    # Identity (each scored 1: +20 Chips and +4 Mult): a big 1 cell, a blue chip and a red plus at its sides
    big_cell(s, 9, 5, 22, 29, "1", ODD, scale=3)
    part(s, "chip")
    s.circle(4.5, 25, 3.5, BLUE[2], fill=True); s.circle(4.5, 25, 2, BLUE[4], fill=True); s.outline(BLUE[0], where="outside")
    part(s, "mult")
    s.rect(26, 3, 27, 10, RED[2]); s.rect(23, 6, 30, 7, RED[2]); s.outline(RED[0], where="outside")


@design
def dividend(s):
    # Dividend (scored primes may pay $2): a gold coin stamped with the prime 2, a second coin behind
    coin(s, 21, 11, 7.5, label="$", name="back")
    part(s, "front")
    def c_(dx, dy, c, only):
        s.circle(13 + dx, 19 + dy, 10.5, c, fill=True, only=only)
    shade(s, c_, GOLD)
    s.circle(13, 19, 8.5, GOLD[1], only="opaque")
    selout(s, GOLD)
    glyph(s, Big.k(13) - 4, Big.k(19) - 6, "2", GOLD[0], scale=2)
    glyph(s, Big.k(13) - 5, Big.k(19) - 7, "2", GOLD[4], scale=2)


@design
def recurrence(s):
    # Recurrence (+Mult for each time this Pattern was played): a red loop arrow round a tally
    part(s, "loop")
    for k in range(0, 300, 2):
        u = math.radians(k - 60)
        for rr in (11, 12, 13):
            Sprite.px(s, Big.k(16 + rr * math.cos(u)), Big.k(16 + rr * math.sin(u)), RED[3] if rr == 11 else RED[2])
    hx, hy = 16 + 12 * math.cos(math.radians(240)), 16 + 12 * math.sin(math.radians(240))
    s.polygon([(hx - 5, hy), (hx + 3, hy - 5), (hx + 2, hy + 5)], RED[2])
    s.outline(RED[0], where="outside")
    part(s, "tally")
    for x in (11, 14, 17, 20):
        s.rect(x, 11, x, 21, INK)
    s.line(9, 19, 22, 12, INK); s.line(9, 20, 22, 13, INK)


@design
def composite_streak(s):
    # Composite Streak (+1 Mult per line with no primes): composite cells 4-6-9 linked in a chain, a streak flame above
    part(s, "chain")
    for x in (10, 21):
        s.ellipse(x - 4, 19, x + 4, 24, STEEL[2]); s.ellipse(x - 2, 20.5, x + 2, 22.5, None)
    s.outline(STEEL[0], where="outside")
    for x, d in [(1, "4"), (14, "6"), (27, "9")]:
        tile(s, x, 19, d, w=12, h=14)
    part(s, "flame")
    def fl(dx, dy, c, only):
        s.polygon([(16 + dx, 1 + dy), (21 + dx, 7 + dy), (20 + dx, 12 + dy), (12 + dx, 12 + dy), (11 + dx, 7 + dy)], c, only=only)
    shade(s, fl, ORANGE)
    s.polygon([(16, 5), (18.5, 9), (17.5, 12), (14.5, 12), (13.5, 9)], GOLD[4], only="opaque")
    selout(s, RED)


@design
def accrual(s):
    # Accrual (+$3 sell value each round): coin stacks growing taller, a green arrow climbing
    for i, n in enumerate([2, 4, 6]):
        part(s, "stack%d" % i)
        x = 3 + i * 9
        for k in range(n):
            y = 28 - k * 3.4
            s.ellipse(x, y - 2, x + 8, y + 2, GOLD[1]); s.ellipse(x, y - 2.5, x + 8, y + 1, GOLD[3])
            s.rect(x + 1.5, y - 1.5, x + 4, y - 1.5, GOLD[4], only="opaque")
        selout(s, GOLD)
    part(s, "arrow")
    s.polygon([(20, 3), (29, 3), (29, 12)], GREEN[3])
    s.polygon([(15, 14), (24, 6), (26.5, 8.5), (17.5, 16.5)], GREEN[2]); s.line(15, 14, 24, 6, GREEN[4])
    s.outline(GREEN[0], where="outside")


@design
def monotonic(s):
    # Monotonic (+15 Chips per Sequence played): blue bars that only ever climb
    part(s, "frame"); s.rect(3, 3, 3, 28, SLATE[1]); s.rect(3, 28, 29, 28, SLATE[1])
    part(s, "bars")
    for i, h in enumerate([5, 9, 14, 20]):
        x = 6 + i * 6
        def bar(dx, dy, c, only, x=x, h=h):
            s.rect(x + dx, 27 - h + dy, x + 4 + dx, 27 + dy, c, only=only)
        shade(s, bar, BLUE, light=2)
    selout(s, BLUE)
    part(s, "arrow")
    s.polygon([(5, 17), (21, 6), (22.5, 8.5), (6.5, 19.5)], GOLD[2]); s.line(5, 17, 21, 6, GOLD[4])
    s.polygon([(18, 2.5), (27, 2.5), (25, 11)], GOLD[3])
    s.outline(GOLD[0], where="outside")


@design
def decay(s):
    # Decay (+100 Chips, −5 per line): a blue candle burning down, wax pooling
    part(s, "wax")
    def wax(dx, dy, c, only):
        s.rect(11 + dx, 13 + dy, 21 + dx, 27 + dy, c, only=only)
        s.ellipse(5 + dx, 25 + dy, 27 + dx, 30 + dy, c, only=only)
    shade(s, wax, BLUE)
    s.rect(18, 15, 19, 21, BLUE[4], only="opaque"); s.rect(21, 14, 21, 25, BLUE[1], only="opaque")
    selout(s, BLUE)
    part(s, "wick"); s.rect(16, 10, 16, 13, INK)
    part(s, "flame")
    s.polygon([(16, 1), (19.5, 6), (18.5, 10), (13.5, 10), (12.5, 6)], ORANGE[3]); s.polygon([(16, 4), (17.5, 7), (16.5, 10), (15, 10), (14.5, 7)], GOLD[4])
    s.outline(ORANGE[0], where="outside")


@design
def adjacency(s):
    # Adjacency (cells touching the played line side-on score): a played cell, its four side neighbours lit gold
    cells = {(c, r): ("cream", None) for c in range(3) for r in range(3)}
    cells[(1, 1)] = ("cream", "5")
    for c, r in [(1, 0), (0, 1), (2, 1), (1, 2)]:
        cells[(c, r)] = ("lit", None)
    mini_grid(s, cells, x0=4, y0=4, size=10, gap=1)
    part(s, "ring"); Sprite.rect(s, 14, 14, 25, 25, RED[2], fill=False)


@design
def remainder(s):
    # Remainder (+2 Chips per empty cell): a patch of grid, the cells left empty glowing blue
    digits = "263841759"
    cells = {(c, r): ("cream", digits[c * 3 + r]) for c in range(3) for r in range(3)}
    for c, r in [(2, 0), (0, 2), (1, 1), (2, 2)]:
        cells[(c, r)] = ("empty", None)
    mini_grid(s, cells, x0=4, y0=4, size=10, gap=1)


@design
def sieve(s):
    # Sieve ($5 for Rewriting a line holding 3+ primes): prime cells caught in a mesh sieve, a coin dropping through
    part(s, "rim")
    def rim(dx, dy, c, only):
        s.ellipse(2 + dx, 13 + dy, 30 + dx, 25 + dy, c, only=only)
    shade(s, rim, STEEL, light=2)
    s.ellipse(4.5, 14.5, 27.5, 22.5, STEEL[0], only="opaque")
    for x in range(7, 27, 3):
        s.line(x, 15, x, 22, STEEL[2], only="opaque")
    selout(s, STEEL)
    for x, y, d in [(6, 4, "2"), (16, 1, "3"), (26, 5, "7")]:
        tile(s, x, y, d, w=10, h=12)
    coin(s, 16, 28.5, 3.5, label=None, name="drop")


@design
def gradient(s):
    # Gradient (+1 Mult per line, −1 per Rewrite): a slope shaded red, an arrow running up it
    part(s, "slope")
    x0, x1, yb, yt = Big.k(2), Big.k(30), Big.k(28), Big.k(5)
    for x in range(x0, x1 + 1):
        top = yb - (x - x0) * (yb - yt) / (x1 - x0)
        band = min(3, (x - x0) * 4 // (x1 - x0 + 1))
        Sprite.rect(s, x, int(round(top)), x, yb, RED[1 + band])
    selout(s, RED)
    part(s, "arrow")
    thick(s, [(4, 20), (18, 8.5)], GOLD[3], w=(0, 1, 2))
    s.polygon([(14, 5), (23, 4), (21, 13)], GOLD[3])
    s.line(4, 20, 17, 9, GOLD[4])
    s.outline(GOLD[0], where="outside")


@design
def base_case(s):
    # Base Case (a Sequence with a 1 makes a Tool): a 1 cell on its foundation stone, the Tool it earns beside it
    part(s, "plinth")
    def pl(dx, dy, c, only):
        s.rect(3 + dx, 23 + dy, 29 + dx, 29 + dy, c, only=only)
        s.rect(7 + dx, 18 + dy, 25 + dx, 23 + dy, c, only=only)
    shade(s, pl, STONE)
    s.rect(4, 23, 28, 23, STONE[4], only="opaque"); s.rect(8, 18, 24, 18, STONE[4], only="opaque")
    selout(s, STONE)
    big_cell(s, 12, 2, 16, 21, "1", ODD, scale=2)
    wrench(s, 3, 15, 7, 4, name="tool")


@design
def assignment(s):
    # Assignment ($4 for the listed Pattern, new each round): a clipboard, one Pattern ticked, a coin beside
    part(s, "board")
    def bd(dx, dy, c, only):
        s.rect(4 + dx, 4 + dy, 24 + dx, 30 + dy, c, only=only)
    shade(s, bd, BROWN, light=2)
    selout(s, BROWN)
    part(s, "paper")
    s.rect(6, 7, 22, 28, CREAM[4]); s.rect(21, 7, 22, 28, CREAM[2]); s.outline(CREAM[0], where="inside")
    for y in (11, 17, 23):
        s.rect(8, y, 10, y + 2, INK, fill=False)
        s.rect(12, y + 1, 20 if y != 17 else 18, y + 1, SLATE[2])
    part(s, "tick")
    s.line(8, 17, 9, 19, GREEN[1]); s.line(9, 19, 13, 14, GREEN[1]); s.line(10, 19, 14, 14, GREEN[2])
    part(s, "clip")
    s.rect(10, 2, 18, 6, STEEL[3]); s.rect(10, 5, 18, 6, STEEL[1]); s.outline(STEEL[0], where="inside")
    coin(s, 25.5, 24, 5.5)


@design
def abstention(s):
    # Abstention (+3 Mult per pack skipped): a sealed pack, a red arrow hopping right over it
    part(s, "pack")
    def pk(dx, dy, c, only):
        s.rect(8 + dx, 13 + dy, 24 + dx, 30 + dy, c, only=only)
    shade(s, pk, PURPLE)
    s.rect(8, 19, 24, 21, GOLD[3], only="opaque"); s.rect(8, 19, 24, 19, GOLD[4], only="opaque")
    selout(s, PURPLE)
    for y in (13, 30):
        for x in range(8, 25, 2):
            s.px(x, y, None)
    s.circle(16, 20, 2.5, GOLD[3], fill=True); s.circle(16, 20, 1, PURPLE[1], fill=True)
    part(s, "hop")
    for k in range(0, 160, 2):
        u = math.radians(190 + k)
        for rr in (10.5, 11.5):
            Sprite.px(s, Big.k(15 + rr * math.cos(u)), Big.k(14 + rr * 0.85 * math.sin(u)), RED[2])
    s.polygon([(22, 10), (30, 10), (26, 16)], RED[2])
    s.outline(RED[0], where="outside")


@design
def perfect_square(s):
    # Perfect Square (+10 Chips per 4-cell line): four cells packed into a square, framed in blue
    part(s, "frame")
    Sprite.rect(s, 6, 6, 33, 33, BLUE[2]); Sprite.rect(s, 8, 8, 31, 31, None)
    Sprite.rect(s, 6, 6, 33, 6, BLUE[3]); Sprite.rect(s, 6, 6, 6, 33, BLUE[3])
    s.outline(BLUE[0], where="outside")
    for (x, y), d in zip([(9, 9), (20, 9), (9, 20), (20, 20)], "1496"):
        tile(s, x, y, d, w=11, h=11)


@design
def population(s):
    # Population (2 Common Relics each Challenge): a Relic and the two small ones it brings along
    hexagon(s, 13, 13, 10.5, BLUE, "big")
    hexagon(s, 24.5, 22, 6, BLUE, "a")
    hexagon(s, 11, 27, 4.5, BLUE, "b")
    part(s, "plus")
    s.rect(26, 3, 27, 10, GREEN[2]); s.rect(23, 6, 30, 7, GREEN[2]); s.outline(GREEN[0], where="outside")


@design
def first_prime(s):
    # First Prime (first scored prime: ×2 Mult): a 2 cell wearing a gold crown
    big_cell(s, 9, 12, 19, 26, "2", EVEN, scale=2)
    part(s, "crown")
    def cr(dx, dy, c, only):
        s.polygon([(8 + dx, 10 + dy), (8 + dx, 2 + dy), (12 + dx, 6 + dy), (16 + dx, 1 + dy), (20 + dx, 6 + dy), (24 + dx, 2 + dy), (24 + dx, 10 + dy)], c, only=only)
    shade(s, cr, GOLD)
    selout(s, GOLD)
    s.rect(15, 6, 16, 7, RED[2])
    mult_label(s, 30, 22, "x2")


@design
def held_primes(s):
    # Pending Primes (each pending prime may pay $1): pencilled-in prime cells 5 and 7, a coin beside
    for x, y, d in [(2, 5, "5"), (15, 9, "7")]:
        tile(s, x, y, d, w=12, h=14)
    part(s, "pencil")
    def pc(dx, dy, c, only):
        s.polygon([(4 + dx, 28 + dy), (8 + dx, 25.5 + dy), (21 + dx, 25.5 + dy), (21 + dx, 30 + dy), (8 + dx, 30 + dy)], c, only=only)
    shade(s, pc, GOLD, light=2)
    s.polygon([(4, 28), (8, 25.5), (8, 30)], CREAM[3], only="opaque")
    s.rect(19, 25.5, 21, 30, PINK[2], only="opaque")
    selout(s, GOLD)
    s.px(4, 28, INK)
    coin(s, 26, 21, 5)

# ── Batch 3: shared props ───────────────────────────────────────────────────────

FONT["?"] = ["01110", "11011", "00011", "00110", "01100", "00000", "01100"]
IRON = ramp("#8F9BA6", 5, hue_shift=6)      # the grid's Iron cell colour (ui/main.gd _special_color)
ZERO = ramp("#6D7378", 5, hue_shift=6)      # the grid's Zero cell colour
CYAN = ramp("#4FC3D9", 5)


def cell_r(s, x, y, w, h, ch, col, R=CREAM, scale=1, name=None):
    """A grid cell at native pixels in any ramp (cream, gilded gold, iron...), digit centred."""
    part(s, name or "c%d_%d" % (x, y))
    Sprite.rect(s, x, y, x + w - 1, y + h - 1, R[1]); Sprite.rect(s, x, y, x + w - 2, y + h - 2, R[3])
    Sprite.rect(s, x + 1, y + 1, x + w - 3, y + 1, R[4])
    for cx, cy in [(x, y), (x + w - 1, y), (x, y + h - 1), (x + w - 1, y + h - 1)]:
        Sprite.px(s, cx, cy, None)
    s.outline(INK, where="outside")
    if ch:
        gw, gh = 5 * scale, 7 * scale
        glyph(s, x + (w - 1 - gw) // 2, y + (h - 1 - gh) // 2, ch, col, scale=scale)


def retrigger(s, cx, cy, r, R=RED, name="again", start=200, sweep=280):
    """The retrigger mark: a thick circular arrow (32-unit centre and radius)."""
    part(s, name)
    for k in range(0, sweep, 2):
        u = math.radians(start + k)
        for rr in (r - 0.8, r, r + 0.8):
            Sprite.px(s, Big.k(cx + rr * math.cos(u)), Big.k(cy + rr * math.sin(u)), R[2])
    u = math.radians(start + sweep)
    hx, hy = cx + r * math.cos(u), cy + r * math.sin(u)
    tx, ty = -math.sin(u), math.cos(u)                   # direction of travel
    nx, ny = math.cos(u), math.sin(u)
    s.polygon([(hx + nx * 3, hy + ny * 3), (hx - nx * 3, hy - ny * 3), (hx + tx * 3.5, hy + ty * 3.5)], R[2])
    s.outline(R[0], where="outside")


def wrench(s, x0, y0, x1, y1, name="wrench", R=None):
    """A steel wrench from handle end (x0, y0) to jaw end (x1, y1), 32 units."""
    part(s, name)
    L = math.hypot(x1 - x0, y1 - y0); ux, uy = (x1 - x0) / L, (y1 - y0) / L; px_, py_ = -uy, ux
    def w(dx, dy, c, only):
        s.polygon([(x0 + px_ * 1.3 + dx, y0 + py_ * 1.3 + dy), (x1 + px_ * 1.3 + dx, y1 + py_ * 1.3 + dy),
                   (x1 - px_ * 1.3 + dx, y1 - py_ * 1.3 + dy), (x0 - px_ * 1.3 + dx, y0 - py_ * 1.3 + dy)], c, only=only)
        s.circle(x1 + dx, y1 + dy, 3.6, c, fill=True, only=only)
    R = R or STEEL
    shade(s, w, R)
    s.circle(x1 + ux * 2.6, y1 + uy * 2.6, 1.8, None, fill=True)
    s.rect(x1 + ux * 2.6 - 1, y1 + uy * 2.6 - 1, x1 + ux * 5, y1 + uy * 5, None)
    selout(s, R)


def eraser(s, x, y, name="eraser", R=PINK):
    """A small eraser block, top-left corner (x, y) in 32 units, 16 x 10."""
    part(s, name)
    def e(dx, dy, c, only):
        s.polygon([(x + dx, y + 5 + dy), (x + 9 + dx, y + dy), (x + 16 + dx, y + 4 + dy), (x + 16 + dx, y + 8 + dy),
                   (x + 7 + dx, y + 13 + dy), (x + dx, y + 9 + dy)], c, only=only)
    shade(s, e, R)
    s.polygon([(x, y + 9), (x + 7, y + 13), (x + 7, y + 9), (x, y + 5)], R[1], only="opaque")
    s.line(x + 7, y + 9, x + 16, y + 4, R[0], only="opaque")
    selout(s, R)


# ── Batch 3 designs ─────────────────────────────────────────────────────────────

@design
def rebate(s):
    # Rebate ($5 per Rewrite of a line holding the named digit): an eraser at work on a 7 cell, a coin paid back
    cell_r(s, 3, 3, 15, 18, "7", ODD, scale=2)
    eraser(s, 9, 14)
    coin(s, 25, 9, 5.5)
    part(s, "crumbs")
    for x, y in [(5, 30), (10, 31)]:
        s.rect(x, y, x + 1, y + 1, PINK[2]); s.px(x, y, PINK[3])


@design
def conjecture(s):
    # Conjecture (opening a pack may make a Tool): an opened pack, a wrench and a question mark rising out
    wrench(s, 11, 20, 18, 6)
    part(s, "pack")
    def pk(dx, dy, c, only):
        s.polygon([(6 + dx, 16 + dy), (12 + dx, 19 + dy), (20 + dx, 16 + dy), (26 + dx, 19 + dy), (26 + dx, 30 + dy), (6 + dx, 30 + dy)], c, only=only)
    shade(s, pk, PURPLE)
    s.rect(6, 23, 26, 25, GOLD[3], only="opaque"); s.rect(6, 23, 26, 23, GOLD[4], only="opaque")
    selout(s, PURPLE)
    part(s, "q")
    glyph(s, Big.k(25), Big.k(3), "?", GOLD[3], scale=2)
    s.outline(GOLD[0], where="outside")


@design
def practitioner(s):
    # Practitioner (+1 Mult per Tool used): a well-used wrench and pencil crossed, a red plus for the Mult
    part(s, "pencil")
    def pc(dx, dy, c, only):
        s.polygon([(5 + dx, 25 + dy), (7 + dx, 28 + dy), (26 + dx, 9 + dy), (23 + dx, 6 + dy)], c, only=only)
    shade(s, pc, GOLD, light=2)
    s.polygon([(4, 26), (6, 29), (3, 29)], CREAM[3]); s.px(3, 29, INK)
    s.polygon([(23, 6), (26, 9), (28, 7), (25, 4)], PINK[2])
    selout(s, GOLD)
    wrench(s, 26, 27, 9, 10)
    part(s, "mult")
    s.rect(26, 15, 27, 22, RED[2]); s.rect(23, 18, 30, 19, RED[2]); s.outline(RED[0], where="outside")


@design
def capacity(s):
    # Capacity (+1 special cell in every grid): a grid patch with special cells and a green plus for one more
    cells = {(c, r): ("cream", d) for (c, r), d in zip([(c, r) for r in range(3) for c in range(3)], "538129746")}
    cells[(1, 1)] = ("cream", None); cells[(0, 2)] = ("cream", None); cells[(2, 0)] = ("cream", None); cells[(2, 2)] = ("cream", None)
    mini_grid(s, cells, x0=4, y0=4, size=10, gap=1)
    cell_r(s, 15, 15, 10, 10, "", INK, R=GOLD, name="gild")
    cell_r(s, 4, 26, 10, 10, "", INK, R=IRON, name="iron")
    cell_r(s, 26, 4, 10, 10, "", INK, R=CYAN, name="crys")
    part(s, "plus")
    Sprite.rect(s, 29, 25, 31, 35, GREEN[2]); Sprite.rect(s, 25, 29, 35, 31, GREEN[2]); s.outline(GREEN[0], where="outside")


@design
def scratchpad(s):
    # Scratchpad (+1 Rewrite; unused Rewrites pay $1): a spiral notepad of working, a coin at its corner
    part(s, "pad")
    def pd(dx, dy, c, only):
        s.rect(5 + dx, 5 + dy, 24 + dx, 30 + dy, c, only=only)
    pd(0, 0, CREAM[2], None); pd(-1, -1, CREAM[4], "opaque")
    s.outline(SLATE[0], where="inside")
    for y in (12, 16, 20, 24):
        s.rect(8, y, 21, y, BLUE[3])
    s.line(8, 11, 12, 9, INK); s.line(12, 9, 14, 11, INK); s.line(14, 11, 18, 9, INK)
    s.line(9, 19, 19, 15, RED[2]); s.line(9, 15, 19, 19, RED[2])
    part(s, "rings")
    for x in range(8, 23, 4):
        s.rect(x, 3, x + 1, 7, STEEL[3]); s.rect(x, 6, x + 1, 7, STEEL[1])
    s.outline(STEEL[0], where="outside")
    coin(s, 25.5, 25.5, 5.5)


@design
def annuity(s):
    # Annuity ($4 at the end of every round): a calendar page, each day paid in gold
    part(s, "cal")
    def cl(dx, dy, c, only):
        s.rect(3 + dx, 5 + dy, 27 + dx, 28 + dy, c, only=only)
    cl(0, 0, CREAM[2], None); cl(-1, -1, CREAM[4], "opaque")
    s.rect(3, 5, 27, 10, RED[2]); s.rect(3, 5, 27, 5, RED[3])
    s.outline(SLATE[0], where="inside")
    for r in range(3):
        for c in range(4):
            x, y = 6 + c * 5.5, 13 + r * 5
            s.rect(x, y, x + 2, y + 2, GOLD[2] if (r, c) < (1, 3) else SLATE[3])
    part(s, "rings")
    for x in (8, 21):
        s.rect(x, 3, x + 1, 7, STEEL[3])
    s.outline(STEEL[0], where="outside")
    coin(s, 25, 25, 6)


@design
def depreciation(s):
    # Depreciation (+15 Mult, −3 each round): a red price tag, its value sliding downhill
    part(s, "tag")
    def tg(dx, dy, c, only):
        s.polygon([(3 + dx, 9 + dy), (9 + dx, 3 + dy), (25 + dx, 3 + dy), (25 + dx, 15 + dy), (9 + dx, 15 + dy)], c, only=only)
    shade(s, tg, RED)
    s.circle(8, 9, 1.5, None, fill=True)
    selout(s, RED)
    glyph(s, Big.k(13), Big.k(5.5), "$", "#FFFFFF")
    part(s, "trend")
    pts = [(4, 19), (11, 22), (17, 21), (23, 27)]
    for (a, b), (c, d) in zip(pts, pts[1:]):
        for w in (0, 1):
            Sprite.line(s, Big.k(a), Big.k(b) + w, Big.k(c), Big.k(d) + w, RED[1])
    s.polygon([(21, 29), (28, 29), (27, 22)], RED[1])
    s.outline(RED[0], where="outside")


@design
def squares(s):
    # Squares (each scored 4 or 9: Chips and Mult): a 4 over its 2×2 of dots, a 9 over its 3×3
    for x, d, n in [(3, "4", 2), (21, "9", 3)]:
        cell_r(s, x, 3, 16, 17, d, digit_col(d), scale=2)
        part(s, "dots%s" % d)
        step = 4
        ox = x + 8 - (n * step - 1) // 2
        for i in range(n):
            for j in range(n):
                Sprite.rect(s, ox + i * step, 24 + j * step, ox + i * step + 2, 24 + j * step + 2, digit_col(d))


@design
def prime_mult(s):
    # Prime Mult (+3 Mult per scored prime): the four primes 2, 3, 5, 7 fanned, glowing red underneath
    part(s, "glow")
    s.ellipse(3, 24, 29, 30, RED[3]); s.ellipse(7, 25, 25, 29, RED[4])
    for (x, y), d in zip([(1, 15), (10, 9), (19, 9), (28, 15)], "2357"):
        tile(s, x, y, d, w=11, h=13)


@design
def gilt_edge(s):
    # Gilt Edge (scored Gilded cells give $6): a gilded cell, edged and shining, coins at its foot
    cell_r(s, 7, 3, 24, 26, "$", GOLD[0], R=GOLD, scale=2, name="gilded")
    part(s, "shine")
    for x, y in [(30, 2), (5, 10)]:
        Sprite.rect(s, x, y - 2, x, y + 2, "#FFFFFF"); Sprite.rect(s, x - 2, y, x + 2, y, "#FFFFFF")
    coin(s, 8, 27, 4, label=None, name="c1")
    coin(s, 24, 28, 4, label=None, name="c2")


@design
def valuation(s):
    # Valuation (+Mult equal to the other Relics' sell value): a Relic with a price tag on a string
    hexagon(s, 12, 18, 10, PURPLE, "relic")
    part(s, "string")
    s.line(19, 10, 23, 6, INK)
    part(s, "tag")
    def tg(dx, dy, c, only):
        s.polygon([(20 + dx, 6 + dy), (24 + dx, 2 + dy), (30 + dx, 8 + dy), (30 + dx, 18 + dy), (20 + dx, 18 + dy)], c, only=only)
    shade(s, tg, GOLD)
    s.circle(25, 6.5, 1, None, fill=True)
    selout(s, GOLD)
    glyph(s, Big.k(25) - 2, Big.k(10), "$", GOLD[0])
    part(s, "mult")
    s.rect(4, 2, 5.6, 9, RED[2]); s.rect(1.2, 4.7, 8.4, 6.3, RED[2]); s.outline(RED[0], where="outside")


@design
def leading_digit(s):
    # Leading Digit (retrigger the first cell twice): a line of cells, the first one ringed by a red retrigger arrow
    for x, d in [(20, "4"), (30, "8")]:
        tile(s, x, 24, d, w=9, h=12)
    cell_r(s, 3, 19, 15, 18, "6", EVEN, R=GOLD, scale=2, name="first")
    retrigger(s, 8.5, 8, 6, start=160, sweep=230)


@design
def eight_held(s):
    # Eight Pending (+13 Mult per pending 8): an 8 pencilled in and waiting, a red glow beneath
    part(s, "glow")
    s.ellipse(4, 25, 28, 31, RED[3]); s.ellipse(8, 26, 24, 30, RED[4])
    cell_r(s, 6, 2, 21, 26, "8", EVEN, scale=2, name="eight")
    part(s, "pencil")
    def pc(dx, dy, c, only):
        s.polygon([(19 + dx, 26 + dy), (21 + dx, 28 + dy), (31 + dx, 18 + dy), (29 + dx, 16 + dy)], c, only=only)
    shade(s, pc, GOLD, light=2)
    s.polygon([(19, 26), (21, 28), (17, 29)], CREAM[3]); s.px(17, 29, INK)
    selout(s, GOLD)


@design
def null_set(s):
    # Null Set (×Mult per empty Relic slot): the empty-set sign ∅, in multiplier red
    part(s, "sign")
    def ring(dx, dy, c, only):
        s.circle(16 + dx, 16 + dy, 10.5, c, fill=True, only=only)
    shade(s, ring, RED)
    s.circle(16, 16, 7, None, fill=True)
    def bar(dx, dy, c, only):
        s.polygon([(6 + dx, 27 + dy), (9 + dx, 29 + dy), (27 + dx, 5 + dy), (24 + dx, 3 + dy)], c, only=only)
    shade(s, bar, RED)
    selout(s, RED)


@design
def tolerance_mod(s):
    # Tolerance (one off-type operator or cell allowed): + + × with the stray ×, ticked green anyway
    for x, ch, col in [(1, "+", RED[1]), (14, "+", RED[1]), (27, "x", PURPLE[1])]:
        tile(s, x, 7, ch, w=12, h=14, col=col)
    part(s, "tick")
    pts = [(9, 25), (13, 29), (23, 20)]
    for (a, b), (c, d) in zip(pts, pts[1:]):
        for w in (0, 1, 2):
            Sprite.line(s, Big.k(a), Big.k(b) + w, Big.k(c), Big.k(d) + w, GREEN[2])
    s.outline(GREEN[0], where="outside")


@design
def echo(s):
    # Echo (retrigger every pending-digit effect): a cell and its fading echoes behind it
    for i, (x, y, R) in enumerate([(19, 2, ramp("#C9D6EA", 5)), (12, 7, ramp("#DDE3EC", 5))]):
        cell_r(s, x, y, 18, 22, "", INK, R=R, name="e%d" % i)
    cell_r(s, 4, 12, 18, 22, "6", EVEN, scale=2, name="front")


@design
def absorption(s):
    # Absorption (eats the Relic to its right for Mult): a purple vortex drawing in a small Relic
    part(s, "vortex")
    for k in range(0, 720, 3):
        u = math.radians(k)
        rr = 2 + k / 720 * 12
        for w in (0, 0.7):
            Sprite.px(s, Big.k(13 + (rr + w) * math.cos(u)), Big.k(16 + (rr + w) * math.sin(u)), PURPLE[2] if k < 400 else PURPLE[3])
    s.circle(13, 16, 3, PURPLE[0], fill=True)
    s.outline(PURPLE[0], where="outside")
    hexagon(s, 27, 9, 4.5, BLUE, "prey")
    part(s, "streak")
    for x, y in [(22, 12), (20, 14)]:
        s.rect(x, y, x + 1, y, BLUE[3])


@design
def zero_generator(s):
    # Zero Generator (makes Zero cells; +3 Mult per Zero cell): a grey Zero cell turned out by a gear
    part(s, "gear")
    for a in range(0, 360, 45):
        u = math.radians(a)
        s.rect(20 + 8 * math.cos(u) - 1.5, 12 + 8 * math.sin(u) - 1.5, 20 + 8 * math.cos(u) + 1.5, 12 + 8 * math.sin(u) + 1.5, STEEL[2])
    s.circle(20, 12, 6.5, STEEL[2], fill=True); s.circle(19.5, 11.5, 5, STEEL[3], fill=True)
    s.circle(20, 12, 2.2, None, fill=True)
    s.outline(STEEL[0], where="outside")
    cell_r(s, 2, 15, 20, 23, "0", "#FFFFFF", R=ZERO, scale=2, name="zero")


@design
def modulo_six(s):
    # Modulo Six (×4 Mult on every 6th line): a dial of six segments, the sixth lit red
    part(s, "dial")
    for i in range(6):
        a0 = -90 + i * 60 + 4; a1 = a0 + 52
        pts = [(16, 16)] + [(16 + 13 * math.cos(math.radians(a)), 16 + 13 * math.sin(math.radians(a))) for a in range(int(a0), int(a1) + 1, 4)]
        s.polygon(pts, RED[2] if i == 5 else SLATE[3])
        if i == 5:
            s.polygon([(16, 16)] + [(16 + 11 * math.cos(math.radians(a)), 16 + 11 * math.sin(math.radians(a))) for a in range(int(a0) + 4, int(a1) - 3, 4)], RED[3])
    s.circle(16, 16, 4.5, None, fill=True)
    s.outline(INK, where="outside")
    part(s, "hub")
    glyph(s, Big.k(16) - 2, Big.k(16) - 3, "6", EVEN)


@design
def final_term(s):
    # Final Term (retrigger every cell on the last Play): the chequered flag of the final Play, a red retrigger loop round it
    part(s, "pole")
    s.rect(9, 6, 10, 27, BROWN[2]); s.rect(9, 6, 9, 27, BROWN[3]); s.outline(BROWN[0], where="outside")
    part(s, "flag")
    for r in range(3):
        for c in range(3):
            x, y = 11 + c * 4, 7 + r * 4 + math.sin(c * 1.1) * 1.2
            s.rect(x, y, x + 4, y + 4, INK if (r + c) % 2 == 0 else CREAM[4])
    s.outline(INK, where="outside")
    retrigger(s, 15, 16, 13.5, start=300, sweep=290)


@design
def fibonacci(s):
    # Fibonacci (each scored 1, 2, 3, 5 or 8: +5 Mult): the 8-5-3-2-1-1 square tiling, its spiral in red
    u, ox, oy = 2.3, 1, 7                    # one Fibonacci unit in grid units, tiling origin
    sq = [(0, 0, 8, "8"), (8, 0, 5, "5"), (10, 5, 3, "3"), (8, 6, 2, None), (8, 5, 1, None), (9, 5, 1, None)]
    part(s, "squares")
    for n, (x, y, k, d) in enumerate(sq):
        R = [CREAM, GOLD, CREAM, GOLD, CREAM, GOLD][n]
        s.rect(ox + x * u, oy + y * u, ox + (x + k) * u - 0.8, oy + (y + k) * u - 0.8, R[4] if R is CREAM else R[3])
    s.outline(SLATE[0], where="outside")
    for x, y, k, _ in sq:
        s.rect(ox + x * u, oy + y * u, ox + (x + k) * u, oy + (y + k) * u, SLATE[1], fill=False)
    for x, y, k, d in sq:
        if d:
            glyph(s, Big.k(ox + (x + k * 0.5) * u) - 2, Big.k(oy + (y + k * 0.5) * u) - 3, d, ODD if int(d) % 2 else EVEN)
    part(s, "spiral")
    for cx, cy, r, a0, a1 in [(8, 8, 8, 180, 270), (8, 5, 5, 270, 360), (10, 5, 3, 0, 90), (10, 6, 2, 90, 180), (9, 6, 1, 180, 270)]:
        for k in range(a0, a1 + 1):
            t = math.radians(k)
            Sprite.px(s, Big.k(ox + (cx + r * math.cos(t)) * u), Big.k(oy + (cy + r * math.sin(t)) * u), RED[1])


@design
def alloy(s):
    # Alloy (×0.2 Mult per Iron cell): three iron ingots stacked
    for i, (x, y) in enumerate([(3, 20), (17, 20), (10, 11)]):
        part(s, "i%d" % i)

        def ing(dx, dy, c, only, x=x, y=y):
            s.polygon([(x + 2 + dx, y + dy), (x + 11 + dx, y + dy), (x + 13 + dx, y + 8 + dy), (x + dx, y + 8 + dy)], c, only=only)
        shade(s, ing, IRON)
        s.rect(x + 1, y + 7, x + 12, y + 8, IRON[1], only="opaque")
        selout(s, IRON)
    times_sign(s, 12.5, 1.5, 7, RED)


@design
def small_numbers(s):
    # Small Numbers (retrigger each scored 1, 2, 3 or 4): cells 1-4 in a row under a red retrigger arrow
    for i, d in enumerate("1234"):
        tile(s, 1 + i * 10, 22, d, w=9, h=12)
    retrigger(s, 16, 15, 9.5, start=190, sweep=150)


@design
def pseudoprime(s):
    # Pseudoprime (every cell counts as prime): a 9 cell wearing a disguise mask, passing as a prime
    cell_r(s, 8, 3, 23, 33, "", INK, name="nine")
    glyph(s, 15, 17, "9", ODD, scale=2)
    part(s, "mask")
    def mk(dx, dy, c, only):
        s.polygon([(4 + dx, 5 + dy), (28 + dx, 5 + dy), (27 + dx, 11 + dy), (19 + dx, 12 + dy), (16 + dx, 10 + dy), (13 + dx, 12 + dy), (5 + dx, 11 + dy)], c, only=only)
    shade(s, mk, PURPLE)
    for x in (10.5, 21.5):
        s.ellipse(x - 2.5, 6.5, x + 2.5, 9.5, INK)
    selout(s, PURPLE)
    part(s, "ties")
    s.polygon([(4, 6), (1, 9), (2, 10), (4, 8)], PURPLE[1]); s.polygon([(28, 6), (31, 9), (30, 10), (28, 8)], PURPLE[1])

# ── Batch 4: shared props ───────────────────────────────────────────────────────

CHALK = ramp("#2E5A45", 5, hue_shift=8)
FONT["-"] = ["00000", "00000", "00000", "11111", "00000", "00000", "00000"]


def arrow_up(s, x, y, h, R, name="up", w=2):
    """A solid upward arrow, tip at (x, y), h tall, in 32 units."""
    part(s, name)
    s.polygon([(x - 4, y + 4), (x, y), (x + 4, y + 4)], R[2])
    s.rect(x - w / 2, y + 4, x + w / 2, y + h, R[2])
    s.line(x - 3, y + 3, x, y, R[4])
    s.outline(R[0], where="outside")


def thick(s, pts, c, w=(0, 1)):
    """A polyline drawn 2 px thick (32-unit points)."""
    for (a, b), (cc, d) in zip(pts, pts[1:]):
        for o in w:
            Sprite.line(s, Big.k(a), Big.k(b) + o, Big.k(cc), Big.k(d) + o, c)


# ── Batch 4 designs ─────────────────────────────────────────────────────────────

@design
def orbit(s):
    # Orbit (may level up the played Pattern): a ringed planet with a green level-up arrow
    part(s, "back_ring")
    s.ellipse(2, 15, 28, 23, GOLD[1], fill=False)
    part(s, "planet")
    def pl(dx, dy, c, only):
        s.circle(15 + dx, 18 + dy, 9, c, fill=True, only=only)
    shade(s, pl, ORANGE)
    s.rect(7, 15, 23, 16, ORANGE[1], only="opaque"); s.rect(8, 21, 22, 21, ORANGE[1], only="opaque")
    selout(s, ORANGE)
    part(s, "ring")
    for k in range(0, 181, 2):
        u = math.radians(k)
        for w in (0, 0.7):
            Sprite.px(s, Big.k(15 + (13 - w) * math.cos(u)), Big.k(19 + (4 - w) * math.sin(u)), GOLD[3])
    s.outline(GOLD[0], where="outside")
    arrow_up(s, 27, 3, 10, GREEN)


@design
def trade_off(s):
    # Trade-off (+3 Plays, no Rewrites): a balance tipped by three red Plays, the eraser side flung up empty
    part(s, "post")
    s.rect(15, 9, 16, 28, BROWN[2]); s.rect(9, 27, 22, 29, BROWN[2]); s.rect(9, 27, 22, 27, BROWN[3])
    s.outline(BROWN[0], where="outside")
    part(s, "beam")
    thick(s, [(5, 18), (26, 8)], STEEL[2], w=(0, 1))
    s.outline(STEEL[0], where="outside")
    part(s, "pivot"); s.circle(15.5, 13, 1.8, GOLD[3], fill=True); s.outline(GOLD[0], where="outside")
    part(s, "pans")
    for cx, cy in [(5, 25), (26, 15)]:
        s.line(cx - 4, cy, cx, cy - 7, STEEL[1]); s.line(cx + 4, cy, cx, cy - 7, STEEL[1])
        s.ellipse(cx - 5, cy - 0.5, cx + 5, cy + 2, STEEL[3])
    s.outline(STEEL[0], where="outside")
    part(s, "plays")
    for i in range(3):
        y = 23.5 - i * 2.6
        s.ellipse(1.5, y - 1.5, 8.5, y + 1.2, RED[1]); s.ellipse(1.5, y - 1.8, 8.5, y + 0.6, RED[3])
    s.outline(RED[0], where="outside")
    part(s, "eraser")
    s.rect(22.5, 11, 29, 14, PINK[3]); s.rect(22.5, 13, 29, 14, PINK[1]); s.rect(25, 11, 26.5, 14, BLUE[2])
    s.outline(PINK[0], where="outside")


@design
def chalkboard(s):
    # Chalkboard (×3 Mult if every pending digit is even): a green board chalked with even digits 2 4 6 8
    part(s, "frame")
    def fr(dx, dy, c, only):
        s.rect(1 + dx, 5 + dy, 31 + dx, 27 + dy, c, only=only)
    shade(s, fr, BROWN, light=2)
    selout(s, BROWN)
    part(s, "board")
    s.rect(3, 7, 29, 25, CHALK[1]); s.rect(3, 7, 29, 8, CHALK[2])
    for (x, y), d in zip([(5, 11), (11, 13), (17, 11), (23, 13)], "2468"):
        glyph(s, Big.k(x), Big.k(y), d, "#F3C4C0")
    s.rect(5, 22, 9, 23, CREAM[4])
    part(s, "tray"); s.rect(6, 27, 26, 28, BROWN[3]); s.outline(BROWN[0], where="outside")


@design
def perfect_number(s):
    # Perfect Number (a single 6 to open the round makes an Anomaly): a 6 cell under a violet star
    cell_r(s, 9, 12, 20, 25, "6", EVEN, scale=2, name="six")
    part(s, "sparks")
    for x, y in [(4, 14), (31, 28)]:
        Sprite.rect(s, x, y - 2, x, y + 2, PURPLE[2]); Sprite.rect(s, x - 2, y, x + 2, y, PURPLE[2]); Sprite.px(s, x, y, "#FFFFFF")
    part(s, "star")
    pts = []
    for i in range(8):
        a = math.radians(-90 + i * 45)
        rr = 6 if i % 2 == 0 else 2
        pts.append((24 + rr * math.cos(a), 7 + rr * math.sin(a)))
    s.polygon(pts, PURPLE[3]); s.outline(PURPLE[0], where="outside")
    s.px(24, 7, "#FFFFFF")


@design
def astrolabe(s):
    # Astrolabe (×0.1 Mult per Planet used): a brass astrolabe sighting a planet, gaining ×Mult
    part(s, "ring")
    s.rect(11.5, 4, 14.5, 7, GOLD[2])
    def rg(dx, dy, c, only):
        s.circle(13 + dx, 18 + dy, 11, c, fill=True, only=only)
    shade(s, rg, GOLD)
    s.circle(13, 18, 8.5, BLUE[1], fill=True, only="opaque")
    selout(s, GOLD)
    part(s, "rete")
    s.circle(13, 18, 5.5, GOLD[3]); thick(s, [(6, 25), (20, 11)], GOLD[3], w=(0,))
    s.circle(13, 18, 1.4, RED[2], fill=True)
    part(s, "planet")
    def pl(dx, dy, c, only):
        s.circle(26 + dx, 6 + dy, 4, c, fill=True, only=only)
    shade(s, pl, ORANGE)
    selout(s, ORANGE)
    s.ellipse(20.5, 5, 31.5, 7.5, GOLD[3], fill=False)
    mult_label(s, 29, 31, "x")


@design
def increment(s):
    # Increment (+5 Chips per cell scored, kept): a tally counter clicking up, its wheels showing 0 0 7
    part(s, "body")
    def bd(dx, dy, c, only):
        s.circle(16 + dx, 18 + dy, 12, c, fill=True, only=only)
    shade(s, bd, BLUE)
    selout(s, BLUE)
    part(s, "window")
    s.rect(7, 14, 25, 21, CREAM[4]); s.outline(INK, where="outside")
    for x, d in zip((8, 14, 20), "007"):
        glyph(s, Big.k(x) + 1, Big.k(15), d, INK if d == "0" else ODD)
    part(s, "button")
    s.rect(13, 2, 19, 6, STEEL[3]); s.rect(15, 6, 17, 7, STEEL[2]); s.rect(13, 2, 19, 2, STEEL[4]); s.outline(STEEL[0], where="outside")


@design
def recurrence_relation(s):
    # Recurrence Relation (×2 Mult if this Pattern was played already this round): the loop arrow round ×2
    retrigger(s, 16, 16, 12, start=210, sweep=300)
    part(s, "x2")
    glyph(s, Big.k(16) - 11, Big.k(16) - 7, "x", RED[1], scale=2)
    glyph(s, Big.k(16) + 1, Big.k(16) - 7, "2", RED[1], scale=2)


@design
def divergence(s):
    # Divergence (×0.5 Mult gained, a random Relic lost): three red arrows flying apart, one Relic cracked
    part(s, "arrows")
    for ex, ey in [(4, 5), (16, 2), (28, 5)]:
        thick(s, [(16, 27), (ex + (16 - ex) * 0.18, ey + (27 - ey) * 0.18)], RED[2], w=(0, 1))
    for ex, ey in [(4, 5), (16, 2), (28, 5)]:
        L = math.hypot(ex - 16, ey - 27); ux, uy = (ex - 16) / L, (ey - 27) / L
        s.polygon([(ex, ey), (ex - ux * 5 - uy * 3, ey - uy * 5 + ux * 3), (ex - ux * 5 + uy * 3, ey - uy * 5 - ux * 3)], RED[2])
    s.outline(RED[0], where="outside")
    hexagon(s, 24, 24, 5.5, BLUE, "relic")
    part(s, "crack")
    s.line(22, 19, 25, 23, INK); s.line(25, 23, 23, 26, INK); s.line(23, 26, 26, 29, INK)


@design
def spectrum_reading(s):
    # Spectrum Reading (a Sequence in a pure Form makes an Anomaly): a prism splitting the light, the colours meeting in a violet Anomaly star
    part(s, "beam")
    thick(s, [(1, 19), (11, 16.5)], "#FFFFFF", w=(0, 1))
    s.outline(SLATE[2], where="outside")
    part(s, "rays")
    for i, c in enumerate([RED[2], ORANGE[2], GOLD[3], GREEN[2], BLUE[2], PURPLE[2]]):
        thick(s, [(18, 16 + i * 0.8), (25, 12 + i * 1.6)], c, w=(0, 1))
    part(s, "prism")
    def pr(dx, dy, c, only):
        s.polygon([(14 + dx, 5 + dy), (24 + dx, 25 + dy), (4 + dx, 25 + dy)], c, only=only)
    pr(0, 0, BLUE[3], None); pr(-1, -1, BLUE[4], "opaque")
    s.polygon([(14, 5), (24, 25), (17, 25)], BLUE[2], only="opaque")
    selout(s, BLUE)
    part(s, "anomaly")
    pts = []
    for n in range(8):
        a = math.radians(-90 + n * 45)
        rr = 5.5 if n % 2 == 0 else 2
        pts.append((27 + rr * math.cos(a), 16 + rr * math.sin(a)))
    s.polygon(pts, PURPLE[3]); s.outline(PURPLE[0], where="outside")
    s.px(27, 16, "#FFFFFF")


@design
def step_skip(s):
    # Step Skip (Sequences may skip one value): 2, a missing 3, then 4 5, a red hop over the gap
    tile(s, 1, 17, "2", w=11, h=13)
    part(s, "ghost")
    Sprite.rect(s, 14, 17, 24, 29, STEEL[1]); Sprite.rect(s, 15, 18, 23, 28, STEEL[4])
    glyph(s, 17, 20, "3", STEEL[3])
    tile(s, 27, 17, "4", w=11, h=13)
    part(s, "hop")
    for k in range(0, 181, 2):
        u = math.radians(180 + k)
        for rr in (10, 10.8):
            Sprite.px(s, Big.k(15.5 + rr * math.cos(u)), Big.k(12 + rr * 0.6 * math.sin(u)), RED[2])
    s.polygon([(23, 10), (28, 10), (25.5, 14)], RED[2])
    s.outline(RED[0], where="outside")


@design
def replication(s):
    # Replication (×0.1 Mult per special cell added): a special cell copying itself, a second one budding off
    cell_r(s, 2, 6, 17, 20, "", INK, R=CYAN, name="a")
    cell_r(s, 20, 14, 17, 20, "", INK, R=CYAN, name="b")
    part(s, "shine")
    for x, y in [(6, 10), (24, 18)]:
        Sprite.rect(s, x, y, x + 3, y, "#FFFFFF"); Sprite.rect(s, x, y, x, y + 3, "#FFFFFF")
    part(s, "arrow")
    thick(s, [(12, 25), (16, 28), (20, 28)], GREEN[2])
    s.polygon([(19, 25.5), (23, 28.5), (19, 31)], GREEN[2])
    s.outline(GREEN[0], where="outside")


@design
def nines(s):
    # Nines ($1 per 9 locked in the grid): a 9 cell under a padlock, a coin beside
    cell_r(s, 3, 11, 19, 24, "9", ODD, scale=2, name="nine")
    part(s, "lock")
    s.rect(17, 1, 25, 9, STEEL[2], fill=False); s.rect(18, 1, 24, 1, STEEL[3])
    s.rect(15, 6, 27, 15, GOLD[2]); s.rect(15, 6, 27, 7, GOLD[3]); s.rect(20, 9, 22, 12, GOLD[0])
    s.outline(GOLD[0], where="outside")
    coin(s, 26, 25, 5)


@design
def escape_velocity(s):
    # Escape Velocity ($ each round, more per Boss beaten): a rocket lifting off, coins paid out below
    part(s, "flame")
    s.polygon([(12, 25), (20, 25), (16, 31)], ORANGE[3]); s.polygon([(14, 25), (18, 25), (16, 29)], GOLD[4])
    s.outline(ORANGE[0], where="outside")
    part(s, "fins")
    s.polygon([(11, 16), (7, 24), (11, 24)], RED[2]); s.polygon([(21, 16), (25, 24), (21, 24)], RED[2])
    s.outline(RED[0], where="outside")
    part(s, "body")
    def bd(dx, dy, c, only):
        s.polygon([(16 + dx, 1 + dy), (21 + dx, 8 + dy), (21 + dx, 25 + dy), (11 + dx, 25 + dy), (11 + dx, 8 + dy)], c, only=only)
    shade(s, bd, CREAM)
    s.polygon([(16, 1), (21, 8), (11, 8)], RED[2], only="opaque")
    s.rect(11, 22, 21, 25, STEEL[2], only="opaque")
    selout(s, CREAM)
    s.circle(16, 13.5, 2.6, BLUE[1], fill=True); s.circle(15.6, 13.1, 1.6, BLUE[3], fill=True); s.px(15, 12.5, "#FFFFFF")
    coin(s, 5, 28, 3.5, label=None, name="pay1")
    coin(s, 27, 28, 3.5, label=None, name="pay2")


@design
def gilding(s):
    # Gilding (scored primes turn Gilded): a brush laying gold over a 7 cell
    cell_r(s, 3, 7, 20, 25, "7", "#6E4308", R=GOLD, scale=2, name="seven")
    part(s, "brush")
    def br(dx, dy, c, only):
        s.polygon([(19 + dx, 13 + dy), (22 + dx, 16 + dy), (31 + dx, 7 + dy), (28 + dx, 4 + dy)], c, only=only)
    shade(s, br, BROWN, light=2)
    selout(s, BROWN)
    s.polygon([(17, 11), (21, 15), (18, 18), (14, 14)], STEEL[3]); s.polygon([(14, 14), (18, 18), (15, 21), (12, 17)], GOLD[3])
    s.outline(INK, where="outside")


@design
def counterexample(s):
    # Counterexample (sell to disable the current Boss): one 1 cell cracking the Boss's red seal
    part(s, "seal")
    def sl(dx, dy, c, only):
        s.circle(17 + dx, 14 + dy, 12, c, fill=True, only=only)
    shade(s, sl, RED)
    s.circle(17, 14, 9, RED[1], only="opaque")
    selout(s, RED)
    part(s, "crack")
    thick(s, [(15, 2), (19, 9), (14, 14), (20, 19), (16, 26)], INK, w=(0, 1))
    cell_r(s, 2, 21, 13, 17, "1", ODD, name="one")


@design
def appreciation(s):
    # Appreciation (+$1 sell value to everything each round): price tags climbing, a green arrow
    for i, (x, y) in enumerate([(2, 20), (11, 13), (20, 6)]):
        part(s, "t%d" % i)

        def tg(dx, dy, c, only, x=x, y=y):
            s.polygon([(x + dx, y + 4 + dy), (x + 4 + dx, y + dy), (x + 11 + dx, y + dy), (x + 11 + dx, y + 8 + dy), (x + 4 + dx, y + 8 + dy)], c, only=only)
        shade(s, tg, GOLD)
        s.circle(x + 3, y + 4, 0.9, None, fill=True)
        selout(s, GOLD)
        glyph(s, Big.k(x + 5.5), Big.k(y + 1.5), "$", GOLD[0])
    arrow_up(s, 6, 4, 9, GREEN)


@design
def shrinking_bound(s):
    # Shrinking Bound (+5 Rewrites, one fewer each round): five erasers in a row, each smaller than the last
    for n, (x, k) in enumerate([(0.5, 1.0), (9.5, 0.82), (17, 0.66), (23, 0.52), (27.5, 0.4)]):
        part(s, "e%d" % n)
        base = 27
        w, d, h = 8 * k, 3 * k, 9 * k          # front width, depth (to the back-right), height

        def er(dx, dy, c, only, x=x, w=w, d=d, h=h):
            s.polygon([(x + dx, base + dy), (x + dx, base - h + dy), (x + d + dx, base - h - d + dy), (x + w + d + dx, base - h - d + dy),
                       (x + w + d + dx, base - d + dy), (x + w + dx, base + dy)], c, only=only)
        shade(s, er, PINK, light=2)
        s.polygon([(x, base - h), (x + d, base - h - d), (x + w + d, base - h - d), (x + w, base - h)], PINK[4], only="opaque")
        s.polygon([(x + w, base), (x + w, base - h), (x + w + d, base - h - d), (x + w + d, base - d)], PINK[1], only="opaque")
        s.rect(x, base - h * 0.62, x + w - 0.5, base - h * 0.32, BLUE[2], only="opaque")
        selout(s, PINK)
    part(s, "floor"); s.rect(0, 28, 31, 29, SLATE[3]); s.outline(SLATE[1], where="outside")


@design
def deficit(s):
    # Deficit (+4 Mult per digit the Rule Variant forbids): a 7 cell behind a red no-entry ring
    cell_r(s, 9, 6, 21, 27, "7", ODD, scale=2, name="seven")
    part(s, "ban")
    for rr in (11.5, 12.3, 13.1):
        s.circle(15.5, 16, rr, RED[2])
    for w in (-0.8, 0, 0.8):
        s.line(7 + w, 8 - w, 24 + w, 24 - w, RED[2])
    s.outline(RED[0], where="outside")


@design
def exponential_growth(s):
    # Exponential Growth (extra interest): the curve y = eˣ shooting up out of a coin stack
    for i in range(4):
        part(s, "c%d" % i)
        y = 28 - i * 3.4
        s.ellipse(2, y - 2.5, 15, y + 2.5, GOLD[1]); s.ellipse(2, y - 3, 15, y + 1.5, GOLD[3])
        s.rect(4, y - 2, 8, y - 2, GOLD[4])
        selout(s, GOLD)
    curve(s, lambda x: 20 - math.exp((x - 10) / 3.2), 9, 19.1, GREEN, "curve")
    arrow_up(s, 19.6, 0.5, 1.5, GREEN, name="tip")


@design
def zero_sum(s):
    # Zero Sum (+25 Chips per Zero cell): Zero cells stacked, glowing chip-blue
    part(s, "glow")
    s.ellipse(2, 23, 30, 30, BLUE[3]); s.ellipse(6, 24, 26, 29, BLUE[4])
    for x, y in [(1, 12), (14, 8), (27, 12)]:
        cell_r(s, x, y, 12, 17, "0", INK, R=ZERO, name="z%d" % x)


@design
def law_large_numbers(s):
    # Law of Large Numbers (×0.25 Mult each Probable trigger): green bars settling into a bell curve
    part(s, "bars")
    hs = [3, 7, 13, 19, 13, 7, 3]
    for i, h in enumerate(hs):
        x = 3 + i * 3.8
        s.rect(x, 26 - h, x + 2.8, 26, GREEN[2]); s.rect(x, 26 - h, x + 0.8, 26, GREEN[3])
    s.outline(GREEN[0], where="outside")
    part(s, "axis"); s.rect(1, 27, 31, 28, SLATE[1])
    curve(s, lambda x: 26 - 20 * math.exp(-((x - 16.4) / 5.5) ** 2), 2, 30.5, GOLD, "curve")


@design
def capital(s):
    # Capital Rules (+2 Chips per $1 held): a full money bag beside a stack of blue chips
    part(s, "bag")
    def bg(dx, dy, c, only):
        s.ellipse(2 + dx, 10 + dy, 22 + dx, 30 + dy, c, only=only)
        s.polygon([(8 + dx, 5 + dy), (16 + dx, 5 + dy), (14 + dx, 11 + dy), (10 + dx, 11 + dy)], c, only=only)
    shade(s, bg, BROWN)
    s.rect(8, 10, 16, 11, GOLD[2], only="opaque")
    selout(s, BROWN)
    glyph(s, Big.k(12) - 4, Big.k(19) - 6, "$", GOLD[3], scale=2)
    part(s, "chips")
    for i in range(4):
        y = 28 - i * 2.8
        s.ellipse(21, y - 2, 30, y + 1.5, BLUE[1]); s.ellipse(21, y - 2.4, 30, y + 0.8, BLUE[3])
        s.rect(23, y - 1, 24, y - 1, CREAM[4])
    s.outline(BLUE[0], where="outside")


@design
def doubling(s):
    # Doubling (sell for a Double Lemma): a Lemma tag marked ×2
    part(s, "tag")
    def tg(dx, dy, c, only):
        s.polygon([(2 + dx, 16 + dy), (10 + dx, 7 + dy), (29 + dx, 7 + dy), (29 + dx, 25 + dy), (10 + dx, 25 + dy)], c, only=only)
    shade(s, tg, PURPLE)
    s.circle(8, 16, 1.8, None, fill=True)
    selout(s, PURPLE)
    glyph(s, Big.k(12), Big.k(10.5), "x", "#FFFFFF", scale=2)
    glyph(s, Big.k(12) + 12, Big.k(10.5), "2", "#FFFFFF", scale=2)


@design
def exchange(s):
    # Exchange ($3 if the round's first Rewrite is on a 2-cell line): a 2-cell line, arrows swapping it, a coin paid
    tile(s, 2, 17, "3", w=13, h=15)
    tile(s, 18, 17, "8", w=13, h=15)
    part(s, "swap")
    for k in range(0, 181, 3):
        u = math.radians(180 + k)
        for rr in (9, 9.8):
            Sprite.px(s, Big.k(13 + rr * math.cos(u)), Big.k(12 + rr * 0.55 * math.sin(u)), BLUE[2])
    s.polygon([(19.5, 10), (24.5, 10), (22, 14)], BLUE[2])
    s.outline(BLUE[0], where="outside")
    coin(s, 27, 8, 4.5)

# ── Batch 5: shared props ───────────────────────────────────────────────────────

FONT["/"] = ["00000", "00100", "00000", "11111", "00000", "00100", "00000"]   # ÷
FONT["="] = ["00000", "00000", "11111", "00000", "11111", "00000", "00000"]


def mult_label(s, x, y, txt, R=RED, name="mult"):
    """A multiplier label such as ×3 in native pixels, outlined so it reads on any face."""
    part(s, name)
    for n, ch in enumerate(txt):
        glyph(s, x + n * 6, y, ch, R[2])
    s.outline(R[0], where="outside")


def times_sign(s, x, y, k, R, name="times"):
    """A solid × (Mult multiplier), top-left (x, y), k units across."""
    part(s, name)
    a, b = k * 0.24, k
    def cross(dx, dy, c, only):
        s.polygon([(x + dx, y + dy), (x + a + dx, y + dy), (x + b + dx, y + b - a + dy), (x + b + dx, y + b + dy), (x + b - a + dx, y + b + dy), (x + dx, y + a + dy)], c, only=only)
        s.polygon([(x + b + dx, y + dy), (x + b + dx, y + a + dy), (x + a + dx, y + b + dy), (x + dx, y + b + dy), (x + dx, y + b - a + dy), (x + b - a + dx, y + dy)], c, only=only)
    shade(s, cross, R, light=2)
    selout(s, R)


def puck(s, cx, cy, r, R, name):
    """A Play token: a round puck seen from slightly above (32 units)."""
    part(s, name)
    s.ellipse(cx - r, cy - r * 0.55, cx + r, cy + r * 0.55 + 1.5, R[1])
    s.ellipse(cx - r, cy - r * 0.55, cx + r, cy + r * 0.55, R[3])
    s.ellipse(cx - r * 0.6, cy - r * 0.35, cx + r * 0.3, cy + r * 0.1, R[4])
    s.outline(R[0], where="outside")


def lemma_tag(s, x, y, R, name, label=None):
    """A Lemma tag (the reward for skipping a Challenge), top-left (x, y), 14 x 9 units."""
    part(s, name)
    def tg(dx, dy, c, only):
        s.polygon([(x + dx, y + 4.5 + dy), (x + 4 + dx, y + dy), (x + 14 + dx, y + dy), (x + 14 + dx, y + 9 + dy), (x + 4 + dx, y + 9 + dy)], c, only=only)
    shade(s, tg, R)
    s.circle(x + 3, y + 4.5, 0.9, None, fill=True)
    selout(s, R)
    if label:
        glyph(s, Big.k(x + 7) - 2, Big.k(y + 1.5), label, "#FFFFFF")


# ── Batch 5 designs ─────────────────────────────────────────────────────────────

@design
def iteration(s):
    # Iteration (+2 Mult per shop reroll): the reroll loop, two red arrows chasing round
    for i, (a0, R) in enumerate([(200, RED), (20, RED)]):
        retrigger(s, 16, 16, 11, R=R, name="r%d" % i, start=a0, sweep=140)
    part(s, "plus")
    s.rect(15, 10, 17, 22, RED[2]); s.rect(10, 15, 22, 17, RED[2]); s.rect(15, 10, 15, 22, RED[3])
    s.outline(RED[0], where="outside")


@design
def second_pair(s):
    # Second Step (+2 Mult per Step played, kept): stone stairs, the second step lit red where the 3 stands
    part(s, "stairs")
    def st(dx, dy, c, only):
        for i in range(3):
            Sprite.rect(s, 2 + i * 12 + dx, 30 - i * 7 + dy, 13 + i * 12 + dx, 36 + dy, c, only=only)
    st(0, 0, STONE[1], None); st(-1, -1, STONE[2], "opaque"); st(-2, -2, STONE[3], "opaque")
    Sprite.rect(s, 14, 23, 25, 36, RED[2], only="opaque"); Sprite.rect(s, 14, 23, 25, 23, RED[4], only="opaque")
    selout(s, STONE)
    for i, d in enumerate("135"):
        tile(s, 2 + i * 12, 18 - i * 7, d, w=11, h=12)


@design
def diminishing_returns(s):
    # Diminishing Returns (×1.75 Mult, wearing down with each digit erased): a red × above a curve flattening out
    part(s, "x")
    def cross(dx, dy, c, only):
        s.polygon([(2 + dx, 2 + dy), (5 + dx, 2 + dy), (13 + dx, 10 + dy), (13 + dx, 13 + dy), (10 + dx, 13 + dy), (2 + dx, 5 + dy)], c, only=only)
        s.polygon([(13 + dx, 2 + dy), (13 + dx, 5 + dy), (5 + dx, 13 + dy), (2 + dx, 13 + dy), (2 + dx, 10 + dy), (10 + dx, 2 + dy)], c, only=only)
    shade(s, cross, RED, light=2)
    selout(s, RED)
    part(s, "axis"); s.rect(2, 29, 30, 29, SLATE[1]); s.rect(2, 13, 2, 29, SLATE[1])
    curve(s, lambda x: 28 - 13 * (1 - math.exp(-(x - 3) / 5)), 3, 29, RED, "curve")


@design
def fizz(s):
    # Fizz (retrigger every cell for the next 10 lines): a bottle good for 10 lines, fizzing over, the retrigger loop in its froth
    part(s, "bottle")
    def bt(dx, dy, c, only):
        s.rect(13 + dx, 8 + dy, 18 + dx, 14 + dy, c, only=only)
        s.polygon([(13 + dx, 13 + dy), (18 + dx, 13 + dy), (22 + dx, 18 + dy), (22 + dx, 30 + dy), (9 + dx, 30 + dy), (9 + dx, 18 + dy)], c, only=only)
    shade(s, bt, GREEN)
    s.rect(9, 20, 22, 27, CREAM[4], only="opaque")
    selout(s, GREEN)
    part(s, "cap"); s.rect(12, 6, 19, 8, RED[2]); s.outline(RED[0], where="outside")
    part(s, "bubbles")
    for cx, cy, r in [(15, 2.5, 2), (10, 4, 1.4), (7, 9, 1.2)]:
        s.circle(cx, cy, r, BLUE[4], fill=True)
    s.outline(BLUE[2], where="outside")
    part(s, "ten")
    glyph(s, Big.k(15.5) - 6, Big.k(23.5) - 3, "1", RED[1]); glyph(s, Big.k(15.5), Big.k(23.5) - 3, "0", RED[1])
    retrigger(s, 25, 8, 4.5, start=200, sweep=270)


@design
def residue_class(s):
    # Residue Class (+3 Chips per Rewrite whose target ≡ k mod 3): 3, 6, 9, all ≡ 0 (mod 3), joined in a blue ring
    part(s, "ring")
    for k in range(0, 360, 2):
        u = math.radians(k)
        for rr in (10, 10.8):
            Sprite.px(s, Big.k(16 + rr * math.cos(u)), Big.k(17 + rr * math.sin(u)), BLUE[2])
    s.outline(BLUE[0], where="outside")
    for a, d in zip((-90, 30, 150), "369"):
        u = math.radians(a)
        tile(s, Big.k(16 + 10.4 * math.cos(u)) - 5, Big.k(17 + 10.4 * math.sin(u)) - 6, d, w=11, h=13)
    part(s, "eq"); glyph(s, 18, 19, "=", BLUE[1])


@design
def approximation(s):
    # Approximation (saves a nearly-won Challenge once): a life ring stamped ≈
    part(s, "ring")
    for k in range(0, 360, 1):
        u = math.radians(k)
        band = (k // 45) % 2
        for rr in (9.5, 10.5, 11.5, 12.5):
            Sprite.px(s, Big.k(16 + rr * math.cos(u)), Big.k(16 + rr * math.sin(u)), (RED[2] if band else CREAM[4]) if rr < 12 else (RED[1] if band else CREAM[2]))
    s.outline(INK, where="outside")
    part(s, "approx")
    for y in (13, 17):
        pts = [(10 + t * 0.5, y + math.sin(t * 0.5) * 1.3) for t in range(0, 25)]
        thick(s, pts, BLUE[1], w=(0, 1))


@design
def last_term(s):
    # Last Term (×3 Mult on the final Play): three spent Plays, then the last one, glowing red, marked ×3
    for i, x in enumerate((5, 12, 19)):
        puck(s, x, 26, 3.4, SLATE, "p%d" % i)
    puck(s, 20, 13, 9, RED, "last")
    part(s, "x3")
    glyph(s, Big.k(20) - 6, Big.k(13) - 4, "x", "#FFFFFF"); glyph(s, Big.k(20), Big.k(13) - 4, "3", "#FFFFFF")


@design
def prime_echo(s):
    # Prime Echo (retrigger each prime twice): a 7 cell sending out two red echo rings
    part(s, "rings")
    for rr in (11, 14):
        for k in range(-50, 51, 2):
            u = math.radians(k)
            for w in (0, 0.8):
                Sprite.px(s, Big.k(13 + (rr - w) * math.cos(u)), Big.k(16 + (rr - w) * math.sin(u)), RED[2] if rr == 11 else RED[3])
    s.outline(RED[0], where="outside")
    cell_r(s, 3, 7, 19, 26, "7", ODD, scale=2, name="seven")


@design
def breadth(s):
    # Breadth (+2 Rewrites, −1 Play): two erasers gained, one Play struck out
    eraser(s, 1, 4, name="e1")
    eraser(s, 1, 16, name="e2")
    part(s, "plus")
    s.rect(20, 3, 21.6, 11, GREEN[2]); s.rect(16.8, 6.2, 24.8, 7.8, GREEN[2]); s.outline(GREEN[0], where="outside")
    puck(s, 24, 21, 6, RED, "play")
    part(s, "strike")
    thick(s, [(18, 27), (30, 15)], INK, w=(0, 1))


@design
def proof_certificate(s):
    # Proof Certificate (each round a random cell gains a Mark): the certificate's gold seal stamped onto a grid cell
    part(s, "paper")
    def pp(dx, dy, c, only):
        s.rect(1 + dx, 2 + dy, 21 + dx, 18 + dy, c, only=only)
    pp(0, 0, CREAM[2], None); pp(-1, -1, CREAM[4], "opaque")
    for y in (6, 9, 12):
        s.rect(4, y, 16 if y != 9 else 13, y, SLATE[2])
    s.outline(SLATE[0], where="inside")
    cell_r(s, 16, 14, 19, 23, "4", EVEN, scale=2, name="cell")
    part(s, "seal")
    pts = []
    for n in range(16):
        a = math.radians(n * 22.5)
        rr = 4.6 if n % 2 == 0 else 3.8
        pts.append((26 + rr * math.cos(a), 14.5 + rr * math.sin(a)))
    s.polygon(pts, GOLD[2]); s.circle(26, 14.5, 2.6, GOLD[3], fill=True); s.circle(25.5, 14, 1.2, GOLD[4], fill=True)
    s.outline(GOLD[0], where="outside")


@design
def smear(s):
    # Smear (+ and × count as one operator, − and ÷ as another): a + and a × smudged into one mark
    part(s, "smudge")
    s.ellipse(3, 9, 29, 25, PURPLE[3]); s.ellipse(6, 11, 27, 23, PURPLE[4])
    s.outline(PURPLE[1], where="outside")
    part(s, "plus")
    s.rect(13, 6, 16, 26, RED[2]); s.rect(5, 14.5, 24, 17.5, RED[2])
    s.outline(RED[0], where="outside")
    part(s, "times")
    for w in (-1, 0, 1):
        s.line(13 + w, 9, 27 + w, 23, PURPLE[2]); s.line(27 + w, 9, 13 + w, 23, PURPLE[2])
    s.outline(PURPLE[0], where="outside")


@design
def retrospect(s):
    # Retrospect (×0.25 Mult per Challenge skipped): the Lemma tags from every skip, a red × for the Mult
    for i, (x, y, R) in enumerate([(4, 19, BLUE), (9, 13, GREEN), (14, 7, PURPLE)]):
        lemma_tag(s, x, y + 2, R, "t%d" % i)
    times_sign(s, 2, 2, 9, RED)


@design
def rough_product(s):
    # Rough Product ($1 per × in the line): a rough-hewn stone ×, a coin knocked off it
    def cross(dx, dy, c, only):
        s.polygon([(3 + dx, 4 + dy), (9 + dx, 3 + dy), (26 + dx, 21 + dy), (25 + dx, 27 + dy), (19 + dx, 26 + dy), (3 + dx, 10 + dy)], c, only=only)
        s.polygon([(25 + dx, 3 + dy), (27 + dx, 9 + dy), (10 + dx, 26 + dy), (4 + dx, 27 + dy), (4 + dx, 21 + dy), (20 + dx, 4 + dy)], c, only=only)
    part(s, "stone")
    shade(s, cross, STONE)
    for x, y in [(8, 8), (20, 10), (12, 20), (22, 21)]:
        s.rect(x, y, x + 1, y, STONE[0], only="opaque")
    selout(s, STONE)
    coin(s, 25.5, 25, 5)


@design
def plus_stone(s):
    # Plus Stone (each + may give ×2.5 Mult): a + cut from ruby, a chance of ×Mult in it
    part(s, "gem")
    def pl(dx, dy, c, only):
        s.polygon([(11 + dx, 3 + dy), (21 + dx, 3 + dy), (21 + dx, 11 + dy), (29 + dx, 11 + dy), (29 + dx, 21 + dy), (21 + dx, 21 + dy),
                   (21 + dx, 29 + dy), (11 + dx, 29 + dy), (11 + dx, 21 + dy), (3 + dx, 21 + dy), (3 + dx, 11 + dy), (11 + dx, 11 + dy)], c, only=only)
    shade(s, pl, RED)
    s.rect(13, 13, 19, 19, RED[4], only="opaque"); s.rect(15, 15, 19, 19, RED[3], only="opaque")
    s.polygon([(11, 11), (13, 13), (13, 19), (11, 21)], RED[1], only="opaque")
    selout(s, RED)
    part(s, "glint")
    Sprite.rect(s, 16, 6, 17, 10, "#FFFFFF"); Sprite.px(s, 15, 7, "#FFFFFF")
    mult_label(s, 30, 2, "x")


@design
def minus_arrow(s):
    # Minus Arrow (+50 Chips per −): a blue arrow whose shaft is the minus sign itself
    def ar(dx, dy, c, only):
        s.rect(11 + dx, 13 + dy, 30 + dx, 19 + dy, c, only=only)
        s.polygon([(13 + dx, 5 + dy), (1 + dx, 16 + dy), (13 + dx, 27 + dy)], c, only=only)
    part(s, "arrow")
    shade(s, ar, BLUE)
    s.rect(12, 14, 29, 14, BLUE[4], only="opaque")
    selout(s, BLUE)


@design
def obelus(s):
    # Obelus (+7 Mult per ÷): the ÷ cut into a stone tablet, inked red
    part(s, "tablet")
    def tb(dx, dy, c, only):
        s.polygon([(5 + dx, 6 + dy), (16 + dx, 2 + dy), (27 + dx, 6 + dy), (27 + dx, 30 + dy), (5 + dx, 30 + dy)], c, only=only)
    shade(s, tb, STONE)
    selout(s, STONE)
    part(s, "obelus")
    s.rect(9, 16, 23, 19, RED[2]); s.rect(9, 16, 23, 16, RED[3])
    for cy in (10.5, 24.5):
        s.circle(16, cy, 2.3, RED[2], fill=True)
    s.outline(RED[0], where="outside")


@design
def shard_count(s):
    # Shard Count (×0.75 Mult per Crystal cell shattered): a Crystal cell burst into shards
    for i, pts in enumerate([
        [(4, 6), (14, 3), (16, 13), (7, 15)],
        [(18, 4), (28, 7), (25, 15), (17, 13)],
        [(5, 18), (15, 16), (13, 28), (3, 26)],
        [(18, 17), (28, 19), (27, 29), (16, 27)],
    ]):
        part(s, "s%d" % i)

        def sh(dx, dy, c, only, pts=pts):
            s.polygon([(x + dx, y + dy) for x, y in pts], c, only=only)
        shade(s, sh, CYAN)
        selout(s, CYAN)
    part(s, "spark")
    Sprite.rect(s, 20, 17, 20, 23, "#FFFFFF"); Sprite.rect(s, 17, 20, 23, 20, "#FFFFFF")
    mult_label(s, 30, 31, "x")


@design
def duplicate_mod(s):
    # Duplicate (Relics, Tools and Upgrades can appear twice): one Relic, and its exact copy
    hexagon(s, 11, 13, 9, PURPLE, "a")
    hexagon(s, 21, 19, 9, PURPLE, "b")
    part(s, "eq")
    glyph(s, Big.k(21) - 2, Big.k(19) - 3, "=", "#FFFFFF")


@design
def polynomial(s):
    # Polynomial (×3 Mult with 3+ operator types): +, × and − together in one line
    for x, y, ch, col in [(1, 8, "+", RED[1]), (14, 14, "x", PURPLE[1]), (27, 8, "-", NAVY[1])]:
        tile(s, x, y, ch, w=12, h=14, col=col)
    part(s, "x3")
    glyph(s, 13, 30, "x", RED[2]); glyph(s, 20, 30, "3", RED[2])
    s.outline(RED[0], where="outside")


@design
def draft_paper(s):
    # Draft Paper (+3 Rewrites, −1 Relic slot): squared draft paper, a pencil, and one Relic slot crossed off
    part(s, "paper")
    def pp(dx, dy, c, only):
        s.polygon([(3 + dx, 5 + dy), (23 + dx, 3 + dy), (25 + dx, 27 + dy), (5 + dx, 29 + dy)], c, only=only)
    pp(0, 0, CREAM[2], None); pp(-1, -1, CREAM[4], "opaque")
    for t in range(1, 6):
        s.line(3 + t * 3.6, 4.5 - t * 0.35, 5 + t * 3.6, 28.5 - t * 0.35, BLUE[4], only="opaque")
        s.line(3.3 + t * 0.35, 5 + t * 4, 23.3 + t * 0.35, 3 + t * 4, BLUE[4], only="opaque")
    s.outline(SLATE[0], where="inside")
    hexagon(s, 25, 8, 5.5, SLATE, "slot")
    part(s, "strike")
    thick(s, [(20.5, 3.5), (29.5, 12.5)], RED[2], w=(0, 1))
    s.outline(RED[0], where="outside")
    part(s, "pencil")
    def pc(dx, dy, c, only):
        s.polygon([(9 + dx, 25 + dy), (11 + dx, 28 + dy), (29 + dx, 18 + dy), (27 + dx, 15 + dy)], c, only=only)
    shade(s, pc, GOLD, light=2)
    s.polygon([(9, 25), (11, 28), (7, 28)], CREAM[3]); s.px(7, 28, INK)
    selout(s, GOLD)


@design
def loaded_die(s):
    # Loaded Die (doubles every listed chance): a green die weighted with a lead plug, ×2
    part(s, "die")
    s.polygon([(15, 4), (27, 9), (15, 14), (3, 9)], GREEN[4])
    s.polygon([(3, 9), (15, 14), (15, 29), (3, 24)], GREEN[2])
    s.polygon([(15, 14), (27, 9), (27, 24), (15, 29)], GREEN[1])
    selout(s, GREEN)
    for x, y in [(11, 8), (19, 10)]:
        s.rect(x, y, x + 1, y, "#FFFFFF")
    for x, y in [(6, 15), (10, 21)]:
        s.rect(x, y, x + 1, y + 1, "#FFFFFF")
    part(s, "lead")
    s.circle(21, 19, 3.2, STEEL[1], fill=True); s.circle(20.5, 18.5, 2, STEEL[3], fill=True)
    s.outline(STEEL[0], where="outside")
    part(s, "x2"); glyph(s, 26, 3, "x", RED[2]); glyph(s, 32, 3, "2", RED[2]); s.outline(RED[0], where="outside")


@design
def target_digit(s):
    # Target Digit (the named digit gives ×1.75 Mult, new each round): a target, a cell in its bullseye
    part(s, "target")
    for rr, c in [(14, RED[2]), (11, CREAM[4]), (8, RED[2]), (5, CREAM[4])]:
        s.circle(16, 16, rr, c, fill=True)
    s.outline(RED[0], where="outside")
    tile(s, 15, 14, "?", w=11, h=13, col=INK)


@design
def mixed_pair(s):
    # Mixed Pair (×2 Mult with ÷ and another operator): a ÷ cell and a + cell joined as a pair
    tile(s, 2, 12, "/", w=14, h=16, col=PURPLE[1])
    tile(s, 23, 12, "+", w=14, h=16, col=RED[1])
    part(s, "link")
    s.rect(13, 18, 19, 21, STEEL[2]); s.rect(13, 18, 19, 18, STEEL[3]); s.outline(STEEL[0], where="outside")
    part(s, "x2"); glyph(s, 14, 30, "x", RED[2]); glyph(s, 21, 30, "2", RED[2]); s.outline(RED[0], where="outside")


@design
def exploit(s):
    # Exploit ($8 when the Boss ability triggers): a crowbar levering the Boss's red seal, a coin popping out
    part(s, "seal")
    def sl(dx, dy, c, only):
        s.circle(12 + dx, 18 + dy, 10, c, fill=True, only=only)
    shade(s, sl, RED)
    s.circle(12, 18, 7.5, RED[1], only="opaque")
    selout(s, RED)
    part(s, "bar")
    thick(s, [(7, 24), (27, 6)], STEEL[2], w=(0, 1))
    thick(s, [(7, 24), (5, 22)], STEEL[2], w=(0, 1))
    s.outline(STEEL[0], where="outside")
    coin(s, 25, 22, 5)

# ── Batch 6: shared props ───────────────────────────────────────────────────────

def planet(s, cx, cy, r, R, name, ring=True):
    """A Planet (the Upgrade that levels a Pattern): a shaded ball, optionally ringed (32 units)."""
    part(s, name)
    def pl(dx, dy, c, only):
        s.circle(cx + dx, cy + dy, r, c, fill=True, only=only)
    shade(s, pl, R)
    s.circle(cx - r * 0.35, cy - r * 0.35, max(1, r * 0.25), R[4], fill=True, only="opaque")
    selout(s, R)
    if ring:
        part(s, name + "_ring")
        for k in range(0, 181, 2):
            u = math.radians(k)
            for w in (0, 0.6):
                Sprite.px(s, Big.k(cx + (r + 3 - w) * math.cos(u)), Big.k(cy + 1 + (r * 0.45 - w) * math.sin(u)), GOLD[3])
        s.outline(GOLD[0], where="outside")


def anomaly_star(s, cx, cy, r, name="anomaly"):
    part(s, name)
    pts = []
    for n in range(8):
        a = math.radians(-90 + n * 45)
        rr = r if n % 2 == 0 else r * 0.38
        pts.append((cx + rr * math.cos(a), cy + rr * math.sin(a)))
    s.polygon(pts, PURPLE[3]); s.outline(PURPLE[0], where="outside")
    s.px(cx, cy, "#FFFFFF")


def struck(s, x0, y0, x1, y1, name="strike"):
    part(s, name)
    thick(s, [(x0, y0), (x1, y1)], RED[2], w=(0, 1))
    s.outline(RED[0], where="outside")


# ── Batch 6 designs ─────────────────────────────────────────────────────────────

@design
def survey(s):
    # Survey ($1 each round per different Planet used): three different Planets, a coin for each kind
    planet(s, 8, 8, 4.5, ORANGE, "p1")
    planet(s, 19, 7, 4, BLUE, "p2", ring=False)
    planet(s, 12, 20, 5, GREEN, "p3", ring=False)
    coin(s, 25.5, 23, 5.5)


@design
def toolsmith(s):
    # Toolsmith (a Tool at the start of every Challenge): a wrench fresh off the anvil, sparks flying
    part(s, "anvil")
    def av(dx, dy, c, only):
        s.polygon([(2 + dx, 16 + dy), (26 + dx, 16 + dy), (30 + dx, 13 + dy), (30 + dx, 17 + dy), (24 + dx, 21 + dy),
                   (20 + dx, 21 + dy), (22 + dx, 27 + dy), (8 + dx, 27 + dy), (10 + dx, 21 + dy), (6 + dx, 21 + dy)], c, only=only)
    shade(s, av, SLATE)
    selout(s, SLATE)
    wrench(s, 4, 13, 22, 6, name="tool")
    part(s, "sparks")
    for x, y in [(26, 4), (29, 8), (24, 1)]:
        s.rect(x, y, x + 1, y + 1, GOLD[3])
    s.outline(ORANGE[1], where="outside")


@design
def stargazer(s):
    # Stargazer (Planets and Orbit packs in the shop are free): a ringed Planet, its price coin struck off
    planet(s, 13, 13, 8, ORANGE, "planet")
    coin(s, 24, 24, 5, name="price")
    struck(s, 19, 29, 29, 19)


@design
def bootstrap(s):
    # Bootstrap (+2 Mult per $5 held): a boot pulling itself up by its strap, a $5 coin, a red plus
    part(s, "boot")
    def bt(dx, dy, c, only):
        s.polygon([(5 + dx, 6 + dy), (14 + dx, 6 + dy), (14 + dx, 19 + dy), (24 + dx, 22 + dy), (25 + dx, 28 + dy), (5 + dx, 28 + dy)], c, only=only)
    shade(s, bt, BROWN)
    s.rect(5, 26, 25, 28, BROWN[0], only="opaque")
    selout(s, BROWN)
    part(s, "strap")
    s.rect(12, 2, 15, 9, GOLD[2]); s.rect(13, 3, 14, 6, None); s.outline(GOLD[0], where="outside")
    coin(s, 25, 9, 5, label="5", name="five")
    part(s, "mult")
    s.rect(27.5, 15, 29, 21, RED[2]); s.rect(25.3, 17.3, 31.2, 18.7, RED[2]); s.outline(RED[0], where="outside")


@design
def absorb_coating(s):
    # Absorb Coating (×Mult per Coated cell scored, the coating stripped off): a cell's gold coat peeling away
    cell_r(s, 4, 6, 22, 28, "5", ODD, scale=2, name="cell")
    part(s, "coat")
    s.polygon([(3, 3), (14, 3), (3, 15)], GOLD[3]); s.polygon([(3, 3), (9, 3), (3, 9)], GOLD[4])
    s.polygon([(14, 3), (18, 7), (8, 10), (3, 15)], GOLD[2])
    s.outline(GOLD[0], where="outside")
    part(s, "drips")
    for x, y in [(22, 12), (25, 18)]:
        s.circle(x, y, 1.4, GOLD[3], fill=True)
    s.outline(GOLD[0], where="outside")
    mult_label(s, 30, 30, "x")


@design
def replicator(s):
    # Replicator (open with a one-digit line: every later grid gets an Echo Mark cell): grid after grid, each with a red Echo cell
    for n, (x, y) in enumerate([(16, 4), (10, 10), (4, 16)]):
        part(s, "g%d" % n)
        Sprite.rect(s, x, y, x + 19, y + 19, SLATE[3]); Sprite.rect(s, x + 1, y + 1, x + 18, y + 18, CREAM[4])
        for t in (6, 12):
            Sprite.rect(s, x + t + 1, y + 1, x + t + 1, y + 18, SLATE[3]); Sprite.rect(s, x + 1, y + t + 1, x + 18, y + t + 1, SLATE[3])
        Sprite.rect(s, x + 14, y + 1, x + 18, y + 6, RED[2]); Sprite.rect(s, x + 15, y + 2, x + 17, y + 4, RED[3])
        s.outline(INK, where="outside")

@design
def poverty_line(s):
    # Poverty Line (a Tool when a line is played with $4 or less): a last coin under the red $4 line, a Tool earned
    part(s, "line")
    for x in range(4, 28, 3):
        s.rect(x, 14, x + 1.5, 15, RED[2])
    s.outline(RED[0], where="outside")
    coin(s, 9, 23, 5.5, label="4", name="four")
    wrench(s, 18, 28, 27, 19, name="tool")
    part(s, "spark")
    for x, y in [(28, 10), (22, 9)]:
        s.rect(x, y, x + 1, y + 1, GOLD[3])
    s.outline(GOLD[0], where="outside")


@design
def nine_held(s):
    # Nine Pending (each pending 9 gives ×2.25 Mult): a 9 pencilled in and waiting, a red ×
    cell_r(s, 6, 3, 21, 27, "9", ODD, scale=2, name="nine")
    part(s, "pencil")
    def pc(dx, dy, c, only):
        s.polygon([(19 + dx, 26 + dy), (21 + dx, 28 + dy), (31 + dx, 18 + dy), (29 + dx, 16 + dy)], c, only=only)
    shade(s, pc, GOLD, light=2)
    s.polygon([(19, 26), (21, 28), (17, 29)], CREAM[3]); s.px(17, 29, INK)
    selout(s, GOLD)
    times_sign(s, 23.5, 1, 7, RED)


@design
def variance(s):
    # Variance (×Mult grows while you avoid your most-played Pattern): a jagged line swinging away, a red ×
    part(s, "axis"); s.rect(2, 28, 30, 28, SLATE[1]); s.rect(2, 8, 2, 28, SLATE[1])
    part(s, "zig")
    pts = [(4, 22), (9, 12), (13, 24), (18, 9), (22, 20), (28, 6)]
    thick(s, pts, BLUE[2], w=(0, 1))
    s.outline(BLUE[0], where="outside")
    times_sign(s, 20, 20, 8, RED)


@design
def collection(s):
    # Collection (each Uncommon Relic gives ×1.5 Mult): green Uncommon Relics on a display shelf, a red ×
    for n, x in enumerate((7, 16, 25)):
        hexagon(s, x, 15, 4.5, GREEN, "h%d" % n)
    part(s, "shelf")
    s.rect(1, 21, 31, 23, BROWN[2]); s.rect(1, 21, 31, 21, BROWN[3]); s.outline(BROWN[0], where="outside")
    mult_label(s, 15, 32, "x")


@design
def ancient_operator(s):
    # Ancient Operator (×1.5 Mult per named operator, the operator changing each round): a stone dial of the four operators, turning
    part(s, "disc")
    def dc(dx, dy, c, only):
        s.circle(15 + dx, 16 + dy, 12, c, fill=True, only=only)
    shade(s, dc, STONE)
    s.rect(14.5, 5, 15.5, 27, STONE[1], only="opaque"); s.rect(4, 15.5, 26, 16.5, STONE[1], only="opaque")
    selout(s, STONE)
    part(s, "ops")
    for (x, y), ch in zip([(9.5, 10.5), (20.5, 10.5), (9.5, 21.5), (20.5, 21.5)], "+x-/"):
        glyph(s, Big.k(x) - 2, Big.k(y) - 3, ch, RED[1] if ch == "+" else INK)
    retrigger(s, 15, 16, 14.5, R=GOLD, name="turn", start=-80, sweep=70)
    mult_label(s, 30, 32, "x")


@design
def liquidity(s):
    # Liquidity (×Mult per item sold, reset by a Boss): a Relic tipped and melting into coins
    hexagon(s, 10, 10, 7.5, BLUE, "relic")
    part(s, "drips")
    for x, y, r in [(16, 17, 1.5), (18, 21, 1.2)]:
        s.circle(x, y, r, GOLD[3], fill=True)
    s.outline(GOLD[0], where="outside")
    coin(s, 18, 27, 4, label=None, name="c1")
    coin(s, 26, 25, 4, label=None, name="c2")
    times_sign(s, 22, 4, 8, RED)


@design
def composition(s):
    # Composition (f∘g: copies the Relic to its right): two Relics, an arrow carrying the right one's power left, ∘ between
    hexagon(s, 24, 17, 7, GOLD, "g")
    part(s, "copy")
    pts = [(8 + 7 * math.cos(math.radians(a)), 17 + 7 * math.sin(math.radians(a))) for a in range(-90, 270, 60)]
    s.polygon(pts, GOLD[4]); s.outline(GOLD[1], where="inside")
    part(s, "circ")
    s.circle(16, 17, 2, INK, fill=False)
    part(s, "arrow")
    pts2 = [(24, 8), (20, 3), (12, 3), (8, 8)]
    thick(s, pts2, RED[2], w=(0, 1))
    s.polygon([(5, 6), (11, 6), (8, 10.5)], RED[2])
    s.outline(RED[0], where="outside")


@design
def smallest_prime(s):
    # Smallest Prime (+8 Chips kept every time a 2 scores): the 2 cell, a stack of blue chips growing beside it
    cell_r(s, 3, 6, 20, 26, "2", EVEN, scale=2, name="two")
    part(s, "chips")
    for i in range(5):
        y = 28 - i * 2.8
        s.ellipse(20, y - 2, 30, y + 1.5, BLUE[1]); s.ellipse(20, y - 2.4, 30, y + 0.8, BLUE[3])
        s.rect(22, y - 1, 23, y - 1, CREAM[4])
    s.outline(BLUE[0], where="outside")
    arrow_up(s, 25, 2, 4, BLUE, name="up")


@design
def seventh(s):
    # Seventh Erasure (×Mult per 7 erased this round): an eraser rubbing out a 7, a red ×
    cell_r(s, 3, 3, 20, 26, "7", ODD, scale=2, name="seven")
    eraser(s, 12, 17, name="eraser")
    times_sign(s, 22, 3, 8, RED)


@design
def duality(s):
    # Duality (×2 Mult with Evens or Odds): the two halves, even red and odd blue, turned into one circle, ×2
    part(s, "yin")
    s.circle(16, 16, 12, RED[2], fill=True)
    for y in range(4, 29):
        for x in range(4, 29):
            dx, dy = x - 16, y - 16
            if dx * dx + dy * dy <= 144 and (dx > 0 or ((x - 16) ** 2 + (y - 10) ** 2 <= 36)) and not ((x - 16) ** 2 + (y - 22) ** 2 <= 36):
                s.px(x, y, BLUE[2])
    s.circle(16, 10, 1.6, RED[3], fill=True); s.circle(16, 22, 1.6, BLUE[3], fill=True)
    s.outline(INK, where="outside")
    mult_label(s, 30, 32, "x2")


@design
def trinity(s):
    # Trinity (×3 Mult with Primes): the primes 2, 3, 5 set in a triangle, ×3
    for (x, y), d in zip([(15, 2), (5, 18), (25, 18)], "235"):
        tile(s, x, y, d, w=12, h=14)
    mult_label(s, 15, 34, "x3")


@design
def tetrad(s):
    # Tetrad (×3 Mult with a Ratio): four cells 1-2-4-8, each the last one doubled, ×3
    for i, d in enumerate("1248"):
        tile(s, 1 + i * 10, 18 - i * 4, d, w=9, h=12)
    mult_label(s, 2, 32, "x3")


@design
def order(s):
    # Order (×3 Mult if the line is a Sequence): cells 5-6-7 in a row, in order, ×3
    for i, d in enumerate("567"):
        tile(s, 3 + i * 12, 12, d, w=11, h=14)
    part(s, "arrow")
    thick(s, [(3, 23), (27, 23)], INK, w=(0,))
    s.polygon([(26, 21), (29, 23), (26, 25)], INK)
    mult_label(s, 15, 33, "x3")


@design
def uniformity(s):
    # Uniformity (×2 Mult with a pure Form): one operator throughout, − − −, ×2
    for i in range(3):
        tile(s, 3 + i * 12, 10, "-", w=11, h=14, col=NAVY[1])
    mult_label(s, 15, 30, "x2")


@design
def leverage(s):
    # Leverage (+120 Chips, −2 Rewrites): a lever raising a stack of blue chips, two erasers paid as the weight
    part(s, "fulcrum")
    s.polygon([(14, 22), (18, 22), (16, 18)], STONE[2]); s.rect(11, 22, 21, 24, STONE[2]); s.outline(STONE[0], where="outside")
    part(s, "plank")
    thick(s, [(2, 22), (30, 13)], BROWN[2], w=(0, 1))
    s.outline(BROWN[0], where="outside")
    part(s, "chips")
    for i in range(4):
        y = 11 - i * 2.6
        s.ellipse(21, y - 2, 30, y + 1.5, BLUE[1]); s.ellipse(21, y - 2.4, 30, y + 0.8, BLUE[3])
    s.outline(BLUE[0], where="outside")
    eraser(s, 0, 9, name="e1")
    struck(s, 1, 19, 13, 9)


@design
def invariant(s):
    # Invariant (after 2 rounds, sell it to duplicate a random Relic): one Relic becoming two, two round marks, a sale coin
    hexagon(s, 8, 12, 6.5, PURPLE, "a")
    part(s, "arrow")
    thick(s, [(15, 12), (19, 12)], INK, w=(0,)); s.polygon([(19, 10), (22, 12), (19, 14)], INK)
    hexagon(s, 26, 7, 4.5, PURPLE, "b1")
    hexagon(s, 26, 17, 4.5, PURPLE, "b2")
    part(s, "rounds")
    for x in (4, 7):
        s.rect(x, 22, x + 1, 28, INK)
    coin(s, 18, 26, 4.5, name="sell")


@design
def recursion(s):
    # Recursion (copies the leftmost Relic): a Relic inside a Relic inside a Relic, an arrow pointing left
    for n, (r, R) in enumerate([(13, PURPLE), (8.5, BLUE), (4.5, GOLD)]):
        hexagon(s, 18, 16, r, R, "h%d" % n)
    part(s, "arrow")
    s.polygon([(1, 16), (5, 12), (5, 20)], RED[2]); s.rect(5, 15, 7, 17, RED[2])
    s.outline(RED[0], where="outside")


@design
def qualification(s):
    # Qualification (×3 Mult if the grid holds 6+ special cells): a grid patch with six special cells, ×3
    cells = {(c, r): ("cream", None) for c in range(3) for r in range(3)}
    mini_grid(s, cells, x0=6, y0=3, size=9, gap=1)
    for (c, r), R in zip([(0, 0), (2, 0), (1, 1), (0, 2), (2, 2), (1, 0)], [GOLD, CYAN, IRON, GOLD, ZERO, CYAN]):
        cell_r(s, 6 + c * 10, 3 + r * 10, 9, 9, "", INK, R=R, name="sp%d%d" % (c, r))
    mult_label(s, 15, 35, "x3")

# ── Batch 7: shared props ───────────────────────────────────────────────────────

FONT["!"] = ["00110", "00110", "00110", "00110", "00110", "00000", "00110"]


def clue(s, x, y, w, h, top, name="clue"):
    """A Kakuro clue cell at native pixels: dark cell, diagonal split, the target in the top-right half."""
    part(s, name)
    Sprite.rect(s, x, y, x + w - 1, y + h - 1, SLATE[1]); Sprite.rect(s, x, y, x + w - 2, y + h - 2, SLATE[2])
    for t in range(min(w, h)):
        Sprite.px(s, x + t, y + t, SLATE[0])
    s.outline(INK, where="outside")
    for n, ch in enumerate(top):
        glyph(s, x + w - 2 - 6 * (len(top) - n), y + 2, ch, "#FFFFFF")


def seal(s, cx, cy, r, R, name="seal"):
    part(s, name)
    def sl(dx, dy, c, only):
        s.circle(cx + dx, cy + dy, r, c, fill=True, only=only)
    shade(s, sl, R)
    s.circle(cx, cy, r - 2.5, R[1], only="opaque")
    selout(s, R)


# ── Batch 7 designs ─────────────────────────────────────────────────────────────

@design
def contradiction(s):
    # Proof by Contradiction (the round's first Rewrite levels up that line's Pattern): an eraser at work, a green level-up arrow rising
    tile(s, 3, 18, "3", w=11, h=13); tile(s, 15, 18, "4", w=11, h=13)
    eraser(s, 6, 3, name="rewrite")
    arrow_up(s, 27, 4, 18, GREEN, w=3)


@design
def eratosthenes(s):
    # Eratosthenes (×1 Mult gained each time an item erases a prime): the sieve 1–9, primes lit gold, an eraser rubbing out the prime 7, ×
    cells = {(c, r): ("lit" if "123456789"[r * 3 + c] in "2357" else "cream", "123456789"[r * 3 + c]) for c in range(3) for r in range(3)}
    mini_grid(s, cells, x0=12, y0=4, size=9, gap=1)
    eraser(s, 2.5, 18, name="eraser")
    times_sign(s, 3, 4.5, 6, RED)


@design
def gauss(s):
    # Gauss (each scored 8 or 9 gives ×2 Mult): the bell curve over an 8 and a 9, ×2
    curve(s, lambda x: 15 - 12 * math.exp(-((x - 16) / 5.2) ** 2), 2.5, 29.5, GOLD, "bell")
    tile(s, 7, 21, "8", w=12, h=14); tile(s, 21, 21, "9", w=12, h=14)
    mult_label(s, 29, 2, "x2")


@design
def euler(s):
    # Euler (×1 Mult gained every 23 digits erased or left unsubmitted): a slate counting 23 erasures, the eraser, ×
    part(s, "slate")
    s.rect(2, 2, 25, 17, BROWN[2]); s.rect(3.5, 3.5, 23.5, 15.5, CHALK[1]); s.outline(BROWN[0], where="outside")
    glyph(s, Big.k(5.5), Big.k(5.5), "2", "#F3C4C0", scale=2); glyph(s, Big.k(5.5) + 12, Big.k(5.5), "3", "#F3C4C0", scale=2)
    eraser(s, 2, 18, name="eraser")
    times_sign(s, 21, 20, 8, RED)


@design
def hilbert(s):
    # Hilbert (disables every Boss ability): the Boss's seal gone grey, chained shut with a gold padlock
    seal(s, 16, 15, 12, STEEL, "boss")
    part(s, "chain")
    thick(s, [(4, 6), (28, 24)], STEEL[1], w=(0, 1)); thick(s, [(4, 24), (28, 6)], STEEL[1], w=(0, 1))
    s.outline(STEEL[0], where="outside")
    part(s, "lock")
    s.rect(12.5, 15, 19.5, 17, GOLD[1], fill=False); s.rect(13, 13.5, 19, 15, GOLD[2], fill=False)
    s.rect(11, 17, 21, 26, GOLD[2]); s.rect(11, 17, 21, 18, GOLD[4]); s.rect(15.5, 20, 16.5, 23, GOLD[0])
    s.outline(GOLD[0], where="outside")


@design
def cantor(s):
    # Cantor (after each shop, an Inverse copy of a held consumable): a Tool and its mirror-image copy in inverted colours, Cantor's set beneath
    wrench(s, 2, 21, 11, 5, name="tool")
    wrench(s, 30, 21, 21, 5, name="inverse", R=PURPLE)
    part(s, "set")
    for row, segs in enumerate([[(5, 27)], [(5, 12.3), (19.7, 27)], [(5, 7.4), (9.9, 12.3), (19.7, 22.1), (24.6, 27)]]):
        for a, b in segs:
            s.rect(a, 22.5 + row * 3, b, 23.6 + row * 3, INK)


@design
def calculator(s):
    # The Calculator (+80 Chips for a pure Sum): a blue calculator, its screen reading + + +, the + key lit
    part(s, "body")
    def bd(dx, dy, c, only):
        s.rect(6 + dx, 2 + dy, 26 + dx, 30 + dy, c, only=only)
    shade(s, bd, BLUE)
    selout(s, BLUE)
    part(s, "screen")
    s.rect(8.5, 4.5, 23.5, 10.5, CREAM[4]); s.outline(INK, where="outside")
    for n in range(3):
        glyph(s, Big.k(9.5) + n * 6, Big.k(5.5), "+", ODD)
    part(s, "keys")
    for r in range(3):
        for c in range(3):
            x, y = 9 + c * 5, 14 + r * 5
            s.rect(x, y, x + 3.5, y + 3.5, GOLD[3] if (r, c) == (2, 2) else CREAM[3])
    s.outline(BLUE[0], where="outside")


@design
def multiplier(s):
    # The Multiplier (+3 Mult per ×, then ×1.5 for a pure Product): × × × cells, a red × over them
    for i in range(3):
        tile(s, 3 + i * 12, 16, "x", w=11, h=14, col=RED[1])
    times_sign(s, 11, 0.5, 10, RED)


@design
def repeater(s):
    # The Repeater (+6 Mult if the Pattern repeats the line before): the Run 1-2-3, then the Run 6-7-8 below, the red loop joining them
    for i, d in enumerate("123"):
        tile(s, 11 + i * 10, 3, d, w=9, h=12)
    for i, d in enumerate("678"):
        tile(s, 11 + i * 10, 24, d, w=9, h=12)
    retrigger(s, 6, 16, 5.5, start=80, sweep=190)


@design
def purist(s):
    # The Purist (×2 Mult for All Plus, classic Kakuro): a Kakuro clue cell, its line all plus, ×2
    clue(s, 2, 4, 15, 15, "12")
    for i in range(2):
        tile(s, 18 + i * 11, 4, "+", w=10, h=15, col=RED[1])
    tile(s, 2, 20, "+", w=15, h=12, col=RED[1])
    mult_label(s, 22, 26, "x2")


@design
def mathematician(s):
    # The Mathematician (+5 Mult per different operator used): all four operators, + − × ÷, each a different cell, a red plus
    for (x, y), ch in zip([(1, 4), (15, 4), (1, 20), (15, 20)], "+-x/"):
        tile(s, x, y, ch, w=13, h=14, col=INK)
    part(s, "mult")
    s.rect(26.4, 14.5, 27.8, 22.5, RED[2]); s.rect(23, 17.8, 31.2, 19.2, RED[2]); s.outline(RED[0], where="outside")


@design
def prime_hunter(s):
    # Prime Hunter (×2.5 Mult if every cell is prime): a magnifier checking a line of primes, ×
    for i, d in enumerate("2357"):
        tile(s, 1 + i * 10, 24, d, w=9, h=12)
    part(s, "glass")
    for k in range(0, 360, 2):
        u = math.radians(k)
        for rr in (7, 7.8):
            Sprite.px(s, Big.k(13 + rr * math.cos(u)), Big.k(10 + rr * math.sin(u)), BROWN[2])
    s.circle(13, 10, 6, BLUE[4], fill=True)
    s.outline(BROWN[0], where="outside")
    thick(s, [(18.5, 15.5), (23, 20)], BROWN[2], w=(0, 1))
    glyph(s, Big.k(13) - 2, Big.k(10) - 3, "7", ODD)
    times_sign(s, 24, 4, 6.5, RED)


@design
def cross_product(s):
    # Cross Product (×2 Mult per junction cell in the line): two lines crossing, the gold junction cell, ×2
    for x, y in [(15, 2), (15, 26), (3, 14), (27, 14)]:
        tile(s, x, y, "", w=11, h=11)
    cell_r(s, 15, 14, 11, 11, "", INK, R=GOLD, name="junction")
    mult_label(s, 29, 2, "x2")


@design
def exact_change(s):
    # Exact Change ($2 per junction cell in the line): two lines crossing, a coin on the junction
    for x, y in [(15, 2), (15, 26), (3, 14), (27, 14)]:
        tile(s, x, y, "", w=11, h=11)
    cell_r(s, 15, 14, 11, 11, "", INK, R=CREAM, name="junction")
    coin(s, 16, 15.5, 4.5, name="pay")


@design
def large_target(s):
    # Large Target (+1 Chip per point of the line's target): a clue cell asking for 45, a tall stack of blue chips
    clue(s, 3, 5, 21, 21, "45")
    part(s, "chips")
    for i in range(7):
        y = 29 - i * 2.8
        s.ellipse(20, y - 2, 30, y + 1.5, BLUE[1]); s.ellipse(20, y - 2.4, 30, y + 0.8, BLUE[3])
    s.outline(BLUE[0], where="outside")


@design
def small_target(s):
    # Small Target (×1.5 Mult if the target is 10 or less): a clue cell asking for just 7, ×
    clue(s, 7, 7, 22, 22, "7")
    times_sign(s, 20, 19, 9, RED)


@design
def palindromist(s):
    # Ladder (×2 Mult if the digits rise or fall in cell order): a ladder whose rungs are cells 1, 2, 4, climbing, ×2
    part(s, "rails")
    s.rect(3.5, 3, 5, 28.5, BROWN[2]); s.rect(19, 3, 20.5, 28.5, BROWN[2])
    s.outline(BROWN[0], where="outside")
    for n, d in enumerate("421"):
        tile(s, 8, 5 + n * 11, d, w=15, h=9)
    mult_label(s, 29, 17, "x2")


@design
def arithmetician(s):
    # Arithmetician (+15 Mult for a Progression): 2, 5, 8, each three more, the red +3 hops between them
    for i, d in enumerate("258"):
        tile(s, 1 + i * 13, 20, d, w=11, h=13)
    part(s, "hops")
    for cx in (8.5, 19):
        for k in range(200, 341, 3):
            u = math.radians(k)
            for rr in (4, 4.7):
                Sprite.px(s, Big.k(cx + rr * math.cos(u)), Big.k(17 + rr * math.sin(u)), RED[2])
    s.outline(RED[0], where="outside")
    part(s, "plus3")
    glyph(s, 14, 4, "+", RED[1]); glyph(s, 20, 4, "3", RED[1])


@design
def geometer(s):
    # Geometer (×2.5 Mult for a Geometric line): 1, 3, 9, each three times the last, a drafting compass above, ×
    for i, d in enumerate("139"):
        tile(s, 1 + i * 13, 23, d, w=11, h=13)
    part(s, "compass")
    thick(s, [(15, 4), (8, 18)], STEEL[2], w=(0, 1)); thick(s, [(16, 4), (23, 18)], STEEL[2], w=(0, 1))
    s.outline(STEEL[0], where="outside")
    part(s, "hinge"); s.circle(15.5, 3.5, 2, GOLD[3], fill=True); s.outline(GOLD[0], where="outside")
    times_sign(s, 25, 3, 7, RED)


@design
def parity_bit(s):
    # Parity Bit (+12 Mult for a Parity line): a switch flipped to EVEN over the even cells 2 4 6, a red plus
    part(s, "switch")
    s.rect(3, 4, 22, 11, SLATE[3]); s.rect(4, 5, 21, 10, SLATE[1]); s.rect(13, 5, 21, 10, RED[2]); s.rect(13, 5, 21, 6, RED[3])
    s.outline(INK, where="outside")
    for i, d in enumerate("246"):
        tile(s, 3 + i * 12, 18, d, w=11, h=13)
    part(s, "mult")
    s.rect(28.2, 4, 29.8, 11, RED[2]); s.rect(25.5, 6.7, 32.5, 8.3, RED[2]); s.outline(RED[0], where="outside")


@design
def factorial(s):
    # Factorial (×1.5 Mult if the target is 1, 2, 6, 24, 120 or 720): 3! = 6, a clue cell asking for 6, ×
    tile(s, 2, 3, "3", w=12, h=14); tile(s, 15, 3, "!", w=8, h=14, col=RED[1])
    clue(s, 13, 20, 17, 17, "6")
    times_sign(s, 24, 4, 7, RED)


@design
def completionist(s):
    # Completionist (×0.5 Mult each time the whole open area is cleared): a grid patch filled to the last cell, ticked, ×
    digits = "295718463"
    cells = {(c, r): ("cream", digits[r * 3 + c]) for c in range(3) for r in range(3)}
    mini_grid(s, cells, x0=3, y0=5, size=9, gap=1)
    part(s, "tick")
    thick(s, [(16, 25), (20, 29), (29, 19)], GREEN[2], w=(0, 1, 2))
    s.outline(GREEN[0], where="outside")
    times_sign(s, 25.6, 7, 5.5, RED)


@design
def floor_function(s):
    # Floor Function (÷ need not be exact; results round down): the floor brackets ⌊ ⌋ round a ÷, rounding arrow down
    part(s, "brackets")
    for x0, x1 in [(3, 7), (25, 29)]:
        edge = x0 if x0 < 16 else x1
        s.rect(edge, 4, edge + 1.6, 26, RED[2])
        s.rect(min(x0, x1), 24.4, max(x0, x1), 26, RED[2])
    s.outline(RED[0], where="outside")
    tile(s, 14, 6, "/", w=14, h=16, col=PURPLE[1])
    part(s, "down")
    s.polygon([(13, 26), (19, 26), (16, 30)], INK); s.rect(15.2, 21, 16.8, 26, INK)


@design
def paradox(s):
    # Paradox (×3 Mult, but one Play fewer each round): the big ×3, paid for with a Play struck out
    times_sign(s, 4, 4, 13, RED)
    part(s, "three")
    glyph(s, Big.k(19), Big.k(4), "3", RED[2], scale=3)
    s.outline(RED[0], where="outside")
    puck(s, 17, 25, 6.5, RED, "play")
    part(s, "minus"); s.rect(4, 24, 9, 26, INK)
    struck(s, 11, 30, 23, 20)


# ── Build ───────────────────────────────────────────────────────────────────────

RAD, FACE = 39.6, 0.74     # the game's Relic token hexagon (ui/token_view.gd _draw_relic)


def inside_face(x, y):
    r = RAD * FACE
    x, y = abs(x), abs(y)
    return x <= r * math.cos(math.pi / 6) and y <= r - x * math.tan(math.pi / 6)


# Designs drawn too small for the face are scaled up about the centre (32-unit shapes only;
# native-pixel cells and glyphs keep their size). Set from tools/relic-audit.py fill readings.
ZOOM = {"unit": 1.1, "divisor": 1.04, "half_line": 1.18, "reserve": 1.12, "entropy": 1.14, "practitioner": 1.1,
        "null_set": 1.16,  "minus_arrow": 1.12, "exponential_growth": 1.07,
        "chalkboard": 0.9, "target_digit": 0.82, "poverty_line": 1.12, "variance": 1.14, "cantor": 1.05}


def centred(im):
    """Shift the sprite so its silhouette's bounding box sits in the middle of the 40 px frame."""
    from PIL import Image
    bb = im.getbbox()
    if not bb:
        return im
    dx = int(round((W - (bb[0] + bb[2])) / 2))
    dy = int(round((H - (bb[1] + bb[3])) / 2))
    out = Image.new("RGBA", im.size, (0, 0, 0, 0))
    out.alpha_composite(im, (dx, dy)) if dx >= 0 and dy >= 0 else out.paste(im, (dx, dy), im)
    return out


def check(im, s):
    """[pixels over the hexagon rim or on the canvas edge, isolated pixels, half-transparent pixels, colours]"""
    p = im.load()
    w, h = im.size
    rim = iso = semi = 0
    cols = set()
    for y in range(h):
        for x in range(w):
            if not p[x, y][3]:
                continue
            cols.add(p[x, y][:3])
            semi += p[x, y][3] < 255
            if not all(inside_face(cx - w / 2, cy - h / 2) for cx, cy in ((x, y), (x + 1, y), (x, y + 1), (x + 1, y + 1))):
                rim += 1
            elif x in (0, w - 1) or y in (0, h - 1):
                rim += 1          # on the canvas edge: part of the shape may have been cut off
            if not any(0 <= x + dx < w and 0 <= y + dy < h and p[x + dx, y + dy][3] for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                iso += 1
    return rim, iso, semi, len(cols)


def main(names):
    os.makedirs(OUT, exist_ok=True)
    bad = []
    for name in names or DESIGNS:
        Big.zoom = ZOOM.get(name, 1.0)
        s = Big()
        DESIGNS[name](s)
        im = centred(s.composite())
        rim, iso, semi, cols = check(im, s)
        rim += s.lost
        im.save(os.path.join(OUT, name + ".png"))
        flag = "" if rim == 0 and semi == 0 and iso == 0 else "  <-- FIX"
        print(f"{name:22s} colours {cols:2d}  rim {rim}  isolated {iso}  semi-alpha {semi}{flag}")
        if flag:
            bad.append(name)
    return bad


if __name__ == "__main__":
    sys.exit(1 if main(sys.argv[1:]) else 0)
