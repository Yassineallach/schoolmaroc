#!/usr/bin/env python3
"""Paints the pictures of the storybook islands: granite, turf, leaves, needles and a field of clouds.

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


def heights():
    """How far the plates of a rock stand out between its cracks. Its cracks are those of granite, so both start alike."""
    global rng
    rng = np.random.default_rng(8)
    side = 512
    far, shade = cracks(side, 26, 0.16)
    fine, chip = cracks(side, 90, 0.1)
    broad = fog(side, 3, 4)
    grain = fog(side, 40, 3, 0.7)
    lean = ndimage.gaussian_filter(shade, 9, mode="wrap")
    high = smooth(far, 0.0, 0.2) * (0.5 + 0.3 * shade + 0.12 * lean) + 0.1 * smooth(fine, 0.0, 0.1) * (0.4 + 0.6 * chip) + 0.1 * (grain - 0.5) + 0.08 * broad
    high = ndimage.gaussian_filter(high, 0.8, mode="wrap")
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


def clouds():
    """Heaps of cloud in two layers. Red is the light on them, green the layer, blue the cover, alpha the bright rims."""
    side = 1024
    y, x = np.mgrid[0:side, 0:side]
    light, layer = np.full((side, side), 0.5), np.zeros((side, side))
    cover, rims = np.zeros((side, side)), np.zeros((side, side))
    for k, (cells, least, heap) in enumerate(((2, 0.54, 26), (3, 0.63, 40))):
        wx, wy = (fog(side, 5, 4) - 0.5) * 46, (fog(side, 5, 4) - 0.5) * 46
        at = [(y + wy) % side, (x + wx) % side]
        mass = ndimage.map_coordinates(fog(side, cells, 2), at, order=1, mode="grid-wrap")
        lumps = ndimage.map_coordinates(billow(side, heap, 5), at, order=1, mode="grid-wrap")
        high = mass + 0.34 * (lumps - 0.55)
        here = smooth(high, least, least + 0.012)
        body = np.clip(high - least, 0, None)
        # Lit from the upper left, in broad masses first and in small lumps last.
        h = (np.sqrt(body) * 0.5 + 0.42 * lumps) * 170
        lit = np.zeros((side, side))
        for blur, much in ((2, 0.2), (7, 0.34), (22, 0.46)):
            gy, gx = np.gradient(ndimage.gaussian_filter(h, blur, mode="wrap"))
            lit += much * (gy * 0.75 + gx * 0.5) / np.sqrt(1.0 + gx ** 2 + gy ** 2)
        lo, hi = np.percentile(lit[here > 0.5], (3, 97))
        lit = np.clip((lit - lo) / (hi - lo), 0, 1) * 0.8 + 0.2 * lumps
        gy, gx = np.gradient(ndimage.gaussian_filter(high, 2, mode="wrap"))
        towards = np.clip((gy * 0.75 + gx * 0.5) / (np.hypot(gx, gy) + 1e-6), 0, 1)
        rim = (1 - smooth(body, 0.004, 0.022)) * here * smooth(towards, 0.1, 0.8)
        light = light * (1 - here) + lit * here
        layer = layer * (1 - here) + (0.3 + 0.6 * k) * here
        rims = rims * (1 - here) + rim * here
        cover = np.maximum(cover, here)
    # A few thin shreds in the open.
    shreds = smooth(billow(side, 60, 3) * fog(side, 4, 2), 0.66, 0.8) * (1 - cover)
    cover = np.maximum(cover, shreds * 0.7)
    soft = [ndimage.gaussian_filter(a, 0.7, mode="wrap") for a in (light, layer, cover, rims)]
    save("story_clouds.png", *soft)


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


MAKE = {f.__name__: f for f in (flags, granite, heights, turf, leaves, needles, clouds)}
for name in sys.argv[2:] or MAKE:
    MAKE[name]()
