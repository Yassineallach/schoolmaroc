"""The stage of the show: the champion's lift, the trophy and the drone that brings it, parachutes, light pylons and the plates
of the grandstand. All designs are original.

  blender -b --factory-startup --python tools/blender/world_show.py -- assets/worlds/show.glb
"""
import math
import os
import sys

import numpy as np

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from world_kit import *  # noqa: E402,F403

NAVY2, GOLD, DEEP, LIGHT = "323878", "ffc22e", "20244c", "e8f4ff"
argv = sys.argv[sys.argv.index("--") + 1:]
total = 0
fresh()


def done(name, parts, **kw):
    global total
    total += finish(name, parts, **kw)


def cut_star(r, inner, thick, light="fff08a", dark="ffb82e"):
    """A star with ten facets on each side, like a cut stone, in the x-z plane."""
    v, f, c = [(0, -thick, 0), (0, thick, 0)], [], []
    n = 10
    for i in range(n):
        q = r if i % 2 == 0 else r * inner
        a = TAU * i / n
        v += [(q * math.sin(a), -thick * 0.22, q * math.cos(a)), (q * math.sin(a), thick * 0.22, q * math.cos(a))]
    for i in range(n):
        j = (i + 1) % n
        a0, a1, b0, b1 = 2 + 2 * i, 3 + 2 * i, 2 + 2 * j, 3 + 2 * j
        f += [(0, a0, b0), (1, b1, a1), (a0, a1, b1, b0)]
        c += [light if i % 2 == 0 else dark, dark if i % 2 == 0 else light, "e8930f"]
    return Part(v, f, c)


def arc(r, a0, a1, thick, n=18, **kw):
    """A tapering piece of ring in the x-z plane, from a0 to a1 (0 = up)."""
    pts = [(r * math.sin(a), 0, r * math.cos(a)) for a in np.linspace(a0, a1, n)]
    return sweep(pts, [thick * (0.25 + 0.75 * math.sin(math.pi * u) ** 0.7) for u in np.linspace(0, 1, n)], 10, **kw)


# ------------------------------------------------------------------ the trophy: a cut star between two crescents on a plinth
p = [cut_star(0.60, 0.46, 0.20).move(0, 0, 0.06)]
for s in (-1, 1):
    p.append(arc(0.68, s * 0.30, s * 2.55, 0.062, col="ffe066").move(0, 0, 0.02))
    p.append(arc(0.79, s * 0.95, s * 2.60, 0.045, col="ff9d2e").move(0, 0, 0.0))
p.append(lathe([(0, -0.72), (0.30, -0.72), (0.33, -0.70), (0.33, -0.62), (0.30, -0.60), (0.25, -0.58), (0.22, -0.48), (0.24, -0.46), (0.24, -0.42), (0.15, -0.40), (0.12, -0.34), (0, -0.32)], 8,
               col=lambda i, j: NAVY if i < 6 else GOLD))
p.append(lathe([(0.335, -0.69), (0.345, -0.68), (0.345, -0.64), (0.335, -0.63)], 8, col=GOLD))
done("trophy", p, reach=0.25, sharp=24)

# ------------------------------------------------------------------ the drone that brings it: origin where its claw holds on, looks to -y
p = [lathe([(0, 0.30), (0.34, 0.30), (0.50, 0.38), (0.54, 0.50), (0.48, 0.62), (0.30, 0.70), (0, 0.72)], 8, col=lambda i, j: GOLD if i == 3 else (NAVY if i < 3 else NAVY2), turn=TAU / 16),
     lathe([(0.50, 0.44), (0.56, 0.45), (0.56, 0.49), (0.50, 0.50)], 8, col=LIGHT, glow=(0, STEADY), turn=TAU / 16),
     lathe([(0.14, 0.71), (0.12, 0.78), (0, 0.79)], 10, col=HOT, glow=(0.3, TWINKLE))]
for sx in (-1, 1):
    for sy in (-1, 1):
        x, y = sx * 0.92, sy * 0.70
        p += [sweep([(sx * 0.36, sy * 0.28, 0.52), (sx * 0.62, sy * 0.48, 0.60), (x, y, 0.60)], 0.055, 8, col=STEEL),
              ring(0.43, 0.045, 28, 8, col=GOLD if sy < 0 else HOT).move(x, y, 0.66), lathe([(0, 0.50), (0.08, 0.52), (0.09, 0.62), (0, 0.64)], 10, col=NAVY).move(x, y, 0)]
    p.append(sweep([(sx * 0.10, 0, 0.32), (sx * 0.20, 0, 0.16), (sx * 0.13, 0, 0.0), (sx * 0.04, 0, -0.03)], 0.035, 7, col=STEEL))
done("drone", p, reach=0.3)
p = [lathe([(0, -0.02), (0.06, 0), (0.05, 0.05), (0, 0.06)], 10, col=GOLD)]
for a in (0, math.pi):
    p.append(slab([(0.03, -0.028), (0.20, -0.05), (0.39, -0.035), (0.39, 0.02), (0.16, 0.045), (0.03, 0.028)], 0.016, 0, 1, col="aeb8ec").turn("x", -math.pi / 2 + 0.22).move(0, 0, 0.02).turn("z", a))
done("drone_rotor", p, reach=0.1)

# ------------------------------------------------------------------ the lift of the champion: three storeys of stage standing in the water, top at 0
prof = [(0, 0), (2.60, 0), (2.62, 0.05), (2.92, 0.05), (3.06, -0.04), (3.06, -0.24), (2.90, -0.34), (2.74, -0.38), (2.70, -1.50), (3.70, -1.52), (4.10, -1.55), (4.24, -1.66), (4.24, -1.90),
        (4.06, -2.02), (3.86, -2.06), (3.80, -3.40), (5.10, -3.42), (5.70, -3.46), (5.90, -3.58), (5.90, -3.92), (5.66, -4.10), (5.30, -4.20), (4.60, -6.0)]
stage = {0: "3f3a9a", 1: GOLD, 2: GOLD, 3: GOLD, 4: GOLD, 5: "d98f12", 6: NAVY, 7: "5a46d8", 8: NAVY2, 9: NAVY2, 10: "ff3f86", 11: "ff3f86", 12: "c22561", 13: NAVY, 14: "4336b0", 15: "3a3f8c", 16: "3a3f8c",
         17: "19c9a6", 18: "19c9a6", 19: "0f957b", 20: NAVY, 21: DEEP}
last = len(prof) - 2
paint_ = lambda i, j: ("6a55ee" if (i == 7 and (j // 4) % 2) else ("5144cc" if (i == 14 and (j // 4) % 2) else ("474da0" if i in (8, 15) and (j // 4) % 2 else stage[i])))
p = [lathe(prof[::-1], 64, col=lambda i, j: paint_(last - i, j))]
for r, z, n, kind in ((2.80, -0.36, 64, CHASE), (3.98, -2.05, 72, CHASE), (5.52, -4.16, 88, CHASE)):           # strips of light under every edge
    p.append(ring(r, 0.045, n, 6, col=LIGHT, glow=lambda i, j, n=n, kind=kind: (4 * i / n, kind)).move(0, 0, z))
p += [bolts(2.98, 24, 0.0, 0.05, col="fff0b8"), bolts(4.14, 24, -1.60, 0.06, col="ffd0e2"), bolts(5.78, 32, -3.48, 0.07, col="c9fff2")]
for i in range(8):                                                                                               # loudspeakers and lamps in turn
    a = TAU * (i + 0.5) / 8
    q = [box(0.96, 0.5, 1.04, 0.08, 2, col=DEEP).move(0, -3.86, -2.72)] + [t.move(0, -4.12, z) for z, r in ((-2.96, 0.33), (-2.42, 0.17)) for t in speaker(r)]
    p += [t.turn("z", a) for t in q]
    a = TAU * i / 8
    q = [t.turn("x", -0.75).move(0, -5.10, -2.98) for t in lamp(0.34, light="fff6d8")] + [box(0.12, 0.3, 0.5, 0.03, 1, col=STEEL).move(0, -4.95, -3.2)]
    p += [t.turn("z", a) for t in q]
for i in range(16):                                                                                              # bars of light on the upper drum
    a = TAU * (i + 0.5) / 16
    p.append(box(0.10, 0.06, 0.78, 0.02, 1, col=["ffd23f", "ff5a9e", "4fe0ff"][i % 3], glow=(i / 16 * 2, CHASE)).move(0, -2.75, -0.94).turn("z", a))
for i in range(6):                                                                                               # flame jets on the middle deck
    a = TAU * i / 6 + 0.26
    p += [lathe([(0.20, 0), (0.22, 0.06), (0.16, 0.12), (0.13, 0.34), (0.17, 0.38), (0.17, 0.44), (0.12, 0.44), (0.10, 0.30), (0, 0.30)], 14, col=lambda i, j: GOLD if i in (4, 5) else STEEL).move(3.62 * math.sin(a), -3.62 * math.cos(a), -1.52)]
p.append(cut_star(0.62, 0.46, 0.10).move(0, -3.98, -2.72))
p.append(cut_star(0.62, 0.46, 0.10).move(0, 3.98, -2.72))
done("lift", p, reach=1.6, sharp=30)

# one section of its column, and the plate everybody stands on (radius 1, floor at 0.2)
p = [lathe([(0.62, -1.40), (0.62, 0), (0.70, 0.02), (0.74, 0.06), (0.74, 0.16), (0.68, 0.20), (0, 0.20)], 28, col=lambda i, j: (["aeb8ec", "8d98d8"][(j // 2) % 2]) if i == 0 else (GOLD if i in (2, 3, 4) else NAVY))]
for i in range(7):
    a = TAU * i / 7
    p.append(box(0.07, 0.04, 1.0, 0.015, 1, col="8fe9ff", glow=(0, STEADY)).move(0, -0.62, -0.66).turn("z", a))
done("lift_column", p, reach=0.4)
p = [lathe([(0.0, -0.36), (0.42, -0.36), (0.50, -0.30), (0.84, -0.10), (0.98, -0.02), (1.02, 0.06), (1.02, 0.18), (0.98, 0.235), (0.90, 0.235), (0.885, 0.20), (0.62, 0.20), (0.58, 0.20), (0, 0.20)], 48,
           col=lambda i, j: NAVY if i < 4 else (GOLD if i < 9 else ("4a3fc0" if i == 9 else ("ffc22e" if i == 10 else "5a4bdc")))),
     ring(0.985, 0.028, 48, 6, col=LIGHT, glow=lambda i, j: (4 * i / 48, CHASE)).move(0, 0, -0.03)]
done("lift_plate", p, reach=0.35)

# a jet of fire, 1 high: only its shape, the game paints the flames
done("flame", [lathe([(0.10, 0.0), (0.17, 0.10), (0.23, 0.24), (0.24, 0.38), (0.20, 0.56), (0.13, 0.76), (0.05, 0.93), (0, 1.0)], 14, col="ffffff")], reach=0.1)

# ------------------------------------------------------------------ a parachute: the racer hangs at 0, the canopy opens above
G8 = 10
def gore(r, z, thin=0.0):
    pts = []
    for j in range(G8 * 4):
        u = (j % 4) / 4
        bulge = 1 + 0.05 * math.sin(math.pi * u) * (r / 1.25)
        a = TAU * j / (G8 * 4)
        pts.append(((r - thin) * bulge * math.cos(a), (r - thin) * bulge * math.sin(a), z - 0.10 * (r / 1.25) ** 3 * (1 - math.sin(math.pi * u)) + (-thin if thin else 0)))
    return pts
rows = [(0.10, 2.62), (0.42, 2.58), (0.76, 2.44), (1.04, 2.20), (1.20, 1.92), (1.25, 1.66)]
v, f, c, d = [], [], [], []
n = G8 * 4
for inside in (0, 1):
    for r, z in rows:
        v += gore(r, z, 0.04 * inside)
for s in (0, 1):
    o = s * len(rows) * n
    for i in range(len(rows) - 1):
        for j in range(n):
            k = (j + 1) % n
            q = (o + i * n + j, o + (i + 1) * n + j, o + (i + 1) * n + k, o + i * n + k)
            f.append(q if s == 0 else q[::-1])
            own = (j // 4) % 2 == 0
            band = i == 3
            c.append("ffc22e" if band else ("ffffff" if own else NAVY)); d.append(1.0 if own and not band else 0.0)
o = len(rows) * n
for j in range(n):
    k = (j + 1) % n
    e = (len(rows) - 1) * n
    f += [(e + j, o + e + j, o + e + k, e + k), (j, k, o + k, o + j)]
    c += [NAVY, NAVY]; d += [0.0, 0.0]
p = [Part(v, f, c, d)]
rim = gore(1.25, 1.66)
for j in range(0, n, 4):
    s = 1 if rim[j][0] >= 0 else -1
    p.append(sweep([rim[j], (s * 0.30, 0, 0.42)], 0.012, 4, col="dfe6ff"))
for s in (-1, 1):
    p.append(sweep([(s * 0.30, 0, 0.42), (s * 0.34, 0, 0.0)], 0.035, 6, col=GOLD))
done("chute", p, reach=0.6, sharp=50)

# ------------------------------------------------------------------ a pylon of light for the sides of every stage
p = [lathe([(0.62, -0.6), (0.62, 0.0), (0.56, 0.06), (0.34, 0.10), (0.30, 0.22), (0, 0.24)], 6, col=lambda i, j: NAVY if i < 3 else GOLD), truss((0, 0, 0.2), (0, 0, 5.2), 0.42, 0.045, 9, col=STEEL)]
p += [box(0.16, 0.10, 4.5, 0.03, 1, col="ffffff", dye=1.0, glow=(0, STEADY)).move(0, -0.27, 2.75), box(0.30, 0.10, 4.7, 0.03, 1, col=DEEP).move(0, -0.21, 2.75)]
p += [box(1.9, 0.34, 0.26, 0.06, 2, col=NAVY).move(0, 0, 5.30)]
for x in (-0.66, 0.0, 0.66):
    p += [t.turn("x", 0.35).move(x, -0.14, 5.62) for t in lamp(0.29, light="fff6d8")]
done("pylon", p, reach=0.7)

# ------------------------------------------------------------------ the plate a waiting racer stands on: its ring lights up red or green
p = [lathe([(0.0, -0.06), (0.60, -0.06), (0.70, 0.0), (0.70, 0.035), (0.665, 0.05), (0.56, 0.05), (0.54, 0.035), (0.0, 0.035)], 28, col=lambda i, j: NAVY if i < 5 else ("565fae" if i == 5 else "444c98")),
     lathe([(0.650, 0.049), (0.645, 0.058), (0.575, 0.058), (0.570, 0.049)], 28, col="ffffff", dye=1.0, glow=(0, STEADY))]
done("plate", p, reach=0.2)

print("EXPORT show", total, "triangles")
export(argv[0])
