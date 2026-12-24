#!/usr/bin/env python3
"""Paints the pictures of the storybook islands: granite, turf, leaves, needles and a field of clouds.

All but the leaves repeat without a seam. Usage: story_paint.py folder
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

OUT = Path(sys.argv[1])
rng = np.random.default_rng(8)


def smooth(a, lo, hi):
    t = np.clip((a - lo) / (hi - lo), 0, 1)
    return t * t * (3 - 2 * t)


def fog(side, cells, octaves=4, gain=0.5):
    """Soft noise from 0 to 1 that repeats."""
    out = np.zeros((side, side))
    for o in range(octaves):
        n = cells * 2 ** o
        if n > side // 2:
            break
        out += ndimage.zoom(np.pad(rng.random((n, n)), 2, mode="wrap"), side / n, order=3, mode="grid-wrap", grid_mode=True)[
            2 * side // n:2 * side // n + side, 2 * side // n:2 * side // n + side] * gain ** o
    return (out - out.min()) / (out.max() - out.min())


def cracks(side, n, warp):
    """Distance to the closest border between cells, bent by noise, and a shade per cell."""
    pts = rng.random((n, 2))
    pts = np.concatenate([pts + (x, y) for x in (-1, 0, 1) for y in (-1, 0, 1)])
    y, x = np.mgrid[0:side, 0:side] / side
    x = x + (fog(side, 6, 3) - 0.5) * warp
    y = y + (fog(side, 6, 3) - 0.5) * warp
    from scipy.spatial import cKDTree
    d, who = cKDTree(pts).query(np.stack([x, y], -1), k=2)
    return (d[..., 1] - d[..., 0]) * np.sqrt(n), (who[..., 0] % n) / n


def save(name, *channels):
    a = np.dstack([np.clip(c, 0, 1) for c in channels])
    Image.fromarray((a * 255).astype("uint8")).save(OUT / name, **({"quality": 90} if name.endswith("jpg") else {}))


def granite():
    side = 512
    far, shade = cracks(side, 26, 0.16)
    fine, _ = cracks(side, 90, 0.1)
    broad = fog(side, 3, 4)
    grain = fog(side, 40, 3, 0.7)
    veins = (1 - smooth(far, 0.0, 0.07)) * smooth(fog(side, 5, 2), 0.35, 0.6)
    hair = (1 - smooth(fine, 0.0, 0.05)) * smooth(fog(side, 7, 2), 0.5, 0.75) * 0.5
    tone = 0.32 + 0.3 * broad + 0.14 * shade + 0.16 * (grain - 0.5) + 0.42 * np.maximum(veins, hair)
    # Dark pits beside the veins.
    tone -= 0.16 * smooth(ndimage.gaussian_filter(veins, 3, mode="wrap"), 0.1, 0.4) * (1 - veins)
    save("story_granite.jpg", tone, broad, fog(side, 9, 3))


def turf():
    side = 512
    tone = fog(side, 5, 4) * 0.5 + 0.2
    # Short strokes that lie over each other like combed grass.
    for _ in range(9000):
        x, y = rng.random(2) * side
        a = rng.normal(np.pi / 2, 0.6)
        long, k = rng.uniform(5, 13), rng.normal(0, 0.16)
        for t in np.linspace(0, 1, int(long)):
            i, j = int(y - np.sin(a) * long * t) % side, int(x + np.cos(a) * long * t) % side
            tone[i, j] += k * (0.4 + t)
    tone = ndimage.gaussian_filter(tone, 0.7, mode="wrap")
    lumps = fog(side, 14, 3)
    flowers = np.zeros((side, side))
    where = fog(side, 4, 2)
    for _ in range(150):
        x, y = (rng.random(2) * side).astype(int)
        if where[y, x] > 0.5:
            for dx in range(-2, 3):
                for dy in range(-2, 3):
                    if dx * dx + dy * dy < 4.5:
                        flowers[(y + dy) % side, (x + dx) % side] = 1
    save("story_turf.jpg", tone, lumps, ndimage.gaussian_filter(flowers, 0.6, mode="wrap"))


def leaves():
    side = 512
    y, x = np.mgrid[0:side, 0:side].astype(float)
    tone, alpha = np.zeros((side, side)), np.zeros((side, side))
    spots = []
    for k in range(190):
        r = np.sqrt(rng.random()) * 0.4 * side
        a = rng.random() * 2 * np.pi
        spots.append((r, side / 2 + np.cos(a) * r, side / 2 + np.sin(a) * r, a))
    spots.sort(reverse=True)
    for r, cx, cy, a in spots:
        a += rng.normal(0, 0.5)
        long, wide = rng.uniform(30, 46), rng.uniform(15, 21)
        u = ((x - cx) * np.cos(a) + (y - cy) * np.sin(a)) / long
        v = (-(x - cx) * np.sin(a) + (y - cy) * np.cos(a)) / wide
        shape = np.abs(v) - np.sqrt(np.clip(1 - np.abs(u) ** 1.8, 0, 1)) * (1 - 0.25 * u)
        inside = smooth(-shape * wide, 0, 1.6)
        shade = 0.5 + 0.35 * (1 - r / (0.4 * side)) * 0.6 + rng.normal(0, 0.1) + 0.14 * v - 0.1 * np.exp(-(v * 7) ** 2)
        tone = tone * (1 - inside) + shade * inside
        alpha = np.maximum(alpha, inside)
    tone = np.where(alpha > 0.02, tone, 0.5)
    save("story_leaf.png", tone, tone, tone, alpha)


def needles():
    """One hanging branch: its stem runs from the left to the right."""
    w, h = 512, 256
    y, x = np.mgrid[0:h, 0:w].astype(float)
    tone, alpha = np.full((h, w), 0.35), np.zeros((h, w))
    for k in range(330):
        t = rng.random() ** 0.8
        side = rng.choice([-1, 1])
        cx, cy = 14 + t * (w - 60), h / 2
        a = side * rng.uniform(0.5, 1.05)
        long = (1 - 0.72 * t) * rng.uniform(70, 118) + 10
        u = ((x - cx) * np.cos(a) + (y - cy) * np.sin(a)) / long
        v = (-(x - cx) * np.sin(a) + (y - cy) * np.cos(a)) / (5.5 * (1.2 - 0.6 * t))
        inside = smooth(1 - np.abs(v) - np.clip(u, 0, 1) * 0.7, 0, 0.3) * (u > 0) * (u < 1)
        shade = 0.34 + 0.4 * np.clip(u, 0, 1) + rng.normal(0, 0.08)
        tone = tone * (1 - inside) + shade * inside
        alpha = np.maximum(alpha, inside)
    save("story_fir.png", tone, tone, tone, alpha)


def clouds():
    """Red is the light on the clouds, green a shade per bank, blue where there are any."""
    side = 1024
    high, bank, cover = np.full((side, side), -1.0), np.zeros((side, side)), np.zeros((side, side))
    swell, level = np.zeros((side, side)), [0.0]
    banks = sorted([(rng.random(), rng.random(), rng.uniform(0.09, 0.17)) for _ in range(15)], key=lambda b: b[1])
    y, x = np.mgrid[0:side, 0:side]

    def puff(cx, cy, r, base, hue):
        n = int(np.ceil(r * side)) + 1
        ix, iy = int(cx * side), int(cy * side)
        rows, cols = np.arange(iy - n, iy + n + 1), np.arange(ix - n, ix + n + 1)
        d = ((cols[None, :] - cx * side) ** 2 + (rows[:, None] - cy * side) ** 2) / (r * side) ** 2
        z = np.where(d < 1, base + r * np.sqrt(np.clip(1 - d, 0, 1)) * 0.9, -9)
        at = np.ix_(rows % side, cols % side)
        over = z > high[at]
        high[at] = np.where(over, z, high[at])
        swell[at] = np.where(over, z - level[0], swell[at])
        bank[at] = np.where(over, hue, bank[at])
        cover[at] = np.maximum(cover[at], smooth(1 - np.sqrt(d), 0, 2.2 / (r * side)))

    for k, (bx, by, size) in enumerate(banks):
        hue, base = rng.random(), k * 0.32
        level[0] = base
        lean = rng.normal(0, 0.35)
        for _ in range(11):
            t = rng.normal(0, 0.75)
            px, py = bx + t * size, by + lean * t * size + abs(rng.normal(0, 0.3)) * size
            pr = size * rng.uniform(0.34, 0.6) * np.exp(-0.5 * t * t * 0.5)
            puff(px, py, pr, base, hue)
            for a in rng.uniform(0, 2 * np.pi, 9):
                r2 = pr * rng.uniform(0.28, 0.5)
                qx, qy = px + np.cos(a) * pr * 0.86, py + np.sin(a) * pr * 0.86
                puff(qx, qy, r2, base + pr * 0.25, hue)
                for b in a + rng.normal(0, 0.9, 4):
                    puff(qx + np.cos(b) * r2 * 0.88, qy + np.sin(b) * r2 * 0.88, r2 * rng.uniform(0.25, 0.5), base + pr * 0.3, hue)
    # Each bank is lit by itself, so its crest stays bright where it stands before the next.
    h = swell * side
    light = 0.5 * (fog(side, 5, 5, 0.6) - 0.5)
    for blur, much in ((2, 0.1), (8, 0.3), (24, 0.5)):
        g = ndimage.gaussian_filter(h, blur, mode="wrap")
        gy, gx = np.gradient(g)
        light += much * (-gy * -0.8 + gx * 0.45) / np.sqrt(1 + gx ** 2 + gy ** 2)
    top = ndimage.gaussian_filter(np.where(high < 0, 0, high) * side, 6, mode="wrap")
    light += 0.22 * smooth(np.where(high < 0, 0, high) * side - top, 6, 70)
    lo, hi = np.percentile(light[cover > 0.5], (2, 98))
    light = ndimage.gaussian_filter(0.1 + 0.8 * (light - lo) / (hi - lo), 1.3, mode="wrap")
    save("story_clouds.jpg", ndimage.gaussian_filter(light, 0.8, mode="wrap"), ndimage.gaussian_filter(bank, 1.0, mode="wrap"), cover)


for make in (granite, turf, leaves, needles, clouds):
    make()
