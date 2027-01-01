"""Floors and big parts of the survival arenas, sized to fit the solid shapes in the scripts. All designs are original.

  blender -b --factory-startup --python tools/blender/world_arenas.py -- assets/worlds/arenas.glb

A part with dye 1 takes the colour the script asks for.
"""
import math
import os
import sys

import numpy as np

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from world_kit import *  # noqa: E402,F403
from sculpt import *  # noqa: E402,F403

argv = sys.argv[sys.argv.index("--") + 1:]
only = set(argv[1:])
total = 0
SHOW["on"] = True
SHOW["keep"] = {"floe_big", "floe_a", "floe_b", "lantern", "bank", "honey_cell"}
fresh()


def done(name, parts, **kw):
    global total
    if not only or name in only:
        total += finish(name, parts, **kw)


def hexagon(r, turn=0.0):
    return [(r * math.sin(TAU * i / 6 + turn), r * math.cos(TAU * i / 6 + turn)) for i in range(6)]


def twist(p, fn):
    """Turns every corner round the middle by fn(radius, height)."""
    d = np.linalg.norm(p.v[:, :2], axis=1)
    a = fn(d, p.v[:, 2])
    x, y = p.v[:, 0].copy(), p.v[:, 1].copy()
    p.v[:, 0], p.v[:, 1] = x * np.cos(a) - y * np.sin(a), x * np.sin(a) + y * np.cos(a)
    return p


def inside_out(p):
    p.f = [f[::-1] for f in p.f]
    return p


def hexes(rows, col, dye):
    """Six-sided prism from rows of (radius, height), corners towards +y and -y like the solid ones."""
    return lathe(rows, 6, col=col, dye=dye, turn=math.pi / 2)


# ================================================================== honeycomb
# a cell: soft edge all round, a shallow dish on top
done("cell", [hexes([(0, -0.40), (1.40, -0.40), (1.50, -0.30), (1.59, 0.26), (1.52, 0.38), (1.40, 0.40), (0, 0.40)],
                    col=lambda i, j: WHITE, dye=lambda i, j: [1.0, 1.0, 1.0, 0.72, 0.80, 1.0][i])], reach=0.5, sharp=25, dark=0.75)

# a cell full of honey: it holds longer
drops = []
for i in range(6):
    a = TAU * (i + 0.5) / 6 + math.pi / 2
    for s, long in ((-0.36, 0.30 + 0.12 * (i % 3)), (0.34, 0.50 - 0.13 * (i % 2))):
        x, y = 1.375 * math.cos(a) - s * math.sin(a), 1.375 * math.sin(a) + s * math.cos(a)
        drops.append(lathe([(0, 0.18 - long), (0.17, 0.32 - long), (0.12, 0.34)], 6, col="fff0cf", dye=1.0).move(x, y, 0))
done("honey_cell", [hexes([(0, -0.40), (1.36, -0.40), (1.46, -0.30), (1.55, 0.26), (1.59, 0.33), (1.56, 0.42), (1.44, 0.43), (1.38, 0.37), (0, 0.40)],
                          col=lambda i, j: "ffe9a6" if i < 3 else "fff0cf", dye=lambda i, j: 0.0 if i < 3 else 1.0),
                    ball(0.34, 8, 4, col="fff3c4").size(1, 0.62, 0.12).move(-0.62, 0.55, 0.40), ball(0.15, 6, 4, col="fff3c4").size(1, 0.8, 0.2).move(-0.10, 0.86, 0.40), *drops], reach=0.5, sharp=50, dark=0.75)

# ================================================================== spinning tops (floor radius 6.6, the tip far below in the water)
R = 6.6
prof = [(0, -10.6), (0.16, -10.5), (0.30, -8.9), (0.62, -8.6), (0.70, -8.2), (0.62, -7.9), (0.95, -7.4)]
n0 = len(prof) - 1
prof += [(1.7, -6.2), (2.7, -5.0), (3.9, -3.9), (5.1, -2.9), (5.9, -2.0), (6.25, -1.25)]
n1 = len(prof) - 1
prof += [(6.15, -1.05), (6.50, -0.95), (6.74, -0.70), (6.80, -0.42), (6.70, -0.16), (6.58, -0.02), (6.44, 0.0)]
n2 = len(prof) - 1
prof += [(5.7, 0.0), (4.9, 0.0), (3.2, 0.0), (2.5, 0.0), (0, 0.0)]


def top_col(i, j):
    if i < n0:
        return GOLD if i > 1 else "e8e4f2"
    if i < n1:
        return WHITE
    if i < n2:
        return WHITE if (j // 4) % 2 else GOLD
    return ["fffaf0", "ffffff", "fffaf0", "ffffff", "fffaf0"][i - n2] if (j // 8) % 2 else ["ffffff", "ffffff", "ffffff", "ffffff", "ffffff"][i - n2]


def top_dye(i, j):
    if i < n0:
        return 0.0
    if i < n1:
        return 1.0 if (j // 8) % 2 else 0.12
    if i < n2:
        return 0.0
    return {0: 0.30 if (j // 8) % 2 else 0.16, 1: 0.85, 2: 0.30 if (j // 8) % 2 else 0.16, 3: 0.85, 4: 0.20}[i - n2]


done("top", [twist(lathe(prof, 64, col=top_col, dye=top_dye), lambda d, z: -0.30 * np.clip(-z - 1.05, 0, 7))], reach=1.6, sharp=32)

# the springy cushion that fills the gap between four of them: eight fat lobes and a gold band
prof = [(0, -1.5), (1.6, -1.45), (2.35, -1.1), (2.60, -0.7), (2.72, -0.3), (2.70, 0.02), (2.50, 0.28), (2.05, 0.46), (1.5, 0.54), (0.9, 0.56), (0, 0.56)]
b = lathe(prof, 64, col=lambda i, j: PURPLE if i < 2 else (HOT if (j // 8) % 2 else CREAM))
b.warp(lambda v: v * np.column_stack([k := 1 - 0.055 * (1 - np.abs(np.sin(np.arctan2(v[:, 1], v[:, 0]) * 4)) ** 0.5) * (np.linalg.norm(v[:, :2], axis=1) > 1.2), k, np.ones(len(v))]))
done("cushion", [b], reach=0.9, sharp=70)

# ================================================================== turntable: a stage (radius 6, 1.2 high) in a ring of two parts
seg = 72
prof = [(5.2, -0.9), (5.75, -0.8), (5.80, 0.05), *fat(5.78, 0.08, 5.78, 0.52, 0.20, 6), *fat(5.78, 0.52, 5.78, 1.02, 0.20, 6)[1:], (5.92, 1.06), (5.96, 1.12), (5.90, 1.19), (5.74, 1.20)]
k = len(prof) - 1
prof += [(5.0, 1.20), (4.6, 1.20), *[(4.6 - 0.46 * n, 1.20) for n in range(1, 10)], (0, 1.20)]
swirl = lambda i, j: (j // 9) % 2
stage = lathe(prof, seg, col=lambda i, j: (PURPLE if i < 2 else ((HOT if (j // 6) % 2 else CREAM) if i < k - 4 else GOLD)) if i < k else (WHITE if i == k + 1 else ("ffd3ea" if swirl(i, j) else "fff6e4")),
              dye=0.0)
lamps = bulbs(circle(5.98, 36, 1.12), 0.13, kind=CHASE, phase=lambda i, n: i / 6 % 1)
twist(stage, lambda d, z: np.where(z > 1.199, 0.34 * np.clip(4.6 - d, 0, 5), 0.0))
done("stage", [stage, lamps], reach=1.0, sharp=32, spill=1.6)

prof = [(5.9, -0.55), (5.9, 0.0), (6.6, 0.0), (7.4, 0.0), (9.0, 0.0), (9.8, 0.0), (10.30, 0.0), (10.40, -0.06), (10.44, -0.25), (10.35, -0.60), (9.6, -1.6), (7.0, -2.8), (4.5, -3.2), (0, -3.2)]
done("ring_in", [inside_out(lathe(prof, seg, col=lambda i, j: (["e8e2ff", "ffffff"][(j // 6) % 2] if i in (1, 3, 5) else ("b9a4ff" if i in (2, 4) else (GOLD if i in (6, 7, 8) else (BLUE if (j // 6) % 2 else "2f7fe0"))))))], reach=1.2, sharp=32)
prof = [(10.56, -0.62), (10.50, -0.25), (10.54, -0.06), (10.64, 0.0), (11.3, 0.0), (12.1, 0.0), (13.6, 0.0), (14.45, 0.0), (14.70, -0.05)]
k2 = len(prof) - 1
prof += [*fat(14.80, -0.10, 14.70, -0.95, 0.28, 8), (13.9, -1.15), (11.4, -1.15), (10.56, -0.62)]
done("ring_out", [inside_out(lathe(prof, seg, dye=lambda i, j: 0.85 if i == 4 or i == 6 else (0.10 if i in (3, 5) else (1.0 if i >= k2 and i < k2 + 7 and (j // 3) % 2 else 0.0)),
                        col=lambda i, j: GOLD if i < 3 else ((["fff1f7", WHITE][(j // 6) % 2] if i in (3, 5) else WHITE) if i <= k2 else (CREAM if i < k2 + 7 and not (j // 3) % 2 else (WHITE if i < k2 + 7 else PURPLE)))))], reach=1.0, sharp=32)

# ================================================================== rafts
done("raft_ring_small", puffs(circle(8.30, 24), 0.66, cols=(BLUE, WHITE), sides=12, steps=5, thin=0.84), reach=1.0)
done("raft_ring_pink", puffs(circle(8.30, 24), 0.66, cols=(HOT, WHITE), sides=12, steps=5, thin=0.84), reach=1.0)


def rounded(a, b, r, n=6, z=0.0):
    out = []
    for cx, cy, a0 in ((a - r, b - r, 0), (-a + r, b - r, 1), (-a + r, -b + r, 2), (a - r, -b + r, 3)):
        out += [(cx + r * math.cos((a0 + i / n) * math.pi / 2), cy + r * math.sin((a0 + i / n) * math.pi / 2), z) for i in range(n + 1)]
    return out


def even(line, n):
    """n points at the same distance from each other along a closed line."""
    P = np.array(line + line[:1], float)
    d = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))])
    t = np.linspace(0, d[-1], n, endpoint=False)
    return [tuple(np.interp(x, d, P[:, i]) for i in range(3)) for x in t]


# the boat: 27 x 17, planks across, a fat fender all round, stripes that show the lanes of the barrels
A, B, C = 13.5, 8.5, 3.0
deck = slab([(x, y) for x, y, _z in rounded(A, B, C)][::-1], 0.6, 0.06, 1, col="ffdca6").turn("x", -math.pi / 2)
deck.v[:, 2] += 0.0 - deck.v[:, 2].max()
p = [deck, *puffs(even(rounded(A - 0.18, B - 0.18, C - 0.18), 36, ), 0.74, cols=("22b8a6", WHITE, ORANGE, WHITE), sides=12, steps=5, thin=0.84)]
for q in p[1:]:
    q.move(0, 0, -0.80)
for i in range(-5, 6):
    x = i * 2.3
    half = B - 0.55 - (0 if abs(x) < A - C else C - math.sqrt(max(0.0, C * C - (abs(x) - A + C) ** 2)))
    p.append(box(0.10, 2 * half, 0.03, 0.01, 1, col="e0a660").move(x, 0, 0.0))
for y in (-2.75, 2.75):
    for i in range(-6, 7):
        if abs(i * 1.9) < A - 1.2:
            p.append(box(0.95, 0.24, 0.03, 0.01, 1, col=WHITE if i % 2 else "22b8a6").move(i * 1.9, y, 0.006))
hull = slab([(x, y) for x, y, _z in rounded(A - 1.5, B - 1.5, C - 0.6)][::-1], 1.5, 0.5, 2, col=RED).turn("x", -math.pi / 2)
hull.v[:, 2] += -0.7 - hull.v[:, 2].max()
p.append(hull)
done("boat", p, reach=1.2, sharp=40)

# its wheelhouse: 3.0 x 3.0, 2.3 high, a chimney on top
p = [box(3.0, 3.0, 2.0, 0.42, 3, col=CREAM).move(0, 0, 1.0), box(3.3, 3.3, 0.36, 0.16, 2, col="22b8a6").move(0, 0, 0.18), box(3.5, 3.5, 0.42, 0.20, 2, col=ORANGE).move(0, 0, 2.15)]
for i in range(4):
    a = i * math.pi / 2
    for q in (ring(0.52, 0.13, 24, 8, col=GOLD), lathe([(0.5, -0.03), (0, 0.03)], 24, col="a9e4ff", glow=None)):
        p.append(q.turn("x", math.pi / 2).move(0, -1.52, 1.22).turn("z", a))
p.append(lathe([(0.62, 2.3), (0.60, 2.5), (0.52, 2.55), (0.50, 3.05), (0.50, 3.45), (0.50, 3.85), (0.60, 3.90), (0.60, 4.10), (0.42, 4.12), (0.40, 3.7), (0, 3.7)], 20, col=lambda i, j: [GOLD, GOLD, HOT, WHITE, HOT, GOLD, GOLD, GOLD, INK, INK][i]))
done("wheelhouse", p, reach=0.8, sharp=40)

# a barrel lying across the boat: along y, radius 0.8, 4.3 long, blown up between its hoops
prof = [(0, -2.15), (0.50, -2.15), (0.56, -2.06), (0.66, -2.15), (0.76, -2.06)]
m0 = len(prof)
for a, b in ((-2.02, -1.10), (-0.94, -0.06), (0.06, 0.94), (1.10, 2.02)):
    prof += [(0.72, a - 0.02), *fat(0.72, a, 0.72, b, 0.08, 6)[1:-1], (0.72, b + 0.02)]
    prof += [(0.79, b + 0.04)]
prof = prof[:-1] + [(0.76, 2.06), (0.66, 2.15), (0.56, 2.06), (0.50, 2.15), (0, 2.15)]


def on(i):
    return m0 <= i < len(prof) - 6 and abs(prof[i][0] - 0.79) > 0.001 and abs(prof[i + 1][0] - 0.79) > 0.001


b = lathe(prof, 24, col=lambda i, j: WHITE if on(i) else (GOLD if 3 < i < len(prof) - 5 or i in (2, 3, len(prof) - 5, len(prof) - 4) else CREAM), dye=lambda i, j: (1.0 if (j // 3) % 2 else 0.72) if on(i) else 0.0)
done("barrel", [b.turn("x", math.pi / 2)], reach=0.4, sharp=35)

# ================================================================== ice
ICE, ICE2, SNOW, SNOW2 = "8fc0f5", "6ea6ea", "f7fbff", "dbe9fb"


def floe(name, r, seed):
    """A flat piece of ice (radius r at the water line) with a soft rim of snow."""
    g = np.random.default_rng(seed)
    w = [g.uniform(0, TAU) for _ in range(3)]
    p = lathe([(0, -2.9), (r * 0.30, -2.75), (r * 0.62, -2.1), (r * 0.80, -1.2), (r * 0.93, -0.55), (r * 0.985, -0.30), (r + 0.02, -0.12), (r, 0.04), (r - 0.18, 0.13), (r - 0.42, 0.11), (r - 0.62, 0.02), (r - 0.74, 0.0), (r * 0.45, 0.0), (0, 0.0)], 56,
              col=lambda i, j: ICE2 if i < 2 else (ICE if i < 4 else (SNOW if i < 11 else "7fb0ee")))

    def edge(v):
        a = np.arctan2(v[:, 1], v[:, 0])
        d = np.linalg.norm(v[:, :2], axis=1)
        k = 1 + (0.012 * np.sin(5 * a + w[0]) + 0.012 * np.sin(8 * a + w[1])) * (d > r * 0.7) + (0.05 * np.sin(4 * a + w[2]) + 0.05 * np.sin(7 * a + w[0])) * (v[:, 2] < -0.4)
        v[:, 0] *= k
        v[:, 1] *= k
        v[:, 2] += (v[:, 2] > 0.05) * 0.04 * np.sin(9 * a + w[1])
        return v
    p.warp(edge)
    q = [p]
    for i in range(7):                                       # scratches of skates
        a, d = g.uniform(0, TAU), g.uniform(r * 0.6, r - 1.7) if i % 2 else g.uniform(1.0, r * 0.32)
        q.append(box(g.uniform(0.9, 1.7), 0.08, 0.02, 0.0, 1, col="a9cdf7").turn("z", g.uniform(0, TAU)).move(d * math.cos(a), d * math.sin(a), 0.005))
    done(name, q, reach=1.4, sharp=40)


floe("floe_big", 5.4, 3)
floe("floe_a", 4.7, 4)
floe("floe_b", 4.7, 9)

# the lantern in the middle of the round track: a stack of ice blocks, 7 at its foot, with a lamp room and a cap of snow
BL = ["a9d2fb", "bfe0ff", "94c3f6", "d5ecff"]
p = []
for t, (r, z, h, n) in enumerate([(6.75, 0.0, 1.35, 22), (6.35, 1.35, 1.35, 20), (5.35, 2.70, 1.25, 17), (4.25, 3.95, 1.2, 14), (3.10, 5.15, 1.15, 11)]):
    for i in range(n):
        a = TAU * (i + 0.5 * (t % 2)) / n
        w = TAU * r / n
        p.append(box(1.5, w * 0.985, h * 0.985, 0.16, 2, col=BL[(i * 5 + t * 3 + i // 3) % 4]).move(r - 0.75, 0, z + h / 2).turn("z", a))
    p.append(lathe([(r - 1.2, z + h - 0.10), (r - 0.4, z + h - 0.03), (r - 0.25, z + h + 0.10), (r - 0.5, z + h + 0.20), (max(0.0, r - 2.0), z + h + 0.22)], 40, col=SNOW))
p.append(lathe([(1.9, 6.35), (2.0, 6.45), (2.0, 6.65), (1.75, 6.75)], 24, col=GOLD))
p.append(lathe([(1.45, 6.7), (1.55, 7.0), (1.55, 8.3), (1.4, 8.6), (0, 8.6)], 24, col="ffe08a", glow=(0, STEADY)))
for i in range(6):
    a = TAU * i / 6
    p.append(capsule((1.72 * math.cos(a), 1.72 * math.sin(a), 6.7), (1.72 * math.cos(a), 1.72 * math.sin(a), 8.6), 0.13, 8, col=GOLD))
p.append(lathe([(0, 8.5), (2.15, 8.5), (2.45, 8.62), (2.5, 8.85), (2.2, 9.25), (1.5, 9.85), (0.7, 10.25), (0, 10.35)], 28, col=lambda i, j: SNOW2 if i < 2 else SNOW))
p.append(ball(0.36, 14, 8, col=GOLD).move(0, 0, 10.55))
for i in range(4):                                           # doors that glow, all shut
    a = TAU * i / 4 + 0.4
    arch = [(-0.75, 0), (0.75, 0), (0.75, 1.1)] + [(0.75 * math.cos(t), 1.1 + 0.75 * math.sin(t)) for t in np.linspace(0.3, math.pi - 0.3, 6)] + [(-0.75, 1.1)]
    p.append(slab(arch[::-1], 0.12, 0.0, col="ffc76a", glow=(0, STEADY)).move(0, -6.78, 0.12).turn("z", a))
    p.append(sweep([(-0.95, -6.76, 0)] + [(-0.95 * math.cos(t), -6.76, 1.1 + 0.95 * math.sin(t)) for t in np.linspace(0, math.pi, 9)] + [(0.95, -6.76, 0)], 0.17, 8, col=SNOW).turn("z", a))
done("lantern", p, reach=1.6, ground=0.0, spill=4.0, sharp=40)

# a bank of snow to jump over: 3.8 long (along x), 0.75 high
shape = lambda x, y, z: smin(brick(x, y, z, (0, 0, 0.16), (1.88, 0.52, 0.42), 0.40) + 0.05 * waves(x, y, z, 1.1, 5), stick(x, y, z, (-1.55, 0, 0.42), (1.55, 0, 0.42), 0.36) + 0.035 * waves(x, y, z, 0.8, 8), 0.25)
b = thin(clay(shape, (-2.2, -0.9, -0.05), (2.2, 0.9, 1.1), 0.11), 900)
tint(b, lambda v, n: ramp(np.clip(v[:, 2] / 0.8, 0, 1), [(0.0, "bcd6f7"), (0.45, SNOW2), (1.0, "ffffff")]))
done("bank", [b], reach=0.7, ground=0.0, sharp=70)

print("TOTAL", total)
export(os.path.abspath(argv[0]))
