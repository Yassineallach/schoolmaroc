"""A map of the board seen from above: each drawing as a box at its place, the camera's path as a
numbered line (one dot per key), one colour per act. Shows at a glance whether the camera's
direction varies (straight down, straight up, back to the left, close-ups) or only drifts one way.

    python tools/campath.py out/previews/campath.png
"""
import sys
from PIL import Image, ImageDraw, ImageFont
import board as BD
import act1, act2, act3, act4, act5

ACTS = [act1, act2, act3, act4, act5]
COL = [(40, 90, 160), (150, 80, 30), (30, 130, 70), (140, 40, 120), (170, 120, 0)]
xs = [p[0] for p in BD.LAYOUT.values() if p[0] > -500]
x0, x1, y0, y1 = -1200, max(xs) + 1400, -1100, 2600
S = 3000 / (x1 - x0)
img = Image.new('RGB', (3000, int((y1 - y0) * S) + 80), 'white')
d = ImageDraw.Draw(img)
P = lambda x, y: ((x - x0) * S, (y - y0) * S + 60)
F = ImageFont.load_default()
for k, a in enumerate(ACTS):
    for e in a.ENTRIES:
        x, y = BD.LAYOUT[e.code]; w, h = 650 * (e.scale or 1), 450 * (e.scale or 1)
        d.rectangle([P(x - w, y - h), P(x + w, y + h)], outline=COL[k], width=2)
        d.text(P(x - w + 30, y - h + 30), e.code, fill=COL[k], font=F)
    pts = [P(kk[1], kk[2]) for kk in a.KEYS]
    d.line(pts, fill=COL[k], width=3)
    for i, p in enumerate(pts):
        d.ellipse([p[0] - 4, p[1] - 4, p[0] + 4, p[1] + 4], fill=COL[k])
    d.text((20 + k * 200, 10), f'act {k + 1}', fill=COL[k], font=F)
img.save(sys.argv[1])
