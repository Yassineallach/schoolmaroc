"""Draws the icon and makes every file Android and the stores want out of it.

    python3 tools/icon/icon.py

Needs Pillow, and Node with Playwright and Chromium to turn the drawing into pixels.

A box holds the whole picture again, and the hero breaks out of every one of them. The bend is not drawn by
hand: a flat square goes through an exponential around the point where the boxes vanish, so each hero swells
on its way out and every smaller one is the same shape.
"""
import cmath
import math
import os
import subprocess
import tempfile

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..", "..")

RED, EDGE, CREAM, INK = "#ef3b24", "#a81e12", "#fff3df", "#2b1210"
WALL, LIP, FLOOR, FLOOR_2 = "#2f8bff", "#1c5cc0", "#12275c", "#16306e"
NIGHT, GOLD, EMBER, CRIMSON = "#050a24", "#ffc22e", "#ff8a5c", "#d12a52"

BOX_X, BOX_Y, BOX = 44, 36, 640
WALL_W = BOX * .14
INNER = (BOX - 2 * WALL_W) / 1024
VANISH = complex((BOX_X + WALL_W) / (1 - INNER), (BOX_Y + WALL_W) / (1 - INNER))
OUT, WAY, SWELL, TILT = 655, math.radians(42), .63, math.radians(15)

CHIPS = [(812, 104, 52, GOLD, 14), (916, 212, 32, EMBER, -16), (742, 226, 26, EMBER, 20),
         (120, 838, 46, GOLD, -12), (236, 928, 30, EMBER, 16)]
# Pieces torn off behind the hero, in its own flat square: it reaches from -0.5 to 0.5.
SHARDS = [
    (CRIMSON, [(-.60, .02), (-.68, .06), (-.66, .20), (-.59, .15)]),
    (EMBER, [(-.58, .21), (-.77, .17), (-.80, .40), (-.60, .46)]),
    (GOLD, [(-.59, .53), (-.72, .50), (-.73, .66), (-.61, .68)]),
    (CRIMSON, [(-.83, .50), (-.91, .49), (-.91, .60), (-.84, .61)]),
    (GOLD, [(-.87, .28), (-.95, .27), (-.95, .37), (-.88, .38)]),
    (EMBER, [(-.80, .70), (-.87, .69), (-.87, .78), (-.81, .79)]),
    (EMBER, [(-.42, -.60), (-.25, -.59), (-.27, -.76), (-.41, -.74)]),
    (GOLD, [(-.16, -.59), (-.06, -.58), (-.07, -.69), (-.16, -.69)]),
    (CRIMSON, [(-.20, -.77), (-.12, -.76), (-.13, -.85), (-.20, -.85)]),
]


def warp(u, v):
    z = VANISH + cmath.exp(cmath.log(OUT) + 1j * WAY + SWELL * complex(u, v) * cmath.exp(1j * (TILT - WAY)))
    return z.real, z.imag


def split(points):
    """Short steps, so that straight sides bend."""
    out = []
    for i, (x, y) in enumerate(points):
        x2, y2 = points[(i + 1) % len(points)]
        n = max(1, int(math.hypot(x2 - x, y2 - y) / .02))
        out += [(x + (x2 - x) * j / n, y + (y2 - y) * j / n) for j in range(n)]
    return out


def bent(points):
    return "M" + "L".join("%.1f %.1f" % warp(*p) for p in split(points)) + "Z"


def rounded(cx, cy, w, h, r):
    points = []
    for sx, sy, start in ((1, 1, 0), (-1, 1, 90), (-1, -1, 180), (1, -1, 270)):
        for i in range(13):
            a = math.radians(start + 90 * i / 12)
            points.append((cx + sx * (w / 2 - r) + r * math.cos(a), cy + sy * (h / 2 - r) + r * math.sin(a)))
    return bent(points)


BODY = rounded(0, 0, 1, 1, .13)
WHITES = [rounded(-.03 + s * .2, -.07, .185, .34, .092) for s in (-1, 1)]
PUPILS = [rounded(-.004 + s * .2, -.045, .126, .126, .0629) for s in (-1, 1)]
MOUTH = rounded(-.01, .215, .13, .04, .02)


def rect(x, y, w, h, r, fill, more=""):
    return f'<rect x="{x:.1f}" y="{y:.1f}" width="{w:.1f}" height="{h:.1f}" rx="{r:.1f}" fill="{fill}" {more}/>'


def shape(d, fill, more=""):
    return f'<path d="{d}" fill="{fill}" {more}/>'


def hero():
    out = shape(BODY, NIGHT, 'transform="translate(4 66)" opacity=".7" filter="url(#shade)"')
    out += shape(BODY, NIGHT, 'opacity=".75" filter="url(#shade)"')
    for colour, corners in SHARDS:
        d = bent(corners)
        out += shape(d, colour, 'filter="url(#glow)" opacity=".85"')
        out += shape(d, colour, f'stroke="{colour}" stroke-width="5" stroke-linejoin="round"')
    out += "".join(shape(BODY, EDGE, f'transform="translate(0 {k})"') for k in range(0, 53, 3)) + shape(BODY, RED)
    return out + "".join(shape(w, CREAM) + shape(p, INK) for w, p in zip(WHITES, PUPILS)) + shape(MOUTH, CREAM)


def floor(first=0, last=4):
    out = rect(first * 256, first * 256, (last - first) * 256, (last - first) * 256, 0, FLOOR)
    return out + "".join(rect(i * 256, j * 256, 257, 257, 0, FLOOR_2)
                         for i in range(first, last) for j in range(first, last) if (i + j) % 2)


def scene(depth):
    """All but the floor. Inside the box stands the floor and the scene again."""
    x, y, s = BOX_X, BOX_Y, BOX
    out = rect(x + 6, y + 50, s, s + 20, 70, NIGHT, 'opacity=".55" filter="url(#shade)"')
    out += rect(x, y + 44, s, s, 64, LIP) + rect(x, y, s, s, 64, WALL)
    inside = floor() + (scene(depth - 1) if depth else "") + rect(0, 0, 1024, 70, 0, LIP)
    out += f'<g transform="translate({x + WALL_W} {y + WALL_W}) scale({INNER:.5f})"><g clip-path="url(#room)">{inside}</g></g>'
    for cx, cy, size, colour, turn in CHIPS:
        t = f'transform="rotate({turn} {cx} {cy})"'
        out += rect(cx - 4, cy - 4, size + 8, size + 8, 8, colour, f'filter="url(#glow)" opacity=".75" {t}')
        out += rect(cx, cy, size, size, size * .14, colour, t)
    return out + hero()


def one_colour():
    """White where the phone puts its tint: one box, a second inside it, the hero in front with a clear rim."""
    def ring(x, y, s):
        w = s * .14
        return rect(x, y, s, s, s * .1, "#fff") + rect(x + w, y + w, s - 2 * w, s - 2 * w, s * .07, "#000")
    x, y = BOX_X + WALL_W, BOX_Y + WALL_W
    out = ring(BOX_X, BOX_Y, BOX) + ring(x + 40, y + 40, 250) + shape(BODY, "#000", 'stroke="#000" stroke-width="64"')
    out += shape(BODY, "#fff") + "".join(shape(d, "#000") for d in WHITES + [MOUTH])
    out += "".join(shape(d, "#fff") for d in PUPILS)
    return f'<mask id="ink" maskUnits="userSpaceOnUse" x="-512" y="-512" width="2048" height="2048">{out}</mask>' \
           '<rect x="-512" y="-512" width="2048" height="2048" fill="#fff" mask="url(#ink)"/>'


def draw(body, name, size, view=(0, 0, 1024)):
    """One picture, captured at twice the size asked for and then made smaller."""
    x, y, w = view
    svg = f'''<body style="margin:0"><svg xmlns="http://www.w3.org/2000/svg" style="display:block" width="{size}" height="{size}"
viewBox="{x} {y} {w} {w}"><defs><clipPath id="room"><rect width="1024" height="1024" rx="70"/></clipPath>
<filter id="glow" x="-100%" y="-100%" width="300%" height="300%"><feGaussianBlur stdDeviation="16"/></filter>
<filter id="shade" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="18"/></filter></defs>{body}</svg>'''
    page = os.path.join(WORK.name, "icon.html")
    shot = os.path.join(WORK.name, name + ".png")
    with open(page, "w") as f:
        f.write(svg)
    subprocess.run(["node", os.path.join(HERE, "capture.js"), page, shot, str(size)], check=True)
    return Image.open(shot).convert("RGBA").resize((size, size), Image.Resampling.LANCZOS)


def save(image, path):
    image.save(os.path.join(ROOT, path), optimize=True)


WORK = tempfile.TemporaryDirectory()
store = draw(floor() + scene(5), "store", 1024).convert("RGB")
save(store, "docs/store/icon-1024.png")
for target in ("docs/store/icon-512.png", "assets/icon/icon.png"):
    save(store.resize((512, 512), Image.Resampling.LANCZOS), target)
# A launcher shows the middle two thirds of its picture and cuts that to a shape, often a circle.
WIDE = (538 - 890, 556 - 890, 1780)  # the whole hero stays in the circle, a corner of the box may not
save(draw(floor(-2, 6), "background", 432, WIDE).convert("RGB"), "assets/icon/background.png")
save(draw(scene(4), "foreground", 432, WIDE), "assets/icon/foreground.png")
save(draw(one_colour(), "monochrome", 432, WIDE), "assets/icon/monochrome.png")
