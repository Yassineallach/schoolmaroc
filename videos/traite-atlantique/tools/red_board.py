"""Distressed red screen-print paper, drawn in code.

python tools/red_board.py OUT.png [W H SEED]
"""
import sys
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, zoom


def noise(h, w, scale, rng, sx=1.0, sy=1.0):
    """Smooth value noise; sx > sy stretches it horizontally."""
    gh, gw = max(2, int(h / scale / sy)), max(2, int(w / scale / sx))
    g = rng.standard_normal((gh, gw))
    n = zoom(g, (h / gh, w / gw), order=3)[:h, :w]
    return (n - n.mean()) / (n.std() + 1e-6)


def scratches(h, w, rng, count, length, angle_sd, thick=1):
    m = np.zeros((h, w), np.float32)
    for _ in range(count):
        x, y = rng.uniform(0, w), rng.uniform(0, h)
        a = rng.normal(0, angle_sd) + (np.pi / 2 if rng.random() < 0.35 else 0)
        L = rng.uniform(0.3, 1.0) * length
        for t in np.linspace(0, L, int(L)):
            a += rng.normal(0, 0.04)            # wobble
            xi, yi = int(x + t * np.cos(a)), int(y + t * np.sin(a))
            if 0 <= xi < w and 0 <= yi < h:
                m[yi:yi + thick, xi:xi + thick] = max(m[yi, xi], rng.uniform(0.4, 1))
    return m


def ridges(h, w, scale, rng, sx=1.0, sy=1.0, sharp=10.0):
    """Thin bright filaments where smooth noise crosses zero."""
    return np.exp(-sharp * np.abs(noise(h, w, scale, rng, sx, sy)))


def red_board(w=1920, h=1080, seed=7):
    rng = np.random.default_rng(seed)
    # soft patches at two scales: the uneven ink load
    mott = 0.35 * noise(h, w, 260, rng) + 0.65 * noise(h, w, 45, rng)

    # dry-brush texture: short dashes, mostly horizontal, bright peaks and dark troughs
    t = (0.75 * noise(h, w, 1.5, rng, sx=6.0, sy=0.6)
         + 0.45 * noise(h, w, 1.5, rng, sx=0.6, sy=4.0)
         + 0.35 * rng.standard_normal((h, w)))
    load = np.clip(0.6 + 0.4 * noise(h, w, 110, rng), 0.15, 1.2)  # texture stronger where ink is thin
    fib = np.clip(t, 0, None) ** 1.4 * load
    pits = np.clip(-t - 0.8, 0, None) * (1.2 - load)
    grain = 0
    # pale crackle and long scratches
    s = scratches(h, w, rng, 1600, 70, 0.5)
    s += 0.8 * scratches(h, w, rng, 1400, 30, 1.4)
    s = gaussian_filter(np.clip(s, 0, 1), 0.5)
    s *= np.clip(0.45 + 0.55 * noise(h, w, 140, rng), 0, 1)

    # darker, scrubbed margins
    yy, xx = np.mgrid[0:h, 0:w]
    d = np.minimum.reduce([xx, w - xx, yy, h - yy]).astype(np.float32)
    edge = np.exp(-d / 70) * np.clip(0.7 + 0.5 * noise(h, w, 25, rng), 0, 1.4)

    r = (138 + 9 * mott + 26 * fib + 22 * s
         - 22 * pits - 26 * edge + 18 * edge * fib)
    g = 1.0 + 3 * fib ** 2 + 14 * s
    b = 0.6 + 2 * fib ** 2 + 9 * s
    img = np.stack([r, g, b], -1)
    return Image.fromarray(np.clip(img, 0, 255).astype(np.uint8))


if __name__ == '__main__':
    out = sys.argv[1]
    w, h, seed = (int(x) for x in (sys.argv[2:5] or [1920, 1080, 7]))
    red_board(w, h, seed).save(out)
