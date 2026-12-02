"""Distressed red screen-print paper, drawn in code.

python tools/red_board.py OUT.png [W H SEED]
"""
import sys
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter, zoom


def noise(h, w, scale, rng, sx=1.0, sy=1.0):
    """Smooth value noise, unit variance; sx > sy stretches it horizontally."""
    gh, gw = max(2, int(h / scale / sy)), max(2, int(w / scale / sx))
    g = rng.standard_normal((gh, gw))
    n = zoom(g, (h / gh, w / gw), order=3)[:h, :w]
    return (n - n.mean()) / (n.std() + 1e-6)


def strokes(h, w, rng, n, length, horiz=0.75, spread=0.25, width=1, wobble=0.0, segs=1):
    """n short brush strokes, mostly horizontal, drawn as grey levels 0..1."""
    im = Image.new('L', (w, h), 0)
    d = ImageDraw.Draw(im)
    for _ in range(n):
        x, y = rng.uniform(-20, w + 20), rng.uniform(-20, h + 20)
        a = rng.normal(0, spread) + (0 if rng.random() < horiz else np.pi / 2)
        L = rng.uniform(*length)
        v = int(rng.uniform(90, 255))
        pts = [(x, y)]
        step = L / segs
        for _ in range(segs):
            a += rng.normal(0, wobble)
            x, y = x + step * np.cos(a), y + step * np.sin(a)
            pts.append((x, y))
        d.line(pts, fill=v, width=width)
    return np.asarray(im, np.float32) / 255


def red_board(w=1920, h=1080, seed=7, rim_on=True):
    rng = np.random.default_rng(seed)
    k = (w * h) / (1672 * 941)          # stroke counts scale with area

    # uneven ink load: flat-ish patches with soft but defined edges
    m = 0.45 * noise(h, w, 200, rng) + 0.55 * noise(h, w, 60, rng)
    patches = np.tanh(2.2 * m)          # flat plateaus, not cloudy smudges

    # dry brush: dense short pale strokes and darker drag marks
    load = np.clip(0.68 + 0.18 * noise(h, w, 140, rng), 0.3, 1)
    lite = strokes(h, w, rng, int(60000 * k), (4, 18), spread=0.12)
    lite += 0.8 * strokes(h, w, rng, int(120000 * k), (1.5, 5), horiz=0.5, spread=0.8)
    lite = gaussian_filter(lite, 0.55) * load
    dark = strokes(h, w, rng, int(30000 * k), (5, 30), spread=0.1)
    dark = gaussian_filter(dark, 0.8) * (1.15 - load)

    # long pale scratches and crackle
    scr = 0.7 * strokes(h, w, rng, int(250 * k), (60, 220), horiz=0.4, spread=0.5,
                  wobble=0.3, segs=14)
    scr += 0.6 * strokes(h, w, rng, int(1200 * k), (8, 35), horiz=0.5, spread=1.0,
                         wobble=0.5, segs=4)
    scr = gaussian_filter(np.clip(scr, 0, 1), 0.45)
    scr *= np.clip(0.35 + 0.65 * noise(h, w, 150, rng), 0, 1)

    grain = gaussian_filter(rng.standard_normal((h, w)), 0.5)

    # margins: darker band with streaky pale dry-brush along the edge
    yy, xx = np.mgrid[0:h, 0:w]
    dist = np.minimum.reduce([xx, w - xx, yy, h - yy]).astype(np.float32)
    dist = dist + 22 * noise(h, w, 10, rng) + 14 * noise(h, w, 40, rng)   # ragged inner edge
    rim = np.clip(np.exp(-np.clip(dist, 0, None) / 45), 0, 1)
    # scrubbed streaks running along each side
    dx = np.minimum(xx, w - xx).astype(np.float32)
    dy = np.minimum(yy, h - yy).astype(np.float32)
    side = (strokes(h, w, rng, int(14000 * k), (3, 14), horiz=0.0, spread=0.3)
            * np.exp(-dx / 90)
            + strokes(h, w, rng, int(14000 * k), (3, 14), horiz=1.0, spread=0.3)
            * np.exp(-dy / 90))
    side = gaussian_filter(side, 0.6)

    if not rim_on:                  # a tile for the moving board: no frame edge
        rim = rim * 0
        side = side * 0
    r = (134 + 11 * patches + 56 * lite - 20 * dark + 50 * scr + 9 * grain
         - 32 * rim + 40 * side)
    g = 1.0 + 9 * lite ** 2 + 20 * scr
    b = 0.6 + 6 * lite ** 2 + 13 * scr
    img = np.stack([r, g, b], -1)
    return Image.fromarray(np.clip(img, 0, 255).astype(np.uint8))


def seamless(img):
    """Make a texture tile repeat with no seam: along each axis in turn, blend it with itself
    shifted by half, each copy fading out where its own edges fall."""
    a = np.asarray(img, np.float32)
    m = a.mean((0, 1))
    for ax in (0, 1):
        n = a.shape[ax]
        k = np.sin(np.pi * (np.arange(n) + 0.5) / n) ** 2
        k = k[:, None, None] if ax == 0 else k[None, :, None]
        b = np.roll(a, n // 2, ax)
        a = m + ((a - m) * k + (b - m) * (1 - k)) / np.sqrt(k ** 2 + (1 - k) ** 2)
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))


if __name__ == '__main__':
    out = sys.argv[1]
    w, h, seed = (int(x) for x in (sys.argv[2:5] or [1920, 1080, 7]))
    tile = '--tile' in sys.argv
    im = red_board(w, h, seed, rim_on=not tile)
    (seamless(im) if tile else im).save(out)
