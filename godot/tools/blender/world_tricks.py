"""Characters and big parts of the layouts that came with version 3.0, sized to fit the solid shapes in the scripts.
All designs are original.

  blender -b --factory-startup --python tools/blender/world_tricks.py -- assets/worlds/tricks.glb

A part with dye 1 takes the colour the script asks for. Things that look somewhere look along -y (+z in the game).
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
fresh()


def done(name, parts, **kw):
    global total
    if not only or name in only:
        total += finish(name, parts, **kw)


def wants(*names):
    return not only or bool(only & set(names))


def eye(x, y, z, k=1.0, white=True):
    """A round eye that looks to the front."""
    p = [ball(0.16 * k, 14, 9, col=WHITE).size(1, 0.7, 1.12).move(x, y, z)] if white else []
    return p + [ball(0.10 * k, 12, 8, col=INK).size(0.85, 0.6, 1.2).move(x, y - 0.075 * k, z), ball(0.034 * k, 6, 4, col=WHITE).move(x + 0.035 * k, y - 0.13 * k, z + 0.05 * k)]


# ================================================================== Picture Panic: a firefly that carries a lamp, about 2 m long
if wants("firefly"):
    def bug(x, y, z):
        s = orb(x, y, z, (0, -0.62, 0.42), (0.42, 0.40, 0.38))
        s = smin(s, orb(x, y, z, (0, -0.05, 0.34), (0.40, 0.44, 0.36)), 0.12)
        return smin(s, orb(x, y, z, (0, 0.72, 0.22), (0.50, 0.66, 0.46)), 0.08)
    b = thin(clay(bug, (-0.8, -1.3, -0.4), (0.8, 1.7, 1.1), 0.05), 900)
    stripes = lambda v, n: np.where((v[:, 1] > 0.30)[:, None], np.where((np.sin(v[:, 1] * 13.0) > 0.35)[:, None], np.array(rgb("ffb52e")), np.array(rgb("ffe98a"))), np.where((v[:, 1] > -0.32)[:, None], np.array(rgb("6b4ad0")), np.array(rgb("7f5fe6"))))
    tint(b, stripes)
    p = [b]
    for s in (-1, 1):
        p += eye(s * 0.19, -0.98, 0.52, 1.0)
        p.append(ball(0.09, 9, 6, col="ff9ab8").size(1.2, 0.5, 0.8).move(s * 0.31, -0.93, 0.34))
        P = curve([(s * 0.14, -0.72, 0.74), (s * 0.22, -0.84, 1.02), (s * 0.34, -1.06, 1.10)], 8)
        p += [sweep(P, 0.035, 7, col="4a35a0"), ball(0.10, 10, 7, col="ffe45c").move(s * 0.34, -1.06, 1.10)]
        # two pairs of wings
        for y, l, a in ((-0.10, 1.05, 0.55), (0.16, 0.80, 0.95)):
            p.append(ball(1.0, 16, 8, col=WHITE, dye=0.45).size(l * 0.55, 0.30, 0.035).turn("z", s * a * 0.6).turn("y", -s * 0.42).move(s * (0.22 + l * 0.46), y, 0.80 + l * 0.22))
        # the arms that hold the lamp
        p.append(capsule((s * 0.24, -0.20, 0.10), (s * 0.06, -0.10, -0.32), 0.055, 7, col="4a35a0"))
    p.append(sweep(curve([(-0.15, -1.03, 0.31), (0, -1.06, 0.26), (0.15, -1.03, 0.31)], 8), 0.025, 6, col=INK))
    # a lantern: ring, roof, glass, foot
    p.append(ring(0.10, 0.032, 14, 7, col=GOLD).turn("x", math.pi / 2).move(0, -0.10, -0.40))
    p.append(lathe([(0.34, -0.72), (0.40, -0.70), (0.38, -0.62), (0.22, -0.52), (0.06, -0.48), (0, -0.48)], 20, col=GOLD).move(0, -0.10, 0))
    p.append(lathe([(0, -1.16), (0.24, -1.14), (0.32, -0.98), (0.32, -0.86), (0.26, -0.70), (0, -0.70)], 20, col="fff6c8", glow=(STEADY, 0.0)).move(0, -0.10, 0))
    p.append(lathe([(0, -1.22), (0.32, -1.22), (0.36, -1.16), (0.30, -1.10), (0, -1.10)], 20, col=GOLD).move(0, -0.10, 0))
    p += [capsule((0.33 * math.cos(a), -0.10 + 0.33 * math.sin(a), -0.68), (0.33 * math.cos(a), -0.10 + 0.33 * math.sin(a), -1.14), 0.028, 6, col=GOLD) for a in np.linspace(0, TAU, 5)[:-1] + 0.4]
    done("firefly", p, reach=0.4, sharp=65)

# ================================================================== Shell Shuffle: a hermit crab in a robber's mask, 2.1 m high, room for a pearl on his back
if wants("thief"):
    def shell(x, y, z):
        s = orb(x, y, z, (0, 0.42, 0.92), (0.86, 0.82, 0.80))
        s = smin(s, orb(x, y, z, (0, 0.98, 1.10), (0.52, 0.52, 0.52)), 0.10)
        return smin(s, orb(x, y, z, (0, 1.36, 1.34), (0.26, 0.30, 0.28)), 0.08)
    b = thin(clay(shell, (-1.1, -0.6, 0.0), (1.1, 1.9, 2.0), 0.06), 1300)
    tint(b, lambda v, n: np.where((np.sin(np.arctan2(v[:, 0], v[:, 2] - 0.95) * 1.0 + v[:, 1] * 7.5) > 0.2)[:, None], np.array(rgb("8a5cf6")), np.array(rgb("ffd98c"))))
    def soft(x, y, z):
        return smin(orb(x, y, z, (0, -0.46, 0.74), (0.60, 0.50, 0.50)), orb(x, y, z, (0, -0.10, 0.60), (0.66, 0.50, 0.46)), 0.15)
    q = thin(clay(soft, (-0.9, -1.2, 0.0), (0.9, 0.7, 1.5), 0.05), 700)
    tint(q, lambda v, n: np.where(((v[:, 2] > 0.74) & (v[:, 2] < 1.02) & (v[:, 1] < -0.40))[:, None], np.array(rgb("3a2a6a")), np.where((v[:, 2] < 0.5)[:, None], np.array(rgb("ffd2b8")), np.array(rgb("ff8d5c")))))
    p = [b, q]
    for s in (-1, 1):
        # eyes look out of the mask; its knot flutters behind
        p += [ball(0.17, 14, 9, col=WHITE).size(1, 0.5, 1).move(s * 0.22, -0.92, 0.88), ball(0.10, 12, 8, col=INK).size(0.9, 0.5, 1.2).move(s * 0.20, -0.99, 0.88), ball(0.03, 6, 4, col=WHITE).move(s * 0.20 + 0.04, -1.04, 0.93)]
        p.append(sweep(curve([(s * 0.50, -0.30, 0.92), (s * 0.74, -0.02, 1.04), (s * 0.92, 0.12, 0.92)], 9), [0.05, 0.10, 0.13, 0.14, 0.14, 0.13, 0.12, 0.10, 0.04], 7, col="3a2a6a"))
        for i in range(3):
            y = -0.45 + i * 0.36
            P = curve([(s * 0.42, y, 0.42), (s * 0.98, y - 0.08, 0.62), (s * 1.18, y - 0.10 + 0.05 * i, 0.04)], 10)
            p.append(sweep(P, [0.12, 0.13, 0.13, 0.13, 0.12, 0.11, 0.10, 0.08, 0.06, 0.03], 8, col=lambda i, j: "ff7a48" if i < 7 else "e2553a"))
        # claws held up in front
        k = 1.0 if s < 0 else 0.8
        p.append(capsule((s * 0.46, -0.62, 0.52), (s * 0.74, -0.98, 0.60), 0.13, 8, col="ff7a48"))
        def pincer(x, y, z, s=s, k=k):
            c = orb(x, y, z, (s * 0.80, -1.10, 0.68), (0.27 * k, 0.25 * k, 0.25 * k))
            c = smin(c, stick(x, y, z, (s * 0.92, -1.20, 0.74), (s * 0.90, -1.46, 0.98), 0.15 * k, 0.05), 0.05)
            return smin(c, stick(x, y, z, (s * 0.68, -1.22, 0.70), (s * 0.66, -1.48, 0.86), 0.13 * k, 0.05), 0.04)
        c = thin(clay(pincer, (min(s * 0.3, s * 1.3), -1.7, 0.2), (max(s * 0.3, s * 1.3), -0.7, 1.3), 0.045), 420)
        tint(c, lambda v, n: np.where((v[:, 1] < -1.36)[:, None], np.array(rgb("ffd2b8")), np.array(rgb("ff6a3d"))))
        p.append(c)
    p.append(sweep(curve([(-0.14, -0.97, 0.60), (0.02, -0.99, 0.55), (0.18, -0.95, 0.64)], 8), 0.028, 6, col=INK))
    done("thief", p, reach=0.6, sharp=65)

# ================================================================== King Crab: one of his little ones, 0.95 m high, 2 m from claw to claw
if wants("crabling"):
    def body(x, y, z):
        s = orb(x, y, z, (0, 0, 0.46), (0.74, 0.54, 0.40))
        return smin(s, orb(x, y, z, (0, -0.10, 0.34), (0.60, 0.46, 0.28)), 0.08)
    b = thin(clay(body, (-1.0, -0.8, -0.05), (1.0, 0.8, 1.1), 0.05), 800)
    def coat(v, n):
        c = np.where((v[:, 2] < 0.30)[:, None], np.array(rgb("ffe2c2")), np.array(rgb("ff7a4a")))
        for x, y, z, r in ((-0.34, 0.12, 0.80, 0.13), (0.30, 0.20, 0.80, 0.16), (0.02, 0.30, 0.80, 0.10), (-0.55, -0.05, 0.62, 0.09)):
            c = np.where((np.linalg.norm(v - np.array((x, y, z)), axis=1) < r)[:, None], np.array(rgb("ffc05c")), c)
        return c
    tint(b, coat)
    p = [b]
    for s in (-1, 1):
        p.append(capsule((s * 0.20, -0.26, 0.74), (s * 0.23, -0.32, 0.98), 0.055, 7, col="ff7a4a"))
        p += eye(s * 0.24, -0.36, 1.06, 1.15)
        p.append(ball(0.08, 9, 6, col="ff9ab8").size(1.2, 0.5, 0.8).move(s * 0.38, -0.47, 0.48))
        for i in range(3):
            y = -0.22 + i * 0.26
            P = curve([(s * 0.55, y, 0.40), (s * 0.88, y * 1.2, 0.46), (s * 1.0, y * 1.4, 0.03)], 8)
            p.append(sweep(P, [0.085, 0.09, 0.09, 0.085, 0.075, 0.065, 0.05, 0.025], 7, col="f0593a"))
        p.append(capsule((s * 0.58, -0.30, 0.46), (s * 0.80, -0.56, 0.62), 0.09, 8, col="f0593a"))
        def nip(x, y, z, s=s):
            c = orb(x, y, z, (s * 0.84, -0.62, 0.70), (0.20, 0.17, 0.19))
            c = smin(c, stick(x, y, z, (s * 0.92, -0.66, 0.80), (s * 0.90, -0.74, 1.06), 0.11, 0.035), 0.04)
            return smin(c, stick(x, y, z, (s * 0.76, -0.68, 0.78), (s * 0.74, -0.78, 0.98), 0.09, 0.03), 0.03)
        c = thin(clay(nip, (min(s * 0.5, s * 1.2), -1.0, 0.4), (max(s * 0.5, s * 1.2), -0.3, 1.2), 0.04), 340)
        tint(c, lambda v, n: np.where((v[:, 2] > 0.95)[:, None], np.array(rgb("fff0e0")), np.array(rgb("ff5a3c"))))
        p.append(c)
    p.append(sweep(curve([(-0.13, -0.545, 0.42), (0, -0.565, 0.35), (0.13, -0.545, 0.42)], 8), 0.025, 6, col=INK))
    # a tiny paper crown: he wants to be king one day
    p.append(lathe([(0.17, 0), (0.20, 0.02), (0.21, 0.12), (0.18, 0.12), (0, 0.10)], 16, col=GOLD).move(0, 0.10, 0.83))
    p += [lathe([(0.055, 0), (0, 0.13)], 6, col=GOLD).move(0.18 * math.cos(a), 0.10 + 0.18 * math.sin(a), 0.94) for a in np.linspace(0, TAU, 6)[:-1]]
    done("crabling", p, reach=0.4, sharp=65)

# ================================================================== Octo Beat: one of seven drums, radius 3.1, its skin at height 0 is made in the script
if wants("drum_small"):
    R, H = 3.1, 2.3
    q = lathe([(R - 0.75, -H), (R - 0.62, -H - 0.02), (R - 0.52, -H + 0.12), (R - 0.55, -H + 0.30), (R - 0.62, -H + 0.40), (R - 0.20, -0.52), (R - 0.10, -0.42), (R + 0.02, -0.26), (R, -0.04)], 40, col=lambda i, j: GOLD if i < 3 or i > 4 else WHITE, dye=lambda i, j: 0.0 if i < 3 or i > 4 else (1.0 if (j // 4) % 2 else 0.72))
    p = [q, *[x.move(0, 0, -0.10) for x in puffs(circle(R - 0.02, 20), 0.17, cols=(CREAM,), dyes=(0.0, 0.85), sides=9, steps=4, squash=0.8)]]
    zig = []
    for i in range(16):
        a = TAU * i / 16
        zig.append(((R - 0.10) * math.cos(a), (R - 0.10) * math.sin(a), -0.42) if i % 2 == 0 else ((R - 0.52) * math.cos(a), (R - 0.52) * math.sin(a), -H + 0.36))
    for i in range(16):
        a, b = np.array(zig[i]), np.array(zig[(i + 1) % 16])
        mid = (a + b) / 2
        mid[:2] *= 1.03
        p.append(sweep([a, mid, b], 0.055, 6, col=CREAM))
        p.append(ball(0.13, 9, 6, col=GOLD).move(*a))
    done("drum_small", p, reach=0.7)

# ================================================================== Clam Jam: the soap machine that blows the bubbles (solid: radius 1.9, 1.5 high, mast to 4.6)
if wants("soap_machine"):
    p = [lathe([(1.55, 0), (1.86, 0.04), (1.92, 0.16), (1.80, 0.30), (1.70, 0.42), (1.78, 1.10), (1.94, 1.18), (2.02, 1.32), (1.94, 1.46), (1.74, 1.48), (1.66, 1.36), (0, 1.30)], 36, col=lambda i, j: GOLD if i < 4 or 5 < i < 10 else (("36d6a8", "8df0d2")[(j // 3) % 2]))]
    g = np.random.default_rng(8)
    for i in range(46):                                       # suds
        a, r = i * 2.399963, 1.62 * math.sqrt((i + 0.5) / 46)
        q = 0.20 + 0.20 * g.random()
        p.append(ball(q, 9, 6, col=("ffffff", "eaf6ff", "f6ecff")[i % 3]).move(r * math.cos(a), r * math.sin(a), 1.42 + 0.34 * (1 - (r / 1.7) ** 2) + 0.12 * g.random()))
    for i in range(7):                                        # some run over the rim
        a = TAU * i / 7 + 0.3
        p += [ball(0.24 - 0.05 * k, 9, 6, col="ffffff").move((1.92 + 0.05 * k) * math.cos(a + 0.05 * k), (1.92 + 0.05 * k) * math.sin(a + 0.05 * k), 1.40 - 0.27 * k) for k in range(2 + i % 2)]
    p.append(lathe([(0.26, 1.3), (0.24, 2.2), (0.34, 2.3), (0.34, 2.45), (0.20, 2.55), (0, 2.55)], 16, col=lambda i, j: (HOT, "ffd1e6")[(j // 4 + i) % 2] if i < 1 else GOLD))
    p.append(ring(0.96, 0.15, 34, 10, col=HOT).turn("x", math.pi / 2).move(0, 0, 3.50))
    for i in range(10):                                       # grooves of the wand hold the soap
        a = TAU * i / 10
        p.append(ball(0.12, 8, 5, col=CREAM).move(0.80 * math.cos(a), 0, 3.50 + 0.80 * math.sin(a)))
    for s_ in (-1, 1):
        p += [capsule((s_ * 0.55, 0, 2.38), (s_ * 1.02, 0.0, 2.55), 0.08, 7, col=GOLD), ball(0.18, 10, 7, col="3f9bff").move(s_ * 1.06, 0, 2.60)]
    done("soap_machine", p, reach=0.8, sharp=60)

# ================================================================== a flat wagon for houses and tubs: 4.7 by 4.1, its top at 0.55
if wants("wagon"):
    p = [box(4.7, 4.1, 0.26, 0.09, 2, col="ffe2b0").move(0, 0, 0.42)]
    for i in range(7):
        p.append(box(0.60, 3.98, 0.05, 0.02, 1, col=("f6c987", "ffd9a0")[i % 2]).move(-1.95 + 0.65 * i, 0, 0.545))
    p += puffs([(x, y, 0.42) for x, y in [(-2.28 + 0.57 * i, -2.05) for i in range(9)] + [(2.30, -1.55 + 0.62 * i) for i in range(6)] + [(2.28 - 0.57 * i, 2.05) for i in range(9)] + [(-2.30, 1.55 - 0.62 * i) for i in range(6)]], 0.15, cols=(WHITE,), dyes=(1.0, 0.0), sides=8, steps=3, squash=0.95)
    for sx in (-1, 1):
        for sy in (-1, 1):
            w = lathe([(0, -0.13), (0.24, -0.15), (0.36, -0.13), (0.42, -0.06), (0.42, 0.06), (0.36, 0.13), (0.30, 0.10), (0.16, 0.12), (0.12, 0.19), (0, 0.20)], 22, col=lambda i, j: "5b3fa8" if 1 < i < 5 else (GOLD if i > 6 else (RED if (j // 2) % 2 else CREAM)))
            p.append(w.turn("x", -sy * math.pi / 2).move(sx * 1.55, sy * 2.10, 0.42) if sy < 0 else w.turn("x", -math.pi / 2).move(sx * 1.55, 2.10, 0.42))
    done("wagon", p, reach=0.7, sharp=45)

# ================================================================== Hothead: a sugar cube, 3.4 wide, 1.5 high
if wants("sugar"):
    def cube(x, y, z):
        d = brick(x, y, z, (0, 0, 0.75), (1.70, 1.70, 0.75), 0.24)
        return d + 0.022 * np.sin(x * 9.1 + 1.3 * np.sin(y * 7.0)) * np.sin(y * 8.3 + z * 5.0) * np.sin(z * 10.0 + x * 3.0)
    b = thin(clay(cube, (-1.9, -1.9, -0.2), (1.9, 1.9, 1.7), 0.10), 1500)
    tint(b, lambda v, n: ramp(np.clip(v[:, 2] / 1.5, 0, 1), [(0, "d8d2f0"), (0.35, "f4f1ff"), (1, "ffffff")]))
    p = [b]
    g = np.random.default_rng(4)
    for i in range(60):                                       # grains that catch the light
        f, u, w = int(g.integers(5)), g.uniform(-1.5, 1.5), g.uniform(-1.5, 1.5)
        at = (u, w, 1.49) if f == 0 else ((1.69 * (1 if f in (1, 3) else -1), u, 0.75 + w * 0.42) if f < 3 else (u, 1.69 * (1 if f == 3 else -1), 0.75 + w * 0.42))
        p.append(box(0.10, 0.10, 0.05, 0.015, 1, col=("ffffff", "fff3c4", "e3f4ff")[i % 3]).turn("z", g.uniform(0, 3)).move(*at))
    # a paper ribbon round it, so it is easy to see against the floor
    P = [(1.735 * x, 1.735 * y, 0.62) for x, y in ((1, 0.9), (0.97, 0.97), (0.9, 1), (-0.9, 1), (-0.97, 0.97), (-1, 0.9), (-1, -0.9), (-0.97, -0.97), (-0.9, -1), (0.9, -1), (0.97, -0.97), (1, -0.9))]
    band = join([box(max(0.05, math.dist(a, b)) + 0.03, 0.05, 0.36, 0.015, 1, col=HOT).turn("z", math.atan2(b[1] - a[1], b[0] - a[0])).move((a[0] + b[0]) / 2, (a[1] + b[1]) / 2, 0.62) for a, b in zip(P, P[1:] + P[:1])])
    p.append(band)
    for q in range(4):
        p.append(slab(star(0.24), 0.05, 0.015, 1, col=GOLD).move(0, -1.78, 0.62).turn("z", q * math.pi / 2))
    done("sugar", p, reach=0.7, sharp=50)

# ================================================================== Balloon Bash: a fort of wet sand, 11 by 11, its roof at 3.0, a tower on every corner
if wants("fort"):
    H, W = 3.0, 5.5
    def wall(x, y, z):
        d = brick(x, y, z, (0, 0, H / 2 - 0.2), (W - 0.12 + 0.16 * np.clip(1 - z / H, 0, 1), W - 0.12 + 0.16 * np.clip(1 - z / H, 0, 1), H / 2 + 0.2), 0.16)
        return d + 0.035 * waves(x, y, z, 1.2, 5)
    b = thin(clay(wall, (-6.0, -6.0, -0.3), (6.0, 6.0, 3.4), 0.22), 1900)
    tint(b, lambda v, n: np.where((np.abs(((v[:, 2] + 0.05) % 0.75) - 0.02) < 0.07)[:, None] & (n[:, 2] < 0.6)[:, None], np.array(rgb("e8a860")), np.where((n[:, 2] > 0.6)[:, None], np.array(rgb("ffe9bd")), ramp(np.clip(v[:, 2] / H, 0, 1), [(0, "f0b56c"), (1, "ffd18f")]))))
    p = [b]
    for sx in (-1, 1):
        for sy in (-1, 1):
            t = lathe([(1.22, -0.1), (1.12, 0.3), (1.06, 3.4), (1.22, 3.6), (1.24, 4.05), (1.10, 4.10), (1.02, 3.90), (0, 3.86)], 22, col=lambda i, j: "ffdc9c" if i > 2 else "ffcb82").move(sx * W, sy * W, 0)
            p.append(t)
            for k in range(6):
                a = TAU * (k + 0.5) / 6
                p.append(box(0.50, 0.34, 0.42, 0.10, 2, col="ffe3b0").turn("z", a + math.pi / 2).move(sx * W + 1.06 * math.cos(a), sy * W + 1.06 * math.sin(a), 4.22))
            cone = lathe([(1.02, 3.98), (0.96, 4.10), (0.10, 5.75), (0, 5.8)], 20, col=lambda i, j: (("3f9bff", "ff4757")[sx * sy > 0], CREAM)[(j // 2) % 2])
            p += [cone.move(sx * W, sy * W, 0), ball(0.17, 10, 6, col=GOLD).move(sx * W, sy * W, 5.86)]
    for q in range(4):                                        # on every side: battlements with a wide gap, a door of shells, a star
        side = []
        for s_ in (-1, 1):
            for k in range(2):
                side.append(box(0.92, 0.62, 0.72, 0.14, 2, col="ffe3b0").move(s_ * (2.72 + 1.30 * k), -W + 0.36, H + 0.28))
            side.append(slab(star(0.30), 0.10, 0.03, 1, col=("ff6fae", "57c7ff")[k]).turn("x", 0).move(s_ * 3.4, -W - 0.06, 1.75))
            side += [ball(0.19, 9, 6, col=(WHITE, "ffd1e6", "bfe6ff")[k % 3]).size(1, 0.5, 1).move(s_ * (2.3 + 0.42 * k), -W - 0.06, 0.62) for k in range(6)]
        p.append(join(side).turn("z", q * math.pi / 2))
    done("fort", p, reach=1.6, sharp=50, dark=0.55)

# ================================================================== Brolly Drop: round towers up into the sky. A storey is 6 high and 3.3 in radius, the crown 2.4 high and 5.1 in radius
if wants("storey"):
    p = [lathe([(3.30, 0.0), (3.22, 0.5), (3.18, 3.0), (3.22, 5.5), (3.30, 6.0)], 28, col=lambda i, j: ("fff3e2", "ffe6cd")[(j // 7 + i // 2) % 2])]
    p.append(ring(3.30, 0.30, 30, 8, col=WHITE, dye=1.0).move(0, 0, 0.0))
    for q in range(4):
        a = TAU * q / 4 + 0.4
        w = [ball(0.80, 18, 8, col="3f3a8c").size(1, 0.16, 1).move(0, -3.16, 3.2), ring(0.84, 0.17, 20, 7, col=GOLD).turn("x", math.pi / 2).move(0, -3.20, 3.2),
             box(0.10, 0.12, 1.6, 0.04, 1, col=GOLD).move(0, -3.30, 3.2), box(1.6, 0.12, 0.10, 0.04, 1, col=GOLD).move(0, -3.30, 3.2),
             box(1.9, 0.62, 0.34, 0.10, 2, col=WHITE, dye=1.0).move(0, -3.44, 2.02)]
        w += [ball(0.23, 9, 6, col=("ff6fae", "ffd23f", "ffffff", "ff8c33")[(k + q) % 4]).move(-0.72 + 0.48 * k, -3.50, 2.30) for k in range(4)]
        w += [ball(0.20, 8, 5, col="4ccf88").move(-0.50 + 0.48 * k, -3.58, 2.16) for k in range(3)]
        p.append(join(w).turn("z", a))
    done("storey", p, reach=0.9, sharp=45)

if wants("crown"):
    p = [lathe([(3.30, 0.0), (3.50, 0.4), (4.20, 1.3), (4.95, 1.9), (5.05, 2.4)], 32, col=lambda i, j: ("fff3e2", "ffe6cd")[(j // 4) % 2])]
    p.append(ring(3.34, 0.26, 30, 8, col=GOLD).move(0, 0, 0.1))
    for i in range(16):
        a = TAU * i / 16
        p.append(ball(0.62, 11, 7, col=WHITE, dye=(1.0, 0.0)[i % 2]).size(1.0, 0.5, 1.15).turn("z", a + math.pi / 2).move(4.95 * math.cos(a), 4.95 * math.sin(a), 1.95))
    done("crown", p, reach=0.9, sharp=45)

print("TOTAL", total)
export(os.path.abspath(argv[0]))
