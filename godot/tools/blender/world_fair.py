"""The toys of the Moonlight Funfair. All designs are original.

  blender -b --factory-startup --python tools/blender/world_fair.py -- assets/worlds/fair.glb
"""
import math
import os
import sys

import numpy as np

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from world_kit import *  # noqa: E402,F403
from sculpt import *  # noqa: E402,F403

PINK, ORG, GOLD, TEAL, SKY, VIO, CREAM, NAVY, RED, MINT = "ff5fae", "ff8f45", "ffcb3f", "2fd3c4", "5cb8ff", "8d63ff", "fff0dc", "3a2f86", "ff4d6d", "7ff0c0"
WARM = "ffe9a8"
SWEET = [PINK, GOLD, TEAL, VIO, ORG, SKY]
total = 0


def done(name, parts, **kw):
    global total
    total += finish(name, parts, **kw)


def stripes(a, b, wide=1):
    return lambda i, j: a if (j // wide) % 2 else b


def fringe(r, z, n, a, b, drop=1.0, thick=0.16, dye=0.0):
    """Scalloped edge of an awning: n rounded flaps around a circle."""
    out = []
    w = TAU * r / n
    for i in range(n):
        o = [(w / 2, 0), (w / 2, -drop * 0.45)] + [(w / 2 * math.cos(t), -drop * 0.45 - drop * 0.55 * math.sin(t)) for t in np.linspace(0.35, math.pi - 0.35, 6)] + [(-w / 2, -drop * 0.45), (-w / 2, 0)]
        out.append(slab(o, thick, 0.0, col=a if i % 2 else b, dye=dye if i % 2 else 0.0).move(0, -r, z).turn("z", TAU * (i + 0.5) / n + math.pi / 2))
    return join(out)


def pennant(z, col, h=2.4):
    return [tube(0.09, 0.07, h, 6, col=CREAM).move(0, 0, z), slab([(0, 0), (0, -1.1), (1.9, -0.55)], 0.1, 0.0, col=col).move(0.08, 0, z + h - 0.05), ball(0.17, 8, col=GOLD).move(0, 0, z + h)]


def cake(r, h, dough, icing, seed, triangles=1100):
    """An island to eat: a round cake under icing that runs down its sides, with sprinkles."""
    n = max(7, round(r * 2.2))

    def body(x, y, z):
        d = np.sqrt(x * x + y * y)
        layers = 0.13 * np.abs(np.sin(z * math.pi / (h * 0.42)))
        return smax(smax(d - r - layers, z - h, 0.35), -0.8 - z, 0.2)

    def top(x, y, z):
        d, a = np.sqrt(x * x + y * y), np.arctan2(y, x)
        run = np.abs(np.sin(a * n / 2 + seed)) ** 0.8 * (0.62 + 0.38 * np.sin(a * 3 + seed * 2))
        return smax(smax(d - r - 0.32, z - h - 0.42 - 0.10 * np.clip(r - d, 0, 1.5), 0.45), h * 0.86 - h * 0.62 * run - z, 0.3)
    p = thin(clay(lambda x, y, z: np.minimum(body(x, y, z), top(x, y, z)), (-r - 1, -r - 1, -0.9), (r + 1, r + 1, h + 1), 0.17 if r > 4 else 0.14), triangles)
    tint(p, lambda v, nn: pick(top(*v.T) <= body(*v.T) + 0.02, paint(icing, len(v)) * (0.90 + 0.10 * np.clip(nn[:, 2:3] + 0.4, 0, 1)), paint(dough, len(v)) * (0.88 + 0.12 * np.abs(np.sin(v[:, 2:3] * math.pi / (h * 0.42))))))
    g = np.random.default_rng(seed)
    out = [p]
    for k in range(int(r * 6)):
        a, q = g.uniform(0, TAU), r * math.sqrt(g.uniform(0.08, 0.92))
        t = g.uniform(0, TAU)
        out.append(capsule((-0.17 * math.cos(t), -0.17 * math.sin(t), 0), (0.17 * math.cos(t), 0.17 * math.sin(t), 0), 0.075, 5, col=[PINK, GOLD, TEAL, "ffffff", SKY][k % 5]).move(q * math.cos(a), q * math.sin(a), h + 0.45 + 0.08 * min(r - q, 1.5)))
    return out


# ------------------------------------------------------------------ rides

def ferris():
    R, H = 21.0, 27.0
    p = [box(26, 12, 2.0, 0.7, col=VIO).move(0, 0, 1.0), box(24, 10.4, 0.9, 0.35, col=CREAM).move(0, 0, 2.3)]
    p.append(bulbs([(x, -6.05, 1.0) for x in np.linspace(-12, 12, 17)], 0.34, WARM))
    for y in (-4.3, 4.3):
        s = 1 if y > 0 else -1
        for x in (-10.5, 10.5):
            a, b = np.array((x, y * 1.05, 2.4)), np.array((x * 0.05, s * 3.0, H))
            p.append(capsule(a, b, 0.95, 12, 0.7, col=lambda i, j: PINK))
            p.append(ball(1.5, 14, col=GOLD).size(1, 1, 0.6).move(*a))
            if s < 0:
                p.append(bulbs([tuple(q + (0, -0.95 + 0.2 * k / 20, 0)) for k, q in enumerate([a + (b - a) * t for t in np.linspace(0.06, 0.9, 18)])], 0.3, WARM))
        for z, half in ((10.0, 7.7), (18.0, 3.9)):
            p.append(capsule((-half, s * 4.0, z), (half, s * 4.0, z), 0.42, 8, col=CREAM))
    p.append(tube(1.5, 1.5, 9.4, 16, 0.4, col=GOLD).turn("x", math.pi / 2).move(0, 4.7, H))
    # ticket hut with a glowing window
    p += [box(4.4, 3.4, 4.0, 0.4, col=TEAL).move(0, -3.6, 4.6), lathe([(3.6, 0), (3.7, 0.25), (2.0, 1.5), (0.3, 2.6), (0, 2.7)], 16, col=stripes(CREAM, RED)).move(0, -3.6, 6.5), box(2.2, 0.3, 1.5, 0.12, col=WARM, glow=(0, STEADY)).move(0, -5.3, 5.0)]
    done("ferris_stand", p, ground=0.0)

    w = []
    for y in (-1.7, 1.7):
        w.append(ring(R, 0.42, 64, 8, col=lambda i, j: PINK if (i // 4) % 2 else CREAM).turn("x", math.pi / 2).move(0, y, 0))
        w.append(ring(R * 0.62, 0.26, 48, 6, col=GOLD).turn("x", math.pi / 2).move(0, y, 0))
        for k in range(12):
            a = TAU * k / 12
            d = np.array((math.sin(a), 0, math.cos(a)))
            w.append(capsule((*(d * 2.2)[:2], (d * 2.2)[2]), tuple(d * R), 0.22, 6, col=[VIO, TEAL][k % 2]))
            for t in (0.0,):
                pass
        s = 1 if y > 0 else -1
        # light runs around the rim and out along the spokes
        w.append(bulbs([(math.sin(TAU * i / 72) * R, y + s * 0.42, math.cos(TAU * i / 72) * R) for i in range(72)], 0.33, [WARM, "ff9ad2"], phase=lambda i, n: i / 6.0))
        for k in range(12):
            a = TAU * k / 12
            w.append(bulbs([(math.sin(a) * q, y + s * 0.3, math.cos(a) * q) for q in np.linspace(5.4, R - 1.6, 8)], 0.27, "9ff5ff" if k % 2 else WARM, phase=lambda i, n: 1 - i / 8.0))
        w.append(pillow_star(5.6, 1.5, 0.5, col=GOLD).move(0, y + s * 0.5, 0))
        w.append(bulbs([(math.sin(TAU * i / 5) * 4.3, y + s * 1.0, math.cos(TAU * i / 5) * 4.3) for i in range(5)] + [(0, y + s * 1.35, 0)], 0.42, WARM, STEADY))
    for k in range(12):
        a = TAU * (k + 0.5) / 12
        w.append(capsule((math.sin(a) * R, -1.7, math.cos(a) * R), (math.sin(a) * R, 1.7, math.cos(a) * R), 0.2, 6, col=CREAM))
    done("ferris_ring", w, reach=3.0)

    c = [lathe([(0, -4.2), (0.9, -4.1), (1.75, -3.5), (2.05, -2.6), (2.0, -2.35), (1.75, -2.35), (1.7, -3.0), (0, -3.2)], 18, col=CREAM, dye=1.0),
         lathe([(2.35, -0.75), (2.4, -0.55), (1.6, 0.05), (0.5, 0.42), (0, 0.45)], 16, col=stripes(CREAM, CREAM), dye=lambda i, j: float(j % 2)), lathe([(0, -0.6), (2.35, -0.75)], 16, col=CREAM)]
    for a in range(4):
        x, y = 1.72 * math.cos(TAU * a / 4 + 0.78), 1.72 * math.sin(TAU * a / 4 + 0.78)
        c.append(capsule((x, y, -2.6), (x, y, -0.6), 0.11, 6, col=GOLD))
    c.append(bulbs(circle(2.38, 8, -0.72), 0.17, WARM, STEADY))
    done("ferris_cabin", c, reach=1.6)


def carousel():
    p = [tube(12.5, 12.0, 1.6, 48, 0.4, col=lambda i, j: PINK if (j // 2) % 2 else CREAM).move(0, 0, 0), tube(11.2, 11.0, 0.7, 48, 0.2, col=GOLD).move(0, 0, 1.5), bulbs(circle(12.35, 48, 0.85), 0.3, WARM)]
    done("carousel_base", p, ground=0.0)
    t = [lathe([(3.1, 2.2), (3.3, 2.5), (2.6, 3.2), (2.6, 9.6), (3.6, 10.6)], 16, col=lambda i, j: [TEAL, CREAM][j % 2] if i == 2 else GOLD)]
    for k in range(8):
        a = TAU * (k + 0.5) / 8
        t.append(box(1.3, 0.25, 3.6, 0.1, col=WARM if k % 2 else "ffb6df", glow=(k / 8.0, TWINKLE)).move(0, -2.62, 6.4).turn("z", a))
    prof = [(0, 10.6), (12.4, 10.6), (12.9, 10.9), (12.9, 11.6), (10.0, 13.3), (6.4, 14.8), (3.2, 16.9), (1.7, 18.6), (0, 18.7)]
    t.append(lathe(prof, 32, col=lambda i, j: CREAM if i < 1 else (GOLD if i in (1, 2) else ([PINK, CREAM][(j // 2) % 2]))))
    t.append(fringe(12.7, 10.9, 32, VIO, GOLD, 1.5))
    t.append(bulbs(circle(13.0, 48, 11.25), 0.3, [WARM, "9ff5ff"]))
    for k in range(8):
        a = TAU * k / 8
        t.append(bulbs([(math.cos(a) * r, math.sin(a) * r, z + 0.25) for r, z in ((10.0, 13.3), (8.2, 14.1), (6.4, 14.8), (4.8, 15.9), (3.2, 16.9))], 0.22, WARM, phase=lambda i, n: i / 5.0))
    t += [ball(1.3, 16, col=GOLD).move(0, 0, 19.4), pillow_star(2.2, 0.9, 0.5, col=GOLD).move(0, 0, 21.8), bulbs([(0, -0.5, 21.8), (0, 0.5, 21.8)], 0.5, WARM, STEADY)]
    done("carousel_top", t, reach=3.5)
    # somebody to ride on: a round narwhal
    n = [ball(1.0, 18, col=lambda i, j: CREAM if i < 3 else "ffffff", dye=lambda i, j: 0.0 if i < 3 else 1.0).size(0.95, 1.55, 0.95)]
    n.append(sweep([(0, 1.2, 0.0), (0, 1.75, 0.18), (0, 2.1, 0.6), (0, 2.25, 1.0)], [0.55, 0.36, 0.22, 0.12], 10, col="ffffff", dye=1.0))
    for s in (-1, 1):
        n.append(ball(0.5, 10, col="ffffff", dye=1.0).size(1.25, 0.55, 0.25).turn("y", -0.5 * s).move(0.45 * s, 2.3, 1.1))
        n.append(ball(0.5, 10, col="ffffff", dye=1.0).size(0.9, 0.5, 0.2).turn("y", 0.5 * s).move(1.05 * s, -0.25, -0.35))
        n.append(ball(0.14, 8, col="241a4a").size(0.6, 1, 1.3).move(0.72 * s, -0.95, 0.22))
        n.append(ball(0.13, 8, col="ff9ab8").size(0.5, 1, 0.8).move(0.8 * s, -0.8, -0.06))
    n.append(lathe([(0.22, 0), (0.17, 0.4), (0.11, 0.85), (0.05, 1.25), (0, 1.4)], 8, col=lambda i, j: GOLD if (i + j // 2) % 2 else CREAM).turn("x", 0.75).move(0, -1.25, 0.55))
    n += [box(0.95, 0.95, 0.22, 0.1, col=RED).move(0, 0.05, 0.92), ring(0.98, 0.07, 20, 6, col=GOLD).turn("x", math.pi / 2).move(0, 0.1, 0), capsule((0, 0.05, -1.3), (0, 0.05, 7.4), 0.1, 6, col=GOLD)]
    done("narwhal", n, reach=1.0, ground=None)


def swings():
    p = [tube(7.0, 6.4, 1.4, 32, 0.4, col=lambda i, j: TEAL if (j // 2) % 2 else CREAM), bulbs(circle(6.9, 28, 0.75), 0.28, WARM)]
    prof = [(3.2, 1.3), (3.4, 1.8), (2.3, 3.0), (2.0, 9.0), (2.6, 10.0), (2.0, 11.0), (1.9, 17.5), (2.8, 18.6)]
    p.append(lathe(prof, 20, col=lambda i, j: GOLD if i in (0, 1, 3, 4, 6) else [VIO, CREAM][(j // 2) % 2]))
    for k in range(5):
        a = TAU * k / 5
        p.append(bulbs([(math.cos(a) * 2.15, math.sin(a) * 2.15, z) for z in np.linspace(3.4, 8.6, 6)] + [(math.cos(a) * 2.02, math.sin(a) * 2.02, z) for z in np.linspace(11.6, 17, 6)], 0.24, ["9ff5ff", WARM][k % 2], phase=lambda i, n: 1 - i / 6.0))
    done("swing_stand", p, ground=0.0)
    t = [lathe([(0, 18.4), (9.4, 18.7), (9.8, 19.1), (9.6, 19.9), (6.5, 21.2), (3.5, 21.9), (2.4, 23.4), (1.0, 25.0), (0, 25.2)], 32, col=lambda i, j: CREAM if i == 0 else (GOLD if i in (1, 2) else [TEAL, CREAM][(j // 2) % 2])), fringe(9.6, 19.1, 24, PINK, CREAM, 1.3)]
    t += [bulbs(circle(9.85, 40, 19.5), 0.28, [WARM, "ff9ad2"]), ball(1.1, 14, col=PINK).move(0, 0, 25.8), bulbs([(0, 0, 27.2)], 0.6, WARM, STEADY)]
    done("swing_top", t, reach=3.0)
    c = [box(1.5, 1.3, 0.35, 0.15, col="ffffff", dye=1.0).move(0, 0, -7.6), box(1.5, 0.3, 1.3, 0.14, col="ffffff", dye=1.0).move(0, 0.55, -7.0)]
    c += [capsule((x, y, -7.4), (0, 0, 0), 0.05, 4, col=CREAM) for x in (-0.7, 0.7) for y in (-0.5, 0.5)]
    done("swing_chair", c, reach=0.9)


def tent():
    n = 24
    wall = [(8.0, 0), (8.2, 0.4), (7.9, 6.4)]
    roof = [(9.3, 6.2), (9.4, 6.6), (7.0, 8.2), (4.9, 9.9), (3.0, 12.2), (1.5, 14.9), (0.6, 17.0), (0, 17.2)]
    dye = lambda i, j: 1.0 if (j // 2) % 2 else 0.0
    p = [lathe(wall, n, col=stripes("ffffff", CREAM, 2), dye=dye), lathe([(0, 6.2)] + roof, n, col=lambda i, j: CREAM if i == 0 else ["ffffff", CREAM][1 - (j // 2) % 2], dye=lambda i, j: 0.0 if i == 0 else dye(i, j))]
    p.append(fringe(9.3, 6.5, 24, GOLD, CREAM, 1.3))
    p.append(bulbs(circle(9.55, 32, 6.75), 0.26, WARM))
    for k in range(6):
        a = TAU * (k + 0.5) / 6
        p.append(bulbs([(math.cos(a) * (r + 0.1), math.sin(a) * (r + 0.1), z + 0.3) for r, z in roof[2:6]], 0.22, "9ff5ff", TWINKLE, phase=lambda i, m: (i * 0.37 + k * 0.2) % 1))
    # the way in: warm light and two pulled-back curtains
    gate = [(-2.3, 0), (2.3, 0), (2.3, 3.2)] + [(2.3 * math.cos(t), 3.2 + 1.9 * math.sin(t)) for t in np.linspace(0.3, math.pi - 0.3, 7)] + [(-2.3, 3.2)]
    p.append(slab(gate[::-1], 0.5, 0.0, col="ffc45e", glow=(0, STEADY)).move(0, -7.95, 0.1))
    for s in (-1, 1):
        p.append(sweep([(s * 0.3, -8.4, 5.2), (s * 1.5, -8.5, 4.2), (s * 2.3, -8.5, 2.6), (s * 2.55, -8.4, 0.1)], [0.35, 0.55, 0.42, 0.7], 8, col=GOLD))
    p += pennant(17.0, PINK, 3.0)
    done("tent", p, ground=0.0)


def booth():
    p = [box(6.4, 4.2, 0.5, 0.2, 1, col=VIO).move(0, 0, 0.25), box(6.0, 0.9, 1.9, 0.25, 1, col="ffffff", dye=1.0).move(0, -1.5, 1.3), box(6.4, 1.2, 0.3, 0.12, 1, col=CREAM).move(0, -1.6, 2.35), box(6.0, 0.3, 5.0, 0.12, 1, col=NAVY).move(0, 1.8, 2.8)]
    p += [capsule((x, y, 0.4), (x, y, 5.2), 0.16, 8, col=CREAM) for x in (-2.9, 2.9) for y in (-1.8, 1.8)]
    for i in range(8):                                               # striped awning with a round belly
        x = -3.2 + (i + 0.5) * 0.8
        o = [(-2.9, 4.4), (-2.6, 5.15), (-1.8, 5.7), (0, 6.2), (2.0, 6.35), (2.0, 6.05), (0, 5.9), (-1.8, 5.4), (-2.55, 4.5)]
        p.append(slab(o[::-1], 0.82, 0.0, col="ffffff" if i % 2 else CREAM, dye=float(i % 2)).turn("z", math.pi / 2).move(x, 0, 0))
        p.append(tube(0.41, 0.41, 0.14, 12, col="ffffff" if i % 2 else CREAM, dye=float(i % 2)).turn("x", math.pi / 2).move(x, -2.82, 4.42))
    # prizes on two shelves
    for z in (2.9, 4.1):
        p.append(box(5.4, 0.7, 0.14, 0.05, 1, col=CREAM).move(0, 1.3, z))
    for i in range(6):
        c = SWEET[i]
        x = -2.2 + i * 0.9
        p.append(ball(0.36, 8, col=c).move(x, 1.25, 3.3))
        p += [ball(0.13, 5, col=c).move(x + s * 0.24, 1.25, 3.62) for s in (-1, 1)]
        p.append(pillow_star(0.42, 0.25, 0.5, col=SWEET[(i + 3) % 6]).move(x + 0.2, 1.25, 4.6))
    p += [pillow_star(1.25, 0.5, 0.5, col=GOLD, glow=(0, STEADY)).move(0, -1.2, 7.3), bulbs(line((-3.1, -2.95, 4.95), (3.1, -2.95, 4.95), 9), 0.17, WARM), bulbs([(0, 1.2, 5.4), (-2, 1.2, 5.4), (2, 1.2, 5.4)], 0.25, WARM, STEADY)]
    done("booth", p, ground=0.0, spill=4.0)


# ------------------------------------------------------------------ the roller coaster (same track formula in scripts/worlds/fair.gd)

def track(u):
    """A closed loop beside the course; u runs from 0 to 1."""
    a = TAU * u
    x = 9.0 * math.sin(a) + 4.0 * math.sin(3 * a + 0.6)
    y = 62.0 * math.cos(a) + 3.0 * math.sin(2 * a)
    z = 15.0 + 8.5 * math.sin(3 * a + 1.1) + 4.2 * math.sin(5 * a + 0.4) + 1.4 * math.cos(a)
    return np.array((x, y, z))


def coaster():
    n = 220
    P = np.array([track(i / n) for i in range(n)])
    T = np.roll(P, -1, 0) - np.roll(P, 1, 0)
    T /= np.linalg.norm(T, axis=1, keepdims=True)
    S = np.cross(T, (0, 0, 1.0))
    S /= np.linalg.norm(S, axis=1, keepdims=True)
    U = np.cross(S, T)
    p = [sweep(P - U * 0.75, 0.42, 7, col=lambda i, j: VIO, closed=True)]
    for s in (-1, 1):
        p.append(sweep(P + S * 0.95 * s, 0.17, 5, col=lambda i, j: PINK if (i // 5) % 2 else CREAM, closed=True))
    for i in range(0, n, 2):
        p.append(capsule(P[i] - S[i] * 1.0 - U[i] * 0.1, P[i] + S[i] * 1.0 - U[i] * 0.1, 0.11, 4, col=GOLD))
        p.append(capsule(P[i] - U[i] * 0.8, P[i] - U[i] * 0.05, 0.13, 4, col=GOLD))
    for i in range(0, n, 11):                                         # candy-cane legs
        top = P[i] - U[i] * 0.95
        h = top[2]
        m = max(4, int(h / 1.1))
        p.append(lathe([(0.75 if k == 0 else 0.42, h * k / m) for k in range(m + 1)], 8, col=lambda a, b: RED if (a + b // 2) % 3 == 0 else CREAM).move(top[0], top[1], 0))
        p.append(ball(1.0, 10, col=TEAL).size(1, 1, 0.5).move(top[0], top[1], 0.1))
    p.append(bulbs([tuple(P[i] + S[i] * 1.2 * s) for i in range(0, n, 4) for s in (-1, 1)], 0.2, [WARM, "ff9ad2", "9ff5ff"], phase=lambda i, m: (i // 2) / 6.0))
    done("coaster", p, reach=4.0, spill=5.0)
    c = [box(1.9, 2.6, 1.0, 0.4, 3, col="ffffff", dye=1.0).move(0, 0, 0.75), box(1.5, 0.35, 1.1, 0.16, col=NAVY).move(0, 0.75, 1.55), box(1.5, 1.4, 0.3, 0.1, col=NAVY).move(0, 0.0, 1.2), capsule((-0.75, -0.55, 1.75), (0.75, -0.55, 1.75), 0.1, 6, col=GOLD)]
    c += [tube(0.32, 0.32, 0.26, 10, 0.06, col=GOLD).turn("y", math.pi / 2).move(x - 0.13, y, 0.3) for x in (-0.98, 0.98) for y in (-0.8, 0.8)]
    c += [capsule((x, 0.15, 1.6), (x, 0.15, 2.15), 0.42, 10, col=q) for x, q in ((-0.45, "ffffff"), (0.45, GOLD))]
    c += [ball(0.07, 6, col="241a4a").size(1, 0.6, 1.5).move(x + e, -0.25, 2.12) for x in (-0.45, 0.45) for e in (-0.13, 0.13)]
    done("coaster_car", c, reach=0.9)


# ------------------------------------------------------------------ sweets

def sweets():
    # a swirl on a stick: straight slices, then twisted
    prof = [(0, -0.55), (0.6, -0.6), (1.2, -0.62), (1.8, -0.65), (2.4, -0.66), (3.0, -0.65), (3.6, -0.61), (4.2, -0.55), (4.7, -0.45), (5.1, -0.3), (5.35, 0.0)]
    slice_ = lambda i, j: "ffffff" if (j // 4) % 2 else CREAM
    dyed = lambda i, j: float((j // 4) % 2)

    def twist(V):
        a = np.hypot(V[:, 0], V[:, 1]) * 0.42
        x, y = V[:, 0].copy(), V[:, 1].copy()
        V[:, 0], V[:, 1] = x * np.cos(a) - y * np.sin(a), x * np.sin(a) + y * np.cos(a)
        return V
    disc = join([lathe(prof, 48, col=slice_, dye=dyed), lathe([(r, -z) for r, z in prof[::-1]], 48, col=slice_, dye=dyed)]).warp(twist)
    p = [disc.turn("x", math.pi / 2).move(0, 0, 12.5), lathe([(0.45, k * 0.62) for k in range(13)], 8, col=lambda i, j: RED if (i + j // 2) % 4 == 0 else CREAM)]
    p += [slab([(0, 0), (1.9, 1.1), (1.9, -1.1)], 0.5, 0.15, col=GOLD).turn("y", 0.25).move(0.15, -0.55, 6.9), slab([(0, 0), (-1.9, -1.1), (-1.9, 1.1)], 0.5, 0.15, col=GOLD).turn("y", -0.25).move(-0.15, -0.55, 6.9), ball(0.55, 10, col=ORG).move(0, -0.6, 6.9)]
    p += cake(4.3, 1.5, "d98f5a", "fff1e0", 2)
    done("lolly", p, ground=-0.4)

    g = np.random.default_rng(3)
    puffs = []
    for k in range(20):                                    # big soft puffs around a round heart
        u = (k + 0.5) / 20
        a, z = k * 2.4, 1 - 2 * u
        q = math.sqrt(1 - z * z)
        puffs.append(((q * math.cos(a) * 3.5, q * math.sin(a) * 3.3, 10.0 + z * 3.4), g.uniform(1.45, 2.0)))

    def fluff(x, y, z):
        s = orb(x, y, z, (0, 0, 10.0), (3.7, 3.7, 4.0))
        for q, rr in puffs:
            s = smin(s, orb(x, y, z, q, rr), 0.35)
        a = np.arctan2(y, x)
        return s + 0.05 * np.sin(z * 2.4 + a * 3 + 1.3 * np.sin(a * 2 + z))
    b = thin(clay(fluff, (-5.4, -5.4, 4.2), (5.4, 5.4, 15.8), 0.22), 2000)
    tint(b, lambda v, n: (ramp(np.clip(0.55 + 0.42 * n[:, 2] + 0.03 * (v[:, 2] - 10), 0, 1), [(0, "e2d2f2"), (0.45, "f8f2ff"), (1, "ffffff")]), np.ones(len(v))))
    p = [b, lathe([(0.15, 0.6), (1.55, 6.9), (0, 6.9)], 16, col=stripes(CREAM, SKY))] + cake(3.3, 1.3, "8a5a3c", "ff9ccf", 5, 900)
    done("floss", p, ground=-0.4, reach=2.4, dark=0.55, sharp=70)

    # ice cream as tall as a house
    grid = lambda i, j: "e8a24e" if (i + j) % 2 else "f6c06d"
    p = [lathe([(0.3, 0)] + [(0.3 + 0.375 * k, 1.0 * k) for k in range(1, 13)], 24, col=lambda i, j: "f3b862" if (i + j // 2) % 2 else "d98f40"), ring(4.75, 0.55, 28, 8, col="e8a24e").move(0, 0, 12.0)]
    for z, rr, col in ((14.2, 4.9, PINK), (19.6, 4.1, CREAM), (24.2, 3.2, MINT)):
        s = ball(rr, 26, col=col)
        s.warp(lambda v: v * (1 + 0.035 * np.sin(v[:, [0]] * 2.1 + z) * np.sin(v[:, [1]] * 2.4) + 0.03 * np.sin(v[:, [2]] * 3)))
        p.append(s.move(0, 0, z))
        for k in range(11):                                          # it runs over the edge a little
            a = TAU * k / 11 + z
            p.append(ball(rr * 0.27, 9, col=col).size(1, 1, 1.0 + 0.8 * (k * 7 % 5) / 5).move(math.cos(a) * rr * 0.9, math.sin(a) * rr * 0.9, z - rr * 0.62))
    for k in range(26):
        z = g.uniform(0.15, 0.95)
        a = g.uniform(0, TAU)
        q = math.sqrt(1 - z * z)
        d = np.array((q * math.cos(a), q * math.sin(a), z))
        o = np.cross(d, g.normal(size=3))
        o /= np.linalg.norm(o)
        at = d * 3.25 + (0, 0, 24.2)
        p.append(capsule(at - o * 0.4, at + o * 0.4, 0.15, 5, col=SWEET[k % 6]))
    p += [ball(1.25, 16, col=RED).move(0, 0, 28.0), sweep([(0, 0, 29.1), (0.3, 0, 30.2), (1.1, 0, 31.2)], 0.12, 5, col="4aa860"), box(1.1, 0.8, 8.0, 0.2, col="f3b862").turn("y", 0.42).move(3.6, 0.6, 26.8), box(0.5, 1.0, 7.2, 0.1, col="8a4a2c").turn("y", 0.42).move(3.6, 0.6, 26.8)]
    p.append(tube(5.0, 4.2, 2.4, 28, 0.6, col=lambda i, j: PINK if (j // 2) % 2 else CREAM).move(0, 0, -0.8))
    done("icecream", p, ground=0.0)

    p = [lathe([(0, 0), (4.0, 0), (5.6, 9.4), (5.2, 9.4), (4.9, 7.6), (0, 7.6)], 32, col=lambda i, j: (RED if (j // 2) % 2 else CREAM) if i < 2 else CREAM)]
    c, r = [], []
    for k in range(60):
        a, q = k * 2.4, 4.7 * math.sqrt((k + 0.5) / 60)
        c.append((math.cos(a) * q, math.sin(a) * q, 9.2 + 2.6 * (1 - (q / 4.9) ** 2) + g.uniform(-0.3, 0.3)))
        r.append(g.uniform(0.75, 1.05))
    p += [lumps(c, r, 9, col=["fff6dc", "ffeab0", "ffdf8f"]), pillow_star(1.9, 0.6, 0.5, col=GOLD).turn("x", -0.17).move(0, -5.0, 5.2)]
    done("popcorn", p, ground=0.0)

    # a doughnut to float on, icing and all
    p = [ring(3.0, 1.45, 32, 12, col=lambda i, j: "ffffff" if j in range(1, 6) or (j in (0, 6) and (i * 5 // 7) % 2) else "eaa455", dye=lambda i, j: 1.0 if j in range(1, 6) or (j in (0, 6) and (i * 5 // 7) % 2) else 0.0)]
    for k in range(34):
        a, b = g.uniform(0, TAU), g.uniform(0.6, 2.4)
        q = 3.0 + 1.47 * math.cos(b)
        at = np.array((q * math.cos(a), q * math.sin(a), 1.47 * math.sin(b)))
        o = np.array((math.cos(a * 7), math.sin(a * 7), 0)) * 0.3
        p.append(capsule(at - o, at + o, 0.12, 4, col=[CREAM, GOLD, SKY, MINT, ORG][k % 5]))
    done("donut", p, reach=1.6)

    # a tea cup big enough for a hero
    p = [lathe([(0, 0), (10.5, 0.0), (12.0, 1.3), (11.7, 1.6), (9.0, 1.0), (0, 1.0)], 40, col=lambda i, j: GOLD if i == 2 else CREAM)]
    p.append(lathe([(3.6, 1.0), (4.0, 1.5), (4.0, 2.0), (6.6, 3.8), (8.2, 6.6), (8.7, 9.6), (8.9, 9.9), (8.5, 10.0), (8.1, 9.2), (7.4, 7.6), (0, 7.4)], 40, col=lambda i, j: GOLD if i in (0, 1, 5, 6) else ([PINK, CREAM][(j // 4) % 2] if i in (2, 3, 4) else "c9793a" if i >= 9 else CREAM)))
    p.append(sweep(curve([(8.0, 0, 8.4), (10.6, 0, 9.0), (12.2, 0, 7.4), (11.4, 0, 5.2), (9.2, 0, 4.4), (7.0, 0, 4.4)], 22), 0.7, 10, col=GOLD))
    p.append(bulbs(circle(11.85, 36, 1.55), 0.26, WARM))
    done("teacup", p, ground=0.0)


def small():
    # moon boats, lamps, lanterns, balloons
    a = np.linspace(-1.95, 1.95, 25)
    P = [(0, 5.2 * math.sin(t), 5.2 - 5.2 * math.cos(t)) for t in a]
    p = [sweep(P, 1.55 * np.sqrt(np.maximum(1 - (a / 2.0) ** 2, 0.004)) + 0.06, 14, col=GOLD).size(1.0, 1.0, 1.0).move(0, 0, -0.6)]
    p += [box(1.6, 1.8, 0.4, 0.15, col=VIO).move(0, 0, 1.1), capsule((0, 0, 1.0), (0, 0, 7.0), 0.13, 6, col=CREAM), pillow_star(1.15, 0.5, 0.5, col=WARM, glow=(0, STEADY)).turn("z", math.pi / 2).move(0, 0, 7.6)]
    for s in (-1, 1):
        p.append(bulbs([tuple(np.array((0, 0, 6.9)) * (1 - t) + np.array((0, 4.55 * s, 7.0)) * t - np.array((0, 0, 1.5 * math.sin(math.pi * t)))) for t in np.linspace(0.12, 0.94, 6)], 0.16, ["ff9ad2", "9ff5ff", WARM], TWINKLE))
    p.append(ball(0.16, 8, col="241a4a").size(0.4, 1, 1.4).move(1.45, -0.7, 0.55))
    p.append(ball(0.16, 8, col="241a4a").size(0.4, 1, 1.4).move(1.45, 0.7, 0.55))
    done("moonboat", p, reach=2.0)

    m = 14
    curve = [(0, 0, 0.4 + 0.55 * k) for k in range(m)] + [(1.5 - 1.5 * math.cos(t), 0, 7.6 + 1.5 * math.sin(t)) for t in np.linspace(0.3, math.pi, 9)]
    p = [sweep(curve, 0.32, 8, col=lambda i, j: RED if (i + j // 2) % 4 == 0 else CREAM), tube(1.0, 0.8, 0.6, 14, 0.15, col=GOLD), capsule((3, 0, 7.6), (3, 0, 7.0), 0.1, 6, col=GOLD), lathe([(0.35, 7.0), (0.9, 6.75), (0.9, 6.6), (0, 6.6)], 12, col=GOLD), ball(0.72, 12, col=WARM, glow=(0, STEADY)).move(3, 0, 6.2)]
    done("lamp", p, ground=0.0, spill=5.0)

    rib = [(0.72 + 0.62 * math.sin(math.pi * (0.12 + 0.76 * t)) ** 0.8 + (0.05 if i % 2 else -0.03), 3.1 * t) for i, t in enumerate(np.linspace(0, 1, 9))]
    p = [lathe(rib + [(0.4, 3.3), (0, 3.34)], 16, col=lambda i, j: mixc("ffe08a", "ff8a3d", min(1.0, i / 8.0)), glow=(0.0, STEADY)), ring(0.75, 0.09, 14, 5, col=GOLD)]
    done("sky_lantern", p, reach=1.0)
    done("star_balloon", [pillow_star(1.25, 0.95, 0.56, col="ffffff", dye=1.0)], reach=1.0, dark=0.35)

    # one length of fairy lights between two lamps, 26 m along the course
    rope = [(0, 26.0 * u, -3.4 * 4 * u * (1 - u)) for u in np.linspace(0, 1, 23)]
    done("garland", [sweep(rope, 0.06, 4, col=NAVY), bulbs([(x, y, z - 0.35) for x, y, z in rope[1:-1]], 0.3, [WARM, "ff9ad2", "9ff5ff", "ffc65c"], phase=lambda i, n: i / 7.0)], reach=1.0)

    # islands of boardwalk on fat posts, for everything to stand on
    for name, r in (("pier_big", 15.0), ("pier_small", 9.5)):
        k = 40
        # boards laid in rings, a white kerb, and a striped skirt
        tone = lambda i, j: mixc("f0b67e", "c9824f", ((j * 7 + i * 3) % 5) / 5.0) if (j + i) % 9 else "fff0dc"
        p = [lathe([(0, -0.9), (r - 0.3, -0.9), (r, -0.6), (r, -0.12)], k, col=lambda i, j: PINK if (j % 2) else "fff0dc"),
             lathe([(r - 0.05, -0.12), (r + 0.06, 0.14), (r - 0.55, 0.16), (r - 0.6, 0.0)], k, col="fff0dc")]
        rings_ = np.linspace(r - 0.6, 0, 7 if r > 12 else 5)
        for i in range(len(rings_) - 1):
            p.append(lathe([(rings_[i], 0.0), (rings_[i + 1] + (0.12 if i < len(rings_) - 2 else 0), 0.0)] + ([(rings_[i + 1], -0.09)] if i < len(rings_) - 2 else []), k, col=lambda a, j, i=i: "8a5233" if a else tone(i, j)))
        p += [tube(0.9, 0.8, 7.0, 10, col=lambda i, j: PINK if (j // 2) % 2 else CREAM).move(math.cos(q) * (r - 1.6), math.sin(q) * (r - 1.6), -7.6) for q in np.linspace(0, TAU, 9)[:-1]]
        p.append(bulbs(circle(r + 0.1, int(r * 2.4), -0.35), 0.24, [WARM, "ff9ad2"]))
        done(name, p, reach=4.0)


def shore():
    """The other side of the lake: gumdrop hills with icing, and the lights of the town between them."""
    for name, seed, humps in (("shore_a", 4, [(-70, 22, 26, PINK), (-38, 17, 38, VIO), (-10, 22, 24, ORG), (18, 18, 44, TEAL), (47, 23, 29, PINK), (76, 16, 20, GOLD)]),
                              ("shore_b", 6, [(-74, 17, 22, TEAL), (-46, 23, 32, ORG), (-14, 19, 46, PINK), (14, 21, 24, GOLD), (42, 19, 36, VIO), (72, 21, 23, SKY)])):
        g = np.random.default_rng(seed)
        parts = []
        for k, (x0, r, h, col) in enumerate(humps):
            y0 = g.uniform(-5, 5)
            n = 7 + k % 3

            def drop(x, y, z, r=r, h=h):
                d = np.sqrt(x * x + y * y * 1.5)
                return smax((d - r * np.sqrt(np.clip(1 - (np.maximum(z, 0) / h) ** 2.3, 0.0, 1))) * 0.7, z - h, 2.0)

            def coat(x, y, z, r=r, h=h, n=n, k=k):
                a = np.arctan2(y * 1.22, x)
                run = np.abs(np.sin(a * n / 2 + k)) ** 0.8 * (0.6 + 0.4 * np.sin(a * 2 + k * 2))
                return smax(drop(x, y, z) - 0.9, h * (0.66 - 0.34 * run) - z, 0.8)
            p = thin(clay(lambda x, y, z: smax(np.minimum(drop(x, y, z), coat(x, y, z)), -2.0 - z, 0.3), (-r - 3, -r - 2, -2.5), (r + 3, r + 2, h + 3), 1.05), 620)
            tint(p, lambda v, nn: pick(coat(*v.T) <= drop(*v.T) + 0.1, paint("fff1e4", len(v)), paint(col, len(v)) * (0.78 + 0.22 * np.clip(v[:, 2:3] / h, 0, 1))))
            parts.append(p.move(x0, y0, 0))
            for _ in range(10):
                a = g.uniform(math.pi, TAU)
                parts.append(ball(0.42, 5, 3, col=[WARM, "ff9ad2", "9ff5ff"][k % 3], glow=(g.uniform(0, 1), TWINKLE)).move(x0 + r * 1.02 * math.cos(a), y0 + r * 0.84 * math.sin(a), g.uniform(1.0, 5.0)))
        done(name, parts, reach=8.0, sharp=70, spill=3.0)


if __name__ == "__main__":
    out = sys.argv[sys.argv.index("--") + 1]
    fresh()
    for job in (ferris, carousel, swings, tent, booth, coaster, sweets, small, shore):
        job()
    print("TOTAL", total)
    export(os.path.abspath(out))
