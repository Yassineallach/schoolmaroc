"""What every world shares: clouds, spectators and their stand. All designs are original.

  blender -b --factory-startup --python tools/blender/world_common.py -- assets/worlds/common.glb
"""
import math
import os
import sys

import numpy as np

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from world_kit import *  # noqa: E402,F403
from sculpt import *  # noqa: E402,F403

CREAM, GOLD, INK = "fff3dc", "ffc93a", "2a1f4d"
argv = sys.argv[sys.argv.index("--") + 1:]
total = 0
fresh()


def done(name, parts, **kw):
    global total
    total += finish(name, parts, **kw)


# ------------------------------------------------------------------ clouds: heaped up, flat below

def cloud(name, puffs, seed, triangles=1500):
    def shape(x, y, z):
        s = melt([orb(x, y, z, c, r) for c, r in puffs], 0.35)
        g = np.random.default_rng(seed)
        for (cx, cy, cz), r in puffs:                      # small curls on the big heaps
            for _ in range(11):
                d = g.normal(size=3)
                d[2] = abs(d[2]) * 0.8 + 0.1
                d /= np.linalg.norm(d)
                s = smin(s, orb(x, y, z, (cx + d[0] * r * 0.86, cy + d[1] * r * 0.86, cz + d[2] * r * 0.86), r * 0.36), 0.12)
        return smax(s, -0.10 - z, 0.9)
    lo = np.min([np.array(c) - r * 1.25 for c, r in puffs], 0)
    hi = np.max([np.array(c) + r * 1.25 for c, r in puffs], 0)
    p = thin(clay(shape, (lo[0], lo[1], -0.4), hi, 0.24), triangles)
    done(name, [tint(p, lambda v, n: paint("ffffff", len(v)))], skin="cloud", sharp=80, reach=4.0)


cloud("cloud_a", [((-6.2, 0, 0.9), 2.4), ((-2.8, 0.5, 2.0), 3.6), ((1.4, -0.4, 3.2), 4.4), ((5.2, 0.4, 1.6), 3.2), ((8.0, 0, 0.6), 2.0)], 3)
cloud("cloud_b", [((-4.0, 0, 1.0), 2.6), ((-0.4, 0.3, 2.3), 3.7), ((3.6, -0.2, 1.2), 2.7)], 5, 1100)
cloud("cloud_c", [((-10.5, 0, 0.5), 2.0), ((-7.2, 0.4, 1.5), 3.0), ((-3.0, -0.4, 1.2), 2.7), ((1.0, 0.5, 2.6), 4.0), ((5.2, -0.3, 1.5), 3.1), ((9.2, 0.2, 0.6), 2.2)], 8, 1700)


# ------------------------------------------------------------------ spectators: small cousins of the racers

def fan(name, arms, extra=(), triangles=380):
    def shape(x, y, z):
        body = smin(orb(x, y, z, (0, 0, -0.22), (0.47, 0.42, 0.44)), stick(x, y, z, (0, 0, -0.2), (0, 0, 0.36), 0.44, 0.39), 0.2)
        for s, (dx, dy, dz) in zip((-1, 1), arms):
            body = smin(body, stick(x, y, z, (s * 0.36, 0, 0.05), (s * (0.36 + dx), dy, 0.05 + dz), 0.13, 0.155), 0.12)
            body = smin(body, orb(x, y, z, (s * 0.2, -0.08, -0.62), (0.17, 0.23, 0.12)), 0.07)
        return body
    b = thin(clay(shape, (-1.1, -0.9, -0.8), (1.1, 0.7, 1.15), 0.05), triangles)
    tint(b, lambda v, n: (pick(v[:, 2] < -0.52, paint("d8d2ea", len(v)), paint("ffffff", len(v))), np.ones(len(v))))
    p = [b]
    for s in (-1, 1):
        p.append(ball(0.1, 7, 4, col=INK).size(0.62, 0.42, 1.25).move(s * 0.135, -0.385, 0.33))
        p.append(ball(0.028, 5, 3, col="ffffff").move(s * 0.135 + 0.02, -0.432, 0.39))
    done(name, p + list(extra), reach=0.6, dark=0.5, sharp=70)


UP = (0.24, -0.05, 0.52)
fan("fan_a", [UP, UP])
fan("fan_b", [(0.34, -0.16, -0.02), (0.20, -0.05, 0.55)],
    [capsule((0.56, -0.06, 0.45), (0.62, -0.10, 1.35), 0.025, 5, col=CREAM), slab([(0, 0), (0, -0.42), (0.62, -0.21)], 0.04, 0.0, col=GOLD).move(0.62, -0.1, 1.34)])
fan("fan_c", [(0.10, -0.42, 0.12), (0.10, -0.42, 0.12)],
    [lathe([(0.41, 0.52), (0.60, 0.53), (0.60, 0.57), (0.40, 0.62), (0.36, 0.80), (0.24, 0.90), (0, 0.92)], 16, col=lambda i, j: "ff6f61" if i == 3 else CREAM)])
BEANIE = [lathe([(0.42, 0.46), (0.45, 0.50), (0.45, 0.60), (0.41, 0.63), (0.38, 0.78), (0.24, 0.93), (0, 0.98)], 14, col=lambda i, j: CREAM if i < 3 else "ff5a68"), ball(0.13, 8, 5, col=CREAM).move(0, 0, 1.05),
          ring(0.455, 0.085, 14, 5, col="4f9dff").size(1, 0.95, 1.2).move(0, 0, 0.03), box(0.15, 0.09, 0.4, 0.04, 1, col="4f9dff").move(0.2, -0.50, -0.16)]
fan("fan_w", [UP, (0.20, -0.05, 0.55)], BEANIE)
fan("fan_v", [(0.10, -0.42, 0.12), UP], [BEANIE[2].copy(), BEANIE[3].copy(), *[ball(0.15, 8, 5, col=CREAM).move(s * 0.43, 0, 0.32) for s in (-1, 1)], sweep([(0.44 * math.cos(t), 0, 0.32 + 0.44 * math.sin(t)) for t in np.linspace(0.1, math.pi - 0.1, 9)], 0.04, 5, col=INK)])


# ------------------------------------------------------------------ the stand: one seat wide, three rows deep

p = []
for r in range(3):
    y, z = 2.0 * r, float(r)
    p.append(box(1.302, 2.05, 0.5, 0.12, 1, col=CREAM).move(0, y, z + 0.25))
    p.append(slab([(-0.651, -0.3), (0.651, -0.3), (0.651, 0.3), (-0.651, 0.3)], 0.1, 0.0, col="c9b6f2").move(0, y - 0.82, z - 0.28))
    p.append(box(1.06, 0.12, 0.42, 0.10, 1, col="ffffff", dye=1.0).move(0, y - 0.86, z - 0.22))
    # the seat: a scooped shell

    def shell(x, y_, z_, oy=y, oz=z):
        out = brick(x, y_, z_, (0, oy + 0.62, oz + 0.92), (0.54, 0.24, 0.44), 0.2)
        return smax(out, -orb(x, y_, z_, (0, oy + 0.1, oz + 0.98), (0.52, 0.60, 0.62)), 0.08)
    c = thin(clay(shell, (-0.6, y + 0.3, z + 0.4), (0.6, y + 0.95, z + 1.45), 0.05), 100)
    c.d = [1.0] * len(c.f)
    p.append(c)
# seen from behind: striped cushions over a cream plinth
p.append(box(1.302, 0.34, 3.1, 0.15, 1, col="ffffff", dye=1.0).move(0, 5.05, 1.85))
p.append(box(1.302, 0.42, 1.3, 0.15, 1, col=CREAM).move(0, 5.05, -0.3))
p.append(box(1.302, 0.5, 0.34, 0.15, 1, col=CREAM).move(0, 5.05, 3.45))
o = [(-0.651, 0.0), (0.651, 0.0)] + [(0.651 * math.cos(t), -0.42 * math.sin(t)) for t in np.linspace(0, math.pi, 9)][1:-1]
p.append(slab(o[:2] + o[2:], 0.12, 0.0, col="ffffff", dye=1.0).move(0, -1.0, -0.48))
done("stand_seat", p, reach=1.2, sharp=45)

o = [(-1.35, -0.95), (-1.35, 0.75), (-1.05, 1.0), (0.55, 1.05), (0.8, 1.3), (0.85, 1.75), (1.1, 2.0), (2.55, 2.05), (2.8, 2.3), (2.85, 2.75), (3.1, 3.0), (4.6, 3.05), (4.9, 3.3), (4.95, 3.8), (5.2, 4.0), (5.45, 3.8), (5.5, -0.95)]
cheek = slab(o, 0.55, 0.16, 2, col="ffffff", dye=1.0).turn("z", math.pi / 2)
inner = slab([(-1.0, -0.6), (-1.0, 0.5), (0.95, 0.72), (1.15, 1.6), (2.95, 1.72), (3.15, 2.6), (5.1, 2.75), (5.1, -0.6)], 0.66, 0.05, 1, col=CREAM).turn("z", math.pi / 2)
pole = [capsule((0, 5.1, 3.5), (0, 5.1, 7.4), 0.09, 7, col=CREAM), ball(0.2, 10, col=GOLD).move(0, 5.1, 7.5)]
v, f, c = [], [], []
n = 9
for i in range(n + 1):                                     # a long flag in the wind
    u = i / n
    for w in (0, 1):
        v.append((0.09 + 0.10 * math.sin(u * 7), 5.1 - u * 2.7, 7.3 - w * 1.25 * (1 - 0.55 * u) - 0.35 * u + 0.12 * math.sin(u * 6)))
for i in range(n):
    q = (2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2)
    f += [q]
    c += ["ffffff"]
flag = Part(v, f, c, 1.0)
back = flag.copy().move(0.03, 0, 0)
back.f = [q[::-1] for q in back.f]
done("stand_end", [cheek, inner, *pole, flag, back, ball(0.34, 12, col=GOLD).move(0, -1.15, 1.3)], reach=1.5, sharp=45)

# ------------------------------------------------------------------ things on the courses; sizes fit the solid shapes in the scripts

# the head of a hammer, lying along y: a padded roll with thick rims
prof = [(0, -1.3), (0.50, -1.3), (0.62, -1.24), (0.80, -1.28), (0.95, -1.12), (0.96, -0.92), (0.86, -0.80)]
prof += [(0.86 + 0.09 * math.sin(math.pi * t), -0.80 + 1.6 * t) for t in np.linspace(0, 1, 9)[1:-1]]
prof += [(r, -z) for r, z in prof[:7][::-1]]
p = [lathe(prof, 24, col="ffffff", dye=lambda i, j: 1.0 if i < 5 or i >= len(prof) - 6 else float((j // 3) % 2)).turn("x", math.pi / 2)]
for s in (-1, 1):
    p.append(pillow_star(0.44, 0.16, 0.55, col=GOLD).turn("x", 0).move(0, s * 1.27, 0))
done("mallet", p, reach=0.8)

# a house for parcels: thick walls and a roof like a cushion
WIN = "8fdcff"


def walls(x, y, z):
    a = brick(x, y, z, (0, 0, 1.45), (1.93, 1.63, 1.55), 0.32)
    return smin(a, brick(x, y, z, (0, 0, 0.12), (2.02, 1.72, 0.20), 0.12), 0.1)


b = thin(clay(walls, (-2.4, -2.1, -0.3), (2.4, 2.1, 3.2), 0.13), 700)
tint(b, lambda v, n: pick(v[:, 2] < 0.36, paint("cdbfe6", len(v)), ramp(np.clip(v[:, 2] / 3, 0, 1), [(0, "f6e6d6"), (1, "fffaf0")])))
p = [b]
arch_ = lambda w, h: [(-w, 0), (w, 0), (w, h)] + [(w * math.cos(t), h + w * math.sin(t)) for t in np.linspace(0, math.pi, 9)][1:-1] + [(-w, h)]
p += [slab(arch_(0.74, 1.25), 0.22, 0.05, col=CREAM).move(0, -1.66, 0.28), slab(arch_(0.56, 1.22), 0.34, 0.06, col="e6e6e6", dye=1.0).move(0, -1.66, 0.28), ball(0.10, 8, 5, col=GOLD).move(0.34, -1.88, 1.1)]
p.append(box(1.7, 0.7, 0.24, 0.09, 1, col=CREAM).move(0, -1.9, 0.12))
for s in (-1, 1):
    p += [box(0.92, 0.18, 0.98, 0.10, 1, col=CREAM).move(s * 1.32, -1.64, 1.72), box(0.70, 0.24, 0.76, 0.06, 1, col=WIN).move(s * 1.32, -1.64, 1.72), box(0.07, 0.28, 0.76, 0.0, 1, col=CREAM).move(s * 1.32, -1.65, 1.72), box(0.70, 0.28, 0.07, 0.0, 1, col=CREAM).move(s * 1.32, -1.65, 1.72)]
    p.append(box(0.98, 0.30, 0.24, 0.08, 1, col="ffffff", dye=1.0).move(s * 1.32, -1.76, 1.10))
    p += [ball(0.13, 7, 4, col=["ff7ab8", GOLD, "ffffff"][k]).move(s * 1.32 + (k - 1) * 0.28, -1.78, 1.29) for k in range(3)]
done("cottage_wall", p, reach=1.6)


def roofing(x, y, z):
    t = np.clip((z - 2.72) / 2.1, 0, 1)
    k = 1 - 0.80 * t ** 1.08
    tile = 0.07 * np.abs(np.sin((z - 2.72) * math.pi / 0.46))
    side = smax((np.abs(x) - 2.50 * k) * 0.72, (np.abs(y) - 2.26 * k) * 0.72, 0.22) - tile
    return smax(side, smax(2.72 - z, z - 4.78, 0.1), 0.24)


b = thin(clay(roofing, (-2.9, -2.7, 2.5), (2.9, 2.7, 5.0), 0.085), 1500)
tint(b, lambda v, n: (paint("ffffff", len(v)) * (0.80 + 0.20 * np.abs(np.sin((v[:, 2:3] - 2.72) * math.pi / 0.46)) ** 0.5), np.ones(len(v))))
done("cottage_roof", [b, tube(0.16, 0.13, 0.7, 10, col=CREAM).move(0, 0, 4.6)], reach=1.6, sharp=70)

# a clipped hedge, 4.9 m long
spots = [((k - 2) * 0.86, 0, 0.5) for k in range(5)]


def hedge(x, y, z):
    s = melt([orb(x, y, z, c, 0.71) for c in spots], 0.16)
    return s - 0.045 * waves(x, y, z, 0.62, 3, 6)


b = thin(clay(hedge, (-2.7, -1.0, -0.4), (2.7, 1.0, 1.45), 0.09), 1000)
tint(b, lambda v, n: ramp(np.clip(0.30 + 0.42 * n[:, 2] + 0.30 * v[:, 2] + 0.22 * waves(v[:, 0], v[:, 1], v[:, 2], 0.5, 9, 5), 0, 1), [(0, "1c8a5c"), (0.55, "3cc47c"), (1, "8fe884")]))
g = np.random.default_rng(6)
p = [b]
for k in range(15):
    c = np.array(spots[k % 5])
    d = np.array([g.uniform(-0.5, 0.5), g.choice([-1, 1]) * g.uniform(0.4, 1), g.uniform(0.2, 1.0)])
    q = c + d / np.linalg.norm(d) * 0.73
    p.append(ball(0.105, 7, 4, col=["ff8cc6", "ffffff", GOLD][k % 3]).move(*q))
done("hedge", p, reach=0.9, sharp=80)

# a snowman to hide behind
b = thin(clay(lambda x, y, z: smin(smax(orb(x, y, z, (0, 0, 0.75), 1.04), -0.35 - z, 0.1), orb(x, y, z, (0, 0, 2.0), 0.71), 0.10), (-1.2, -1.2, -0.5), (1.2, 1.2, 2.9), 0.09), 700)
tint(b, lambda v, n: ramp(np.clip(n[:, 2] * 0.5 + 0.5, 0, 1), [(0, "a9c4fb"), (0.55, "e6efff"), (1, "ffffff")]))
p = [b, ring(0.60, 0.17, 20, 7, col="ff3d8b").size(1, 1, 0.95).move(0, 0, 1.52), box(0.34, 0.16, 0.85, 0.07, 1, col="ff3d8b").turn("x", -0.22).move(0.36, -0.86, 1.12), box(0.36, 0.18, 0.12, 0.05, 1, col=CREAM).turn("x", -0.22).move(0.36, -0.93, 0.80)]
p.append(sweep([(0, -0.64, 2.0), (0.01, -0.9, 2.01), (0.02, -1.22, 1.96)], [0.15, 0.11, 0.03], 9, col="ff8c42"))
for s in (-1, 1):
    p += [ball(0.11, 9, 6, col=INK).size(0.8, 0.6, 1.3).move(s * 0.24, -0.62, 2.24), ball(0.03, 5, 3, col="ffffff").move(s * 0.24 + 0.03, -0.69, 2.30), ball(0.10, 8, 5, col="ffb3cf").size(1.2, 0.4, 0.8).move(s * 0.42, -0.55, 1.98)]
p += [ball(0.095, 8, 5, col=INK).move(0, -0.76 - 0.24 * math.sin(k * 1.1), 1.16 - k * 0.36) for k in range(2)]
p.append(lathe([(0.40, 2.52), (0.64, 2.52), (0.67, 2.58), (0.62, 2.64), (0.44, 2.66), (0.41, 2.84), (0.41, 2.90), (0.46, 3.06), (0.42, 3.15), (0.30, 3.12), (0, 3.09)], 20, col=lambda i, j: GOLD if i in (4, 5) else "8b5cf6"))
done("snowbody", p, reach=1.0, sharp=60)

# the bank of snow around the pond, 16.4 m from its middle
def bank(x, y, z):
    a, d = np.arctan2(y, x), np.hypot(x, y) - 16.4
    q = 0.80 + 0.10 * np.sin(a * 40) + 0.12 * np.sin(a * 17 + 1.0) + 0.05 * np.sin(a * 71)
    return (np.sqrt((d / 1.12) ** 2 + ((z + 0.42) / 0.66) ** 2) - q) * 0.6


b = thin(clay(bank, (-17.8, -17.8, -1.3), (17.8, 17.8, 0.5), 0.2), 3600)
tint(b, lambda v, n: ramp(np.clip(n[:, 2] * 0.55 + 0.45, 0, 1), [(0, "9cbcf8"), (0.5, "dfeaff"), (1, "ffffff")]))
done("snowbank", [b], reach=0.8, sharp=80)

# the machine that throws out parcels: a jolly letter box with a trumpet on top
red, dark = "ff4d5e", "35255e"
prof = [(1.60, 0.45), (1.80, 0.50), (1.87, 0.70), (1.87, 0.88), (1.78, 1.02), (1.66, 1.06)]
prof += [(1.66 - 0.12 * t + 0.05 * math.sin(math.pi * t), 1.06 + 1.98 * t) for t in np.linspace(0, 1, 8)[1:]]
prof += [(1.64, 3.06), (1.69, 3.18), (1.66, 3.32), (1.56, 3.42), (1.44, 3.75), (1.20, 4.08), (0.86, 4.30), (0.60, 4.38)]
p = [lathe(prof, 32, col=lambda i, j: CREAM if i < 5 or 12 <= i < 15 else red)]
p.append(lathe([(0.62, 4.28), (0.74, 4.34), (0.72, 4.46), (0.66, 4.56), (0.78, 4.82), (1.00, 5.02), (1.10, 5.06), (1.12, 5.15), (1.02, 5.20), (0.88, 5.14), (0.66, 4.90), (0, 4.84)], 28, col=lambda i, j: dark if i >= 9 else ("ffe08a" if i in (0, 1, 6, 7) else GOLD)))
for k in range(4):
    q = [box(1.42, 0.26, 0.46, 0.16, 2, col=CREAM).move(0, -1.56, 2.42), box(1.08, 0.30, 0.20, 0.08, 1, col=dark).move(0, -1.59, 2.42)]
    for s in (-1, 1):
        q += [ball(0.20, 12, 8, col=INK).size(0.85, 0.5, 1.25).move(s * 0.38, -1.60, 2.94), ball(0.055, 6, 4, col="ffffff").move(s * 0.38 + 0.05, -1.72, 3.04), ball(0.17, 8, 5, col="ff9aa6").size(1.2, 0.35, 0.8).move(s * 0.86, -1.42, 2.62)]
    p += [t.turn("z", k * math.pi / 2) for t in q]
done("post_machine", p, reach=1.6, sharp=60)

print("TOTAL", total)
export(os.path.abspath(argv[0]))
