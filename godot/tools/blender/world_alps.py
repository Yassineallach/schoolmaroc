"""The toys of Frosty Peaks. All designs are original.

  blender -b --factory-startup --python tools/blender/world_alps.py -- assets/worlds/alps.glb
"""
import math
import os
import sys

import numpy as np

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from world_kit import *  # noqa: E402,F403
from sculpt import *  # noqa: E402,F403

SNOW, SNOW2, ROCK, ROCK2, ROCK3 = "f6faff", "e6f0ff", "8f8cc0", "7b7ab2", "a8a4d2"
WOOD, WOOD2, WOOD3, GREEN, GREEN2, RED, GOLD, BLUE, ICE, CREAM, TEAL = "c07a4c", "a8653d", "8a5033", "2fa283", "238a75", "f0485e", "ffc93c", "4f9dff", "a8e6ff", "fff2dc", "2fc3bf"
WARM = "ffd98a"
SHADE = "5a78d8"
total = 0


def done(name, parts, **kw):
    global total
    kw.setdefault("shade", SHADE)
    total += finish(name, parts, **kw)


def massif(x, y, peaks, rough=1.0):
    """Height of the ground: every peak is a pyramid with uneven faces, sharp ribs, gullies and a foot that runs out."""
    out = np.full(x.shape, -40.0)
    for cx, cy, h, r, seed in peaks:
        g = np.random.default_rng(seed)
        n = 5
        turn = np.sort(g.uniform(-0.3, 0.3, n) + TAU * np.arange(n) / n + g.uniform(0, TAU))
        far = np.maximum.reduce([((x - cx) * math.cos(t) + (y - cy) * math.sin(t)) * k for t, k in zip(turn, g.uniform(0.9, 1.2, n))])
        round_ = np.hypot(x - cx, y - cy)
        t = (0.78 * far + 0.22 * round_) / r
        a = np.arctan2(y - cy, x - cx)
        gully = np.abs(np.sin(a * 4.5 + 1.6 * np.sin(round_ / r * 5 + g.uniform(0, 6)) + g.uniform(0, 6)))
        rib = np.abs(np.sin(a * 10.5 + 2.2 * np.sin(round_ / r * 8 + g.uniform(0, 6))))
        deep = np.clip(t * 2.2, 0, 1) * np.clip(1.25 - t, 0, 1)
        q = np.minimum(t, 1.9)
        top = h * (1 - 1.32 * q + 0.34 * q * q)
        step = np.sin(top / h * 21 + 1.5 * np.sin(a * 3)) * 0.022 * h * np.clip(t * 3, 0, 1)
        out = np.maximum(out, top - rough * h * (0.13 * gully + 0.05 * rib) * deep + step * rough)
    return out


def mountain(name, peaks, wide, deep, step, triangles, low=-14.0, snowline=0.42, **kw):
    """A piece of mountain range as one skin. How much a place is bare rock is baked in; the shader draws the edge."""
    xs, ys = np.arange(-wide, wide + step, step), np.arange(-deep, deep + step, step)
    X, Y = np.meshgrid(xs, ys, indexing="ij")
    Z = np.maximum(massif(X, Y, peaks), low)
    tall = Z.max()
    nx, ny = X.shape
    v = np.stack([X, Y, Z], -1).reshape(-1, 3)
    f = []
    for i in range(nx - 1):
        for j in range(ny - 1):
            k = i * ny + j
            q = (k, k + ny, k + ny + 1, k + 1)
            if Z.reshape(-1)[list(q)].max() > low + 0.01:
                f.append(q)
    used = sorted({i for q in f for i in q})
    at = {i: n for n, i in enumerate(used)}
    p = thin(Part(v[used], [tuple(at[i] for i in q) for q in f]), triangles)

    def look(v, n):
        h = v[:, 2] / tall
        steep = 1 - n[:, 2]
        bare = 0.5 + (steep - 0.56) * 2.6 - (h - snowline) * 1.1 + 0.16 * waves(v[:, 0], v[:, 1], v[:, 2], 17.0, 6, 4)
        bare = np.where(h > 0.86, np.minimum(bare, 0.25), bare)
        return paint(SNOW, len(v)), np.clip(bare, 0, 1)
    done(name, [tint(p, look)], skin="peak", sharp=46, reach=15, **kw)


def mountains():
    mountain("peak_a", [(2, 0, 62, 35, 4), (-19, 8, 36, 22, 14), (17, -13, 31, 22, 7), (-9, -18, 22, 17, 2)], 44, 44, 0.9, 3600)
    mountain("peak_b", [(-4, 2, 47, 34, 9), (19, -6, 34, 23, 21), (-22, -10, 25, 20, 5), (8, 20, 23, 18, 8)], 48, 44, 1.0, 3600)
    mountain("peak_c", [(0, 0, 54, 26, 15), (-12, -9, 33, 18, 3), (13, 6, 27, 17, 11)], 34, 32, 0.75, 3000)
    g = np.random.default_rng(2)
    chain = [(-150 + 33 * k + g.uniform(-7, 7), g.uniform(-9, 9), g.uniform(38, 78), g.uniform(30, 42), 30 + k) for k in range(10)]
    mountain("ridge", chain, 196, 40, 2.6, 5200, snowline=0.38)

    # shoulders of rock under a thick blanket of snow; they carry trees and houses
    for name, r, seed, more in (("knoll_big", 16.5, 21, [((13.0, 8.0), 6.0, 1.9, 24, {}), ((-12.5, -9.0), 7.0, 1.6, 25, {})]), ("knoll_small", 9.0, 27, [((7.0, -4.5), 4.2, 1.5, 29, {})])):
        big = name == "knoll_big"
        top = 2.75 if big else 2.35
        if want(name):
            p = land([((0, 0), r, top, seed, {"thick": 1.6, "drip": 1.3, "foot": 0.16})] + [(c, q, t, k, {**o, "thick": 1.2, "drip": 1.0, "foot": 0.2}) for c, q, t, k, o in more], None,
                     (-r * 1.45, -r * 1.35, -3), (r * 1.45, r * 1.35, 4.2), 0.36 if big else 0.26, 3400 if big else 2000)
            snowy(p)
            done(name, [p], skin="frost", sharp=62, reach=4.0)
    # needles of rock with caps of snow, and a gate the wind has made
    for name, spots, lo, hi, step, tris in (
            ("needle_a", [((0, 0), 5.0, 27.0, 41, {"foot": 0.10, "ledge": 0.8, "rough": 1.3}), ((5.2, -2.5), 3.4, 14.0, 44, {"foot": 0.15}), ((-4.4, 3.4), 2.8, 7.5, 47, {"foot": 0.2})], (-13, -12, -3), (14, 12, 30), 0.42, 4200),
            ("needle_b", [((0, 0), 3.8, 18.0, 51, {"foot": 0.12, "ledge": 0.7}), ((-4.6, 1.6), 3.0, 10.0, 52, {"foot": 0.16}), ((3.4, 3.6), 2.4, 6.0, 57, {"foot": 0.2})], (-11, -9, -3), (10, 10, 20.5), 0.36, 3400)):
        if want(name):
            p = land(spots, None, lo, hi, step, tris)
            snowy(p)
            done(name, [p], skin="frost", sharp=62, reach=5.0)


def snowy(p):
    """Lawn becomes snow."""
    n = normals(p)
    up = np.clip((n[:, 2] + 0.35) / 1.1, 0, 1)
    p.vc = pick(p.va > 0.5, p.vc, ramp(up, [(0, "a9c4fb"), (0.55, "dfeaff"), (1, "fbfdff")]))


only = sys.argv[sys.argv.index("--") + 2:]


def want(*names):
    return not only or any(n in only for n in names)


def pine(name, tiers, r, h, seed, triangles=900):
    """Thick skirts of branches, each with its own blanket of snow."""
    g = np.random.default_rng(seed)
    skirts = []
    z = 1.3
    for k in range(tiers):
        q = 1 - k / tiers
        skirts.append((z, r * (0.24 + 0.76 * q), h / tiers * 1.55, 6 + (k % 2), g.uniform(0, 6)))
        z += h / tiers * 0.93

    def green(x, y, zz):
        a, d = np.arctan2(y, x), np.sqrt(x * x + y * y)
        out = 9.0
        for z0, rr, hh, n, turn in skirts:
            tongue = np.abs(np.cos(a * n / 2 + turn))
            t = np.clip((zz - z0) / hh, 0, 1)
            edge = rr * (1 - t) ** 0.85 * (0.86 + 0.16 * tongue * (1 - t)) + 0.05
            out = np.minimum(out, smax(smax((d - edge) * 0.75, z0 - 0.42 * tongue * (d / rr) - zz, 0.28), zz - z0 - hh, 0.3))
        return out

    def white(x, y, zz):
        a, d = np.arctan2(y, x), np.sqrt(x * x + y * y)
        out = 9.0
        for z0, rr, hh, n, turn in skirts:
            tongue = np.abs(np.cos(a * n / 2 + turn))
            t = np.clip((zz - z0) / hh, 0, 1)
            edge = rr * (1 - t) ** 0.85 * (0.86 + 0.16 * tongue * (1 - t)) + 0.20
            low = z0 + hh * (0.30 - 0.17 * np.abs(np.sin(a * n / 2 + turn * 2.0)) - 0.05 * np.sin(a * 3 + turn))
            out = np.minimum(out, smax(smax((d - edge) * 0.75, low - zz, 0.22), zz - z0 - hh - 0.1, 0.3))
        return out
    tall = z + h / tiers * 0.9
    p = thin(clay(lambda x, y, zz: np.minimum(green(x, y, zz), white(x, y, zz)), (-r - 0.6, -r - 0.6, 0.4), (r + 0.6, r + 0.6, tall), 0.16), triangles)

    def look(v, n):
        x, y, zz = v.T
        snow = white(x, y, zz) <= green(x, y, zz) + 0.01
        c = ramp(np.clip(0.35 + 0.5 * n[:, 2] + 0.05 * zz, 0, 1), [(0, "14715f"), (0.6, "25a07c"), (1, "4fc795")])
        return pick(snow, ramp(np.clip(n[:, 2] * 0.6 + 0.5, 0, 1), [(0, "a9c4fb"), (0.6, "e6efff"), (1, "ffffff")]), c)
    done(name, [tint(p, look), lathe([(0.8, -0.8), (0.6, 0.5), (0.5, 1.9), (0, 1.9)], 9, col=WOOD2)], reach=2.6, sharp=55)


def far_pine():
    """For the woods at the foot of the mountains: a few triangles each."""
    p = []
    for z, rr, h in ((0.8, 2.6, 4.2), (3.4, 1.9, 3.8), (5.8, 1.2, 3.4)):
        p.append(lathe([(0, z + 0.3), (rr, z), (rr * 0.62, z + h * 0.36), (0, z + h)], 7, col=lambda i, j: "1c7f68" if i == 0 else ("25957a" if i == 1 else "eef4ff")))
    done("pine_far", p + [tube(0.45, 0.4, 1.4, 5, col=WOOD2).move(0, 0, -0.4)], reach=1.5, sharp=20)


def drift(x, y, z, r=0.35, seed=1, wave=0.12, col=SNOW):
    """A slab of snow with soft, uneven edges that hang over."""
    b = box(x, y, z, r, 3, col=col)

    def f(V):
        e = np.maximum(np.abs(V[:, 0]) / (x / 2), np.abs(V[:, 1]) / (y / 2))
        V[:, 2] -= np.where(V[:, 2] < 0, (e > 0.8) * wave * 2.2 * (0.5 + 0.5 * np.sin(V[:, 0] * 2.6 + seed) * np.cos(V[:, 1] * 2.2 + seed)), 0)
        return V
    return b.warp(f)


def finer(a, b, n):
    return [a + (b - a) * i / n for i in range(n + 1)]


def roof(width, depth, rise, z, thick, over, n=14):
    """Two snowy roof halves in one bent, waved blanket. The ridge runs along y."""
    out = []
    xs = np.linspace(-1, 1, 2 * n + 1)
    ys = np.linspace(-1, 1, 15)
    top, low = [], []
    for y in ys:
        for x in xs:
            h = z + rise * (1 - abs(x)) - 0.25 * (1 - min(abs(x) * 6, 1))
            edge = max(abs(x), abs(y)) ** 14
            t = thick * (1 - 0.55 * edge) + 0.12 * math.sin(x * 7 + y * 3) + 0.08 * math.sin(y * 9 + 1)
            sag = 0.32 * abs(math.sin(y * 9.0 + x)) * (abs(x) ** 20) + 0.22 * abs(math.sin(x * 11)) * (abs(y) ** 20)
            top.append((x * width / 2 * (1 + 0.02 * math.sin(y * 8)), y * depth / 2, h + t))
            low.append((x * width / 2 * 0.985, y * depth / 2 * 0.985, h - sag))
    m = len(xs)
    k = len(top)
    f = []
    for i in range(len(ys) - 1):
        for j in range(m - 1):
            q = (i * m + j, i * m + j + 1, (i + 1) * m + j + 1, (i + 1) * m + j)
            f += [q, tuple(a + k for a in q[::-1])]
    rim = [i for i in range(m)] + [i * m + m - 1 for i in range(1, len(ys))] + [(len(ys) - 1) * m + j for j in range(m - 2, -1, -1)] + [i * m for i in range(len(ys) - 2, 0, -1)]
    for a, b in zip(rim, rim[1:] + rim[:1]):
        f.append((a, a + k, b + k, b))
    out.append(Part(top + low, f, SNOW))
    return out


def chalet():
    W, D, H = 8.4, 9.0, 5.2
    p = [box(W + 1.0, D + 1.0, 2.2, 0.5, col=ROCK3).move(0, 0, 0.3)]
    for k in range(7):                                                # logs, crossing at the corners
        z = 1.7 + 0.72 * k
        for s in (-1, 1):
            p.append(capsule((-W / 2 - 0.45, s * D / 2, z), (W / 2 + 0.45, s * D / 2, z), 0.42, 7, col="ffffff", dye=1.0))
            p.append(capsule((s * W / 2, -D / 2 - 0.45, z + 0.3), (s * W / 2, D / 2 + 0.45, z + 0.3), 0.42, 7, col="ffffff", dye=1.0))
    p.append(box(W, D, H, 0.1, col=WOOD3).move(0, 0, 1.4 + H / 2))
    for s in (-1, 1):                                                 # gables
        p.append(slab([(-W / 2 - 0.2, 6.4), (W / 2 + 0.2, 6.4), (0, 10.2)], 0.5, 0.05, col=WOOD).move(0, s * D / 2, 0))
    p += roof(W + 4.2, D + 3.6, 5.2, 5.55, 0.95, 1.0)
    p.append(slab([(-6.0, 5.2), (0, 10.35), (6.0, 5.2), (6.0, 5.65), (0, 10.8), (-6.0, 5.65)][::-1], D + 3.0, 0.0, col=RED))
    def window(x, z, w=1.5, h=1.6):
        q = [box(w, 0.2, h, 0.08, 1, col=WARM, glow=(0, STEADY)).move(x, -D / 2 - 0.42, z)]
        q += [box(w + 0.3, 0.3, 0.18, 0.06, 1, col=CREAM).move(x, -D / 2 - 0.5, z + s * h / 2) for s in (-1, 1)] + [box(0.18, 0.3, h, 0.06, 1, col=CREAM).move(x + s * w / 2, -D / 2 - 0.5, z) for s in (-1, 1)]
        q += [box(0.12, 0.26, h, 0.04, 1, col=CREAM).move(x, -D / 2 - 0.5, z), box(w, 0.26, 0.12, 0.04, 1, col=CREAM).move(x, -D / 2 - 0.5, z)]
        q += [box(0.62, 0.16, h + 0.2, 0.07, 1, col=TEAL).move(x + s * (w / 2 + 0.45), -D / 2 - 0.48, z) for s in (-1, 1)]
        return q + [drift(w + 1.2, 0.7, 0.3, 0.13).move(x, -D / 2 - 0.6, z - h / 2 - 0.1)]
    for x in (-2.7, 2.7):
        p += window(x, 3.6)
    p += window(0, 7.7, 1.4, 1.3)
    p += [box(1.8, 0.3, 3.0, 0.1, col=RED).move(0, -D / 2 - 0.45, 2.7), ball(0.13, 8, col=GOLD).move(0.6, -D / 2 - 0.68, 2.6), ring(0.45, 0.13, 14, 6, col=GREEN).turn("x", math.pi / 2).move(0, -D / 2 - 0.68, 3.4)]
    for i in range(9):                                                # little lamps under the roof
        t = i / 8 * 2 - 1
        p.append(bulbs([(t * 5.4, -D / 2 - 1.9, 5.6 + 5.0 * (1 - abs(t)) - 0.25 * math.sin(math.pi * (i % 1)))], 0.19, [WARM, "ff9a8a", "9fe3ff"][i % 3], TWINKLE, phase=lambda a, n, i=i: i * 0.37 % 1))
    p += [box(1.5, 1.5, 4.0, 0.2, col=ROCK3).move(2.7, 1.6, 9.4), drift(1.9, 1.9, 0.6, 0.25).move(2.7, 1.6, 11.5)]
    for i in range(12):
        x = -5.8 if i % 2 else 5.8
        y = -5.6 + i * 1.0
        n = 0.6 + 0.5 * abs(math.sin(i * 2.3))
        p.append(lathe([(0, -n), (0.07, -n * 0.6), (0.17, 0), (0, 0.1)], 6, col=ICE).move(x, y, 5.55))
    done("chalet", p, reach=3.5, ground=0.0, spill=5.0)


def knit(r, z, n, colours, w=1.0, h=0.6, up=0):
    """A row of knitted stitches around a round thing: little slanted grains."""
    out = []
    for i in range(n):
        for s in (-1, 1):
            c = colours(i) if callable(colours) else colours
            out.append(ball(0.5, 6, 4, col=c).size(w * 0.36, 0.22, h).turn("y", 0.45 * s).move(s * w * 0.21, -r, z).turn("z", TAU * i / n))
    return join(out)


def snowman():
    p = [ball(3.6, 28, col=SNOW).size(1, 1, 0.92).move(0, 0, 2.9), ball(2.6, 26, col=SNOW).move(0, 0, 7.4), ball(1.95, 26, col=SNOW).move(0, 0, 11.0)]
    p.append(ring(1.95, 0.52, 28, 8, col=lambda i, j: "ffffff" if (i // 2) % 2 else CREAM, dye=lambda i, j: float((i // 2) % 2)).move(0, 0, 9.35))
    p.append(sweep([(0.9, -1.9, 9.2), (1.2, -2.5, 8.2), (1.35, -2.75, 7.0), (1.4, -2.85, 5.9)], [0.45, 0.5, 0.52, 0.5], 8, col=lambda i, j: "ffffff" if i % 2 else CREAM, dye=lambda i, j: float(i % 2)))
    p.append(lathe([(0.42, 0), (0.3, 0.9), (0.14, 1.8), (0, 2.1)], 10, col="ff8f3d").turn("x", math.pi / 2 + 0.08).move(0, -1.8, 10.9))
    for s in (-1, 1):
        p.append(ball(0.27, 10, col="241a4a").size(1, 0.6, 1.35).move(s * 0.72, -1.78, 11.45))
        p.append(ball(0.26, 8, col="ff9ab8").size(1.2, 0.4, 0.7).move(s * 1.18, -1.5, 10.75))
        a = [(s * 2.2, -0.2, 8.0), (s * 3.6, -0.5, 8.9), (s * 4.7, -0.6, 10.2)]
        p.append(sweep(a, [0.24, 0.2, 0.16], 7, col=WOOD3))
        for d in ((0.55, 0.75), (-0.1, 0.95), (0.8, 0.1)):
            p.append(capsule(a[2], (a[2][0] + s * d[0], a[2][1], a[2][2] + d[1]), 0.12, 6, col=WOOD3))
    for z, y in ((8.6, -2.35), (7.5, -2.62), (6.4, -2.45)):
        p.append(ball(0.26, 10, col="3a2f86").size(1, 0.5, 1).move(-0.25, y, z))
    # a woolly hat with a bobble
    p.append(lathe([(2.02, 11.7), (2.2, 11.9), (2.2, 12.7), (2.0, 12.9), (1.85, 13.6), (1.2, 14.6), (0.4, 15.1), (0, 15.15)], 24, col=lambda i, j: CREAM if i < 3 else ("ffffff" if (i + j // 2) % 2 else CREAM), dye=lambda i, j: 0.0 if i < 3 else float((i + j // 2) % 2)))
    p.append(ball(0.75, 12, col=CREAM).move(0, 0, 15.6))
    done("snowman", p, reach=3.0, ground=0.0)


def ice():
    g = np.random.default_rng(8)
    p = []
    for k in range(9):
        a, q = k * 2.4, 0.9 * math.sqrt(k)
        h = [9.5, 6.8, 7.4, 5.4, 4.6, 5.8, 3.6, 3.2, 4.2][k]
        r = h * 0.15
        c = lathe([(r * 0.8, -1.0), (r, h * 0.55), (r * 0.72, h * 0.82), (0, h)], 6, col=lambda i, j: [mixc(ICE, "ffffff", 0.55), ICE, mixc(ICE, "7f9dff", 0.35)][j % 3], dye=0.35)
        p.append(c.turn("x", 0.24 * math.sin(a) * min(k, 1)).turn("y", 0.24 * math.cos(a) * min(k, 1)).move(math.cos(a) * q, math.sin(a) * q, 0))
    p.append(lathe([(4.2, -0.6), (4.3, 0.1), (3.2, 0.9), (0, 1.3)], 20, col=SNOW))
    done("crystals", p, reach=2.5, sharp=20, dark=0.4)

    n = 28
    prof = [(5.4, 0), (5.6, 0.4), (5.45, 1.6), (5.5, 1.7), (5.0, 3.0), (5.0, 3.1), (4.0, 4.4), (3.9, 4.5), (2.4, 5.3), (0, 5.7)]
    p = [lathe(prof, n, col=lambda i, j: SNOW2 if ((j + (i // 2)) % 4 == 0 or i in (2, 4, 6)) else SNOW)]
    arch = [(-1.5, 0), (1.5, 0), (1.5, 1.5)] + [(1.5 * math.cos(t), 1.5 + 1.4 * math.sin(t)) for t in np.linspace(0.3, math.pi - 0.3, 7)] + [(-1.5, 1.5)]
    p.append(slab(arch[::-1], 0.3, 0.0, col="ffc76a", glow=(0, STEADY)).move(0, -7.0, 0.05))
    p.append(sweep([(-2.0, -6.4, 0)] + [(-2.0 * math.cos(t), -6.4, 1.5 + 1.95 * math.sin(t)) for t in np.linspace(0, math.pi, 11)] + [(2.0, -6.4, 0)], 0.62, 8, col=lambda i, j: SNOW if i % 2 else SNOW2))
    p.append(capsule((2.6, 1.5, 4.6), (2.6, 1.5, 7.4), 0.1, 6, col=WOOD3))
    p.append(slab([(0, 0), (0, -1.3), (2.2, -0.65)], 0.1, 0.0, col="ffffff", dye=1.0).move(2.7, 1.5, 7.3))
    done("igloo", p, reach=2.5, ground=0.0, spill=4.0)


def cable(u):
    """Height of the rope between two masts (same formula in scripts/worlds/alps.gd). u: 0 to 5 masts apart."""
    k = u % 1.0
    return 23.0 - 5.2 * 4 * k * (1 - k)


def cableway():
    step = 46.0
    p = []
    for i in range(6):
        y = i * step
        p.append(lathe([(1.5, -22), (1.2, 0), (0.75, 19), (0.6, 23.6), (0, 23.7)], 10, col=lambda a, b: RED if a in (2,) and (b // 2) % 2 else (CREAM if a >= 2 else ROCK3)).move(0, y, 0))
        p.append(box(9.4, 1.1, 0.8, 0.3, col=RED).move(0, y, 23.4))
        p.append(drift(9.8, 1.4, 0.55, 0.22, i).move(0, y, 24.0))
        p.append(drift(4.6, 4.6, 1.2, 0.5, i).move(0, y, -0.2))
        for s in (-1, 1):
            p += [tube(0.7, 0.7, 0.3, 14, 0.08, col=GOLD).turn("x", math.pi / 2).turn("z", math.pi / 2).move(s * 4.0, y + q, 23.0) for q in (-0.0,)]
    for s in (-1, 1):
        pts = [(s * 4.0, u * step, cable(u)) for u in np.linspace(0, 4.9999, 81)]
        p.append(sweep(pts, 0.13, 4, col="4a4a78"))
    done("cableway", p, reach=4.0)
    # a cabin with warm windows
    q = [box(3.6, 4.6, 3.6, 0.85, 3, col="ffffff", dye=1.0).move(0, 0, -5.4), box(3.75, 4.75, 0.6, 0.25, col=CREAM).move(0, 0, -5.9), drift(3.7, 4.7, 0.75, 0.35).move(0, 0, -3.5)]
    for s in (-1, 1):
        q += [box(0.2, 1.7, 1.25, 0.1, col=WARM, glow=(0, STEADY)).move(s * 1.82, y, -4.7) for y in (-1.0, 1.0)]
        q.append(box(2.4, 0.2, 1.25, 0.1, col=WARM, glow=(0, STEADY)).move(0, s * 2.32, -4.7))
    q += [sweep([(0, 0, -3.3), (0, 0, -1.6), (0, 0, 0.1)], 0.16, 6, col="4a4a78"), box(0.5, 1.8, 0.4, 0.15, col=GOLD).move(0, 0, 0.15)]
    q += [ball(0.52, 10, col=c).move(x, 0.4, -4.6) for x, c in ((-0.7, "ff8f45"), (0.7, "7fd6a4"))]
    done("cabin", q, reach=1.6, spill=4.0)


def cocoa():
    knitted = lambda i, j: CREAM if i in (3, 6) else ("ffffff" if (i == 5 and (j // 2) % 2) or i in (2, 7) else ("ffffff" if i != 5 else CREAM))
    p = [lathe([(5.0, 0), (6.4, 0.2), (6.9, 1.0), (7.0, 2.2), (7.1, 3.4), (7.1, 4.4), (7.1, 6.0), (7.1, 7.0), (7.0, 8.2), (6.9, 10.8), (7.3, 11.2), (7.0, 11.6), (6.4, 11.2), (6.3, 10.2), (0, 10.2)], 40, col=lambda i, j: "8a4a2c" if i >= 13 else (CREAM if i in (3, 6, 8, 9, 10, 11, 12) else (("ffffff" if (j // 2) % 2 else CREAM) if i == 5 else "ffffff")), dye=lambda i, j: 0.0 if i in (3, 6) or i >= 8 or (i == 5 and not (j // 2) % 2) else 1.0)]
    p.append(sweep(curve([(6.6, 0, 9.4), (9.6, 0, 9.5), (11.0, 0, 6.8), (9.8, 0, 3.8), (6.6, 0, 2.8)], 18), 0.85, 10, col=CREAM))
    for x, y, a in ((-2.6, -2.2, 0.3), (1.4, -3.2, 0.9), (2.8, 0.8, 0.1), (-1.6, 2.2, 1.3), (-4.0, 0.6, 0.7), (0.2, -0.4, 0.5)):
        p.append(box(2.2, 2.2, 1.9, 0.7, 3, col=["fff4f8", "ffd3e4"][int(a * 10) % 2]).turn("y", 0.2 * math.sin(a * 9)).turn("z", a).move(x, y, 10.75))
    cane = [(3.4, 2.4, 8.0 + k * 0.85) for k in range(10)] + [(3.4 + 1.6 - 1.6 * math.cos(t), 2.4, 16.2 + 1.6 * math.sin(t)) for t in np.linspace(0.4, math.pi, 7)]
    p.append(sweep(cane, 0.55, 9, col=lambda i, j: RED if (i + j // 2) % 4 < 2 else CREAM))
    done("cocoa", p, reach=3.0, ground=0.0)


def rest():
    # skis and poles left in the snow
    p = [drift(8, 5, 1.6, 0.7).move(0, 0, 0)]
    for s in (-1, 1):
        pts = [(0, 0, -1), (0, 0, 4), (0, 0.0, 9.5), (0, -0.35, 11.2), (0, -1.2, 12.2)]
        ski = join([box(0.95, 0.24, 13, 0.1, col="ffffff" if s > 0 else GOLD, dye=float(s > 0)).move(0, 0, 5.5), ball(0.6, 10, col="ffffff" if s > 0 else GOLD, dye=float(s > 0)).size(0.8, 0.25, 1.6).turn("x", 0.5).move(0, -0.4, 12.2), box(1.0, 0.3, 2.0, 0.1, col=CREAM).move(0, 0, 6.0)])
        p.append(ski.turn("y", 0.26 * s).move(-1.7 * s, 0.15 * s, 0))
        p += [capsule((3.0 * s, 0.6, 0), (3.9 * s, 0.9, 8.4), 0.13, 6, col="4a4a78"), ball(0.3, 8, col=RED).move(3.9 * s, 0.9, 8.5), ring(0.55, 0.09, 14, 5, col=RED).move(3.12 * s, 0.65, 1.3)]
    done("skis", p, reach=2.0)

    p = [lathe([(0.45, -1), (0.38, 0.5), (0.3, 5.6), (0, 5.7)], 8, col=WOOD2), box(2.6, 0.34, 0.34, 0.12, col=WOOD2).move(0.9, 0, 5.2), drift(2.8, 0.6, 0.3, 0.13).move(0.9, 0, 5.5), box(0.95, 0.95, 1.2, 0.16, col=WARM, glow=(0, STEADY)).move(1.8, 0, 3.95), drift(1.5, 1.5, 0.45, 0.2).move(1.8, 0, 4.75), box(1.2, 1.2, 0.18, 0.07, col="4a4a78").move(1.8, 0, 3.3), capsule((1.8, 0, 4.9), (1.8, 0, 5.2), 0.07, 5, col="4a4a78")]
    p += [box(0.1, 0.1, 1.2, 0.03, col="4a4a78").move(1.8 + x * 0.47, y * 0.47, 3.95) for x in (-1, 1) for y in (-1, 1)] + [drift(2.2, 2.2, 0.9, 0.4).move(0, 0, 0)]
    done("post", p, reach=1.6, ground=0.0, spill=5.0)

    # a sledge for the giant hero
    p = [box(9.0, 1.5, 0.7, 0.3, col=WOOD if k % 2 else WOOD2).move(0, -7 + k * 1.75, 2.6) for k in range(9)]
    for s in (-1, 1):
        p.append(sweep(curve([(s * 3.4, 8.2, 0.4), (s * 3.4, 0, 0.4), (s * 3.4, -7.6, 0.4), (s * 3.4, -10.2, 1.4), (s * 3.4, -11.2, 3.6), (s * 3.4, -10.0, 5.2)], 26), 0.5, 8, col=RED))
        p += [capsule((s * 3.4, y, 0.4), (s * 3.4, y, 2.6), 0.36, 8, col=GOLD) for y in (-6, 0, 6)]
    p += [capsule((-3.4, -10.0, 5.2), (3.4, -10.0, 5.2), 0.36, 8, col=GOLD), sweep([(-3.0, -10.4, 5.0), (0, -13.4, 3.0), (3.0, -10.4, 5.0)], 0.16, 6, col=CREAM)]
    done("sledge", p, reach=2.5)

    # a balloon that somebody has knitted
    def wool(i, j):
        row = i % 8
        if row in (0, 7):
            return CREAM
        if row in (3, 4):
            return CREAM if (j // 2 + (row == 4)) % 2 else "ffffff"
        return "ffffff"
    prof = [(1.5, -8.4), (2.4, -7.2), (4.3, -4.8), (6.0, -2.2), (6.9, 0.2), (7.1, 1.6), (7.0, 3.0), (6.4, 5.0), (5.2, 6.7), (3.2, 8.0), (0, 8.6)]
    p = [lathe(prof, 32, col=lambda i, j: wool(i, j), dye=lambda i, j: 1.0 if wool(i, j) == "ffffff" else 0.0), ball(1.1, 12, col=CREAM).move(0, 0, 9.2), box(2.8, 2.8, 2.0, 0.5, col=WOOD).move(0, 0, -12.4), box(3.1, 3.1, 0.4, 0.18, col=CREAM).move(0, 0, -11.4), ball(0.7, 10, col="ffb347", glow=(0, TWINKLE)).size(0.7, 0.7, 1.3).move(0, 0, -8.7)]
    p += [capsule((x * 1.2, y * 1.2, -11.4), (x * 1.0, y * 1.0, -8.2), 0.07, 4, col=CREAM) for x in (-1, 1) for y in (-1, 1)]
    p += [ball(0.5, 10, col=c).move(x, 0, -11.0) for x, c in ((-0.6, "ff6fae"), (0.6, "4cc9f0"))]
    done("knit_balloon", p, reach=3.0, dark=0.45)

    # a round bird
    p = [ball(1.0, 14, col="ffffff", dye=1.0).size(1, 1.25, 0.95), ball(0.7, 12, col=CREAM).size(1, 1.1, 0.8).move(0, -0.35, -0.32), lathe([(0.2, 0), (0, 0.6)], 6, col=GOLD).turn("x", math.pi / 2).move(0, -1.15, 0.05)]
    p += [ball(0.12, 6, col="241a4a").move(s * 0.42, -1.02, 0.28) for s in (-1, 1)]
    p += [ball(1.0, 10, col="ffffff", dye=1.0).size(1.3, 0.62, 0.14).turn("y", -0.5 * s).move(s * 1.7, 0.2, 0.7) for s in (-1, 1)] + [ball(0.5, 8, col="ffffff", dye=1.0).size(0.8, 1.2, 0.2).turn("x", -0.3).move(0, 1.5, 0.25)]
    done("bird", p, reach=1.0, dark=0.4)

    # little gate flags along the way
    p = []
    for s in (-1, 1):
        p.append(capsule((s * 2.2, 0, -1.0), (s * 2.2, 0, 4.6), 0.12, 6, col="ffffff", dye=1.0))
    p.append(slab([(-2.1, 4.4), (2.1, 4.4), (2.1, 2.7), (-2.1, 2.7)], 0.12, 0.0, col="ffffff", dye=1.0))
    p.append(slab([(-0.9, 3.95), (0, 4.2), (0.9, 3.95), (0.9, 3.4), (0, 2.95), (-0.9, 3.4)], 0.2, 0.0, col=CREAM))
    done("slalom", p, reach=1.0)


if __name__ == "__main__":
    out = sys.argv[sys.argv.index("--") + 1]
    fresh()
    mountains()
    pine("pine_a", 4, 3.9, 11.5, 3)
    pine("pine_b", 3, 3.0, 7.0, 11, 700)
    far_pine()
    for job in (chalet, snowman, ice, cableway, cocoa, rest):
        job()
    print("TOTAL", total)
    export(os.path.abspath(out))
