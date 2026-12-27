#!/usr/bin/env python3
"""Paints the sky that surrounds the islands, as numbers that a shader turns into the colours of the weather.

The picture is round, with the point straight below in the middle, because the camera looks down.
Red is how light the paint is, green how much cloud covers the open sky, blue how golden it is.
Usage: paint.py out.png [side]
"""
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

REACH = np.radians(118)  # how far from straight down the picture goes
SIDE = int(sys.argv[2]) if len(sys.argv) > 2 else 2048
ROSY = np.array([-0.86, -0.28, -0.42])  # the side of the sun
BLUE = np.array([0.80, -0.42, 0.42])
rng = np.random.default_rng(11)
ROSY, BLUE = ROSY / np.linalg.norm(ROSY), BLUE / np.linalg.norm(BLUE)

y, x = np.mgrid[0:SIDE, 0:SIDE].astype("float32")
x, y = (x + 0.5) / SIDE * 2 - 1, (y + 0.5) / SIDE * 2 - 1
far = np.hypot(x, y) + 1e-6
turn = np.minimum(far, 1.4) * REACH
WAY = np.dstack([x / far * np.sin(turn), -np.cos(turn), y / far * np.sin(turn)]).astype("float32")
DEGREE = SIDE / 2 / np.degrees(REACH)


def smooth(v, a, b):
    t = np.clip((v - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def blur(a, degrees):
    return ndimage.gaussian_filter(a, degrees * DEGREE, mode="nearest")


def fog(scale, octaves=4):
    """Soft noise that knows no direction. Scale is the size of a spot in degrees."""
    out, much, total = 0, 1.0, 0
    for _ in range(octaves):
        n = max(4, int(np.degrees(REACH) * 2 / scale))
        out = out + much * ndimage.zoom(rng.random((n + 3, n + 3)), SIDE / n, order=3)[:SIDE, :SIDE].astype("float32")
        total, much, scale = total + much, much * 0.5, scale / 2
    return out / total


def at(way):
    """Where a direction lies in the picture."""
    t = np.arccos(np.clip(-way[1], -1, 1)) / REACH
    flat = np.hypot(way[0], way[2]) + 1e-9
    return (np.array([way[0], way[2]]) / flat * t + 1) * SIDE / 2


def beside(way, angle, dist):
    """The direction reached by going some degrees from another one."""
    a = np.cross(way, [0.0, 0.0, 1.0] if abs(way[2]) < 0.9 else [1.0, 0.0, 0.0])
    a /= np.linalg.norm(a)
    b = np.cross(way, a)
    d = np.radians(dist)
    return way * np.cos(d) + (a * np.cos(angle) + b * np.sin(angle)) * np.sin(d)


def puff(field, way, r):
    """Adds one round lump to a layer. The field is 1 in its middle and 0 at its edge."""
    cx, cy = at(way)
    half = int(r * DEGREE * 2.2) + 2
    x0, x1, y0, y1 = max(0, int(cx) - half), min(SIDE, int(cx) + half), max(0, int(cy) - half), min(SIDE, int(cy) + half)
    if x0 >= x1 or y0 >= y1:
        return
    d = WAY[y0:y1, x0:x1] @ way.astype("float32")
    k = 1 - (1 - d) / (1 - np.cos(np.radians(r)))
    np.maximum(field[y0:y1, x0:x1], k, out=field[y0:y1, x0:x1])


def heap(field, way, long, high, big):
    """A heap of lumps along a slanting line, with smaller ones along its rim."""
    lean = rng.uniform(0, np.pi)
    for _ in range(int(16 + long * 1.1)):
        t, u = rng.normal(0, 0.5), rng.normal(0, 0.45)
        p = beside(beside(way, lean, t * long), lean + np.pi / 2, u * high * max(0.2, 1 - t * t * 0.6))
        r = big * rng.uniform(0.45, 1.0) * max(0.35, 1 - 0.55 * abs(t))
        puff(field, p, r)
        for _ in range(9):
            q = beside(p, rng.uniform(0, 2 * np.pi), r * rng.uniform(0.75, 1.0))
            s = r * rng.uniform(0.2, 0.42)
            puff(field, q, s)
            for _ in range(3):
                puff(field, beside(q, rng.uniform(0, 2 * np.pi), s * 0.9), s * rng.uniform(0.25, 0.5))


def side_of(way):
    return np.dot(way, ROSY), np.dot(way, BLUE)


rosy, blue = WAY @ ROSY.astype("float32"), WAY @ BLUE.astype("float32")
wash = fog(26, 5)
grain = fog(3.2, 4)
strokes = fog(9, 5)
warp = (fog(14, 3) - 0.5) * 0.9
# The underpainting: rose where the sun stands, pale in the middle, open sky on the other side.
light = 0.36 + 0.5 * (wash - 0.5) + 0.3 * smooth(rosy + warp * 0.4, 0.55, -0.1)
cover = smooth(blue + warp, 0.42, -0.02)
gold = smooth(fog(20, 4), 0.52, 0.76)

# far to near: middle of the heaps on the scale from the rosy to the blue side, their number, size and strength
LAYERS = [
    (0.85, 0.3, 9, 18, 9, 6.0, 0.2), (0.55, 0.35, 11, 20, 9, 6.5, 0.18), (0.25, 0.4, 10, 22, 9, 6.0, 0.42),
    (0.8, 0.3, 15, 14, 7, 4.4, 0.34), (0.1, 0.35, 10, 18, 9, 5.5, 0.64), (0.6, 0.4, 16, 11, 5, 3.2, 0.44),
    (0.9, 0.25, 11, 9, 4, 2.4, 0.5), (0.05, 0.4, 9, 12, 6, 3.6, 0.74), (0.3, 0.4, 12, 7, 3, 1.9, 0.62),
]
for where, spread, count, long, high, big, tone in LAYERS:
    field = np.full((SIDE, SIDE), -1.0, "float32")
    done = 0
    while done < count:
        way = rng.normal(size=3)
        way /= np.linalg.norm(way)
        a, b = side_of(way)
        if way[1] > 0.25 or b > 0.35 or abs(a - where) > spread * rng.random():
            continue
        heap(field, way, long * rng.uniform(0.6, 1.2), high * rng.uniform(0.7, 1.2), big * rng.uniform(0.7, 1.2))
        done += 1
    field += (grain - 0.5) * 0.3
    body = smooth(field, 0.0, 0.05)
    # Heaps stand sharp against what lies behind them on one side and melt away on the other.
    soft = blur(body, 5.0)
    gy, gx = np.gradient(blur(body, 3.0))
    to_light = np.dstack([ROSY[0] - WAY[..., 0], ROSY[2] - WAY[..., 2]])
    to_light /= np.linalg.norm(to_light, axis=2, keepdims=True) + 1e-6
    turned = -(gx * to_light[..., 0] + gy * to_light[..., 1]) * DEGREE
    keep = smooth(turned * 9 + soft * 1.1 + (strokes - 0.5) * 1.2, 0.05, 0.75)
    much = body * keep
    lumps = np.sqrt(np.clip(field, 0, 1))
    ly, lx = np.gradient(blur(lumps, 0.35))
    lit = -(lx * to_light[..., 0] + ly * to_light[..., 1]) * DEGREE
    rim = np.exp(-np.clip(field, 0, 1) * 13) * smooth(turned, -0.01, 0.09)
    inside = tone + 0.42 * np.clip(blur(lit, 0.25), -0.5, 0.7) + 0.35 * (strokes - 0.5) + 0.16 * smooth(turned, 0.0, 0.12)
    light = light * (1 - much) + np.clip(inside + 0.55 * rim, 0, 1) * much
    cover = cover * (1 - much) + much
    warm = np.clip(smooth(strokes + wash - 1.0, 0.0, 0.24) * smooth(rosy, 0.0, 0.6), 0, 1)
    gold = gold * (1 - much) + warm * much

# A few shreds that drift over the open side.
shreds = np.full((SIDE, SIDE), -1.0, "float32")
for _ in range(44):
    way = beside(BLUE, rng.uniform(0, 2 * np.pi), 66 * np.sqrt(rng.random()))
    lean = 0.6 + rng.normal(0, 0.25)
    for t in np.linspace(-1, 1, 11):
        p = beside(way, lean, t * rng.uniform(3, 6))
        r = rng.uniform(0.6, 2.8) * (1.15 - abs(t))
        puff(shreds, p, r)
        for _ in range(5):
            puff(shreds, beside(p, rng.uniform(0, 2 * np.pi), r), r * rng.uniform(0.25, 0.5))
shreds += (grain - 0.5) * 1.5
thin = smooth(shreds, 0.0, 0.35) * smooth(strokes, 0.3, 0.55) * 0.85
light = light * (1 - thin) + (0.26 + 0.25 * smooth(shreds, 0.6, 0.0)) * thin
gold *= 1 - thin
cover = np.maximum(cover, thin)
light += ((grain - 0.5) * 0.16 + (fog(5, 4) - 0.5) * 0.3 + (fog(1.3, 3) - 0.5) * 0.07) * smooth(cover, 0.3, 0.9)
print("sky", SIDE, "light %.2f cover %.2f" % (light.mean(), cover.mean()))
Image.fromarray((np.dstack([np.clip(c, 0, 1) for c in (light, cover, gold)]) * 255 + 0.5).astype("uint8")).save(sys.argv[1])
