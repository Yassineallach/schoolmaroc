"""The channel's voiced outro: its line drawings, the same in every board film.

  python make_drawings.py PROJECT/assets      writes O01.png ... O05.png (black lines on white)

  O01  « partager nos vidéos avec ceux qui, comme vous, aiment apprendre »: a video screen, three
       arrows going out to three people
  O02  « abonnement »: the subscribe button with its bell
  O03  « commentaire »: a speech bubble
  O04  « partage »: the share arrow
  O05  « si nombreux »: a crowd, heads and shoulders, row after row

The marker colours are in marker.py SEEDS (O01-O05); the subscribe button takes the channel orange.
"""
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw

LW = 7
RNG = np.random.default_rng(2024)


def wob(pts, amp=2.2):
    """A hand's slight unsteadiness on a polyline."""
    out = []
    ph = RNG.uniform(0, 6.28)
    for i, (x, y) in enumerate(pts):
        out.append((x + amp * math.sin(i * 0.37 + ph), y + amp * math.cos(i * 0.29 + ph)))
    return out


def line(d, pts, w=LW, closed=False):
    pts = wob(pts)
    if closed:
        pts = pts + [pts[0]]
    d.line(pts, fill=0, width=w, joint='curve')
    for p in (pts[0], pts[-1]):
        d.ellipse((p[0] - w / 2, p[1] - w / 2, p[0] + w / 2, p[1] + w / 2), fill=0)


def arc_pts(cx, cy, rx, ry, a0, a1, n=60):
    return [(cx + rx * math.cos(math.radians(a0 + (a1 - a0) * i / n)),
             cy + ry * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)]


def rrect(x0, y0, x1, y1, r, n=10):
    p = []
    for cx, cy, a in ((x1 - r, y0 + r, -90), (x1 - r, y1 - r, 0), (x0 + r, y1 - r, 90), (x0 + r, y0 + r, 180)):
        p += arc_pts(cx, cy, r, r, a, a + 90, n)
    return p


CLOTH = ['wool', 'water', 'leaf', 'lapis', 'barley', 'clay', 'linen']


def person(d, cx, top, s=1.0, seeds=None, W=1, H=1, k=0):
    """Head and shoulders (and their marker seeds: skin on the face, a cloth on the shoulders)."""
    r = 34 * s
    if seeds is not None:
        seeds.append((cx / W, (top + r) / H, 'skin'))
        seeds.append((cx / W, (top + 2 * r + 14 * s + 40 * s) / H, CLOTH[k % len(CLOTH)]))
    line(d, arc_pts(cx, top + r, r, r, 0, 360), closed=True)
    sh = top + 2 * r + 14 * s
    line(d, arc_pts(cx, sh + 70 * s, 78 * s, 70 * s, 180, 360))
    line(d, [(cx - 78 * s, sh + 70 * s), (cx + 78 * s, sh + 70 * s)])


def screen(d, x0, y0, x1, y1):
    line(d, rrect(x0, y0, x1, y1, 26), closed=True)
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    h = (y1 - y0) * 0.30
    line(d, [(cx - h * 0.7, cy - h), (cx + h, cy), (cx - h * 0.7, cy + h)], closed=True)
    line(d, [((x0 + x1) / 2 - 50, y1), ((x0 + x1) / 2 - 70, y1 + 60), ((x0 + x1) / 2 + 70, y1 + 60), ((x0 + x1) / 2 + 50, y1)])


def arrow(d, pts, head=34):
    line(d, pts)
    (xa, ya), (xb, yb) = pts[-4], pts[-1]
    a = math.atan2(yb - ya, xb - xa)
    for s in (-1, 1):
        line(d, [(xb - head * math.cos(a + s * 0.5), yb - head * math.sin(a + s * 0.5)), (xb, yb)])


def bez(p0, p1, p2, n=40):
    return [((1 - u) ** 2 * p0[0] + 2 * (1 - u) * u * p1[0] + u * u * p2[0],
             (1 - u) ** 2 * p0[1] + 2 * (1 - u) * u * p1[1] + u * u * p2[1]) for u in (i / n for i in range(n + 1))]


def canvas(w, h):
    im = Image.new('L', (w, h), 255)
    return im, ImageDraw.Draw(im)


BG = lambda: [(0.02, 0.03, 'none'), (0.98, 0.03, 'none'), (0.02, 0.97, 'none'), (0.98, 0.97, 'none')]


def o01():
    im, d = canvas(1400, 900)
    sd = BG() + [(0.5, 0.05, 'none'), (0.5, 0.95, 'none'), (0.62, 0.30, 'none'), (0.62, 0.62, 'none'), (0.70, 0.47, 'none')]
    screen(d, 90, 250, 610, 590)
    sd += [(130 / 1400, 290 / 900, 'water'), (560 / 1400, 550 / 900, 'water'), (130 / 1400, 550 / 900, 'water'),
           (560 / 1400, 290 / 900, 'water'), (330 / 1400, 420 / 900, 'cta'), (350 / 1400, 620 / 900, 'stone')]
    for k, ((px, py), (cx, cy)) in enumerate(zip(((1180, 110), (1210, 360), (1180, 610)), ((900, 120), (930, 420), (900, 720)))):
        person(d, px, py, 0.95, sd, 1400, 900, k)
        arrow(d, bez((640, 420), (cx, cy), (px - 110, py + 90)))
    return im, sd


def o02():
    im, d = canvas(900, 520)
    line(d, rrect(60, 110, 840, 410, 150), closed=True)
    # the bell
    cx, cy = 450, 255
    line(d, [(cx - 70, cy + 60)] + arc_pts(cx, cy - 10, 62, 82, 180, 360)[::-1][::-1] + [(cx + 70, cy + 60)])
    line(d, [(cx - 92, cy + 62), (cx + 92, cy + 62)])
    line(d, arc_pts(cx, cy + 76, 22, 20, 0, 180))
    line(d, [(cx, cy - 92), (cx, cy - 112)])
    for s in (-1, 1):                                       # it rings
        line(d, arc_pts(cx, cy - 6, 130, 110, -60 if s > 0 else 200, -20 if s > 0 else 240, 12))
    sd = BG() + [(150 / 900, 260 / 520, 'cta'), (750 / 900, 260 / 520, 'cta'), (450 / 900, 150 / 520, 'cta'),
                 (450 / 900, 380 / 520, 'cta'), (300 / 900, 160 / 520, 'cta'), (600 / 900, 360 / 520, 'cta'),
                 (450 / 900, 260 / 520, 'gold')]
    return im, sd


def o03():
    im, d = canvas(800, 620)
    p = rrect(80, 70, 720, 450, 110)
    line(d, p, closed=True)
    line(d, [(250, 446), (190, 570), (360, 448)])
    d.rectangle((246, 438, 356, 454), fill=255)              # the bubble opens into its tail
    for x in (290, 400, 510):
        line(d, arc_pts(x, 262, 24, 24, 0, 360, 24), closed=True)
    sd = BG() + [(150 / 800, 150 / 620, 'lapis'), (650 / 800, 380 / 620, 'lapis'), (345 / 800, 262 / 620, 'lapis'),
                 (455 / 800, 262 / 620, 'lapis'), (250 / 800, 480 / 620, 'lapis'), (0.6, 0.9, 'none')]
    return im, sd


def o04():
    im, d = canvas(800, 620)
    # a broad curved arrow, its body a ribbon
    top = bez((110, 520), (190, 220), (500, 210))
    bot = bez((230, 540), (270, 330), (500, 330))
    line(d, top)
    line(d, bot)
    line(d, [(110, 520), (230, 540)])
    line(d, [(500, 210), (500, 120), (700, 270), (500, 430), (500, 330)])
    sd = BG() + [(0.70, 0.435, 'leaf')]
    for u in (0.15, 0.45, 0.75, 0.95):
        i = int(u * 40)
        sd.append(((top[i][0] + bot[i][0]) / 1600, (top[i][1] + bot[i][1]) / 1240, 'leaf'))
    sd += [(0.15, 0.25, 'none'), (0.9, 0.5, 'none'), (0.5, 0.85, 'none')]
    return im, sd


def o05():
    im, d = canvas(1500, 900)
    sd = BG() + [(0.5, 0.04, 'none'), (0.03, 0.5, 'none'), (0.97, 0.5, 'none')]
    rows = [(150, 0.70, 11, 120), (330, 0.85, 9, 150), (540, 1.0, 7, 190)]
    k = 0
    for y, s, n, step in rows:
        x0 = 750 - step * (n - 1) / 2
        for i in range(n):
            jit = RNG.uniform(-12, 12)
            person(d, x0 + i * step + jit, y + RNG.uniform(-10, 10), s, sd, 1500, 900, k)
            k += 3
    return im, sd


def main(out):
    """Writes the drawings and outro_seeds.json (marker seeds; act_outro loads them into marker.SEEDS)."""
    import json
    os.makedirs(out, exist_ok=True)
    seeds = {}
    for code, fn in (('O01', o01), ('O02', o02), ('O03', o03), ('O04', o04), ('O05', o05)):
        im, sd = fn()
        im.convert('RGB').save(os.path.join(out, code + '.png'))
        seeds[code] = [[round(a, 4), round(b, 4), c] for a, b, c in sd]
        print('wrote', code)
    json.dump(seeds, open(os.path.join(out, 'outro_seeds.json'), 'w'), indent=0)


if __name__ == '__main__':
    main(sys.argv[1] if len(sys.argv) > 1 else 'assets')
