"""The scenery of Frosty Peaks: a research and lift station high up in the mountains. All designs are original.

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
DARK, SLATE, PALE, COOL = "26315f", "4a5a96", "c3d0f2", "e6f6ff"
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


def station():
    """A house of the lift station: concrete foot, a wall of glass, a slanted roof under snow."""
    p = [box(13.0, 11.0, 2.4, 0.15, 1, col=ROCK3).move(0, 0, 0.4), box(11.0, 9.0, 6.4, 0.10, 1, col=WHITE, dye=1.0).move(0, 0.4, 4.7)]
    p.append(slab([(-6.6, 7.0), (6.2, 9.8), (6.2, 10.5), (-6.6, 7.7)], 12.4, 0.0, 1, col=DARK).turn("z", math.pi / 2))
    p.append(slab([(-4.0, 7.4), (4.8, 7.4), (4.8, 9.3)], 10.8, 0.0, 1, col=WHITE, dye=1.0).turn("z", math.pi / 2))
    p.append(drift(12.2, 12.2, 1.0, 0.45, 2).turn("x", 0.215).move(0, -0.2, 9.1))
    for k in range(5):
        p.append(box(1.85, 0.12, 4.2, 0.0, 1, col=WARM if k % 2 else "ffe6b0", glow=(0, STEADY)).move(-4.2 + 2.1 * k, -4.16, 4.4))
    p += [box(0.2, 0.36, 5.0, 0.0, 1, col=DARK).move(-5.25 + 2.1 * k, -4.24, 4.4) for k in range(6)]
    p += [box(11.0, 2.4, 0.3, 0.05, 1, col=SLATE).move(0, -5.2, 1.75), box(4.6, 0.12, 1.0, 0.0, 1, col=COOL, glow=(0, STEADY)).move(-2.6, -4.4, 7.4)]
    for s in (-1, 1):
        p += [box(0.12, 1.5, 1.6, 0.0, 1, col=WARM, glow=(0, STEADY)).move(s * 5.55, y, 4.8) for y in (-1.6, 1.0)]
    p += [box(1.4, 1.4, 3.0, 0.1, 1, col=SLATE).move(3.1, 2.0, 11.2), box(1.7, 1.7, 0.3, 0.05, 1, col=DARK).move(3.1, 2.0, 12.8)]
    done("station", p, reach=3.5, ground=0.0, spill=5.0)


def outpost():
    """A dome of six-sided panels, a dish that listens to the sky, a piste machine and light masts."""
    n = 18
    prof = [(6.0, -0.4), (6.1, 1.2), (5.9, 1.3), (5.6, 2.9), (4.8, 4.5), (3.3, 5.7), (1.6, 6.3), (0, 6.5)]
    p = [lathe(prof, n, col=lambda i, j: DARK if i < 2 else (PALE if (i + j // 2) % 3 == 0 else WHITE)), light_band(6.16, 0.85, 36)]
    for k in range(6):                                                # ribs
        a = TAU * k / 6
        p.append(sweep([(r + 0.05, 0, z) for r, z in prof[2:]], 0.13, 5, col=SLATE).turn("z", a))
    p += [box(3.4, 3.0, 3.2, 0.15, 1, col=DARK).move(0, -5.8, 1.4), box(1.9, 0.12, 2.2, 0.0, 1, col=WARM, glow=(0, STEADY)).move(0, -7.36, 1.3), drift(3.7, 3.2, 0.6, 0.25).move(0, -5.8, 3.0)]
    p += [sweep([(2.4, 1.8, 5.0), (2.4, 1.8, 10.4)], [0.12, 0.05], 6, col=PALE), ball(0.24, 8, 5, col="ff5a5a", glow=(0.2, TWINKLE)).move(2.4, 1.8, 10.5)]
    done("dome", p, reach=2.5, ground=0.0, spill=4.0)

    dish = join([lathe([(0, 0), (1.6, 0.25), (3.2, 1.0), (4.6, 2.3), (4.75, 2.25), (3.3, 0.8), (1.6, 0.0), (0, -0.3)], 28, col=lambda i, j: WHITE if i < 3 else SLATE), sweep([(0, 0, 0), (0, 0, 3.4)], [0.16, 0.10], 6, col=DARK), tube(0.4, 0.3, 0.7, 10, col="ffffff", dye=1.0).move(0, 0, 3.3)] + [sweep([(3.6 * math.cos(a), 3.6 * math.sin(a), 1.3), (0, 0, 3.5)], 0.07, 4, col=DARK) for a in (0.5, 0.5 + TAU / 3, 0.5 + 2 * TAU / 3)])
    p = [tube(3.4, 3.0, 1.4, 12, 0.1, col=ROCK3).move(0, 0, -0.2), lathe([(1.5, 1.2), (1.1, 6.2), (1.7, 6.6), (1.7, 7.4), (0, 7.5)], 12, col=lambda i, j: DARK if i else SLATE), dish.turn("x", 0.85).move(0, -0.6, 9.2), box(1.0, 1.6, 1.8, 0.1, 1, col=DARK).move(0, 0.1, 8.3), drift(4.8, 4.8, 0.7, 0.3).move(0, 0, 1.0)]
    done("dish", p, reach=2.5, ground=0.0, spill=4.0)

    # the machine that combs the slopes: tracks, cabin, blade, tiller; it looks towards -y
    p = []
    for s in (-1, 1):
        o = [(-3.6, 0.7), (-3.0, 0.1), (2.8, 0.1), (3.5, 0.8), (3.1, 1.6), (-3.2, 1.6)]
        p.append(slab(o, 1.5, 0.12, 1, col=DARK).turn("z", math.pi / 2).move(s * 1.85, 0, 0))
        p += [tube(0.46, 0.46, 1.56, 10, 0.05, col=SLATE).turn("y", math.pi / 2).move(s * 1.85 - 0.78, y, 0.8) for y in (-2.6, -1.3, 0, 1.3, 2.5)]
    p += [box(2.6, 6.2, 1.0, 0.15, 1, col="ffffff", dye=1.0).move(0, 0, 1.7), box(2.9, 2.6, 2.0, 0.25, 2, col="ffffff", dye=1.0).move(0, -1.2, 3.0), box(2.5, 0.12, 1.1, 0.0, 1, col="2c4a78").turn("x", 0.18).move(0, -2.55, 3.35), box(3.0, 1.5, 1.0, 0.0, 1, col="2c4a78").move(0, -1.2, 3.35), box(2.4, 2.0, 0.9, 0.12, 1, col=SLATE).move(0, 1.6, 2.6)]
    blade = [(-0.9, -0.5), (0.0, -0.9), (0.5, -0.8), (0.35, 0.9), (0.0, 0.9)]
    p += [slab([(x, z) for x, z in blade], 6.4, 0.0, 1, col=GOLD).turn("z", math.pi / 2).move(0, -4.9, 1.1), capsule((-0.9, -3.0, 1.3), (-0.9, -4.7, 1.0), 0.16, 6, col=DARK), capsule((0.9, -3.0, 1.3), (0.9, -4.7, 1.0), 0.16, 6, col=DARK), tube(0.5, 0.5, 5.4, 10, 0.05, col=SLATE).turn("y", math.pi / 2).move(-2.7, 4.1, 0.6)]
    for x in (-0.9, 0, 0.9):
        p += [q.move(x, -2.1, 4.2) for q in lamp(0.26, 0.3, COOL)]
    p.append(drift(2.7, 2.4, 0.4, 0.18).move(0, -1.0, 4.0))
    done("groomer", p, reach=1.6, ground=0.0, spill=4.0)

    p = [box(2.4, 2.4, 1.4, 0.12, 1, col=ROCK3).move(0, 0, 0.2), truss((0, 0, 0.8), (0, 0, 12.6), 1.0, 0.10, col=PALE), box(5.6, 0.5, 2.8, 0.1, 1, col=DARK).turn("x", 0.3).move(0, -0.2, 13.6), drift(5.6, 0.9, 0.5, 0.2).move(0, 0.1, 14.9), drift(3.0, 3.0, 0.6, 0.25).move(0, 0, 0.7)]
    for x in (-1.85, -0.62, 0.62, 1.85):
        for z in (-0.66, 0.66):
            p += [q.turn("x", 0.3).move(x, -0.42 + 0.31 * z, 13.6 + z) for q in lamp(0.52, 0.3, COOL)]
    done("flood", p, reach=1.6, ground=0.0, spill=6.0)


def light_band(R, z, n):
    return ring(R, 0.14, n, 4, col="bfe6ff", glow=(0, STEADY)).move(0, 0, z)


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


def cable(u):
    """Height of the rope between two masts (same formula in scripts/worlds/alps.gd). u: 0 to 5 masts apart."""
    k = u % 1.0
    return 23.0 - 5.2 * 4 * k * (1 - k)


def cableway():
    step = 46.0
    p = []
    for i in range(6):
        y = i * step
        p.append(lathe([(1.5, -22), (1.2, 0), (0.75, 19), (0.6, 23.6), (0, 23.7)], 10, col=lambda a, b: PALE if a >= 1 else ROCK3).move(0, y, 0))
        p.append(box(9.4, 1.1, 0.8, 0.15, 1, col=DARK).move(0, y, 23.4))
        p.append(drift(9.8, 1.4, 0.55, 0.22, i).move(0, y, 24.0))
        p.append(drift(4.6, 4.6, 1.2, 0.5, i).move(0, y, -0.2))
        for s in (-1, 1):
            p += [tube(0.7, 0.7, 0.3, 14, 0.08, col=SLATE).turn("x", math.pi / 2).turn("z", math.pi / 2).move(s * 4.0, y + q, 23.0) for q in (-0.0,)]
    for s in (-1, 1):
        pts = [(s * 4.0, u * step, cable(u)) for u in np.linspace(0, 4.9999, 81)]
        p.append(sweep(pts, 0.13, 4, col=DARK))
    done("cableway", p, reach=4.0)
    # a cabin with warm windows
    q = [box(3.6, 4.6, 3.6, 0.45, 2, col="ffffff", dye=1.0).move(0, 0, -5.4), box(3.7, 4.7, 0.5, 0.12, 1, col=DARK).move(0, 0, -6.3), drift(3.7, 4.7, 0.75, 0.35).move(0, 0, -3.5)]
    for s in (-1, 1):
        q += [box(0.2, 1.7, 1.25, 0.1, col=WARM, glow=(0, STEADY)).move(s * 1.82, y, -4.7) for y in (-1.0, 1.0)]
        q.append(box(2.4, 0.2, 1.25, 0.1, col=WARM, glow=(0, STEADY)).move(0, s * 2.32, -4.7))
    q += [sweep([(0, 0, -3.3), (0, 0, -1.6), (0, 0, 0.1)], 0.16, 6, col="4a4a78"), box(0.5, 1.8, 0.4, 0.15, col=GOLD).move(0, 0, 0.15)]
    done("cabin", q, reach=1.6, spill=4.0)


def rest():
    # a street lamp of the station
    p = [tube(0.6, 0.5, 1.6, 10, 0.08, col=DARK).move(0, 0, -1.0), sweep([(0, 0, 0.5), (0, 0, 5.4), (0.3, 0, 6.1), (1.0, 0, 6.4), (2.2, 0, 6.42)], [0.2, 0.17, 0.15, 0.13, 0.11], 8, col=PALE), box(1.7, 0.6, 0.2, 0.05, 1, col=DARK).move(2.2, 0, 6.4), box(1.4, 0.42, 0.06, 0.0, 1, col=COOL, glow=(0, STEADY)).move(2.2, 0, 6.28), drift(1.8, 0.6, 0.22, 0.1).move(2.2, 0, 6.5), drift(2.2, 2.2, 0.9, 0.4).move(0, 0, 0)]
    done("post", p, reach=1.6, ground=0.0, spill=5.0)

    # a flag on a bent pole
    sail = [(0.0, 1.2), (1.5, 1.0), (1.75, 3.4), (1.55, 5.6), (1.0, 7.0), (0.25, 7.7), (0.0, 7.6)]
    p = [drift(2.0, 2.0, 0.8, 0.35), sweep([(0, 0, -0.5), (0, 0, 6.6), (0.12, 0, 7.4), (0.6, 0, 7.7)], [0.08, 0.06, 0.05, 0.03], 6, col=DARK), slab(sail, 0.05, 0.0, 1, col="ffffff", dye=1.0), slab([(0.02, 2.4), (1.66, 2.9), (1.74, 4.1), (0.02, 3.6)], 0.08, 0.0, 1, col="ffffff")]
    done("flag", p, reach=0.8, ground=0.0)

    # a bird that sails on the wind: a slim body and two long wings
    p = [ball(1.0, 10, 7, col="ffffff", dye=1.0).size(0.36, 1.25, 0.34), slab([(-0.3, 0.9), (0.3, 0.9), (0.55, 1.8), (-0.55, 1.8)], 0.06, 0.0, 1, col=SLATE).turn("x", -math.pi / 2)]
    for s in (-1, 1):
        w = [(0.0, 0.45), (1.6, 0.55), (3.3, -0.15), (1.7, -0.25), (0.0, -0.4)]
        t = [(2.2, 0.32), (3.3, -0.15), (2.1, -0.24)]
        for q, c, d in ((w, "ffffff", 1.0), (t, DARK, 0.0)):
            q = [(s * x, y) for x, y in q]
            p.append(slab(q if s > 0 else q[::-1], 0.10 if d else 0.13, 0.0, 1, col=c, dye=d).turn("x", -math.pi / 2).turn("y", -0.22 * s).move(0, 0, 0.10))
    done("bird", p, reach=1.0, dark=0.4)

    # little gate flags along the way
    p = []
    for s in (-1, 1):
        p.append(capsule((s * 2.2, 0, -1.0), (s * 2.2, 0, 4.6), 0.12, 6, col="ffffff", dye=1.0))
    p.append(slab([(-2.1, 4.4), (2.1, 4.4), (2.1, 2.7), (-2.1, 2.7)], 0.12, 0.0, col="ffffff", dye=1.0))
    p.append(slab([(-0.9, 3.95), (0, 4.2), (0.9, 3.95), (0.9, 3.4), (0, 2.95), (-0.9, 3.4)], 0.2, 0.0, col="ffffff"))
    done("slalom", p, reach=1.0)


if __name__ == "__main__":
    out = sys.argv[sys.argv.index("--") + 1]
    fresh()
    mountains()
    pine("pine_a", 4, 3.9, 11.5, 3)
    pine("pine_b", 3, 3.0, 7.0, 11, 700)
    far_pine()
    for job in (station, outpost, ice, cableway, rest):
        job()
    print("TOTAL", total)
    export(os.path.abspath(out))
