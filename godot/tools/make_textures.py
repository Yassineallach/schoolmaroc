#!/usr/bin/env python3
"""Bakes the vinyl surfaces of Wobble Rush: for every pattern a grey picture (light and dark, tinted in the game)
and a normal map (the relief). All patterns are drawn here from scratch and repeat without a seam.

  python3 godot/tools/make_textures.py            all of them
  python3 godot/tools/make_textures.py grip belt  only some

One picture covers 4 x 4 m of floor. Needs numpy and Pillow."""
import sys
from pathlib import Path
import numpy as np
from PIL import Image

N = 512
OUT = Path(__file__).resolve().parent.parent / "assets" / "textures"
Y, X = np.mgrid[0:N, 0:N].astype(float) + 0.5
rng = np.random.default_rng(7)


def wrap(d, n=N):
    return (d + n / 2) % n - n / 2


def blur(a, s):
    f = np.fft.fftfreq(N)
    g = np.exp(-2 * (np.pi * s) ** 2 * (f[:, None] ** 2 + f[None, :] ** 2))
    return np.real(np.fft.ifft2(np.fft.fft2(a) * g))


def cloud(s):
    """Soft seamless blotches between -1 and 1."""
    a = blur(rng.standard_normal((N, N)), s)
    return a / np.abs(a).max()


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def grain(cx, cy, length, width, angle):
    """Distance to a short rounded bar."""
    dx, dy = wrap(X - cx), wrap(Y - cy)
    c, s = np.cos(angle), np.sin(angle)
    u, v = dx * c + dy * s, -dx * s + dy * c
    return np.hypot(np.maximum(np.abs(u) - length / 2, 0), v) - width / 2


def dome(d, soft, height):
    return height * (1 - smooth(-soft, 1.5, d))


def seams(every, depth=5.0, wrinkles=True):
    """Welded seams with the little creases that air pressure pulls into vinyl next to them."""
    h = np.zeros((N, N))
    for a, b in ((X, Y), (Y, X)):
        d = np.abs(wrap(a, every))
        h -= depth * np.exp(-(d / 3.2) ** 2)
        if wrinkles:
            k = np.zeros(N)
            for f in range(9, 34):
                k += rng.normal() * np.sin(2 * np.pi * f * (np.arange(N) / N) + rng.uniform(0, 7)) / 5
            along = np.interp(b, np.arange(N) + 0.5, np.maximum(k, 0), period=N)
            h += along * 1.5 * np.exp(-(d / 15.0)) * (d > 3)
    return h


def skin(amount=1.0):
    """The vinyl itself: a fine cloth print and a few soft dents."""
    weave = 0.10 * (np.sin(X * np.pi / 2) * np.sin(Y * np.pi / 2))
    return amount * (weave + 1.6 * cloud(26) + 0.5 * cloud(9))


def shade(h, tone, ao=0.05):
    """Light and dark painted along with the relief, so it still reads on low graphics."""
    hollow = blur(h, 7) - h
    g = tone + 0.018 * cloud(40) + 0.01 * cloud(12) - ao * np.clip(hollow, -1.2, 3.0)
    return g


def save(name, h, g, strength=1.0):
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) / 2 * strength
    dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) / 2 * strength
    z = 1 / np.sqrt(1 + dx * dx + dy * dy)
    n = np.dstack([-dx * z, dy * z, z]) * 0.5 + 0.5
    Image.fromarray((np.clip(n, 0, 1) * 255 + 0.5).astype(np.uint8)).save(OUT / f"{name}_n.png", optimize=True)
    Image.fromarray((np.clip(g, 0, 1) * 255 + 0.5).astype(np.uint8), "L").convert("RGB").save(OUT / f"{name}_a.png", optimize=True)
    print(name, "relief %.1f..%.1f" % (h.min(), h.max()), "tone %.2f..%.2f" % (g.min(), g.max()))


def grip():
    """Course floors: little lagoon waves, raised, in staggered rows that swap direction."""
    h = seams(N) + skin(0.7)
    top = np.zeros((N, N))
    rows, cols = 4, 3
    sy, sx = N / rows, N / cols
    for r in range(rows):
        for c in range(cols):
            x = wrap(X - (c + 0.5 + 0.5 * (r % 2)) * sx)
            y = wrap(Y - (r + 0.5) * sy)
            flip = -1 if r % 2 else 1
            crest = 11 * flip * np.sin(2 * np.pi * x / 84)
            slope = 11 * 2 * np.pi / 84 * np.cos(2 * np.pi * x / 84)
            along = np.maximum(np.abs(x) - 42, 0)
            d = np.hypot((y - crest) / np.sqrt(1 + slope * slope), along) - 8
            h += dome(d, 5, 5.0)
            top = np.maximum(top, 1 - smooth(-3, 1, d))
    save("grip", h, shade(h, 0.955, 0.035) + 0.04 * top, 0.55)


def studs():
    """Islands and resting places: round studs in staggered rows."""
    h = seams(N) + skin(0.7)
    top = np.zeros((N, N))
    step = N / 6
    for r in range(6):
        for c in range(6):
            d = np.hypot(wrap(X - (c + 0.5 + 0.5 * (r % 2)) * step), wrap(Y - (r + 0.5) * step)) - 14
            h += dome(d, 9, 5.0)
            top = np.maximum(top, 1 - smooth(-4, 1, d))
    save("studs", h, shade(h, 0.955, 0.035) + 0.04 * top, 0.55)


def quilt():
    """Soft pads: diamonds sewn into thick foam, with a button where the seams cross."""
    p = N / 4
    a, b = np.abs(np.sin(np.pi * (X + Y) / p)), np.abs(np.sin(np.pi * (X - Y) / p))
    pillow = np.minimum(a, b)
    h = 13 * pillow ** 0.55 + skin(0.6)
    for r in range(8):
        for c in range(8):
            if (r + c) % 2 == 0:
                d = np.hypot(wrap(X - c * p / 2), wrap(Y - r * p / 2)) - 8
                h += dome(d, 7, 6.0)
    save("quilt", h, shade(h, 0.965, 0.028), 0.55)


def waves():
    """Sand and snow: long soft ribs."""
    y = Y + 9 * np.sin(2 * np.pi * X / N) + 5 * np.sin(4 * np.pi * X / N + 1.3)
    rib = 0.5 + 0.5 * np.sin(2 * np.pi * y / (N / 8))
    h = 7 * rib ** 1.6 + skin(0.9)
    save("waves", h, shade(h, 0.96, 0.03), 0.45)


def rolls():
    """Sides of platforms, walls and posts: blown-up tubes lying on top of each other."""
    p = N / 8
    f = (Y % p) / p * 2 - 1
    tube = np.sqrt(np.clip(1 - f * f, 0, 1))
    k = np.zeros(N)
    for q in range(14, 60):
        k += rng.normal() * np.sin(2 * np.pi * q * np.arange(N) / N + rng.uniform(0, 7)) / 7
    crease = np.interp(X, np.arange(N) + 0.5, k, period=N) * np.abs(f) ** 5
    h = 17 * tube + 1.7 * crease + skin(0.5)
    save("rolls", h, 0.88 + 0.11 * tube + 0.012 * cloud(20) - 0.02 * np.clip(-crease, 0, 2), 0.42)


def vinyl():
    """Everything round: smooth skin with a weld here and there."""
    h = skin(1.0)
    save("vinyl", h, 0.975 + 0.02 * cloud(40) + 0.008 * cloud(10), 0.6)


def belt():
    """Conveyors: ribbed rubber with wide chevrons that point up the picture."""
    p = N / 16
    rib = np.abs(np.sin(np.pi * Y / p)) ** 0.5
    d = np.full((N, N), 1e9)
    for r in range(2):
        for s in (-1, 1):
            cx, cy = N / 2 + s * 74, r * N / 2 + N / 4
            d = np.minimum(d, grain(cx, cy, 170, 58, s * 0.62))
    mark = 1 - smooth(-2, 2, d)
    h = 4 * rib + 3 * mark
    save("belt", h, 0.78 + 0.05 * rib + 0.2 * mark, 0.5)


def sea():
    """The lagoon: a few long wave strokes that swell in the middle, and wide soft patches of light (blue channel)."""
    m = np.zeros((N, N))
    spots = [(60, 70, 74), (250, 40, 56), (420, 120, 84), (140, 210, 90), (330, 250, 66), (480, 330, 58), (70, 380, 64), (260, 420, 88), (400, 470, 60)]
    for i, (cx, cy, length) in enumerate(spots):
        x, y = wrap(X - cx), wrap(Y - cy)
        t = np.clip(x / (length / 2), -1, 1)
        crest = length * 0.11 * np.sin(t * np.pi + i)
        thick = 4.4 * (1 - t * t) ** 0.7
        d = np.hypot(y - crest, np.maximum(np.abs(x) - length / 2, 0)) - thick
        m = np.maximum(m, 1 - smooth(-1.2, 1.2, d))
    light = 0.5 + 0.5 * cloud(34)
    g = (np.clip(np.dstack([m, m, light]), 0, 1) * 255 + 0.5).astype(np.uint8)
    Image.fromarray(g).save(OUT / "sea.png", optimize=True)
    print("sea")


JOBS = {f.__name__: f for f in (grip, studs, quilt, waves, rolls, vinyl, belt, sea)}
if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for name in sys.argv[1:] or JOBS:
        JOBS[name]()
