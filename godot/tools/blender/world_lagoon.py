"""The toys of the Sunny Lagoon. All designs are original.

  blender -b --factory-startup --python tools/blender/world_lagoon.py -- assets/worlds/lagoon.glb [names]
"""
import math
import os
import sys

import numpy as np

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from world_kit import *  # noqa: E402,F403
from sculpt import *  # noqa: E402,F403

PINK, CORAL, GOLD, TEAL, SKY, VIO, CREAM, RED, MINT, NAVY = "ff6fae", "ff7a5c", "ffc93a", "22c9b8", "3fa9f5", "8f6bf0", "fff3dc", "ff4d5e", "6fe3b4", "2d2a63"
WOOD, DARKWOOD, STRAW = "c98a55", "9a6340", "f2c765"
LEAF, LEAF2, LEAF3 = "3fbf5a", "2a9d55", "8fe05a"
argv = sys.argv[sys.argv.index("--") + 1:]
only = argv[1:]
total = 0
fresh()


def want(*names):
    return not only or any(n in only for n in names)


def done(name, parts, **kw):
    global total
    total += finish(name, parts, **kw)


def isle(name, spots, beach, lo, hi, step, triangles, **kw):
    if want(name):
        done(name, [land(spots, beach, lo, hi, step, triangles, **kw)], skin="land", sharp=62, reach=5.0)
        # where the water meets it, for the picture of the shallows (tools/coast.gd): centre, radius, three phases
        rings = [(c, r, s) for c, r, h, s in beach or []] or [(c, r + (top - 0.7) * o.get("foot", 0.12), s) for c, r, top, s, o in spots if o.get("foot", 1) > 0]
        print("COAST", '"%s": [%s],' % (name, ", ".join("[%.1f, %.1f, %.2f, %.3f, %.3f, %.3f]" % (c[0], c[1], r, *np.random.default_rng(s).uniform(0, TAU, 4)[:3]) for c, r, s in rings)))


# ------------------------------------------------------------------ islands

isle("isle_big", [((-3, 2), 11.0, 9.5, 3, {}), ((8.5, -4), 7.0, 5.0, 8, {}), ((-6, 8), 7.0, 17.5, 5, {"foot": 0.10}), ((-10, -6), 4.0, 5.5, 12, {})],
     [((1, 0.5), 17.5, 1.1, 4)], (-24, -26, -3), (27, 22, 19), 0.42, 6500)
isle("isle_mid", [((0, 1), 8.0, 6.5, 21, {}), ((3.5, 5), 5.0, 13.0, 24, {}), ((-5, -3), 3.6, 3.6, 27, {})], [((0, 0), 12.0, 1.0, 22)], (-17, -17, -3), (17, 17, 15.5), 0.34, 4200)
isle("isle_flat", [((2.0, 2.5), 5.0, 3.2, 31, {"thick": 1.1, "drip": 1.0})], [((0, 0), 10.0, 1.0, 33)], (-15, -15, -3), (15, 15, 5.5), 0.28, 2600)
isle("needle_a", [((0, 0), 5.2, 30.0, 41, {"foot": 0.09, "ledge": 0.8, "rough": 1.3}), ((5.0, -2.5), 3.4, 15.0, 44, {"foot": 0.14})],
     None, (-12, -11, -3), (13, 11, 32.5), 0.42, 4600)
isle("needle_b", [((0, 0), 4.0, 21.0, 51, {"foot": 0.11, "ledge": 0.7}), ((-4.6, 1.6), 3.0, 11.0, 52, {"foot": 0.15}), ((3.4, 3.6), 2.3, 7.0, 57, {"foot": 0.18})],
     None, (-11, -9, -3), (10, 10, 23.5), 0.36, 4000)


def bridge(x, y, z):
    ring = np.sqrt((np.sqrt((x * 0.82) ** 2 + (z - 6.5) ** 2) - 9.6) ** 2 + (y * 0.8) ** 2) - 2.9
    return smax(ring + 0.25 * np.sin(z * 1.7 + x * 0.3), -3.0 - z, 0.5)


isle("arch_rock", [((-11.5, 0), 4.6, 13.0, 61, {"foot": 0.12}), ((0, 0), 5.2, 18.6, 63, {"lawn": True, "foot": 0.0, "ledge": 0.3, "drip": 1.3}), ((12.5, 0.5), 3.8, 9.5, 66, {"foot": 0.16})],
     None, (-19, -9, -3), (19, 9, 21), 0.38, 5200, extra=bridge,
     cut=lambda x, y, z: smax(np.sqrt((x * 0.82) ** 2 + ((z - 3.5) * 0.72) ** 2) - 6.6, -99 - y, 0.1))

# hills on the horizon: round shoulders of forest with bare rock where they are steep
if want("hills_a", "hills_b"):
    for name, seed, humps in (("hills_a", 7, [(-66, 4, 27, 34), (-34, -4, 20, 21), (-6, 5, 25, 46), (24, -3, 17, 26), (49, 4, 24, 37), (78, 0, 18, 17)]),
                              ("hills_b", 9, [(-72, 0, 18, 14), (-45, 3, 26, 28), (-13, -4, 22, 18), (12, 6, 21, 39), (40, 0, 26, 24), (71, 3, 20, 31)])):
        def shape(x, y, z, humps=humps, seed=seed):
            s = [orb(x, y, z, (hx, hy, -2), (r, r * 0.8, h + 2)) * 1.0 + 1.1 * waves(x, y, z * 0.5, 13.0, seed + i, 5) for i, (hx, hy, r, h) in enumerate(humps)]
            return smax(melt(s, 5.0), -3.0 - z, 0.5)

        p = thin(clay(shape, (-104, -30, -4), (104, 32, 52), 1.5), 4200)

        def look(v, n):
            up = n[:, 2]
            t = np.clip(v[:, 2] / 44, 0, 1)
            g = ramp(np.clip(0.5 + 0.5 * waves(v[:, 0], v[:, 1], v[:, 2], 17.0, 4) + 0.35 * (up - 0.5), 0, 1), [(0, "37ad63"), (0.55, "5fcb62"), (1, "94e067")])
            return g * (0.92 + 0.12 * t)[:, None], np.clip((0.44 - up) * 4.5, 0, 1) * (v[:, 2] > 1.0)
        done(name, [tint(p, look)], skin="land", sharp=70, reach=9.0)


# ------------------------------------------------------------------ plants

def frond(length, wide, droop, lift, notches=5, col=LEAF, back=LEAF2, twist=0.0):
    """A palm leaf: folded along its rib, cut in along the edges, bent by its weight."""
    n = notches * 2
    v, f, c = [], [], []
    for side in (0, 1):                                    # upper and lower face
        for i in range(n + 1):
            u = i / n
            w = wide * math.sin(math.pi * min(1, u * 0.88 + 0.10)) ** 0.7 * (1.0 if i % 2 else 0.70)
            if i == n:
                w = 0.02
            x = length * (u - 0.13 * droop * u * u)
            z = lift * math.sin(u * 1.75) * length - droop * u ** 2.2 * length
            reach = 0.16 * length / n * (1 if i % 2 else -0.4)
            for k in (-1, -0.5, 0, 0.5, 1):
                v.append((x + (reach + 0.10 * length / notches) * abs(k), k * w, z + (0.26 * w * (1 - abs(k) ** 1.4) - 0.34 * w * abs(k) ** 1.6) - side * 0.07))
    m = (n + 1) * 5
    for side in (0, 1):
        for i in range(n):
            for k in ((0, 2) if side else range(4)):         # the back needs half as many
                wide_ = 2 if side else 1
                a = side * m + i * 5 + k
                q = (a, a + 5, a + 5 + wide_, a + wide_)
                f.append(q if side == 0 else q[::-1])
                rib = k in (1, 2)
                c.append(mixc(back, col, 0.25) if side else (mixc(col, LEAF3, 0.45 if rib else 0.0 + 0.25 * (i / n))))
    p = Part(v, f, c)
    return p.turn("x", twist)


def palm(lean, high, seed, leaves=8, size=5.4):
    g = np.random.default_rng(seed)
    pts = curve([(0, 0, -1.0), (lean * 0.12, 0, high * 0.32), (lean * 0.45, 0, high * 0.68), (lean, 0, high)], 15)
    r = [0.62 * (1 - 0.42 * i / 14) * (1.0 + (0.24 if i % 2 else -0.06)) + (0.35 if i < 2 else 0) for i in range(15)]
    p = [sweep(pts, r, 8, col=lambda i, j: "d99a62" if i % 2 else "b97646")]
    top = np.array(pts[-1])
    p.append(ball(0.62, 10, col="6fae4c").size(1, 1, 0.8).move(*top))
    for k in range(leaves):
        a = TAU * k / leaves + g.uniform(-0.15, 0.15)
        young = k % 3 == 2
        leaf = frond(size * (0.78 if young else g.uniform(0.95, 1.1)), size * 0.17, 0.34 if young else g.uniform(0.62, 0.86), 0.62 if young else 0.42, col=mixc(LEAF, LEAF3, 0.55 if young else g.uniform(0, 0.25)), twist=g.uniform(-0.2, 0.2))
        p.append(leaf.turn("z", a).move(*(top + (0, 0, 0.25))))
    for k in range(3):
        a = TAU * k / 3 + 0.5
        p.append(ball(0.42, 9, col="8a5636").move(top[0] + 0.55 * math.cos(a), top[1] + 0.55 * math.sin(a), top[2] - 0.35))
    return p


if want("palm_a"):
    done("palm_a", palm(2.6, 10.5, 2), reach=2.6, shade="2b4a86", sharp=50)
if want("palm_b"):
    done("palm_b", palm(-1.6, 7.4, 6, 7, 4.8), reach=2.6, shade="2b4a86", sharp=50)

if want("bush"):
    spots = [((0, 0, 1.0), 1.5), ((1.55, 0.3, 0.7), 1.1), ((-1.5, -0.2, 0.75), 1.15), ((0.3, -1.35, 0.6), 1.0), ((-0.4, 1.35, 0.7), 1.05), ((0.5, 0.2, 1.95), 0.95)]
    tips = np.random.default_rng(4).normal(size=(120, 3))
    tips /= np.linalg.norm(tips, axis=1, keepdims=True)

    def shape(x, y, z):
        s = 9.0
        for c, r in spots:                                 # every clump is covered with rounded tufts of leaves
            s = np.minimum(s, orb(x, y, z, c, r * 0.93))
            for t in tips[:26]:
                s = smin(s, orb(x, y, z, (c[0] + t[0] * r * 0.86, c[1] + t[1] * r * 0.86, c[2] + t[2] * r * 0.86), r * 0.24), 0.05)
        return smax(s, -0.4 - z, 0.2)
    b = thin(clay(shape, (-3.2, -3, -0.5), (3.2, 3, 3.3), 0.075), 1500)

    def look(v, n):
        near = np.min([orb(v[:, 0], v[:, 1], v[:, 2], c, r) for c, r in spots], 0)
        return ramp(np.clip(0.12 + 0.42 * n[:, 2] + 0.08 * v[:, 2] + 1.9 * near, 0, 1), [(0, "14804e"), (0.45, "37b554"), (1, "a9ea62")])
    tint(b, look)
    p = [b]
    for k, (x, y, z) in enumerate([(0.9, -1.35, 1.5), (-1.3, -1.0, 1.5), (0.2, -0.75, 2.75), (1.95, -0.35, 1.45), (-0.5, -1.75, 0.95), (-1.9, 0.5, 1.6), (0.9, 0.9, 2.6)]):
        d = np.array((x, y, z - 0.9))
        d /= np.linalg.norm(d)
        fl = join([ball(0.17, 6, 3, col=GOLD).move(0, 0, 0.1)] + [ball(0.2, 6, 3, col=[PINK, "ffffff", CORAL][k % 3]).size(1.15, 0.75, 0.3).move(0.27, 0, 0.05).turn("z", TAU * i / 5) for i in range(5)])
        p.append(fl.aim(d).move(x, y, z))
    done("bush", p, reach=1.2, ground=-0.1, shade="1f3f7a", sharp=60)

if want("rock"):
    def shape(x, y, z):
        s = melt([orb(x, y, z, (0, 0, 0.6), (2.3, 1.8, 1.7)), orb(x, y, z, (2.1, -0.5, 0.2), (1.3, 1.2, 1.1)), orb(x, y, z, (-1.9, 0.8, 0.1), (1.1, 1.0, 0.8))], 0.25)
        return smax(s + 0.16 * waves(x, y, z, 2.4, 11, 4), -0.6 - z, 0.2)
    b = thin(clay(shape, (-3.6, -2.6, -0.8), (3.9, 2.6, 2.9), 0.15), 420)
    tint(b, lambda v, n: (paint("f3a070", len(v)), np.ones(len(v))))
    done("rock", [b], skin="land", ground=-0.2, sharp=50, reach=1.5)


# ------------------------------------------------------------------ buildings

def thatch(r, z, h, rows=3, n=18):
    """A roof of straw in thick, shaggy layers."""
    out = []
    for k in range(rows):
        t0, t1 = k / rows, (k + 1.35) / rows
        r0, r1 = r * (1 - t0) + 0.25, max(r * (1 - t1), 0.12)
        z0, z1 = z + h * t0, z + h * min(t1, 1.0)
        prof = [(max(r0 - 0.55, 0.05), z0 + 0.02), (r0, z0 - 0.10), (r0 + 0.10, z0 + 0.22), ((r0 + r1) / 2 + 0.16, (z0 + z1) / 2 + 0.16), (r1, z1 + 0.05)]
        b = lathe(prof, n * 2, col=lambda i, j: mixc(STRAW, "d99a3f", 0.55) if i == 0 else mixc(STRAW, "ffe49a" if j % 2 else "e0a748", 0.5))
        ang = np.round((np.arctan2(b.v[:, 1], b.v[:, 0]) / TAU * n * 2)).astype(int)
        low = b.v[:, 2] < z0 + 0.12
        b.v[:, 2] -= np.where(low & (ang % 2 == 0), 0.42, 0.0)
        b.v[:, :2] *= np.where(low & (ang % 2 == 0), 1.05, 1.0)[:, None]
        out.append(b)
    return join(out)


def plank_ring(r, z, n, h, a=WOOD, b=DARKWOOD, gap=(0, 0)):
    out = []
    for i in range(n):
        t = TAU * i / n
        if gap[0] <= t <= gap[1]:
            continue
        out.append(box(TAU * r / n * 0.93, 0.28, h, 0.08, 1, col=a if i % 3 else mixc(a, b, 0.4)).move(0, -r, z + h / 2).turn("z", t))
    return join(out)


if want("hut"):
    p = [tube(5.2, 5.0, 0.7, 28, 0.2, col=lambda i, j: WOOD if j % 2 else mixc(WOOD, DARKWOOD, 0.35)).move(0, 0, 0)]
    for k in range(6):
        a = TAU * (k + 0.5) / 6
        p.append(capsule((3.9 * math.cos(a), 3.9 * math.sin(a), 0.5), (3.6 * math.cos(a), 3.6 * math.sin(a), 5.6), 0.27, 8, col="e0a86a"))
        p += [ring(0.33, 0.09, 10, 5, col=CREAM).move(3.72 * math.cos(a), 3.72 * math.sin(a), z) for z in (4.7, 4.95)]
    p += [plank_ring(3.45, 0.7, 22, 1.7, gap=(2.6, 3.7)), ring(3.5, 0.26, 36, 7, col=CREAM).size(1, 1, 0.7).move(0, 0, 2.5)]
    p.append(thatch(5.9, 5.3, 4.2, 4, 20))
    p += [capsule((0, 0, 9.2), (0, 0, 10.7), 0.12, 6, col=CREAM), slab([(0, 0), (0, -1.0), (1.7, -0.5)], 0.12, 0.0, col=CORAL).move(0.1, 0, 10.6)]
    # surfboards lean on the counter, fruit and glasses stand on it
    for x, c, a in ((-4.55, TEAL, 0.10), (4.6, CORAL, -0.12)):
        o = [(0.62 * math.sin(t) * (1 - 0.18 * math.cos(t)), 2.3 - 2.3 * math.cos(t)) for t in np.linspace(0, TAU, 21)[:-1]]
        p.append(slab(o, 0.22, 0.08, 1, col=c).turn("x", -0.22).turn("y", a).turn("z", 0.5 * np.sign(x)).move(x, -2.8, 0.7))
        p.append(box(0.16, 0.30, 4.0, 0.05, 1, col=CREAM).move(0, 0, 2.3).turn("x", -0.22).turn("y", a).turn("z", 0.5 * np.sign(x)).move(x, -2.8, 0.7))
    for k, (a, c) in enumerate(((4.2, GOLD), (4.55, PINK), (5.0, MINT), (5.4, CORAL))):
        x, y = 3.45 * math.cos(a), 3.45 * math.sin(a)
        p += [lathe([(0, 0), (0.2, 0), (0.3, 0.55), (0.24, 0.55), (0, 0.5)], 9, col=c).move(x, y, 2.68), capsule((x, y, 3.0), (x + 0.12, y, 3.55), 0.03, 5, col="ffffff")]
    p.append(bulbs([tuple(q) for q in circle(5.55, 14, 5.0)], 0.2, ["ffe49a", "ffb0a0", "a8f0e0"], STEADY))
    for k in range(3):
        a = 4.15 + k * 0.62
        x, y = 5.0 * math.cos(a) * 0.95, 5.0 * math.sin(a) * 0.95
        p += [tube(0.4, 0.34, 0.16, 12, 0.05, col=RED).move(x, y, 1.75), capsule((x, y, 0.6), (x, y, 1.7), 0.11, 6, col=CREAM)]
    done("hut", p, ground=0.0, reach=2.4)

if want("lighthouse"):
    p = [thin(clay(lambda x, y, z: smax(melt([orb(x, y, z, (3.4 * math.cos(a), 3.4 * math.sin(a), 0.2), (2.2, 2.2, 1.4 + 0.5 * math.sin(a * 3))) for a in np.linspace(0, TAU, 8)[:-1]], 0.4) + 0.12 * waves(x, y, z, 2.0, 5, 4), -0.8 - z, 0.2), (-6, -6, -1), (6, 6, 2.6), 0.24), 700)]
    tint(p[0], lambda v, n: ramp(np.clip(0.4 + 0.5 * n[:, 2], 0, 1), [(0, "c9785c"), (1, "ffc79a")]))
    rad = lambda z: 2.9 - 1.15 * (z / 14.0) ** 0.8
    prof = [(rad(z) + (0.10 if i % 2 else 0.0), z + 0.6) for i, z in enumerate(np.repeat(np.linspace(0, 14, 8), 2)[1:-1])]
    p.append(lathe([(0, 0.4)] + prof + [(0, 14.6)], 28, col=lambda i, j: CORAL if ((i + 1) // 2) % 2 else CREAM))
    p += [lathe([(1.7, 14.4), (2.75, 14.8), (2.8, 15.15), (0, 15.2)], 24, col=NAVY), ring(2.6, 0.09, 24, 5, col=CREAM).move(0, 0, 16.0)]
    p += [capsule((2.6 * math.cos(a), 2.6 * math.sin(a), 15.1), (2.6 * math.cos(a), 2.6 * math.sin(a), 16.0), 0.07, 5, col=CREAM) for a in np.linspace(0, TAU, 13)[:-1]]
    p += [tube(1.35, 1.35, 2.0, 12, 0.0, col="fff2b0", glow=(0, STEADY)).move(0, 0, 15.2)]
    p += [box(0.16, 0.16, 2.0, 0.05, 1, col=NAVY).move(1.42 * math.cos(a), 1.42 * math.sin(a), 16.2) for a in np.linspace(0, TAU, 7)[:-1]]
    p += [lathe([(1.2, 17.1), (2.0, 17.15), (1.95, 17.5), (1.3, 18.3), (0.35, 19.0), (0, 19.05)], 20, col=CORAL), ball(0.36, 10, col=GOLD).move(0, 0, 19.3)]
    p += [box(1.5, 0.5, 2.6, 0.35, 2, col=NAVY).move(0, -2.75, 1.9), box(1.15, 0.5, 2.2, 0.3, 2, col=WOOD).move(0, -2.88, 1.75), ball(0.12, 8, col=GOLD).move(0.35, -3.2, 1.7)]
    for z, a in ((6.5, -1.2), (10.2, -1.9), (9.0, -0.9)):
        d = (math.cos(a), math.sin(a))
        r = rad(z)
        p += [box(0.9, 0.35, 1.2, 0.3, 2, col=NAVY).move(0, -r, z).turn("z", a + math.pi / 2), box(0.6, 0.35, 0.9, 0.2, 2, col="fff2b0", glow=(0, STEADY)).move(0, -r - 0.1, z).turn("z", a + math.pi / 2)]
    done("lighthouse", p, ground=0.0, reach=3.0)

if want("umbrella"):
    p = [capsule((0, 0, -0.4), (0, 0, 3.9), 0.09, 7, col=CREAM)]
    cap = lathe([(2.45, 3.0), (2.5, 3.08), (1.9, 3.6), (1.0, 4.0), (0, 4.15)], 24, col=lambda i, j: "ffffff" if (j // 3) % 2 else CREAM, dye=lambda i, j: 1.0 if (j // 3) % 2 else 0.0)
    a = np.arctan2(cap.v[:, 1], cap.v[:, 0])
    cap.v[:, 2] -= 0.13 * np.abs(np.cos(a * 4)) * (cap.v[:, 2] < 3.9)
    under = cap.copy()
    under.f = [q[::-1] for q in under.f]
    under.move(0, 0, -0.05)
    p += [cap, under, ball(0.16, 8, col=GOLD).move(0, 0, 4.25)]
    p = [join(p).turn("y", 0.12)]
    seat = join([box(1.0, 2.5, 0.16, 0.07, 1, col="ffffff", dye=1.0).move(0, -0.2, 0.55), box(1.0, 1.3, 0.16, 0.07, 1, col="ffffff", dye=1.0).turn("x", -0.75).move(0, 1.45, 1.0)] + [capsule((x, y, 0), (x, y, 0.5), 0.07, 5, col=CREAM) for x in (-0.42, 0.42) for y in (-1.2, 0.8)])
    p += [seat.copy().move(-1.5, -0.3, 0), seat.copy().move(1.5, -0.3, 0), ball(0.5, 14, col=lambda i, j: [CORAL, CREAM, TEAL, CREAM][(j // 2) % 4]).move(0.2, -1.6, 0.45)]
    done("umbrella", p, ground=0.0, reach=1.5)

if want("pier"):
    p = []
    for i in range(13):
        p.append(box(3.0 + 0.16 * math.sin(i * 2.3), 0.86, 0.22, 0.07, 1, col=[WOOD, mixc(WOOD, CREAM, 0.25), mixc(WOOD, DARKWOOD, 0.35)][i % 3]).turn("z", 0.02 * math.sin(i * 1.7)).move(0, -i * 0.92, 1.5))
    for i in range(4):
        for s in (-1, 1):
            y = -0.4 - i * 3.5
            p += [tube(0.27, 0.23, 4.6, 9, 0.06, col=DARKWOOD).move(s * 1.45, y, -2.2), ring(0.28, 0.08, 9, 5, col=CREAM).move(s * 1.45, y, 2.1), ring(0.28, 0.08, 9, 5, col=CREAM).move(s * 1.45, y, 1.95)]
            if i < 3:
                p.append(sweep(curve([(s * 1.45, y, 2.15), (s * 1.45, y - 1.75, 1.75), (s * 1.45, y - 3.5, 2.15)], 8), 0.06, 5, col=CREAM))
    done("pier", p, reach=1.2)


# ------------------------------------------------------------------ things that float and fly

def pillowed(profile, gores, puff=0.07, sub=4, **kw):
    """Blown-up fabric: every panel bulges between its seams."""
    seg = gores * sub
    b = lathe(profile, seg, **kw)
    a = (np.arctan2(b.v[:, 1], b.v[:, 0]) / TAU * gores) % 1.0
    r = np.hypot(b.v[:, 0], b.v[:, 1])
    b.v[:, :2] *= (1 + puff * (np.sin(math.pi * a) ** 0.7 - 0.6))[:, None] * np.where(r < 1e-6, 0, 1)[:, None]
    return b


if want("balloon"):
    prof = [(1.5, -8.6), (2.4, -7.2), (3.9, -5.0), (5.6, -2.2), (6.8, 0.8), (7.05, 3.2), (6.3, 5.6), (4.6, 7.4), (2.3, 8.4), (0, 8.7)]
    share = lambda i, j: 1.0 if ((j // 4) % 2) ^ (i in (3, 4)) else 0.0
    p = [pillowed(prof, 12, 0.07, 4, col=lambda i, j: "ffffff" if share(i, j) else CREAM, dye=share)]
    p.append(lathe([(1.35, -8.5), (1.5, -8.6), (1.75, -9.4), (1.6, -9.4)], 18, col=GOLD))
    for s in range(4):
        a = TAU * (s + 0.5) / 4
        p.append(capsule((1.6 * math.cos(a), 1.6 * math.sin(a), -9.3), (1.25 * math.cos(a), 1.25 * math.sin(a), -12.0), 0.06, 5, col=CREAM))
    for k in range(6):                                       # wicker: woven rows
        p.append(ring(1.32 + 0.05 * k, 0.24, 16, 6, col="d99a5c" if k % 2 else "bd7a42").move(0, 0, -13.7 + k * 0.33))
    p += [tube(1.3, 1.4, 0.4, 16, 0.1, col="a5683a").move(0, 0, -14.0), ring(1.62, 0.2, 18, 6, col=CORAL).move(0, 0, -11.95)]
    for s in range(6):
        a = TAU * s / 6
        p.append(ball(0.3, 8, col=CREAM).size(1, 1, 1.35).move(1.78 * math.cos(a), 1.78 * math.sin(a), -12.8))
    done("balloon", p, reach=4.0)

if want("blimp"):
    prof = [(0, -13.4), (1.2, -13.1), (2.9, -11.6), (4.6, -8.6), (5.7, -4.4), (6.0, 0.0), (5.75, 4.2), (4.8, 8.2), (3.2, 11.4), (1.5, 13.1), (0, 13.5)]
    p = [pillowed(prof, 14, 0.05, 4, col=lambda i, j: CREAM if (j // 4) % 2 else PINK).turn("y", math.pi / 2)]
    for k in range(4):
        fin = slab([(-2.2, 0), (2.6, 0), (0.6, 3.9), (-2.6, 4.4), (-3.2, 3.6)], 0.7, 0.28, 2, col=VIO).move(-10.0, 0, 2.9)
        p.append(fin.turn("x", TAU * k / 4 + math.pi / 4))
    p += [box(7.4, 3.0, 2.2, 0.8, 3, col=GOLD).move(0.6, 0, -6.4), box(6.2, 3.12, 0.8, 0.25, 2, col=NAVY).move(0.6, 0, -6.1)]
    for x in np.linspace(-1.9, 3.1, 5):
        for s in (-1, 1):
            p.append(box(0.8, 0.1, 0.6, 0.12, 1, col="fff2b0", glow=(0, STEADY)).move(x, s * 1.6, -6.1))
    for s in (-1, 1):
        p += [tube(0.62, 0.5, 1.9, 12, 0.2, col=CORAL).turn("y", math.pi / 2).move(-2.4, s * 2.3, -6.6), ring(0.62, 0.1, 14, 5, col=CREAM).turn("y", math.pi / 2).move(-2.4, s * 2.3, -6.6)]
    done("blimp", p, reach=3.0)

if want("ring_float"):
    n = 12
    v = ring(2.3, 0.74, n * 5, 12, col=lambda i, j: "ffffff" if (i // 5) % 2 else CREAM, dye=lambda i, j: 1.0 if (i // 5) % 2 else 0.0)
    a = (np.arctan2(v.v[:, 1], v.v[:, 0]) / TAU * n) % 1.0
    r = np.hypot(v.v[:, 0], v.v[:, 1])
    puff = 1 + 0.12 * (np.sin(math.pi * a) ** 0.6 - 0.6)
    v.v[:, 0] *= (2.3 + (r - 2.3) * puff) / r
    v.v[:, 1] *= (2.3 + (r - 2.3) * puff) / r
    v.v[:, 2] *= puff
    rope = [((3.12 + 0.16 * math.cos(t * 4)) * math.cos(t), (3.12 + 0.16 * math.cos(t * 4)) * math.sin(t), 0.10 - 0.18 * math.cos(t * 4)) for t in np.linspace(0, TAU, 49)[:-1]]
    p = [v, sweep(rope, 0.07, 5, col=GOLD, closed=True), tube(0.12, 0.1, 0.22, 8, 0.03, col=GOLD).move(2.3, 0, 0.72)]
    done("ring_float", p, reach=1.4)

if want("flamingo"):
    n = 10
    b = ring(2.2, 0.85, n * 4, 12, col=lambda i, j: PINK)
    a = (np.arctan2(b.v[:, 1], b.v[:, 0]) / TAU * n) % 1.0
    b.v[:, 2] *= 1 + 0.10 * (np.sin(math.pi * a) ** 0.6 - 0.6)
    neck = curve([(0, -2.3, 0.3), (0, -3.2, 1.6), (0, -2.9, 3.2), (0, -2.35, 4.4), (0, -2.75, 5.4), (0, -3.5, 5.3)], 20)
    p = [b, sweep(neck, [0.82 - 0.36 * min(1, i / 9) for i in range(20)], 12, col=PINK)]
    p += [ball(0.78, 14, col=PINK).size(0.9, 1.1, 0.95).move(0, -3.35, 5.3)]
    p += [sweep(curve([(0, -3.9, 5.25), (0, -4.6, 5.15), (0, -5.0, 4.6)], 8), [0.42, 0.4, 0.37, 0.33, 0.28, 0.22, 0.15, 0.07], 9, col=lambda i, j: CREAM if i < 4 else NAVY)]
    for s in (-1, 1):
        p += [ball(0.17, 9, col=NAVY).size(0.6, 1, 1.3).move(s * 0.62, -3.65, 5.5), ball(0.06, 6, col="ffffff").move(s * 0.70, -3.75, 5.62)]
        for k in range(3):
            p.append(ball(1.0, 12, col=mixc(PINK, "ffffff", 0.15 + 0.2 * k)).size(0.35, 1.5 - 0.32 * k, 0.75 - 0.12 * k).turn("x", 0.35).move(s * (2.75 + 0.2 * k), 0.4 + 0.35 * k, 0.75 + 0.28 * k))
    for k in range(3):
        p.append(ball(0.7, 10, col=mixc(PINK, "ffffff", 0.3)).size(0.45, 1.2, 0.3).turn("x", 0.7).turn("z", (k - 1) * 0.45).move((k - 1) * 0.55, 2.9, 1.0))
    done("flamingo", p, reach=1.8)

if want("melon"):
    o = [(0, 0)] + [(5.2 * math.sin(t), 5.2 * math.cos(t)) for t in np.linspace(-0.62, 0.62, 13)]
    def slice_(r0, r1, col, thick, up):
        o = [(r1 * math.sin(t), r1 * math.cos(t)) for t in np.linspace(-0.66, 0.66, 15)] + [(r0 * math.sin(t), r0 * math.cos(t)) for t in (np.linspace(0.66, -0.66, 15) if r0 > 0.5 else [0.0])]
        return slab(o, thick, 0.28, 2, col=col).turn("x", -math.pi / 2).move(0, 0, up)
    p = [slice_(0.3, 4.75, CORAL, 1.0, 0.1), slice_(4.7, 5.25, "fffbe0", 1.12, 0.1), slice_(5.2, 5.95, "35b566", 1.24, 0.1)]
    for x, y in ((-0.7, 2.2), (0.8, 2.4), (0.0, 3.3), (-1.4, 3.6), (1.5, 3.7), (0.2, 1.5), (-0.4, 4.2), (0.9, 4.2)):
        p.append(ball(0.17, 8, col=NAVY).size(0.75, 1.3, 0.4).move(x, y, 0.63))
    q = join(p)
    q.v[:, 1] = np.where(q.v[:, 1] > 0, q.v[:, 1], q.v[:, 1])
    done("melon", [q], reach=1.2)

if want("boat"):
    def hull(x, y, z):
        w = 1.75 * np.sqrt(np.clip(1 - (np.abs(y + 0.3) / 4.4) ** 2.6, 0, 1)) + 0.01
        out = smax(np.abs(x) - w * np.clip(0.55 + 0.35 * (z + 1.0), 0.3, 1.0), smax(-0.9 - z - 0.05 * y * y * 0, z - (0.95 + 0.030 * (y - 0.4) ** 2), 0.15), 0.25)
        inside = smax(np.abs(x) - (w - 0.34), smax(np.abs(y + 0.3) - 3.7, 0.25 - z, 0.2), 0.3)
        return smax(out, -inside, 0.12)
    h = thin(clay(hull, (-2.1, -5, -1.2), (2.1, 4.6, 2.0), 0.13), 1300)
    tint(h, lambda v, n: pick(v[:, 2] > 0.62 + 0.030 * (v[:, 1] - 0.4) ** 2, paint(CREAM, len(v)), pick(np.abs(n[:, 0]) + np.abs(n[:, 1]) > 0.8, paint("ffffff", len(v)), paint(WOOD, len(v)))))
    h.va = np.where((h.vc.min(1) > 0.99), 1.0, 0.0)
    p = [h, capsule((0, -0.4, 0.0), (0, -0.4, 9.0), 0.13, 8, col=WOOD), capsule((0, -0.4, 1.7), (0, 3.6, 1.55), 0.1, 7, col=WOOD), ball(0.24, 8, col=GOLD).move(0, -0.4, 9.1)]

    def sail(pts, belly, a, b, bands=6):
        """A triangle of cloth full of wind; pts = foot at the mast, far corner, top."""
        A, B, C = [np.array(q, float) for q in pts]
        v, f, c, d = [], [], [], []
        n = 8
        for s in (0, 1):
            for i in range(n + 1):
                for j in range(n + 1):
                    u, w = i / n, j / n
                    q = (A + (B - A) * w) * (1 - u) + C * u
                    v.append(q + np.array((belly * math.sin(math.pi * u * 0.9 + 0.2) * math.sin(math.pi * w) + (0.05 if s else -0.05), 0, 0)))
        m = (n + 1) ** 2
        for s in (0, 1):
            for i in range(n):
                for j in range(n):
                    k = s * m + i * (n + 1) + j
                    q = (k, k + 1, k + n + 2, k + n + 1)
                    f.append(q if s else q[::-1])
                    on = (i // 2) % 2 == 0
                    c.append(a if on else b)
                    d.append(1.0 if on else 0.0)
        return Part(v, f, c, d)
    p.append(sail([(0, -0.2, 1.95), (0, 3.6, 1.8), (0, -0.25, 8.7)], 0.7, "ffffff", CREAM))
    p.append(sail([(0, -0.7, 1.6), (0, -4.4, 1.5), (0, -0.55, 7.6)], 0.6, CREAM, CREAM))
    p.append(slab([(0, 0), (0, -0.7), (1.2, -0.35)], 0.08, 0.0, col=CORAL).turn("z", 1.4).move(0, -0.4, 9.0))
    done("boat", p, reach=2.0)

if want("pinwheel_mast", "pinwheel"):
    p = [tube(1.6, 1.2, 0.9, 18, 0.25, col=GOLD).move(0, 0, -1.0)]
    seg = 22
    pts = [(0, 0, -1 + 25.5 * i / seg) for i in range(seg + 1)]
    p.append(sweep(pts, [0.78 - 0.26 * i / seg for i in range(seg + 1)], 12, col=lambda i, j: "ffffff" if (i // 2) % 2 else CREAM, dye=lambda i, j: 1.0 if (i // 2) % 2 else 0.0))
    p += [ball(0.85, 14, col=GOLD).move(0, 0, 24.6), tube(0.3, 0.3, 1.6, 9, 0.05, col=CREAM).turn("x", math.pi / 2).move(0, 0, 24.6)]
    done("pinwheel_mast", p, reach=2.0)
    p = []
    cols = [CORAL, GOLD, TEAL, SKY, VIO, PINK]
    for k in range(6):                                     # folded paper: one corner of every sail curls back to the middle
        v, f, c = [], [], []
        n, m = 9, 5
        for i in range(n + 1):
            u = i / n
            for j in range(m + 1):
                w = j / m
                r = 0.7 + 6.2 * u
                a = 0.02 + (0.95 * w) * (1 - 0.42 * u)
                curl = math.sin(math.pi * w * 0.95) * math.sin(math.pi * min(u * 1.02, 1)) * 1.9
                v.append((r * math.sin(a), -0.2 - curl * (0.35 + 0.65 * w), r * math.cos(a)))
        for i in range(n):
            for j in range(m):
                a = i * (m + 1) + j
                f += [(a, a + 1, a + m + 2, a + m + 1), (a + m + 1, a + m + 2, a + 1, a)]
                c += [cols[k], mixc(cols[k], CREAM, 0.45)]
        q = Part(v, f, c)
        half = len(v)
        q.v = np.vstack([q.v, q.v + (0, 0.05, 0)])
        q.vc, q.va = np.full((half * 2, 3), np.nan), np.full(half * 2, np.nan)
        q.f = [t if i % 2 == 0 else tuple(x + half for x in t) for i, t in enumerate(q.f)]
        p.append(q.turn("y", TAU * k / 6))
    p += [ball(1.0, 16, col=GOLD).size(1, 0.7, 1).move(0, -0.8, 0), pillow_star(0.7, 0.4, 0.5, col=CREAM).move(0, -1.45, 0)]
    done("pinwheel", p, reach=2.5)

print("TOTAL", total)
export(os.path.abspath(argv[0]))
