#!/usr/bin/env python3
"""Paints the pictures of the storybook islands: granite, turf, leaves, needles and heaps of cloud.

All but the leaves repeat without a seam. Usage: story_paint.py folder [names...]
"""
import random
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
    a = a[..., 0] if len(channels) == 1 else a
    Image.fromarray((a * 255).astype("uint8")).save(OUT / name, **({"quality": 90} if name.endswith("jpg") else {}))


def plates(side):
    """Large plates of rock with long cracks between them, and the strokes of a broad brush. The same each time."""
    global rng
    rng = np.random.default_rng(8)
    far, shade = cracks(side, 9, 0.12)
    open_ = smooth(fog(side, 4, 3), 0.42, 0.62)
    strokes = ndimage.gaussian_filter(rng.random((side, side)), (9, 1.6), mode="wrap") + ndimage.gaussian_filter(rng.random((side, side)), (3, 14), mode="wrap") * 1.6
    strokes = (strokes - strokes.min()) / np.ptp(strokes)
    return far, shade, open_, strokes


def granite():
    side = 512
    far, shade, open_, strokes = plates(side)
    fine, _ = cracks(side, 26, 0.1)
    broad = fog(side, 3, 4)
    lines = (1 - smooth(far, 0.0, 0.035)) * open_
    hair = (1 - smooth(fine, 0.0, 0.03)) * smooth(fog(side, 5, 3), 0.52, 0.7)
    halo = ndimage.gaussian_filter(np.maximum(lines, hair), 4, mode="wrap")
    tone = 0.5 + 0.3 * (broad - 0.5) + 0.1 * (shade - 0.5) + 0.34 * (strokes - 0.5) + 0.24 * np.maximum(lines, 0.6 * hair) + 0.25 * halo
    save("story_granite.jpg", tone, broad, fog(side, 6, 3))


def heights():
    """How far the plates of a rock stand out between its cracks."""
    side = 512
    far, shade, open_, strokes = plates(side)
    broad = fog(side, 4, 3)
    high = 0.42 * smooth(far, 0.0, 0.07) * open_ + 0.42 * (1 - open_) + 0.16 * shade * smooth(far, 0.0, 0.2) + 0.2 * broad + 0.1 * (strokes - 0.5)
    high = ndimage.gaussian_filter(high, 1.6, mode="wrap")
    save("story_heights.png", (high - high.min()) / (high.max() - high.min()))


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


def carpet():
    """Small leaves that lie over each other, seen from above: light, height, and little flowers."""
    side = 512
    tone, high = np.full((side, side), 0.12), np.zeros((side, side))
    order = np.sort(rng.random(2600))
    for lift in order:
        x, y, a = rng.random() * side, rng.random() * side, rng.random() * 2 * np.pi
        long, wide, k = rng.uniform(10, 17), rng.uniform(4, 6.5), rng.normal(0, 0.09)
        r = int(long) + 1
        j, i = np.meshgrid(np.arange(-r, r + 1), np.arange(-r, r + 1))
        u, v = (j * np.cos(a) + i * np.sin(a)) / long, (-j * np.sin(a) + i * np.cos(a)) / wide
        inside = np.abs(v) < np.maximum(0, 1 - np.abs(u) ** 1.6)
        ys, xs = (int(y) + i[inside]) % side, (int(x) + j[inside]) % side
        vein = 0.12 * (np.abs(v[inside]) < 0.16)
        tone[ys, xs] = 0.2 + 0.62 * lift + k + 0.12 * u[inside] + vein - 0.1 * (v[inside] > 0.1)
        high[ys, xs] = lift
    shade = ndimage.gaussian_filter(high, 5, mode="wrap") - high
    tone = np.clip(tone - np.clip(shade, 0, 1) * 0.5, 0, 1)
    flowers = np.zeros((side, side))
    where = fog(side, 3, 2)
    for _ in range(240):
        x, y, a = rng.random() * side, rng.random() * side, rng.random() * 2
        if where[int(y), int(x)] > 0.5:
            r = rng.uniform(8, 11.5)
            j, i = np.meshgrid(np.arange(-12, 13), np.arange(-12, 13))
            d = np.hypot(i, j)
            inside = d < r * (0.72 + 0.28 * np.cos(5 * (np.arctan2(i, j) + a)))
            flowers[(int(y) + i[inside]) % side, (int(x) + j[inside]) % side] = 1 - 0.4 * (d[inside] < 2)
    save("story_carpet.jpg", ndimage.gaussian_filter(tone, 0.6, mode="wrap"), ndimage.gaussian_filter(high, 1.2, mode="wrap"), ndimage.gaussian_filter(flowers, 0.7, mode="wrap"))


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



def foliage():
    """A tuft of a tree's crown: small leaves over each other, dark ones below and light ones on top, with an uneven rim."""
    side = 512
    y, x = np.mgrid[0:side, 0:side].astype(float)
    d = np.hypot(x - side / 2, y - side / 2) / side
    lumps = fog(side, 5, 2)
    alpha = smooth(0.33 + 0.08 * (lumps - 0.5) - d, 0, 0.004)
    tone = np.full((side, side), 0.2)
    n = 430
    for k in range(n):
        r, a = np.sqrt(rng.random()) * 0.42 * side, rng.random() * 2 * np.pi
        cx, cy = side / 2 + np.cos(a) * r, side / 2 + np.sin(a) * r
        # Leaves point every way inside and outwards at the rim.
        a += rng.normal(0, 0.5 + 2.2 * (1 - r / (0.42 * side)))
        long, wide = rng.uniform(21, 31), rng.uniform(10, 14)
        u = ((x - cx) * np.cos(a) + (y - cy) * np.sin(a)) / long
        v = (-(x - cx) * np.sin(a) + (y - cy) * np.cos(a)) / wide
        shape = np.abs(v) - np.sqrt(np.clip(1 - np.abs(u) ** 1.7, 0, 1)) * (1 - 0.3 * u)
        inside = smooth(-shape * wide, 0, 1.8)
        shade = 0.27 + 0.4 * (k / n) ** 1.3 + 0.36 * (lumps[int(cy) % side, int(cx) % side] - 0.5) + rng.normal(0, 0.09) + 0.1 * u + 0.05 * np.sign(v) - 0.08 * np.exp(-(v * 6) ** 2)
        tone = tone * (1 - inside) + shade * inside
        alpha = np.maximum(alpha, inside)
    tone = np.clip(np.where(alpha > 0.02, tone, 0.4), 0.06, 1)
    save("story_tuft.png", tone, tone, tone, alpha)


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


def billow(side, n, octaves, gain=0.5):
    """Round lumps with folds between them, and smaller lumps upon those, from 0 to 1. It repeats."""
    from scipy.spatial import cKDTree
    y, x = np.mgrid[0:side, 0:side] / side
    out = np.zeros((side, side))
    for o in range(octaves):
        pts = rng.random((n * 4 ** o, 2))
        pts = np.concatenate([pts + (i, j) for i in (-1, 0, 1) for j in (-1, 0, 1)])
        d = cKDTree(pts).query(np.stack([x, y], -1), workers=-1)[0] * np.sqrt(n * 4 ** o)
        out += np.sqrt(np.clip(1 - (d / 1.05) ** 2, 0, 1)) * gain ** o
    return (out - out.min()) / (out.max() - out.min())


def heaps():
    """The shape of the sea of cloud. Red is how high it stands, green and blue the slope of the lumps upon it, alpha their height."""
    side = 1024
    y, x = np.mgrid[0:side, 0:side]
    bend = [(fog(side, 6, 3) - 0.5) * 26 for _ in "yx"]
    at = [(y + bend[0]) % side, (x + bend[1]) % side]
    mass = ndimage.map_coordinates(fog(side, 5, 2), at, order=1, mode="grid-wrap")
    lumps = ndimage.map_coordinates(billow(side, 40, 2, 0.4), at, order=1, mode="grid-wrap")
    lo, hi = np.percentile(mass, (4, 97))
    mass = smooth(mass, lo, hi)
    high = ndimage.gaussian_filter(mass * 0.42 + lumps * (0.08 + 0.75 * mass), 4, mode="wrap")
    fine = ndimage.gaussian_filter(ndimage.map_coordinates(billow(side, 70, 3, 0.42), at, order=1, mode="grid-wrap"), 2.0, mode="wrap")
    gy, gx = np.gradient(fine * 75)
    save("heaps.png", (high - high.min()) / np.ptp(high), gx * 0.25 + 0.5, gy * 0.25 + 0.5, fine)


def flags():
    """Paving slabs in uneven rows, a few of them lost. Red is the distance to a joint, green the shade of the slab."""
    side, rows = 512, 5
    pick = random.Random(12)
    y, x = (np.mgrid[0:side, 0:side] + 0.5) / side
    x = (x + (fog(side, 5, 3) - 0.5) * 0.02) % 1
    y = (y + (fog(side, 5, 3) - 0.5) * 0.02) % 1
    joint, shade = np.zeros((side, side)), np.zeros((side, side))
    cuts = np.cumsum([pick.uniform(0.75, 1.3) for _ in range(rows)])
    cuts = np.concatenate([[0], cuts / cuts[-1]])
    for a, b in zip(cuts, cuts[1:]):
        n = pick.choice((3, 4, 4))
        ends = np.cumsum([pick.uniform(0.7, 1.5) for _ in range(n)])
        ends = np.concatenate([[0], ends / ends[-1]])
        shift = pick.random()
        for c, d in zip(ends, ends[1:]):
            u = (x - shift) % 1
            away = np.minimum(np.minimum(u - c, d - u), np.minimum(y - a, b - y)) * rows
            here = away > 0
            lost = pick.random() < 0.04
            joint[here] = 0 if lost else np.clip(away[here] * 5.0, 0, 1)
            shade[here] = pick.random()
    shade = np.clip(shade * 0.75 + (fog(side, 24, 4) - 0.5) * 0.7 + 0.12, 0, 1)
    save("story_flags.png", joint, shade, np.zeros_like(joint))


MAKE = {f.__name__: f for f in (flags, granite, heights, turf, carpet, leaves, foliage, needles, heaps)}
for name in sys.argv[2:] or MAKE:
    MAKE[name]()
