"""The obstacles on the courses: padded toys, sized to fit the solid shapes in the scripts. All designs are original.

  blender -b --factory-startup --python tools/blender/world_props.py -- assets/worlds/props.glb [names]

A part with dye 1 takes the colour the script asks for. Pieces that come in several lengths are pulled apart in the
middle by World.stretched(), so their ends keep their shape.
"""
import math
import os
import sys

import numpy as np

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from world_kit import *  # noqa: E402,F403
from sculpt import *  # noqa: E402,F403

CREAM, GOLD, INK, WHITE = "fff3dc", "ffc93a", "2a1f4d", "ffffff"
HOT, BLUE, MINT, PURPLE, ORANGE, RED = "ff3d8b", "3f9bff", "36d6a8", "8a5cf6", "ff8c33", "ff4757"
argv = sys.argv[sys.argv.index("--") + 1:]
only = set(argv[1:])
total = 0
fresh()


def done(name, parts, **kw):
    global total
    if not only or name in only:
        total += finish(name, parts, **kw)


def wants(*names):
    return not only or only & set(names)


def fat(r0, z0, r1, z1, bulge, n=6):
    """The side of one blown-up link between two seams, as a piece of a lathe profile."""
    return [(r0 + (r1 - r0) * t + bulge * math.sqrt(max(0.0, math.sin(math.pi * t))), z0 + (z1 - z0) * t) for t in np.linspace(0, 1, n)]


def puffs(centres, r, up=(0, 0, 1), cols=(WHITE,), dyes=(0.0,), sides=10, steps=5, thin=0.80, closed=True, squash=1.0):
    """A chain of blown-up links along a closed or open line of points; colours take turns."""
    P = np.asarray(centres, float)
    n = len(P) if closed else len(P) - 1
    out = []
    for i in range(n):
        a, b = P[i], P[(i + 1) % len(P)]
        before, after = P[i - 1] if closed or i else a - (b - a), P[(i + 2) % len(P)] if closed or i < n - 1 else b + (b - a)
        ta, tb = (b - before), (after - a)
        v, f = [], []
        for k in range(steps + 1):
            t = k / steps
            d = ta / np.linalg.norm(ta) * (1 - t) + tb / np.linalg.norm(tb) * t
            d /= np.linalg.norm(d)
            side = np.cross(d, up)
            side /= np.linalg.norm(side)
            top = np.cross(side, d)
            h = np.linalg.norm(b - a)
            q = a + (b - a) * t + (ta / np.linalg.norm(ta) - tb / np.linalg.norm(tb)) * h * 0.125 * 4 * t * (1 - t)
            w = r * (thin + (1 - thin) * math.sqrt(max(0.0, math.sin(math.pi * t))))
            for j in range(sides):
                u = TAU * j / sides
                v.append(q + side * math.cos(u) * w + top * math.sin(u) * w * squash)
        for k in range(steps):
            for j in range(sides):
                m = (j + 1) % sides
                f.append((k * sides + j, k * sides + m, (k + 1) * sides + m, (k + 1) * sides + j))
        p = Part(v, f, cols[i % len(cols)], dyes[i % len(dyes)])
        mid = np.mean(p.v[:sides], 0)
        x, y, z = p.v[list(f[0][:3])]
        if np.dot(np.cross(y - x, z - x), (x + z) / 2 - mid) < 0:
            p.f = [q[::-1] for q in p.f]
        out.append(p)
    return out


def button(r, thick, col=GOLD, dye=0.0, star_col=WHITE):
    """A round cushion with a star on it, lying in the x-y plane."""
    return [lathe([(0, 0), (r * 0.86, 0), (r, thick * 0.3), (r, thick * 0.6), (r * 0.86, thick), (r * 0.70, thick * 0.92), (0, thick * 0.92)], 24, col=col, dye=dye),
            slab(star(r * 0.56, 0.5), thick * 0.5, thick * 0.12, 1, col=star_col).turn("x", -math.pi / 2).move(0, 0, thick * 0.95)]


# ================================================================== pieces that many rounds share

# the post in the middle of a spinner: a cushion for a foot, then a candy twist with gold straps
prof = [(0, 0), (0.78, 0), (0.88, 0.05), (0.90, 0.15), (0.84, 0.27), (0.74, 0.31)]
k0 = len(prof) - 1
rows = []
for a, b in ((0.31, 0.95), (0.95, 1.55), (1.55, 2.10)):
    rows += fat(0.70, a, 0.70, b, 0.085, 7)[1 if rows else 0:]
prof += rows
k1 = len(prof) - 1
prof += [(0.78, 2.12), (0.80, 2.20), (0.78, 2.30), (0.66, 2.36), (0, 2.38)]
b = lathe(prof, 24, col=lambda i, j: GOLD if i >= k1 or i == k0 else WHITE, dye=lambda i, j: 1.0 if i < k0 else (0.0 if i >= k1 or i == k0 else float(j // 4 % 2)))
z = np.clip(b.v[:, 2], 0.31, 2.10) * 1.5                     # the stripes run round it like on a stick of rock
b.v[:, 0], b.v[:, 1] = b.v[:, 0] * np.cos(z) - b.v[:, 1] * np.sin(z), b.v[:, 0] * np.sin(z) + b.v[:, 1] * np.cos(z)
done("spin_post", [b], reach=0.6)

# the knob on top: six soft ribs and a star button
seg = 36
rib = lambda a: 1 - 0.045 * (1 - abs(math.sin(a * 3)) ** 0.5)
b = ball(0.75, seg, 14, col=WHITE, dye=1.0)
b.warp(lambda v: v * np.array([rib(math.atan2(y, x)) for x, y, _z in v])[:, None])
done("spin_knob", [b, *[p.move(0, 0, 0.66) for p in button(0.30, 0.12)]], reach=0.4)

# the ring that carries the arms, turns with them
done("spin_ring", [lathe([(0.60, -0.34), (0.80, -0.36), (0.87, -0.28), (0.895, -0.12), (0.90, 0.0), (0.895, 0.12), (0.87, 0.28), (0.80, 0.36), (0.60, 0.34)], 28, col=lambda i, j: GOLD if i in (0, 1, 6, 7) else WHITE, dye=lambda i, j: 0.0 if i in (0, 1, 6, 7) else 1.0)], reach=0.4)

# a beach ball: six cloths sewn together, a round patch at both ends
seg, n = 48, 18
v = []
ln = lambda a: abs(math.sin(a * 3))
b = ball(1.0, seg, n, col=WHITE, dye=lambda i, j: 1.0 if (j // 8) % 2 == 0 else 0.0)
b.warp(lambda v: v * np.array([1 - 0.035 * (1 - min(1.0, ln(math.atan2(y, x)) * 2.4)) ** 2 * min(1.0, math.hypot(x, y) * 1.6) for x, y, _z in v])[:, None])
p = [b]
for s in (-1, 1):
    c = lathe([(0.30, 0.930), (0.30, 0.965), (0.27, 0.990), (0.16, 1.012), (0, 1.018)], 20, col=lambda i, j: GOLD)
    p.append(c if s > 0 else c.turn("x", math.pi))
done("beach_ball", p, reach=0.35, sharp=60)

# where the rope of a swinging ball is tied to it (ball of radius 1 below, its top at z = 0)
done("ball_cap", [lathe([(0.42, -0.12), (0.46, -0.05), (0.40, 0.03), (0.27, 0.05), (0.20, 0.10), (0.17, 0.22), (0.12, 0.30), (0, 0.31)], 18, col=lambda i, j: GOLD if i > 1 else CREAM)], reach=0.3)

# the joint above it: a drum along y with a star at both ends (hammers and swinging balls hang from it)
prof = [(0, -0.40), (0.50, -0.40), (0.60, -0.36), (0.64, -0.26), (0.60, -0.16), (0.56, -0.13), (0.56, 0.13), (0.60, 0.16), (0.64, 0.26), (0.60, 0.36), (0.50, 0.40), (0, 0.40)]
p = [lathe(prof, 24, col=lambda i, j: GOLD if i < 4 or i > 6 else CREAM).turn("x", math.pi / 2)]
for s in (-1, 1):
    p.append(slab(star(0.36, 0.5), 0.08, 0.03, 1, col=WHITE).move(0, s * 0.41, 0))
done("joint", p, reach=0.3)

# the handle of a hammer, 5 long, hanging down from the joint
prof = [(0, -5.0), (0.21, -5.0), (0.21, -4.08)] + [(0.30, -4.03), (0.32, -3.90), (0.30, -3.78), (0.215, -3.72)]
prof += [(0.205, -3.2), (0.205, -1.7)]
for k in range(4):
    prof += fat(0.21, -1.6 + k * 0.24, 0.21, -1.36 + k * 0.24, 0.045, 5)
prof += [(0.25, -0.60), (0.25, 0.0), (0, 0.0)]
done("handle", [lathe(prof, 14, col=lambda i, j: "eef0ff" if prof[i][1] < -1.62 and not -4.1 < prof[i][1] < -3.71 else (GOLD if prof[i][1] < -3.7 else WHITE), dye=lambda i, j: 1.0 if prof[i][1] > -1.62 and prof[i][1] < -0.6 else 0.0)], reach=0.3)

# bounce pad 4 x 4, its top 0.3 above the middle: a padded frame with corner cushions, springs and a tight cloth
def corner(cx, cy, a0, r, n=5):
    return [(cx + r * math.cos(a0 + math.pi / 2 * i / n), cy + r * math.sin(a0 + math.pi / 2 * i / n), 0) for i in range(n + 1)]


p, w, r = [], 1.72, 0.42
for k, (sx, sy) in enumerate(((1, 1), (-1, 1), (-1, -1), (1, -1))):
    arc = corner(sx * (w - r), sy * (w - r), k * math.pi / 2, r)
    d0, d1 = np.array((-math.sin(k * math.pi / 2), math.cos(k * math.pi / 2), 0)), np.array((-math.sin((k + 1) * math.pi / 2), math.cos((k + 1) * math.pi / 2), 0))
    a, b = np.array(arc[0]) - d0 * 0.34, np.array(arc[-1]) + d1 * 0.34
    pts = [a, *arc, b]
    rr = [0.225, 0.268, 0.28, 0.285, 0.285, 0.28, 0.268, 0.225]
    p.append(sweep(pts, rr, 12, col=GOLD))
    nxt = [(-1, 1), (-1, -1), (1, -1), (1, 1)][k]
    c = np.array(corner(nxt[0] * (w - r), nxt[1] * (w - r), (k + 1) * math.pi / 2, r)[0]) - d1 * 0.34
    side = [b + (c - b) * t for t in (0, 0.03, 0.08, 0.2, 0.8, 0.92, 0.97, 1)]
    p.append(sweep(side, [0.225, 0.252, 0.27, 0.28, 0.28, 0.27, 0.252, 0.225], 12, col=WHITE, dye=1.0))
frame = join(p)
frame.warp(lambda v: np.column_stack([v[:, 0], v[:, 1], np.clip(v[:, 2], -0.29, 0.30)]))
base = box(3.3, 3.3, 0.40, 0.16, 1, col="4a3f86").move(0, 0, -0.09)
done("pad_frame", [frame, base], reach=0.5)

# the cloth: rings that rise a little to the middle, an arrow-free star in the centre; square corners so that it can be pulled
prof = [(0, 0.24), (0.44, 0.24), (0.46, 0.21), (0.52, 0.21), (0.54, 0.235), (0.80, 0.232), (0.82, 0.205), (0.88, 0.205), (0.90, 0.225), (1.20, 0.218)]
cloth = box(2.92, 2.92, 0.12, 0.05, 1, col=WHITE, dye=1.0).move(0, 0, 0.145)
rings = [ring(0.62, 0.05, 32, 6, col=WHITE).size(1, 1, 0.5).move(0, 0, 0.205), ring(1.08, 0.05, 40, 6, col=WHITE).size(1, 1, 0.5).move(0, 0, 0.205)]
done("pad_cloth", [cloth, *rings, pillow_star(0.44, 0.10, 0.55, col=WHITE).turn("x", -math.pi / 2).move(0, 0, 0.215)], reach=0.25)

# a big fan: a swimming ring around it, a grille behind, five round paddles
p = puffs(circle(2.15, 14), 0.30, cols=(WHITE, WHITE), dyes=(1.0, 0.0))
p = [q.turn("x", math.pi / 2) for q in p]
for q in range(8):
    a = TAU * q / 8
    p.append(capsule((0.40 * math.cos(a), 0.34, 0.40 * math.sin(a)), (1.95 * math.cos(a + 0.5), 0.26, 1.95 * math.sin(a + 0.5)), 0.05, 6, col="d9d3f5"))
p += [ring(1.15, 0.05, 28, 6, col="d9d3f5").turn("x", math.pi / 2).move(0, 0.32, 0), ball(0.55, 16, 10, col=GOLD).size(1, 0.7, 1).move(0, 0.42, 0)]
done("fan_frame", p, reach=0.6)
p = []
for q in range(5):
    out = [(0.10, 0.18), (0.30, 0.50), (0.52, 0.95), (0.56, 1.40), (0.36, 1.72), (0.02, 1.78), (-0.24, 1.58), (-0.32, 1.10), (-0.24, 0.55), (-0.12, 0.18)]
    b = slab(out, 0.12, 0.05, 1, col=WHITE if q % 2 else WHITE, dye=0.0)
    b.warp(lambda v: np.column_stack([v[:, 0], v[:, 1] + v[:, 0] * 0.42, v[:, 2]]))
    p.append(b.turn("y", TAU * q / 5))
p += [lathe([(0, 0), (0.40, 0), (0.46, 0.08), (0.44, 0.20), (0.26, 0.34), (0, 0.38)], 20, col=WHITE, dye=1.0).turn("x", math.pi / 2).move(0, 0.05, 0)]
done("fan_blades", p, reach=0.5)

# doors: the leaf is 3.3 x 3.2 x 0.4 and can be pulled wider, posts and beam are pads
p = [box(3.3, 0.30, 3.2, 0.13, 2, col="d0c8ea", dye=1.0).move(0, 0, 1.6)]
for s in (-1, 1):
    for cx in (-0.79, 0.79):
        for cz in (0.83, 2.37):
            p.append(box(1.40, 0.16, 1.36, 0.075, 2, col=WHITE, dye=1.0).move(cx, s * 0.125, cz))
    p += [lathe([(0.52, 0), (0.55, 0.05), (0.50, 0.11), (0.42, 0.12), (0, 0.12)], 24, col=lambda i, j: GOLD if i < 3 else CREAM).turn("x", s * -math.pi / 2).move(0, s * 0.15, 1.60) for s in (s,)]
    p.append(pillow_star(0.36, 0.12, 0.55, col=HOT).move(0, s * 0.28, 1.60))
done("door_leaf", p, reach=0.5)
prof = [(0, 0), (0.30, 0), (0.36, 0.06), (0.36, 0.22), (0.28, 0.30)] + sum([fat(0.255, a, 0.255, a + 0.78, 0.05, 6) for a in (0.32, 1.10, 1.88)], []) + [(0.30, 2.70), (0.36, 2.78), (0.36, 3.02), (0.30, 3.18), (0, 3.20)]
done("door_post", [lathe(prof, 16, col=lambda i, j: GOLD if i < 5 or i > len(prof) - 7 else WHITE, dye=lambda i, j: 0.0 if i < 5 or i > len(prof) - 7 else (1.0 if (i - 5) // 6 % 2 == 0 else 0.0)).size(0.72, 1.12, 1)], reach=0.5)

# a round table that turns or floats: 9 m across, its top flat at 0, a padded rim and a bowl below
def table(name, petals):
    r = 4.5
    q = [(0, 0.0), (0.9, 0.0), (0.98, 0.0), (2.45, 0.0), (3.55, 0.0), (3.72, 0.0), (4.02, 0.0)]
    col = lambda i, j: [GOLD, WHITE, WHITE, WHITE, WHITE, GOLD][i]
    dye = lambda i, j: [0, 0, 1.0 if (j // 4) % 2 == 0 else 0.0, 0.45 if (j // 4) % 2 == 0 else 0.12, 0.45 if (j // 4) % 2 == 0 else 0.12, 0][i]
    top = lathe(q, 48, col=col, dye=dye)
    top.f = [f[::-1] for f in top.f]
    n = 24
    rim = puffs(circle(r - 0.25, n), 0.27, cols=(WHITE, WHITE), dyes=(1.0, 0.0), sides=10, steps=4, squash=0.95)
    rim = [x.move(0, 0, -0.245) for x in rim]
    bowl = lathe([(0, -1.18), (1.3, -1.16), (2.4, -1.02), (2.6, -0.98), (3.4, -0.78), (3.9, -0.55), (4.15, -0.30)], 48, col=lambda i, j: WHITE, dye=lambda i, j: 0.0 if i == 2 else 1.0)
    p = [top, *rim, bowl, slab(star(0.66, 0.5), 0.03, 0.0, 1, col=WHITE).turn("x", -math.pi / 2).move(0, 0, 0.005)]
    done(name, p, reach=0.7)


table("table", 12)

# the stop on a turning island: a low jelly dome (radius 1.35 like its solid ball)
b = ball(1.35, 36, 16, col=WHITE, dye=lambda i, j: 0.0 if i in (9, 12) else 1.0)
done("jelly", [b, *[p.move(0, 0, 1.28) for p in button(0.34, 0.16)], ring(1.32, 0.16, 32, 8, col=CREAM).move(0, 0, -0.06)], reach=0.6)

# ================================================================== pieces of single rounds

# Cannon Cove: a chubby cannon with a trumpet for a mouth, standing on a cushion. It points up, its joint is at 0.
done("cannon_foot", [lathe([(0, 0), (1.34, 0), (1.50, 0.07), (1.52, 0.20), (1.44, 0.32), (1.22, 0.38), (0.98, 0.40), (0.90, 0.52), (0.92, 0.70), (0.80, 0.86), (0, 0.88)], 32, col=lambda i, j: CREAM if i < 5 else (GOLD if i in (6, 7) else WHITE), dye=lambda i, j: 0.0 if i < 5 or i in (6, 7) else 1.0)], reach=0.5)
prof = [(0.98 * math.sin(t), -0.27 - 0.98 * math.cos(t)) for t in np.linspace(0, math.pi / 2, 7)]
prof += [(1.02, -0.10), (1.10, -0.06), (1.13, 0.05), (1.10, 0.16), (1.00, 0.20), (0.96, 0.40), (0.90, 0.72), (0.86, 0.98), (0.92, 1.02), (0.94, 1.10), (0.88, 1.16), (0.90, 1.30), (1.02, 1.44)]
prof += [(1.16, 1.50), (1.22, 1.58), (1.18, 1.68), (1.04, 1.72), (0.90, 1.67), (0.80, 1.50), (0.74, 1.20), (0, 1.10)]
shade = lambda i, j: GOLD if i in (7, 8, 9, 14, 15) or 19 <= i <= 22 else (INK if i > 24 else ("5a4488" if i > 22 else WHITE))
p = [lathe(prof, 32, col=shade, dye=lambda i, j: 1.0 if shade(i, j) == WHITE else 0.0)]
for s in (-1, 1):
    tyre = [ring(0.52, 0.19, 24, 9, col=WHITE).size(1, 1, 0.9), *[q.move(0, 0, 0.0) for q in button(0.40, 0.18)], lathe([(0.40, -0.12), (0.40, 0.02), (0, 0.02)], 16, col=GOLD)]
    p += [t.turn("y", s * math.pi / 2).move(s * 1.16, 0, -0.30) for t in tyre]
    p += [ball(0.17, 14, 9, col=INK).size(0.85, 0.5, 1.35).move(s * 0.30, -0.93, 0.44), ball(0.05, 7, 5, col=WHITE).move(s * 0.30 + 0.05, -1.01, 0.54), ball(0.13, 10, 6, col="ff9ab0").size(1.3, 0.4, 0.8).move(s * 0.58, -0.80, 0.26)]
done("cannon", p, reach=0.7)

# the end of a long roller (radius 1.6), its outer face at z = 0
done("log_end", [lathe([(1.60, -0.95), (1.72, -0.90), (1.80, -0.72), (1.82, -0.48), (1.78, -0.24), (1.66, -0.06), (1.44, -0.02), (1.36, -0.10), (0.7, -0.10), (0, -0.10)], 32, col=lambda i, j: GOLD if i < 7 else (CREAM if (j // 4) % 2 else WHITE), dye=lambda i, j: 0.0 if i < 7 or (j // 4) % 2 else 1.0), *[q.move(0, 0, -0.12) for q in button(0.62, 0.14)]], reach=0.5)

# a ram that comes out of the wall: five cushions and a round nose, 6 long, looking to -x
p = [box(1.24, 3.0, 2.2, 0.34, 3, col=WHITE, dye=1.0 if k % 2 == 0 else 0.0).move(-2.38 + k * 1.19, 0, 0) for k in range(5)]
p += [box(5.6, 2.5, 1.7, 0.2, 1, col="5a4488")]
p += [q.turn("y", -math.pi / 2).move(-2.98, 0, 0) for q in button(0.86, 0.20)]
done("ram", p, reach=0.6)

# a wall of four cushions, 14 x 3 x 1.2
p = [box(13.4, 0.9, 2.6, 0.2, 1, col="5a4488")]
for k in range(4):
    p.append(box(3.52, 1.2, 3.0, 0.32, 3, col=WHITE, dye=1.0 if k % 2 == 0 else 0.0).move(-5.24 + k * 3.493, 0, 0))
    for s in (-1, 1):
        p += [q.turn("x", s * -math.pi / 2).move(-5.24 + k * 3.493, s * 0.56, 0) for q in button(0.52, 0.10, col=CREAM if k % 2 == 0 else GOLD, star_col=HOT if k % 2 == 0 else WHITE)]
done("slide_wall", p, reach=0.6)

# the organ in the middle of the merry-go-round: a drum with arches, pipes, a barley-sugar pole
if wants("organ"):
    prof = [(0, 0), (1.62, 0), (1.70, 0.06), (1.70, 0.22), (1.58, 0.30), (1.56, 0.36), (1.60, 0.70), (1.60, 1.05), (1.56, 1.34), (1.64, 1.38), (1.80, 1.44), (1.82, 1.54), (1.74, 1.63), (0, 1.63)]
    p = [lathe(prof, 32, col=lambda i, j: GOLD if i < 4 or i > 8 else "8a5be8")]
    for i in range(8):
        a = TAU * i / 8
        c = [HOT, MINT, BLUE, ORANGE][i % 4]
        arch = [(-0.42, 0.42), (0.42, 0.42), *[(0.42 * math.cos(t), 0.86 + 0.42 * math.sin(t)) for t in np.linspace(0, math.pi, 9)]]
        inn = [(x * 0.74, 0.42 + (z - 0.42) * 0.80 + 0.06) for x, z in arch]
        p += [t.turn("z", a) for t in (slab(arch, 0.12, 0.04, 1, col=GOLD).move(0, -1.58, 0), slab(inn, 0.08, 0.02, 1, col=c).move(0, -1.64, 0), pillow_star(0.19, 0.10, 0.55, col=WHITE).move(0, -1.68, 0.86))]
    pole = lathe([(0.60, 1.6)] + [(0.60, 1.6 + 7.6 * t) for t in np.linspace(0.02, 1, 44)], 18, col=lambda i, j: CREAM if (j // 3) % 2 else "ff7ab0")
    w = pole.v[:, 2] * 1.15
    a = np.arctan2(pole.v[:, 1], pole.v[:, 0])
    r = 0.565 + 0.05 * np.abs(np.cos(1.5 * a)) ** 0.6
    pole.v = np.column_stack([r * np.cos(a + w), r * np.sin(a + w), pole.v[:, 2]])
    p.append(pole)
    for i in range(14):
        a = TAU * i / 14
        h = 1.7 + 0.85 * abs(math.sin(a * 1.5))
        t = lathe([(0.13, 0), (0.19, 0.30), (0.19, h - 0.12), (0.235, h - 0.10), (0.24, h - 0.02), (0.20, h), (0.15, h), (0.13, h - 0.25), (0, h - 0.25)], 12, col=lambda i2, j: INK if i2 > 5 else (GOLD if i % 2 else "ffe9a8"))
        mouth = box(0.17, 0.08, 0.14, 0.03, 1, col=INK).move(0, -0.17, 0.52)
        p += [q.turn("z", a).move(1.18 * math.cos(a - math.pi / 2), 1.18 * math.sin(a - math.pi / 2), 1.6) for q in (t, mouth)]
    done("organ", p, reach=0.7)

# its roof: a scalloped tent, hollow side at 0
if wants("tent"):
    rows = 9
    prof = [(6.6 + (0.34 - 6.6) * u, 2.9 * u ** 1.35) for u in np.linspace(0, 1, rows)]
    t = lathe(prof, 64, col=lambda i, j: HOT if (j // 4) % 2 else CREAM)
    a = np.arctan2(t.v[:, 1], t.v[:, 0])
    sag = np.abs(np.sin(a * 8))
    d = np.hypot(t.v[:, 0], t.v[:, 1])
    t.v[:, 2] -= 0.16 * sag * np.sin(np.pi * np.clip((d - 0.34) / 6.26, 0, 1)) * 1.4
    p = [t, lathe([(6.5, 0.0), (0, 0.06)], 32, col="ffd9ec")]
    p[1].f = [f[::-1] for f in p[1].f]
    flap = [(-1.27, 0.12), (1.27, 0.12), *[(1.27 * math.cos(x), -0.30 - 0.62 * math.sin(x)) for x in np.linspace(0, math.pi, 11)]]
    for i in range(16):
        q = slab(flap, 0.14, 0.05, 1, col=GOLD if i % 2 else "8a5be8")
        q.warp(lambda v: np.column_stack([v[:, 0], v[:, 1] + v[:, 0] ** 2 * 0.075, v[:, 2]]))
        p.append(q.move(0, -6.50, 0).turn("z", TAU * (i + 0.5) / 16))
    p += puffs(circle(6.52, 32), 0.17, cols=(GOLD, WHITE), sides=8, steps=3)
    p.append(bulbs([(6.62 * math.cos(TAU * i / 32), 6.62 * math.sin(TAU * i / 32), -0.36) for i in range(32)], 0.13))
    p += [lathe([(0.34, 2.82), (0.46, 2.90), (0.44, 3.02), (0.30, 3.06), (0.24, 3.16), (0, 3.18)], 18, col=GOLD), ball(0.40, 18, 10, col=GOLD).move(0, 0, 3.46), pillow_star(0.62, 0.3, 0.55, col="ffe37a").move(0, 0, 4.2)]
    done("tent", p, reach=1.6, sharp=50)

# the clock works in the middle of the dial: cushion, drum with little arches, jelly dome with a key
if wants("clock_hub"):
    prof = [(0, 0), (3.10, 0), (3.20, 0.06), (3.22, 0.22), (3.14, 0.36), (2.98, 0.42), (2.92, 0.50), (2.84, 0.80), (2.74, 1.08), (2.68, 1.20), (2.74, 1.24), (2.76, 1.36), (2.68, 1.47), (2.50, 1.48), (2.44, 1.44), (0, 1.44)]
    p = [lathe(prof, 48, col=lambda i, j: GOLD if i < 5 or 9 <= i <= 12 else ("7a4fe8" if i < 9 else "b79bff"))]
    for i in range(12):
        a = TAU * i / 12
        p.append(slab(star(0.24, 0.5) if i % 3 else star(0.34, 0.5), 0.10, 0.03, 1, col=[HOT, CREAM, CREAM][i % 3]).turn("x", -0.24).move(0, -2.84, 0.80).turn("z", a))
    b = ball(1.5, 48, 16, col=HOT).size(1, 1, 0.5)
    b.warp(lambda v: v * np.array([1 - 0.05 * (1 - abs(math.sin(math.atan2(y, x) * 4)) ** 0.5) * min(1.0, math.hypot(x, y)) for x, y, _z in v])[:, None])
    p += [b.move(0, 0, 1.45), lathe([(0.40, 2.12), (0.44, 2.18), (0.40, 2.26), (0.18, 2.30), (0.16, 2.42), (0, 2.42)], 18, col=GOLD)]
    p += [ring(0.17, 0.075, 18, 8, col=GOLD).turn("x", math.pi / 2).move(s * 0.19, 0, 2.58) for s in (-1, 1)]
    done("clock_hub", p, reach=0.8)
    spade = [(-0.30, -1.0), (0.30, -1.0), (0.42, -0.4), (0.32, 0.6), (0.24, 2.2), (0.30, 4.6), (0.42, 5.6), (0.30, 6.2), (0.34, 7.0), (0.92, 7.5), (1.22, 8.2), (1.02, 8.9), (0.44, 9.7), (0.0, 10.9)]
    spade += [(-x, z) for x, z in spade[2:-1][::-1]]
    hole = [(0.44 * math.cos(t), 8.15 + 0.52 * math.sin(t)) for t in np.linspace(0, TAU, 17)[:-1]]
    p = [slab(spade, 0.34, 0.11, 2, col="7a4fe8"), slab(hole, 0.40, 0.05, 1, col=GOLD), slab([(x * 0.55, z) for x, z in ((-0.3, 1.0), (0.3, 1.0), (0.34, 4.6), (-0.34, 4.6))], 0.40, 0.05, 1, col=GOLD), pillow_star(0.30, 0.46, 0.55, col=WHITE).move(0, 0, 8.15)]
    done("clock_hand", [q.turn("x", -math.pi / 2) for q in p] + [lathe([(0.62, -0.22), (0.70, -0.12), (0.70, 0.14), (0.58, 0.24), (0, 0.26)], 24, col=GOLD)], reach=0.5)

# Pump Party: a foot pump of three bellows with a padded pedal, and the valve that lets the air out
done("pump_base", [lathe([(0, 0.03), (1.62, 0.03), (1.66, 0.05), (1.84, 0.05), (1.96, 0.02), (1.98, -0.05)][::-1], 36, col=lambda i, j: "e8dff8" if i > 2 else CREAM)], reach=0.3)
prof = [(1.02, 0.02)] + sum([[(1.10 + 0.32 * math.sqrt(max(0, math.sin(math.pi * t))), 0.04 + (k + t) * 0.30) for t in np.linspace(0.03, 0.97, 7)] for k in range(3)], []) + [(1.02, 0.95)]
done("pump_folds", [lathe(prof, 32, col=lambda i, j: WHITE, dye=lambda i, j: 1.0 if ((i - 1) // 7) % 2 == 0 else 0.35)], reach=0.35)
p = [lathe([(0, -0.30), (1.40, -0.30), (1.54, -0.26), (1.60, -0.16), (1.58, -0.06), (1.48, 0.0), (1.30, 0.005), (1.22, -0.03), (0, -0.03)], 36, col=WHITE, dye=lambda i, j: 0.0 if i < 7 else 1.0)]
foot = [(0.30 * math.cos(t), 0.34 + 0.40 * math.sin(t)) for t in np.linspace(0, TAU, 17)[:-1]]
heel = [(0.23 * math.cos(t), -0.42 + 0.24 * math.sin(t)) for t in np.linspace(0, TAU, 13)[:-1]]
for s in (-1, 1):
    p += [slab([(x + s * 0.44, z) for x, z in o], 0.05, 0.02, 1, col=WHITE).turn("x", -math.pi / 2).move(0, 0, -0.02) for o in (foot, heel)]
done("pump_pedal", p, reach=0.35)
p = [lathe([(0, 0), (0.80, 0), (0.86, 0.03), (0.78, 0.07), (0.52, 0.10), (0.46, 0.18), (0.40, 0.34), (0.44, 0.38), (0.58, 0.40), (0.62, 0.46), (0.61, 0.54), (0.52, 0.58), (0, 0.58)], 24, col=lambda i, j: CREAM if i < 4 else (GOLD if i < 7 else RED))]
p += [slab(star(0.28, 0.5), 0.08, 0.03, 1, col=WHITE).turn("x", -math.pi / 2).move(0, 0, 0.58)]
done("valve", p, reach=0.4)

# the puffer fish that is pumped up: round belly, thick lips, soft spikes; 5 m from its middle to its skin
if wants("puffer"):
    def puffer(x, y, z):
        s = orb(x, y, z, (0, 0, 0), (4.6, 5.2, 4.9))
        s = smin(s, orb(x, y, z, (0, 5.4, 0.2), (0.9, 1.5, 1.2)), 1.3)
        for i in range(34):
            q = i * 2.399963
            c = 0.95 - 1.55 * (i + 0.5) / 34
            d = np.array((math.sqrt(1 - c * c) * math.cos(q), math.sqrt(1 - c * c) * math.sin(q), c))
            if d[1] < -0.55 and d[2] < 0.75:
                continue
            at = d * (4.55, 5.1, 4.85)
            s = smin(s, stick(x, y, z, at, at + d * 0.75, 0.42, 0.10), 0.35)
        return s
    b = thin(clay(puffer, (-6, -6, -5.8), (6, 7.6, 6.2), 0.26), 3400)
    def skin_of(v, n):
        low = np.clip((-v[:, 2] - 0.9 - v[:, 1] * 0.12) / 0.25, 0, 1)
        c = np.outer(1 - low, rgb("ffffff")) + np.outer(low, rgb("fff6e6"))
        dots = (np.sin(v[:, 0] * 1.9) * np.sin(v[:, 1] * 1.9) * np.sin(v[:, 2] * 1.9 + 1) > 0.55) & (v[:, 2] > 1.0)
        c = np.where(dots[:, None], np.array(rgb("d9d2ee")), c)
        return c, 1 - low
    tint(b, skin_of)
    p = [b]
    for s in (-1, 1):
        p += [ball(1.18, 24, 14, col=WHITE).move(s * 2.05, -4.05, 1.75), ball(0.72, 20, 10, col=INK).size(1, 0.5, 1.15).move(s * 1.95, -5.05, 1.80), ball(0.22, 10, 6, col=WHITE).move(s * 1.95 + 0.24, -5.36, 2.20), ball(0.70, 14, 8, col="ff9ab0").size(1.3, 0.35, 0.8).move(s * 3.05, -3.95, 0.05)]
        fin = [(0, -0.9), (1.5, -1.5), (2.5, -1.2), (2.9, -0.3), (2.5, 0.2), (2.9, 0.8), (2.2, 1.4), (0, 0.9)]
        q = slab(fin, 0.42, 0.18, 2, col=WHITE, dye=0.7)
        p.append((q if s > 0 else q.size(-1, 1, 1)).turn("z", s * 0.45).move(s * 4.3, 0.6, -0.5))
    p.append(slab([(0, -0.8), (1.0, -2.2), (2.3, -2.7), (2.0, -0.9), (1.7, 0), (2.0, 0.9), (2.3, 2.7), (1.0, 2.2), (0, 0.8)], 0.46, 0.2, 2, col=WHITE, dye=0.7).turn("z", math.pi / 2).move(0, 6.3, 0.2))
    p.append(ring(0.62, 0.34, 28, 12, col=HOT).size(1.35, 0.85, 1).turn("x", math.pi / 2).move(0, -5.15, -0.55))
    p.append(ball(0.62, 16, 8, col="5c2450").size(1.2, 0.35, 0.75).move(0, -5.12, -0.55))
    done("puffer", p, reach=1.8, sharp=70)

# Tilting raft: a mast like a stick of rock with a pennant, and the swimming ring under the deck
if wants("raft_mast"):
    mast = lathe([(0.50 - 0.15 * t, 7.0 * t) for t in np.linspace(0, 1, 30)], 16, col=lambda i, j: CREAM if (j // 4) % 2 else RED)
    w = mast.v[:, 2] * 1.1
    mast.v[:, 0], mast.v[:, 1] = mast.v[:, 0] * np.cos(w) - mast.v[:, 1] * np.sin(w), mast.v[:, 0] * np.sin(w) + mast.v[:, 1] * np.cos(w)
    p = [mast, lathe([(1.02, 0), (1.10, 0.05), (1.10, 0.20), (1.00, 0.30), (0.92, 0.34), (0.90, 0.52), (0.82, 0.62), (0.52, 0.66)], 28, col=lambda i, j: GOLD if i in (3, 4) else BLUE)]
    p += [ball(0.55, 20, 12, col=GOLD).move(0, 0, 7.2), lathe([(0.36, 6.40), (0.48, 6.46), (0.48, 6.62), (0.36, 6.68)], 16, col=GOLD), lathe([(0.37, 5.08), (0.47, 5.13), (0.47, 5.27), (0.37, 5.32)], 16, col=GOLD)]
    for i in range(5):                                       # wide at the mast, a soft wave in the cloth
        a, c = 0.34 + i * 0.58, 0.34 + (i + 1) * 0.58
        h = lambda x: 0.66 - 0.17 * (x - 0.34)
        q = slab([(a, 5.85 - h(a)), ((a + c) / 2, 5.85 - h((a + c) / 2)), (c, 5.85 - h(c)), (c, 5.85 + h(c)), ((a + c) / 2, 5.85 + h((a + c) / 2)), (a, 5.85 + h(a))], 0.12, 0.0, 1, col=HOT if i % 2 == 0 else WHITE)
        p.append(q.warp(lambda v: np.column_stack([v[:, 0], v[:, 1] + 0.16 * np.sin(v[:, 0] * 2.4), v[:, 2]])))
    done("raft_mast", p, reach=0.6)
    done("raft_ring", puffs(circle(12.82, 30), 0.72, cols=(RED, WHITE), sides=12, steps=5, thin=0.84), reach=1.0)

# Harbour: the mast that holds the flag of a berth
if wants("flag_mast"):
    p = [lathe([(0.60, 0), (0.75, 0.05), (0.76, 0.18), (0.66, 0.28), (0.52, 0.34), (0.46, 0.44), (0.33, 0.50)], 24, col=lambda i, j: PURPLE if i < 4 else GOLD)]
    mast = lathe([(0.32 - 0.10 * t, 0.4 + 6.6 * t) for t in np.linspace(0, 1, 30)], 12, col=lambda i, j: CREAM if (j // 3) % 2 else "9fd4ff")
    w = mast.v[:, 2] * 1.3
    mast.v[:, 0], mast.v[:, 1] = mast.v[:, 0] * np.cos(w) - mast.v[:, 1] * np.sin(w), mast.v[:, 0] * np.sin(w) + mast.v[:, 1] * np.cos(w)
    done("flag_mast", [mast, *p, ball(0.42, 18, 10, col=GOLD).move(0, 0, 7.2), lathe([(0.22, 6.62), (0.34, 6.67), (0.34, 6.80), (0.22, 6.86)], 14, col=GOLD)], reach=0.5)

# Brolly Drop: windmill tower with shingle skirts, its four sails, swimming-ring trampolines, fans and rings
if wants("mill_tower", "mill_sails_a", "mill_sails_b"):
    prof, own = [(2.6, 0)], [0]
    tiers = 8
    for k in range(tiers):
        z0, z1 = 30 * k / tiers, 30 * (k + 1) / tiers
        r0, r1 = 2.6 - 1.5 * k / tiers, 2.6 - 1.5 * (k + 1) / tiers
        prof += [(r0 + 0.10, z0 + 0.10), (r0 + 0.12, z0 + 0.45), (r1 + 0.02, z1 - 0.10), (r1 - 0.06, z1)]
        own += [k] * 4
    p = [lathe(prof, 20, col=lambda i, j: WHITE if i % 4 != 0 else "cfc4ea", dye=lambda i, j: 1.0 if own[i + 1] % 2 else 0.0)]
    for k in range(2, 8, 2):
        r = 2.6 - 1.5 * (k + 0.5) / tiers + 0.08
        z = 30 * (k + 0.5) / tiers
        arch = [(-0.42, -0.6), (0.42, -0.6), *[(0.42 * math.cos(t), 0.2 + 0.42 * math.sin(t)) for t in np.linspace(0, math.pi, 9)]]
        p += [slab(arch, 0.30, 0.08, 1, col=GOLD).move(0, -r, z), slab([(x * 0.68, y * 0.72 + 0.04) for x, y in arch], 0.12, 0.0, 1, col="ffe9a0", glow=(0.0, STEADY)).move(0, -r - 0.12, z), box(1.15, 0.36, 0.20, 0.08, 1, col=WHITE).move(0, -r - 0.04, z - 0.62)]
    done("mill_tower", p, reach=1.5, sharp=50)
    for name, long in (("mill_sails_a", 7.6), ("mill_sails_b", 7.0)):
        p = [lathe([(0, -0.95), (0.70, -0.85), (1.05, -0.45), (1.15, 0.0), (1.05, 0.45), (0.92, 0.62), (0.70, 0.80), (0, 0.88)], 24, col=GOLD).turn("x", math.pi / 2), *[q.turn("x", math.pi / 2).move(0, -0.82, 0) for q in button(0.55, 0.18, col=HOT)]]
        for i in range(4):
            arm = [capsule((0, 0, 0.6), (0, 0, long - 0.16), 0.18, 10, col=CREAM)]
            for j in range(4):
                arm.append(box(2.2, 0.36, long * 0.172, 0.16, 2, col=WHITE, dye=1.0 if j % 2 == 0 else 0.0).move(0.75, -0.05, long * (0.36 + j * 0.18)))
            p += [q.turn("y", TAU * i / 4) for q in arm]
        done(name, p, reach=0.6)
    done("mill_cap", [lathe([(1.30, -1.05), (1.62, -0.95), (1.70, -0.65), (1.60, -0.40), (1.50, 0.1), (1.18, 0.85), (0.62, 1.38), (0, 1.54)], 24, col=lambda i, j: GOLD if i < 3 else WHITE, dye=lambda i, j: 0.0 if i < 3 or i > 4 else 1.0)], reach=0.6)
p = [q.move(0, 0, -0.12) for q in puffs(circle(2.3, 14), 0.42, cols=(HOT, WHITE), sides=10, steps=5, squash=0.88)]
p += [lathe([(2.05, -0.02), (1.2, 0.08), (0, 0.08)], 32, col=WHITE, dye=1.0), ring(1.25, 0.05, 32, 6, col=WHITE).size(1, 1, 0.5).move(0, 0, 0.085), pillow_star(0.62, 0.10, 0.55, col=WHITE).turn("x", -math.pi / 2).move(0, 0, 0.09), lathe([(2.0, -0.10), (1.0, -0.62), (0.45, -0.75)], 24, col="cfc4ea")]
p[-1].f = [f[::-1] for f in p[-1].f]
done("air_ring", p, reach=0.6)
p = [lathe([(3.95, 0), (4.10, 0.10), (4.22, 0.35), (4.22, 0.70), (4.12, 0.92), (4.22, 1.00), (4.28, 1.14), (4.18, 1.28), (3.86, 1.32), (3.70, 1.20), (3.62, 0.70), (0, 0.66)], 40, col=lambda i, j: (CREAM if (j // 2) % 2 else WHITE) if i < 4 else (GOLD if i < 9 else INK), dye=lambda i, j: 1.0 if i < 4 and (j // 2) % 2 else 0.0)]
done("air_drum", p, reach=0.8)
p = []
for q in range(5):
    out = [(0.2, -0.32), (1.2, -0.75), (2.4, -0.98), (3.2, -0.70), (3.45, 0.0), (3.1, 0.62), (2.0, 0.72), (0.9, 0.46), (0.2, 0.32)]
    b = slab(out, 0.16, 0.06, 1, col=GOLD if q % 2 else WHITE).turn("x", -math.pi / 2)
    b.warp(lambda v: np.column_stack([v[:, 0], v[:, 1], v[:, 2] + v[:, 1] * 0.36]))
    p.append(b.turn("z", TAU * q / 5))
p.append(lathe([(0.66, -0.3), (0.74, 0.0), (0.66, 0.34), (0.36, 0.56), (0, 0.62)], 20, col=HOT))
done("air_blades", p, reach=0.6)
p = [q.turn("x", math.pi / 2) for q in puffs(circle(2.7, 20), 0.38, cols=(GOLD, GOLD, WHITE, WHITE), sides=10, steps=4)]
done("hoop", p + [pillow_star(0.82, 0.62, 0.55, col=HOT).move(0, 0, 2.72)], reach=0.5)
if wants("storm_cloud"):
    lobes = [((0, 0, 0.0), 1.55), ((-1.6, -0.2, -0.2), 1.15), ((1.6, -0.1, -0.15), 1.22), ((-0.75, 0.2, 0.85), 1.1), ((0.8, -0.1, 0.72), 1.05), ((-2.4, 0, -0.45), 0.7), ((2.45, 0, -0.4), 0.75)]
    b = thin(clay(lambda x, y, z: smax(melt([orb(x, y, z, c, r) for c, r in lobes], 0.16), -0.95 - z, 0.4), (-3.4, -2.0, -1.4), (3.5, 2.0, 2.2), 0.14), 1500)
    tint(b, lambda v, n: ramp(np.clip(n[:, 2] * 0.55 + 0.45, 0, 1), [(0, "4f5590"), (0.45, "7f86b8"), (1, "b4bae0")]))
    p = [b]
    for s in (-1, 1):
        p += [ball(0.30, 14, 9, col=INK).size(0.78, 0.45, 1.15).move(s * 0.60, -1.50, 0.12), ball(0.08, 7, 5, col=WHITE).move(s * 0.60 + 0.08, -1.64, 0.28), box(0.95, 0.24, 0.24, 0.09, 1, col=INK).turn("y", s * -0.42).move(s * 0.62, -1.46, 0.62)]
    p.append(capsule((-0.28, -1.56, -0.42), (0.28, -1.56, -0.42), 0.075, 8, col=INK))
    done("storm_cloud", p, reach=1.0, sharp=80)

# wind-up ducks, the plain one and the golden one, and the key in their back
if wants("duck", "duck_gold", "duck_key"):
    def duck(x, y, z):
        s = orb(x, y, z, (0, 0, 0.56), (0.52, 0.64, 0.42))
        s = smin(s, stick(x, y, z, (0, 0.50, 0.74), (0, 0.80, 1.06), 0.20, 0.07), 0.14)
        s = smin(s, stick(x, y, z, (0, -0.30, 0.80), (0, -0.33, 1.05), 0.24), 0.12)
        s = smin(s, orb(x, y, z, (0, -0.35, 1.23), (0.37, 0.36, 0.36)), 0.08)
        return smin(s, stick(x, y, z, (0, -0.28, 1.55), (0, -0.16, 1.70), 0.07, 0.03), 0.06)
    for name, skin_col, wing, beak in (("duck", "ffe14d", "ffc21f", "ff7a1a"), ("duck_gold", "ffb81c", "ff9500", "ff3d6e")):
        b = thin(clay(duck, (-0.8, -1.0, 0.0), (0.8, 1.1, 1.9), 0.055), 700)
        tint(b, lambda v, n: paint(skin_col, len(v)))
        p = [b, ball(0.20, 14, 7, col=beak).size(1.15, 1.35, 0.42).move(0, -0.74, 1.20), ball(0.17, 12, 6, col=mixc(beak, "000000", 0.14)).size(1.0, 1.1, 0.32).move(0, -0.68, 1.11)]
        for s in (-1, 1):
            p += [ball(1.0, 14, 8, col=wing).size(0.13, 0.34, 0.20).turn("x", 0.30).turn("z", s * 0.16).move(s * 0.50, 0.06, 0.62), ball(1.0, 10, 6, col=wing).size(0.09, 0.20, 0.10).turn("x", 0.62).move(s * 0.52, 0.34, 0.76)]
            p += [ball(0.075, 10, 7, col=INK).size(0.7, 0.7, 1.25).move(s * 0.18, -0.67, 1.34), ball(0.024, 5, 3, col=WHITE).move(s * 0.18 + 0.02, -0.725, 1.385), ball(0.07, 8, 5, col="ff9a9a").size(1.1, 0.5, 0.75).move(s * 0.27, -0.60, 1.18), ball(0.17, 12, 6, col=beak).size(1.0, 1.5, 0.45).move(s * 0.24, -0.12, 0.08)]
        if name == "duck_gold":
            crown = lathe([(0.19, 0), (0.22, 0.03), (0.20, 0.07), (0.25, 0.22)], 15, col="fff3b8")
            crown.v[-15:, 2] += np.tile([0.10, -0.03, -0.03], 5)
            p += [crown.move(0, -0.30, 1.52), lathe([(0, 0.02), (0.19, 0.02)], 15, col=HOT).move(0, -0.30, 1.56)]
            p[-1].f = [f[::-1] for f in p[-1].f]
        done(name, p, reach=0.45, sharp=70)
    done("duck_key", [capsule((0, -0.02, 0), (0, 0.26, 0), 0.05, 8, col="e7e9f5"), ring(0.13, 0.05, 14, 7, col=RED).turn("x", math.pi / 2).move(-0.18, 0.32, 0), ring(0.13, 0.05, 14, 7, col=RED).turn("x", math.pi / 2).move(0.18, 0.32, 0), ball(0.08, 8, 5, col=RED).move(0, 0.32, 0)], reach=0.2)

# bushes that spring: a big one and a small one, with leaves and flowers
for name, r in (("bush", 2.1), ("bush_big", 3.0)):
    if not wants(name):
        continue
    def bush(x, y, z):
        s = orb(x, y, z, (0, 0, 0.35), (r * 0.97, r * 0.97, r * 0.61))
        for i in range(6):
            a = TAU * i / 6
            s = smin(s, orb(x, y, z, (math.cos(a) * r * 0.66, math.sin(a) * r * 0.66, 0.45), r * 0.43), 0.10)
        return smax(s - 0.05 * waves(x, y, z, 0.55, 4, 6), -0.05 - z, 0.05)
    b = thin(clay(bush, (-r * 1.3, -r * 1.3, -0.3), (r * 1.3, r * 1.3, r * 0.9), 0.10 * r / 2.1), 1500)
    tint(b, lambda v, n: ramp(np.clip(n[:, 2] * 0.45 + 0.30 + 0.28 * v[:, 2] / r + 0.18 * waves(v[:, 0], v[:, 1], v[:, 2], 0.55, 4, 6), 0, 1), [(0, "168a63"), (0.45, "33c274"), (1, "8bea7f")]))
    p = [b]
    for i in range(11):
        a = i * 2.4 + 0.3
        q = 0.30 + 0.62 * ((i * 0.618) % 1)
        d = np.array((math.cos(a) * q, math.sin(a) * q, 0))
        # drop the flower onto the skin
        z = r * 0.9
        while z > 0 and bush(np.array([d[0] * r]), np.array([d[1] * r]), np.array([z]))[0] > 0:
            z -= 0.02
        no = np.array((d[0] * 0.9, d[1] * 0.9, 1.0))
        c = [HOT, GOLD, WHITE][i % 3]
        fl = [ball(0.11, 6, 3, col=c).size(1, 1, 0.55).move(0.13 * math.cos(TAU * t / 5), 0.13 * math.sin(TAU * t / 5), 0.03) for t in range(5)] + [ball(0.09, 6, 3, col=GOLD if c != GOLD else ORANGE).move(0, 0, 0.08)]
        p += [f.aim(no).move(d[0] * r, d[1] * r, z) for f in fl]
    done(name, p, reach=0.9, sharp=80)

# the reef along the sea floor: three rocks with corals, each 6 m long along y and lying over its neighbours
if wants("reef_a", "reef_b", "reef_c", "coral_a", "coral_b", "coral_c"):
    for k, name in enumerate(("reef_a", "reef_b", "reef_c")):
        def rock(x, y, z):
            s = orb(x, y, z, (0, 0, 0), (1.78, 3.05, 2.40))
            s = s + 0.05 * np.sin(z * 4.2 + 0.7 * np.sin(y * 1.3 + k)) + 0.06 * waves(x, y, z, 1.6, 11 + k, 6)
            return smax(s, -0.8 - z, 0.2)
        b = thin(clay(rock, (-2.3, -3.5, -1.0), (2.3, 3.5, 2.9), 0.16), 340)
        tint(b, lambda v, n: (ramp(np.clip(n[:, 2] * 0.45 + 0.45 + 0.12 * np.sin(v[:, 2] * 4.2), 0, 1), [(0, "b8a4c8"), (0.5, "f0e4ee"), (1, "ffffff")]), np.ones(len(v))))
        p = [b, slab(star(0.50, 0.42), 0.16, 0.05, 1, col=[GOLD, HOT, ORANGE][k]).turn("z", math.pi / 2).turn("y", 0.62).move(-1.46, 1.1 - k, 1.28)]
        done(name, p, reach=1.1, sharp=70)
        p = []
        if k == 0:                                             # fingers of coral
            for i, (x, y, h, lean) in enumerate(((0.1, -0.7, 1.5, -0.4), (0.2, 0.0, 1.9, 0.0), (0.0, 0.7, 1.4, 0.45), (-0.4, 0.3, 1.0, 0.2))):
                p.append(sweep(curve([(x, y, 2.1), (x, y + lean * 0.4, 2.1 + h * 0.5), (x, y + lean * 1.1, 2.1 + h)], 5), [0.26, 0.23, 0.20, 0.21, 0.12], 7, col=HOT if i % 2 else "ff7ab8"))
        elif k == 1:                                           # a sea anemone
            p += [lathe([(0.8, 1.95), (0.85, 2.3), (0.6, 2.55), (0, 2.6)], 16, col=PURPLE)]
            for i in range(7):
                a = TAU * i / 7
                p.append(sweep([(0.45 * math.cos(a), 0.45 * math.sin(a), 2.45), (0.72 * math.cos(a), 0.72 * math.sin(a), 2.85), (0.86 * math.cos(a + 0.2), 0.86 * math.sin(a + 0.2), 3.2)], [0.13, 0.12, 0.15], 6, col="c9a8ff"))
        else:                                                  # tubes and a starfish
            for i, (x, y, h) in enumerate(((0.0, -0.5, 1.1), (0.25, 0.2, 1.5), (-0.2, 0.8, 0.9))):
                p.append(lathe([(0.26, 2.1), (0.30, 2.2 + h * 0.6), (0.36, 2.2 + h), (0.30, 2.24 + h), (0.18, 2.1 + h), (0, 1.9 + h)], 12, col=lambda i2, j: GOLD if i2 < 3 else "b8721f").move(x, y, 0))
        done("coral_" + "abc"[k], p, reach=0.5, sharp=70)
if wants("kelp"):
    p = []
    for i in range(3):
        a = TAU * i / 3
        h = [1.5, 1.15, 1.3][i]
        zs = np.linspace(0, h, 6)
        v, f = [], []
        for z in zs:
            t = z / h
            w = 0.17 * math.sin(math.pi * (0.12 + 0.85 * t)) + 0.02
            c = np.array((0.12 * math.cos(a) + 0.16 * math.sin(z * 4 + i) * t + 0.22 * math.cos(a) * t, 0.12 * math.sin(a) + 0.22 * math.sin(a) * t, z))
            d = np.array((-math.sin(a), math.cos(a), 0))
            o = np.array((math.cos(a), math.sin(a), 0)) * 0.035
            v += [c - d * w, c + o, c + d * w, c - o]
        for m in range(5):
            for j in range(4):
                f.append((m * 4 + j, m * 4 + (j + 1) % 4, m * 4 + 4 + (j + 1) % 4, m * 4 + 4 + j))
        q = Part(v, f, [mixc("138a5e", "7be08a", (m + 0.5) / 5) for m in range(5) for _ in range(4)])
        x, y, z = q.v[list(q.f[0][:3])]
        if np.dot(np.cross(y - x, z - x), x + z - 2 * q.v[:4].mean(0)) < 0:
            q.f = [g[::-1] for g in q.f]
        p.append(q)
    done("kelp", p, reach=0.4, sharp=80)

# walls of a sand castle for the water fight (5 and 6 m long), and the tubs full of water balloons
for name, long in (("sand_wall_a", 5.0), ("sand_wall_b", 6.0)):
    if not wants(name):
        continue
    def castle(x, y, z):
        s = brick(x, y, z, (0, 0, 0.74), (long / 2, 0.64, 0.75), 0.24)
        for i in range(4):
            s = smin(s, brick(x, y, z, ((i - 1.5) * 1.25, 0, 1.60), (0.38, 0.38, 0.36), 0.12), 0.10)
        row = np.floor(z / 0.5)
        gx = np.abs((x / 1.0 + 0.5 * (row % 2)) % 1 - 0.5) * 1.0
        gz = np.abs(z / 0.5 - np.round(z / 0.5)) * 0.5
        groove = np.exp(-(np.minimum(np.where(gx > 0.25, 0.5 - gx, 9), gz) / 0.045) ** 2) * (z < 1.4) * (z > 0.2)
        return s + 0.045 * groove
    b = thin(clay(castle, (-long / 2 - 0.2, -0.9, -0.15), (long / 2 + 0.2, 0.9, 2.1), 0.055), 1500)
    tint(b, lambda v, n: ramp(np.clip(0.30 + 0.30 * n[:, 2] + 0.25 * v[:, 2] / 2, 0, 1), [(0, "e79f52"), (0.5, "ffc877"), (1, "ffe6b0")]))
    p = [b]
    for i in range(3):
        for s in (-1, 1):
            if i == 1:
                p.append(pillow_star(0.30, 0.16, 0.45, col=ORANGE).move(0, s * 0.68, 0.80))
            else:                                              # a scallop shell
                fan_ = [(0.0, -0.20), *[(0.30 * math.cos(t), 0.26 * math.sin(t) + 0.02 * (k % 2)) for k, t in enumerate(np.linspace(-0.25, math.pi + 0.25, 13))]]
                q = slab(fan_, 0.14, 0.05, 1, col=HOT if i == 0 else "9fd8ff")
                p.append(q.move((i - 1) * long * 0.3, s * 0.66, 0.84))
    done(name, p, reach=0.7, sharp=60)
p = puffs(circle(1.32, 14), 0.24, cols=(BLUE, "7cc4ff"), sides=9, steps=4)
p = [q.move(0, 0, 0.20) for q in p] + [q.move(0, 0, 0.52) for q in puffs(circle(1.40, 14, 0, 0.22), 0.24, cols=(WHITE, "d8ecff"), sides=9, steps=4)] + [q.move(0, 0, 0.82) for q in puffs(circle(1.49, 14), 0.24, cols=(BLUE, "7cc4ff"), sides=9, steps=4)]
p.append(lathe([(1.45, 0.86), (0, 0.92)], 24, col="a8ecff"))
for i in range(9):
    a, r = -i * 2.4, 0.32 * math.sqrt(i) * 1.15
    c = [HOT, GOLD, MINT, PURPLE, ORANGE][i % 5]
    lean = (math.cos(a) * r * 0.5, math.sin(a) * r * 0.5, 1.0)
    q = [ball(0.42, 12, 8, col=c).size(1, 1, 1.1), lathe([(0.03, 0.42), (0.05, 0.48), (0.13, 0.58), (0, 0.55)], 8, col=mixc(c, "000000", 0.15)), ball(0.09, 6, 4, col=WHITE).size(1, 0.5, 1.4).move(-0.18, -0.33, 0.16)]
    p += [x.aim(lean).move(math.cos(a) * r, math.sin(a) * r, 1.32 - r * 0.32) for x in q]
done("balloon_tub", p, reach=0.6)

# the stage of the octopus is a drum: striped shell, padded hoop, ropes with wooden pegs
if wants("drum_shell"):
    q = lathe([(11.3, 0), (11.42, 0.12), (11.5, 0.5), (11.4, 0.7), (11.35, 0.9), (12.05, 3.9), (12.15, 4.2), (12.35, 4.45), (12.3, 4.8)], 64, col=lambda i, j: GOLD if i < 3 or i > 4 else ("7a4fe8" if (j // 4) % 2 else "a98bff"))
    p = [q, *[x.move(0, 0, 4.72) for x in puffs(circle(12.30, 36), 0.36, cols=(HOT, GOLD), sides=10, steps=4, squash=0.75)]]
    zig = []
    for i in range(24):
        a = TAU * i / 24
        zig.append((12.22 * math.cos(a), 12.22 * math.sin(a), 4.1) if i % 2 == 0 else (11.62 * math.cos(a), 11.62 * math.sin(a), 0.95))
    for i in range(24):
        a, b = np.array(zig[i]), np.array(zig[(i + 1) % 24])
        mid = (a + b) / 2
        mid[:2] *= 1.018
        p.append(sweep([a, mid, b], 0.10, 6, col=CREAM))
        p.append(ball(0.26, 10, 6, col=GOLD if i % 2 else HOT).move(*a))
    p.append(lathe([(0, 0.02), (11.3, 0)], 32, col="4a3f86"))
    p[-1].f = [f[::-1] for f in p[-1].f]
    done("drum_shell", p, reach=1.6)

# a boulder with a cap of snow (radius 1), and the marmots' sign
if wants("boulder"):
    def stone(x, y, z):
        s = smin(orb(x, y, z, (0, 0, 0.25), (1.0, 0.94, 0.78)), orb(x, y, z, (0.62, -0.40, 0.12), 0.62), 0.12)
        g = np.random.default_rng(21)
        for _ in range(11):                                   # flat chips, as a chisel leaves them
            d = g.normal(size=3)
            d[2] = d[2] * 0.6 + 0.1
            d /= np.linalg.norm(d)
            s = smax(s, x * d[0] + y * d[1] + (z - 0.22) * d[2] - 0.86, 0.03)
        return s
    b = thin(clay(stone, (-1.2, -1.2, -0.6), (1.4, 1.2, 1.2), 0.055), 620)
    tint(b, lambda v, n: ramp(np.clip(n[:, 2] * 0.4 + 0.5, 0, 1), [(0, "6d74ae"), (0.5, "95a2d0"), (1, "b9c4e8")]))
    cap = thin(clay(lambda x, y, z: smax(stone(x, y, z) - 0.07, 0.62 + 0.10 * np.sin(np.arctan2(y, x) * 5 + 1) + 0.05 * np.sin(np.arctan2(y, x) * 11) - z, 0.10), (-1.3, -1.3, 0.2), (1.5, 1.3, 1.3), 0.055), 420)
    tint(cap, lambda v, n: ramp(np.clip(n[:, 2] * 0.6 + 0.4, 0, 1), [(0, "a9c4fb"), (0.6, "e8f1ff"), (1, "ffffff")]))
    done("boulder", [b, cap], reach=0.5, sharp=34)
    p = [tube(0.17, 0.14, 1.95, 10, 0.03, col="a06a45"), box(2.2, 0.20, 1.0, 0.09, 2, col="d39a66").turn("y", -0.06).move(0, -0.12, 1.90)]
    for z in (1.62, 1.90, 2.18):
        p.append(box(2.05, 0.215, 0.025, 0.008, 1, col="a5693c").turn("y", -0.06).move(0, -0.12, z + 0.14 - 0.14))
    snow = lumps([(-0.85, -0.12, 2.36), (-0.45, -0.13, 2.41), (0.0, -0.12, 2.41), (0.45, -0.12, 2.44), (0.85, -0.12, 2.48)], [0.20, 0.23, 0.21, 0.24, 0.20], 12, col=WHITE).size(1, 1, 1)
    p += [snow, ball(0.24, 14, 8, col=CREAM).size(1, 0.3, 0.85).move(-0.42, -0.24, 1.82), *[ball(0.095, 9, 6, col=CREAM).size(1, 0.4, 1.2).move(-0.42 + dx, -0.24, 2.12 + dz) for dx, dz in ((-0.24, -0.05), (-0.08, 0.04), (0.09, 0.04), (0.25, -0.04))]]
    p.append(slab([(0.15, 1.78), (0.52, 1.78), (0.52, 1.64), (0.88, 1.92), (0.52, 2.20), (0.52, 2.06), (0.15, 2.06)], 0.08, 0.02, 1, col=GOLD).move(0, -0.24, 0))
    done("paw_sign", p, reach=0.5)

# the bells of the tug of tiles
done("bell_post", [lathe([(0.30, 0), (0.44, 0.04), (0.45, 0.14), (0.34, 0.20), (0.24, 0.30), (0.20, 0.80), (0.17, 1.30), (0.28, 1.36), (0.28, 1.46), (0, 1.50)], 18, col=lambda i, j: GOLD if i > 5 else WHITE, dye=lambda i, j: 0.0 if i > 5 else 1.0)], reach=0.4)
done("bell", [lathe([(0.50, 0.02), (0.62, 0.0), (0.66, 0.05), (0.60, 0.13), (0.55, 0.24), (0.51, 0.42), (0.42, 0.60), (0.27, 0.74), (0.12, 0.79), (0, 0.80)], 28, col=lambda i, j: "ffe08a" if i in (0, 1, 2) else GOLD), ball(0.10, 12, 7, col=HOT).move(0, 0, 0.86), lathe([(0, 0.10), (0.5, 0.02)], 20, col="b8721f")], reach=0.4)

# the picture frame of the memory game, with bulbs round it; the picture is 6.8 x 4.8
if wants("big_screen"):
    pts = []
    w, h = 3.52, 2.52
    for a, b in (((-w, -h), (w, -h)), ((w, -h), (w, h)), ((w, h), (-w, h)), ((-w, h), (-w, -h))):
        m = 7 if abs(a[0] - b[0]) > 1 else 5
        pts += [(a[0] + (b[0] - a[0]) * i / m, 0, a[1] + (b[1] - a[1]) * i / m) for i in range(m)]
    p = puffs(pts, 0.36, up=(0, 1, 0), cols=(GOLD, CREAM), sides=10, steps=4)
    p += [ball(0.52, 16, 10, col=HOT).move(sx * w, 0, sz * h) for sx in (-1, 1) for sz in (-1, 1)] + [box(6.9, 0.5, 4.9, 0.1, 1, col=INK)]
    p.append(bulbs([(x, -0.38, z) for x, _y, z in pts if not (abs(x) == w and abs(z) == h)], 0.13))
    done("big_screen", p, reach=0.7)

# the lighthouse: the same cones as its solid shape, with a door, windows, a gallery and a tiled hat
if wants("lighthouse"):
    p = []
    for i in range(6):
        r = 4.6 - i * 0.36
        z = -1.1 + i * 4.2
        p.append(lathe([(r - 0.05, z), (r, z + 0.16)] + [(r - 0.36 * t + 0.03 * math.sin(math.pi * t), z + 4.2 * t) for t in (0.3, 0.6, 0.9)] + [(r - 0.40, z + 4.2)], 28, col=RED if i % 2 == 0 else "fffafa"))
    for z, a in ((4.6, 0.0), (9.2, 0.7), (13.4, -0.5), (17.6, 0.3)):
        r = 4.6 - (z + 1.1) / 4.2 * 0.36 + 0.02
        arch = [(-0.5, -0.7), (0.5, -0.7), *[(0.5 * math.cos(t), 0.3 + 0.5 * math.sin(t)) for t in np.linspace(0, math.pi, 9)]]
        p += [q.turn("z", a) for q in (slab(arch, 0.34, 0.1, 1, col=GOLD).move(0, -r, z), slab([(x * 0.68, y * 0.72) for x, y in arch], 0.14, 0.0, 1, col="ffe9a0", glow=(0.0, STEADY)).move(0, -r - 0.14, z), box(1.4, 0.5, 0.24, 0.1, 1, col=CREAM).move(0, -r - 0.05, z - 0.78))]
    p.append(lathe([(2.6, 23.9), (3.55, 24.0), (3.7, 24.1), (3.88, 24.4), (3.9, 24.7), (3.75, 24.8), (0, 24.8)], 28, col=GOLD))
    p += [capsule((3.65 * math.cos(TAU * i / 14), 3.65 * math.sin(TAU * i / 14), 24.7), (3.65 * math.cos(TAU * i / 14), 3.65 * math.sin(TAU * i / 14), 25.7), 0.08, 6, col=CREAM) for i in range(14)] + [ring(3.65, 0.11, 28, 6, col=CREAM).move(0, 0, 25.75)]
    p += [capsule((2.42 * math.cos(TAU * i / 6), 2.42 * math.sin(TAU * i / 6), 24.8), (2.42 * math.cos(TAU * i / 6), 2.42 * math.sin(TAU * i / 6), 29.2), 0.12, 6, col=INK) for i in range(6)]
    hat = lathe([(2.5, 29.05), (3.3, 29.08), (3.42, 29.18), (3.36, 29.34)] + [(3.36 * (1 - t) + 0.2 * t, 29.34 + 2.7 * t) for t in (0.2, 0.4, 0.6, 0.8, 1.0)], 28, col=lambda i, j: GOLD if i < 3 else (RED if (j // 2 + i) % 2 else "ff7a86"))
    p += [hat, ball(0.6, 16, 10, col=GOLD).move(0, 0, 32.3)]
    done("lighthouse", p, reach=2.0, sharp=50)

# the octopus who plays the drums: head, skirt and six curled arms in one skin, suckers below, headphones on top
G = lambda x, y, z: (x, -z, y)                                 # the scripts count y upwards and z to the front
if wants("octopus", "octo_arm", "tentacle"):
    pink, deep, pale = "ff7fb8", "e0559a", "ffc2de"
    legs = []
    for s in (-1, 1):
        for i in range(3):
            a = 0.35 + i * 0.75
            legs.append([(np.array(G(s * (1.6 + u * 4.8) * math.cos(a * 0.6), 1.0 - math.sin(u * math.pi) * 0.6 + u * u * 1.2, 2.4 - i * 2.2 + u * 0.8)), 0.92 - 0.62 * u) for u in np.linspace(0, 1, 7)])
    def octo(x, y, z):
        b = orb(x, y, z, G(0, 4.6, 0), (4.4, 4.05, 4.75))
        b = smin(b, orb(x, y, z, G(0, 1.7, 0.3), (3.9, 3.7, 1.8)), 0.9)
        for leg in legs:
            for (p0, r0), (p1, r1) in zip(leg, leg[1:]):
                b = smin(b, stick(x, y, z, p0, p1, r0, r1), 0.22)
        return b
    b = thin(clay(octo, (-7.4, -5.6, -0.8), (7.4, 5.2, 9.7), 0.24), 3000)
    def octo_skin(v, n):
        c = ramp(np.clip(v[:, 2] / 9.0, 0, 1), [(0, deep), (0.25, "f06cab"), (0.6, pink), (1, "ff9bcb")])
        for x, y, z, r in ((-2.6, 7.4, 1.9, 0.75), (2.4, 7.9, 1.4, 0.95), (0.4, 8.7, 1.9, 0.6), (-3.6, 5.4, 1.9, 0.6), (3.6, 5.9, 1.7, 0.65), (-1.0, 8.6, -1.6, 0.8), (2.2, 7.6, -2.4, 0.9), (-3.0, 6.6, -1.8, 0.7)):
            c = np.where((np.linalg.norm(v - np.array(G(x, y, z)), axis=1) < r)[:, None], np.array(rgb(pale)), c)
        return c
    tint(b, octo_skin)
    p = [b]
    for s in (-1, 1):
        p += [ball(0.62, 18, 11, col=INK).size(0.75, 0.42, 1.15).move(s * 1.35, -3.92, 4.9), ball(0.17, 9, 6, col=WHITE).size(1, 0.6, 1).move(s * 1.35 + 0.14, -4.17, 5.25), ball(0.55, 14, 8, col="ff4f93").size(1.1, 0.3, 0.6).move(s * 2.45, -3.42, 3.85)]
        cup = lathe([(0, 0), (1.20, 0), (1.32, 0.12), (1.34, 0.34), (1.20, 0.52), (0.98, 0.58), (0.92, 0.72), (0.74, 0.78), (0, 0.80)], 24, col=lambda i, j: PURPLE if i > 4 else GOLD)
        p.append(cup.turn("y", s * math.pi / 2).move(s * 4.10, 0, 5.0))
        p.append(pillow_star(0.42, 0.2, 0.55, col=WHITE).turn("z", math.pi / 2).move(s * 4.92, 0, 5.0))
    band = [(4.45 * math.cos(math.pi * i / 16), 0, 5.4 + 4.5 * math.sin(math.pi * i / 16)) for i in range(17)]
    p += [sweep(band, 0.30, 10, col="5b3fd0"), sweep([(x * 1.01, 0, 5.4 + (z - 5.4) * 1.045) for x, _y, z in band[4:13]], 0.40, 10, col=GOLD)]
    p.append(slab([(-0.72, 3.98), (0.72, 3.98), (0.60, 3.62), (0.30, 3.36), (0, 3.28), (-0.30, 3.36), (-0.60, 3.62)], 0.30, 0.10, 2, col="8a1f5c").move(0, -3.98, 0))
    p.append(ball(0.30, 12, 7, col="ff7aa8").size(1.0, 0.5, 0.5).move(0, -4.10, 3.48))
    for s in (-1, 1):                                          # his two drums
        d = [lathe([(1.30, -0.22), (1.40, -0.12), (1.36, 0.0), (1.62, 1.20), (1.74, 1.26), (1.76, 1.42), (1.66, 1.52), (0, 1.52)], 28, col=lambda i, j: CREAM if i in (0, 1, 3, 4, 5) else ("fff8e8" if i == 6 else ((GOLD if s < 0 else HOT) if (j // 2) % 2 else ("ffdf7a" if s < 0 else "ff8fbd"))))]
        d.append(slab(star(0.55, 0.5), 0.02, 0.0, 1, col=GOLD if s < 0 else HOT).turn("x", -math.pi / 2).move(0, 0, 1.535))
        p += [q.move(s * 4.6, -5.2, 0) for q in d]
    done("octopus", p, reach=1.6, sharp=70)

    def suckers(line_, radii, down, n):
        out = []
        for i in range(n):
            u = (i + 0.7) / n
            k = min(int(u * (len(line_) - 1)), len(line_) - 2)
            t = u * (len(line_) - 1) - k
            c = np.array(line_[k]) * (1 - t) + np.array(line_[k + 1]) * t
            r = radii[k] * (1 - t) + radii[k + 1] * t
            out.append(lathe([(0.42 * r, 0), (0.44 * r, 0.08 * r), (0.30 * r, 0.16 * r), (0.14 * r, 0.06 * r), (0, 0.05 * r)], 10, col=pale).aim(down).move(*(c + np.array(down) * r * 0.90)))
        return out

    # the arm with the drumstick (made for the right side, mirrored in the script)
    us = np.linspace(0, 1, 12)
    path = [G(u * 1.4, math.sin(u * math.pi) * 1.5, u * 2.9) for u in us]
    rad = [0.84 - 0.42 * u for u in us]
    p = [sweep(path, rad, 14, col=lambda i, j: mixc(pink, deep, 0.15 + 0.5 * (i % 2 == 0) * 0.3)), ball(0.42, 14, 8, col=deep).move(*path[-1])]
    p += [capsule(G(1.4, 0.24, 2.4), G(1.4, -0.26, 3.95), 0.13, 10, col=CREAM), ball(0.34, 14, 9, col=GOLD).move(*G(1.4, -0.25, 4.0))]
    p += suckers(path[3:], rad[3:], (0, 0, -1), 5)
    done("octo_arm", p, reach=0.7, sharp=70)

    # the long one that whips over everybody's heads
    us = np.linspace(0, 1, 40)
    path = [G(0, 3.0 + math.sin(u * 9.0) * 0.2, 6.0 + u * 27.0) for u in us]
    rad = [1.0 - 0.55 * u for u in us]
    q = sweep(path, rad, 14, col=lambda i, j: "ff6fae" if (i // 3) % 2 else "ff9cc8")
    p = [q, ball(0.45, 14, 8, col="ff6fae").move(*path[-1]), ball(1.0, 16, 9, col="ff9cc8").move(*path[0]), *suckers(path, rad, (0, 0, -1), 20)]
    done("tentacle", p, reach=1.0, sharp=70)

# King Crab: shell, belly, legs with knees, a seaweed moustache and a sand-castle crown dipped in gold
if wants("crab", "crab_claw", "crab_boom", "crab_joint", "crab_eye", "crab_lid"):
    red, dark, lite, belly = "ff5648", "e23a45", "ff8a6b", "ffe2c2"
    def shell(x, y, z):
        s = orb(x, y, z, G(0, 3.4, 0), (6.72, 4.8, 4.44))
        s = smin(s, orb(x, y, z, G(0, 1.9, 0.9), (5.5, 4.35, 2.7)), 0.4)
        rim = np.sqrt((x / 6.75) ** 2 + (y / 4.85) ** 2)       # the edge of the shell is a soft roll with bumps
        a = np.arctan2(y / 4.8, x / 6.7)
        return s - 0.20 * np.exp(-((z - 3.1) / 0.55) ** 2) * (1 + 0.5 * np.sin(a * 14)) * np.clip((rim - 0.7) * 5, 0, 1)
    b = thin(clay(shell, (-7.4, -5.8, -1.2), (7.4, 5.6, 8.2), 0.24), 2600)
    def crab_skin(v, n):
        c = ramp(np.clip((v[:, 2] - 2.0) / 6.0, 0, 1), [(0, "f04a42"), (0.5, red), (1, "ff7a5e")])
        for x, y, z, r in ((-4.2, 5.6, 1.5, 0.95), (4.0, 5.9, 1.4, 0.8), (-2.6, 6.9, 1.3, 0.62), (2.9, 7.0, 1.0, 0.85), (5.0, 4.4, 2.2, 0.62), (-5.2, 4.0, 2.1, 0.7), (-3.4, 6.2, -2.0, 0.9), (3.2, 6.4, -1.8, 0.8)):
            c = np.where((np.linalg.norm(v - np.array(G(x, y, z)), axis=1) < r)[:, None], np.array(rgb(lite)), c)
        return np.where((v[:, 2] < 2.55 + 0.02 * v[:, 1])[:, None], np.array(rgb(belly)), c)
    tint(b, crab_skin)
    p = [b]
    for s in (-1, 1):
        p.append(ball(0.75, 16, 9, col="ff9aa8").size(1, 0.4, 0.7).move(*G(s * 3.5, 3.6, 4.08)))
        leaf = [np.array(G(s * x, y, z)) for x, y, z in ((0.0, 3.25, 4.86), (0.7, 3.12, 4.84), (1.5, 2.98, 4.64), (2.2, 3.06, 4.36), (2.8, 3.36, 4.02))]
        q = sweep(curve(leaf, 15), [0.34 + 0.24 * math.sin(math.pi * (0.25 + 0.75 * u)) * (1 + 0.22 * math.sin(u * 22)) for u in np.linspace(0, 1, 15)], 9, col=lambda i, j: "2fb868" if (i // 2) % 2 else "55d68c")
        p.append(q)
        for i in range(3):
            z = -1.6 + i * 1.8
            knee, foot = G(s * 7.4, 2.9 - 0.3 * i, z * 1.25), G(s * 8.9, -1.6, z * 1.55 + 0.4)
            p += [capsule(G(s * 5.4, 2.1, z), knee, 0.52, 10, r1=0.42, col=dark), capsule(knee, foot, 0.42, 10, r1=0.16, col=red), ball(0.50, 12, 7, col=lite).move(*knee)]
        p.append(capsule(G(s * 1.62, 7.0, 1.7), G(s * 1.92, 9.1, 1.75), 0.42, 12, r1=0.34, col=dark))
    p.append(slab([(-1.05, 2.42), (1.05, 2.42), (0.85, 2.02), (0.4, 1.76), (0, 1.70), (-0.4, 1.76), (-0.85, 2.02)], 0.5, 0.14, 2, col="7a1f3d").move(0, -5.10, 0))
    p += [box(0.42, 0.3, 0.3, 0.1, 1, col=WHITE).move(s * 0.28, -5.30, 2.28) for s in (-1, 1)]
    crown = lathe([(1.86, -0.45), (2.02, -0.38), (2.02, -0.14), (1.82, -0.05), (1.76, 0.42), (1.60, 0.45), (1.50, 0.3), (0, 0.2)], 28, col=lambda i, j: "ffe08a" if i in (0, 1, 2) else GOLD)
    p.append(crown.move(*G(0, 8.1, -0.6)))
    for i in range(7):
        a = TAU * i / 7
        x, z = math.cos(a) * 1.55, math.sin(a) * 1.55 - 0.6
        p += [lathe([(0.52, 0), (0.44, 0.35), (0.22, 0.95), (0, 1.2)], 9, col=GOLD).size(1, 1, 1).move(*G(x, 8.35, z)), ball(0.27, 12, 8, col=[HOT, BLUE, MINT][i % 3]).move(*G(x, 9.68, z)), ball(0.18, 9, 6, col=[MINT, HOT, BLUE][i % 3]).move(*G(math.cos(a) * 2.02, 7.84, math.sin(a) * 2.02 - 0.6))]
    done("crab", p, reach=2.0, sharp=70)
    done("crab_eye", [ball(1.15, 26, 16, col=WHITE), ball(0.68, 22, 10, col="3fb6d8").size(1, 0.36, 1.08).move(0, -0.96, 0), ball(0.46, 18, 9, col=INK).size(1, 0.36, 1.12).move(0, -1.08, 0), ball(0.17, 9, 6, col=WHITE).move(0.2, -1.21, 0.24)], reach=0.6)
    lid = lathe([(1.25 * math.cos(t), 1.25 * math.sin(t)) for t in np.linspace(0.22, math.pi / 2, 9)], 24, col=dark)
    done("crab_lid", [lid, ring(1.225, 0.09, 26, 7, col=lite).move(0, 0, 0.27)], reach=0.5)
    fingers = []
    for sx, big in ((-1.0, 1.0), (1.0, 0.72)):
        row = []
        for u in np.linspace(0, 1, 7):
            row.append((np.array(G(sx * (0.75 + math.sin(u * math.pi) * 0.95 * big - u * 0.45), 0.85, -0.7 + u * 3.2 * (1 + (big - 1) * 0.5))), (1.0 - 0.66 * u) * (1 + (big - 1) * 0.6)))
        fingers.append(row)
    def claw(x, y, z):
        s = orb(x, y, z, G(0, 0.9, -1.4), (1.72, 1.65, 1.08))
        for row in fingers:
            f = None
            for (a, r0), (b_, r1) in zip(row, row[1:]):
                q = stick(x, y, (z - 0.85) / 0.82 + 0.85, a, b_, r0, r1)
                f = q if f is None else smin(f, q, 0.05)
            s = smin(s, f, 0.30)
        return s
    def claw_skin(v, n):
        c = ramp(np.clip((v[:, 2] + 0.2) / 2.2, 0, 1), [(0, "e8463f"), (0.6, red), (1, "ff7a5e")])
        return np.where((v[:, 1] < -1.55)[:, None], np.array(rgb(lite)), c)
    b = thin(clay(claw, (-2.8, -3.4, -0.6), (2.6, 3.3, 2.2), 0.12), 1500)
    tint(b, claw_skin)
    teeth = []
    for (sx, big), row in zip(((-1.0, 1.0), (1.0, 0.72)), fingers):
        for a, r in row[1:5]:
            teeth.append(ball(0.24, 10, 6, col=WHITE).size(1, 1, 0.9).move(a[0] - sx * r * 0.90, a[1], 0.92))
    wrist = lathe([(0.62, -0.34), (0.84, -0.26), (0.90, 0.0), (0.84, 0.26), (0.62, 0.34)], 16, col=GOLD).turn("x", math.pi / 2).move(0, 2.9, 0.9)
    done("crab_claw", [b, *teeth, wrist, ball(0.78, 14, 9, col=dark).move(0, 2.95, 0.9)], reach=0.9, sharp=70)
    done("crab_joint", [ball(0.96, 18, 11, col=WHITE, dye=1.0).size(1, 1, 0.96), ring(0.88, 0.13, 20, 7, col="ffd9cc", dye=0.6)], reach=0.4)

def pill_eye(x, y, z, k=1.0):
    """A shiny pill eye like everybody has in this game, looking to the front."""
    return [ball(0.30 * k, 14, 9, col=INK).size(0.75, 0.5, 1.25).move(*G(x, y, z)), ball(0.085 * k, 8, 5, col=WHITE).move(*G(x + 0.07 * k, y + 0.16 * k, z + 0.12 * k))]


# Hothead: a teapot with a temper on his little stove. What has dye 1 turns red with him.
if wants("kettle", "kettle_lid", "kettle_eye", "kettle_brow", "stove"):
    enamel, plum, cocoa = "ff6a55", "6b4a86", "7a4028"
    red = lambda i, j: enamel if 5 <= i <= 9 or 14 <= i <= 19 else (GOLD if i < 5 or i > 19 else CREAM)
    prof = [(2.9, 1.60), (3.30, 1.66), (3.46, 1.80), (3.46, 1.94), (3.34, 2.06), (3.26, 2.10), (3.42, 2.45), (3.68, 3.05), (3.84, 3.70), (3.88, 4.20),
            (3.98, 4.26), (4.05, 4.42), (4.05, 4.60), (3.98, 4.74), (3.88, 4.80), (3.80, 5.30), (3.58, 6.05), (3.16, 6.85), (2.60, 7.45), (2.14, 7.74), (2.22, 7.78), (2.34, 7.90), (2.32, 8.06), (2.14, 8.16), (0, 8.18)]
    p = [lathe(prof, 44, col=red, dye=lambda i, j: 1.0 if 5 <= i <= 9 or 14 <= i <= 19 else 0.0)]
    p += [ball(0.13, 8, 6, col=GOLD).move(4.06 * math.cos(TAU * i / 20), 4.06 * math.sin(TAU * i / 20), 4.51) for i in range(20) if abs(math.sin(TAU * i / 20) + 1) > 0.12]
    nose = [G(*q) for q in ((0, 4.10, 3.35), (0, 4.42, 4.15), (0, 4.78, 4.92), (0, 5.24, 5.44), (0, 5.72, 5.84))]
    q = sweep(curve(nose, 14), [1.14 - 0.52 * u ** 0.7 for u in np.linspace(0, 1, 14)], 20, col=GOLD)
    lip = lathe([(0.58, -0.22), (0.80, -0.14), (0.90, 0.0), (0.84, 0.14), (0.68, 0.18), (0.56, 0.10), (0, 0.06)], 20, col=lambda i, j: cocoa if i > 4 else CREAM).aim(G(0, 0.765, 0.644)).move(*G(0, 5.72, 5.84))
    p += [q, lip, ring(1.10, 0.13, 22, 8, col=ORANGE).aim(G(0, 0.36, 0.93)).move(*G(0, 4.17, 3.60))]
    for s_ in (-1, 1):
        p.append(ball(0.62, 16, 9, col="ffb09c", dye=0.4).size(1, 0.36, 0.66).turn("z", s_ * 0.62).move(*G(s_ * 2.20, 3.98, 3.12)))
        p.append(capsule(G(s_ * 0.10, 3.38, 3.72), G(s_ * 1.00, 2.92, 3.48), 0.20, 10, r1=0.15, col="5a2440"))
        arm = [G(s_ * (3.55 + math.cos(b) * 1.20), 4.3 + math.sin(b) * 1.20, 0.2) for b in np.linspace(-1.5, 1.5, 13)]
        p += [sweep(arm, [0.36 + 0.08 * math.sin(math.pi * u) for u in np.linspace(0, 1, 13)], 14, col=GOLD), ball(0.52, 16, 10, col=CREAM).size(1, 1, 0.9).move(*arm[0]), ring(0.40, 0.11, 16, 7, col=ORANGE).turn("y", math.pi / 2).move(*G(s_ * 3.86, 5.45, 0.2))]
        p.append(lathe([(0.62, -0.20), (0.66, -0.05), (0.56, 0.16), (0.40, 0.24)], 16, col=GOLD).aim((s_ * 0.75, 0, 0.66)).move(*G(s_ * 2.92, 7.02, -0.9)))
    hoop_ = [G(math.cos(a) * 3.1, 7.1 + math.sin(a) * 3.4, -0.9) for a in np.linspace(0.02, math.pi - 0.02, 33)]
    grip = lambda u: 0.36 + 0.12 * (1 if 0.30 < u < 0.70 else 0) * (1 - 0.35 * abs(math.sin(u * 15 * math.pi)))
    p.append(sweep(hoop_, [grip(u) for u in np.linspace(0, 1, 33)], 14, col=lambda i, j: plum if 10 <= i <= 21 else GOLD))
    done("kettle", p, reach=1.5, sharp=50)
    dome = [(1.90, -0.10), (2.02, -0.02), (2.00, 0.10), (1.84, 0.18)] + [(1.84 * math.cos(t), 0.16 + 0.68 * math.sin(t)) for t in np.linspace(0.18, 1.30, 7)] + [(0.34, 0.86), (0.22, 0.92), (0.24, 1.02)]
    p = [lathe(dome, 34, col=lambda i, j: GOLD if i < 3 or i > 9 else enamel, dye=lambda i, j: 0.0 if i < 3 or i > 9 else 1.0), ball(0.56, 18, 11, col=plum).size(1, 1, 0.9).move(0, 0, 1.38), ball(0.12, 8, 5, col="b99ad6").move(-0.2, -0.32, 1.66)]
    p += [ball(0.12, 8, 5, col="8a2f3a").size(1, 1, 0.5).move(1.25 * math.cos(a), 1.25 * math.sin(a), 0.66) for a in (0.5, 1.5, 2.6, 3.7, 5.2)]
    done("kettle_lid", p, reach=0.8)
    done("kettle_eye", [ball(0.95, 24, 14, col=WHITE), ball(0.58, 20, 10, col=ORANGE).size(1, 0.36, 1.08).move(0, -0.78, -0.03), ball(0.40, 16, 9, col=INK).size(1, 0.38, 1.12).move(0, -0.88, -0.03), ball(0.15, 9, 6, col=WHITE).move(0.17, -0.99, 0.2)], reach=0.5)
    done("kettle_brow", [sweep([(-0.84, 0, -0.05), (-0.48, -0.03, 0.04), (0, -0.04, 0.08), (0.48, -0.03, 0.04), (0.84, 0, -0.05)], [0.15, 0.24, 0.28, 0.24, 0.15], 12, col=plum), *[ball(0.15, 12, 8, col=plum).move(x, 0, -0.05) for x in (-0.84, 0.84)]], reach=0.4)
    iron, plate = "4b4468", "625a86"
    p = [lathe([(3.60, 0), (3.90, 0.05), (4.00, 0.16), (3.96, 0.30), (3.78, 0.38), (3.64, 0.42), (3.60, 1.22), (3.76, 1.28), (3.86, 1.40), (3.82, 1.54), (3.66, 1.64), (3.40, 1.66), (3.36, 1.62), (0, 1.62)], 50, col=lambda i, j: GOLD if i < 5 else (iron if i < 7 else plate))]
    for i in range(10):
        a = TAU * i / 10
        w = [slab([(0.66 * c, 0.42 * d) for c, d in ((-1, -1), (1, -1), (1, 0.3), (0.72, 0.85), (0.3, 1.05), (-0.3, 1.05), (-0.72, 0.85), (-1, 0.3))], 0.24, 0.08, 2, col=GOLD).move(0, -3.60, 0.80),
             slab([(0.50 * c, 0.30 * d) for c, d in ((-1, -1), (1, -1), (1, 0.3), (0.72, 0.85), (0.3, 1.05), (-0.3, 1.05), (-0.72, 0.85), (-1, 0.3))], 0.28, 0.02, 1, col="3a1626").move(0, -3.61, 0.80)]
        for j, (x, h, c) in enumerate(((-0.27, 0.20, "ff7a1a"), (0.0, 0.29, "ffd23f"), (0.27, 0.20, "ff5a2a"))):
            w.append(lathe([(0.0, -0.10), (0.13, -0.05), (0.15, 0.05), (0.09, 0.19), (0, h + 0.05)], 8, col=c, glow=((i * 0.37 + j * 0.31) % 1.0, TWINKLE)).size(1, 0.45, 1).move(x, -3.75, 0.66))
        p += [q.turn("z", a) for q in w]
        p.append(ball(0.12, 8, 5, col=CREAM).move(3.97 * math.cos(a + 0.31), 3.97 * math.sin(a + 0.31), 0.19))
    done("stove", p, reach=0.6)

# Pinatas: a paper ball with fringes that hang over each other like roof tiles; the loose parts are only paper
if wants("pinata_star", "pinata_fish", "pinata_sun", "pinata_gold", "pinata_star_l", "pinata_fish_l", "pinata_sun_l", "pinata_gold_l"):
    def fringe(cols, n=8, seg=32):
        out = [ball(0.985, 24, 14, col=cols[2])]
        for i in range(n):
            z1, z0 = math.cos(math.pi * i / n), math.cos(math.pi * (i + 1) / n)
            q1, q0 = math.sin(math.pi * i / n), math.sin(math.pi * (i + 1) / n)
            v, f = [], []
            for w, (q, z) in enumerate(((q0 + 0.05, z0), (max(q1, (q0 + q1) / 2) + 0.045, (z0 + z1) / 2), (max(q1, 0.02), z1 + 0.01))):
                for j in range(seg):
                    a = TAU * (j + 0.5 * (i % 2)) / seg
                    low = 0.09 if w == 0 and j % 2 else 0.0
                    v.append(((q + low * 0.3) * math.cos(a), (q + low * 0.3) * math.sin(a), z - low))
            for w in range(2):
                for j in range(seg):
                    m = (j + 1) % seg
                    f.append((w * seg + j, w * seg + m, (w + 1) * seg + m, (w + 1) * seg + j))
            out.append(Part(v, f, cols[i % len(cols)]))
        return out

    def horn(d, long, cols, tassel=True):
        """A paper cone with a frill at every colour change and streamers at the tip."""
        d = np.asarray(d, float) / np.linalg.norm(d)
        prof, col = [(0.0, -0.04)], []
        for k in range(5):
            r0, r1 = 0.38 * (1 - k / 5.4), 0.38 * (1 - (k + 1) / 5.4)
            prof += [(r0 + 0.035, long * k / 5), (r1 + 0.005, long * (k + 1) / 5)]
            col += [cols[k % len(cols)], cols[k % len(cols)]]
        c = [lathe(prof + [(0, long + 0.02)], 16, col=lambda i, j: col[min(max(i - 1, 0), len(col) - 1)]).aim(d).move(*(d * 0.88))]
        if tassel:
            tip = d * (0.90 + long)
            c.append(ball(0.10, 10, 6, col=cols[1]).move(*tip))
            for j in range(6):
                b = TAU * j / 6
                c.append(sweep([tip, tip + (math.cos(b) * 0.09, math.sin(b) * 0.09, -0.14), tip + (math.cos(b) * 0.07, math.sin(b) * 0.07, -0.44)], [0.03, 0.035, 0.05], 5, col=cols[j % len(cols)]))
        return c

    sets = {"star": ["ff4d8d", "ffd23f", "3ec8ff", "fffaf0"], "fish": ["35c98f", "ffd23f", "ff7ab8", "fffaf0"], "sun": ["ff8c42", "ffe14d", "ff4d6d", "fffaf0"], "gold": ["ffc21f", "fff1b0", "ff9d1f", "fffaf0"]}
    for name, cols in sets.items():
        done("pinata_" + name, fringe(cols), reach=0.5, sharp=60)
        p = [lathe([(0.10, 0.98), (0.16, 1.00), (0.15, 1.08), (0.06, 1.12)], 12, col=GOLD), ring(0.09, 0.03, 12, 6, col=GOLD).turn("x", math.pi / 2).move(0, 0, 1.18)]
        if name in ("star", "gold"):
            for i in range(5):
                a = TAU * i / 5
                p += horn(G(math.cos(a), 0.1, math.sin(a)), 0.92, cols[i % 3:] + cols[:i % 3])
            p += horn((0, 0, -1), 0.92, cols)
        if name == "sun":
            for i in range(8):
                a = TAU * (i + 0.5) / 8
                p += horn((math.cos(a), 0, math.sin(a)), 0.62 if i % 2 else 0.46, [cols[0], cols[1]] if i % 2 else [cols[2], cols[1]], False)
            for x in (-1, 1):
                p += pill_eye(x * 0.32, 0.20, 0.99, 0.62) + [ball(0.17, 12, 7, col="ff8fa8").size(1, 0.4, 0.62).move(*G(x * 0.58, -0.12, 0.86))]
            p.append(sweep([G(x, -0.20 - 0.16 * (1 - (x / 0.26) ** 2), 1.03) for x in np.linspace(-0.26, 0.26, 9)], 0.045, 8, col=INK))
        if name == "fish":
            for x in (-1, 1):
                p += [ball(0.26, 16, 10, col=WHITE).move(*G(x * 0.62, 0.30, 0.76)), ball(0.17, 12, 8, col=INK).move(*G(x * 0.67, 0.31, 0.88)), ball(0.055, 7, 5, col=WHITE).move(*G(x * 0.66 + 0.06, 0.38, 1.02))]
                fin = slab([(0, -0.10), (0.34, -0.34), (0.56, -0.26), (0.48, -0.08), (0.60, 0.06), (0.48, 0.18), (0.50, 0.34), (0.24, 0.30), (0, 0.14)], 0.13, 0.05, 2, col=cols[2])
                p.append(fin.turn("x", -0.9).size(x, 1, 1).move(x * 0.96, 0.05, -0.16))
            tail = slab([(0, -0.16), (0.30, -0.42), (0.74, -0.78), (0.92, -0.62), (0.74, -0.34), (0.80, -0.16), (0.66, 0), (0.80, 0.16), (0.74, 0.34), (0.92, 0.62), (0.74, 0.78), (0.30, 0.42), (0, 0.16)], 0.20, 0.07, 2, col=cols[2])
            p.append(tail.turn("z", math.pi / 2).move(0, 0.92, 0))
            p.append(slab([(-0.42, 0), (-0.30, 0.34), (0.02, 0.50), (0.12, 0.30), (0.30, 0.34), (0.36, 0.0)], 0.14, 0.05, 2, col=cols[2]).turn("z", math.pi / 2).move(0, 0.12, 0.94))
            p += [ring(0.17, 0.09, 18, 9, col="ff5f9e").size(1.25, 0.8, 1).turn("x", math.pi / 2).move(*G(0, -0.16, 1.06)), ball(0.15, 12, 6, col="5c2450").size(1.2, 0.4, 0.8).move(*G(0, -0.16, 1.02))]
        done("pinata_%s_l" % name, p, reach=0.3, sharp=60)

# Pinball: mushroom bumpers (made for radius 1.5) and the padded flipper
if wants("bumper", "bumper_lamp", "flipper", "flipper_hub"):
    cap = [(1.53 * math.cos(t), 1.2 + 0.64 * math.sin(t)) for t in np.linspace(-1.05, 0.98, 14)]
    prof = [(1.42, 0), (1.50, 0.05), (1.52, 0.15), (1.44, 0.27), (1.26, 0.38), (1.14, 0.50), (1.10, 0.58), (1.06, 0.66)] + [q for q in cap if q[1] > 0.68] + [(0.92, 1.74), (0.94, 1.80), (0.84, 1.84), (0, 1.80)]
    n = len(prof)
    p = [lathe(prof, 36, col=lambda i, j: CREAM if i < 5 else ("d8d0e6" if i < 8 else (GOLD if i >= n - 5 else (WHITE if (j // 3) % 2 else "e6def2"))), dye=lambda i, j: 0.0 if i < 5 or i >= n - 5 else 1.0)]
    p.append(ring(1.46, 0.10, 40, 9, col=CREAM).move(0, 0, 1.18))
    p.append(bulbs([(1.27 * math.cos(TAU * i / 12), 1.27 * math.sin(TAU * i / 12), 1.56) for i in range(12)], 0.10))
    done("bumper", p, reach=0.7)
    p = [lathe([(0.86, -0.05), (0.88, 0.02)] + [(0.87 * math.cos(t), 0.36 * math.sin(t)) for t in np.linspace(0.12, math.pi / 2, 8)], 26, col="fff4dc"), pillow_star(0.42, 0.12, 0.52, col=WHITE).turn("x", -math.pi / 2).move(0, 0, 0.33)]
    done("bumper_lamp", p, reach=0.4)
    r_at = lambda z: 0.95 - 0.45 * z / 6.4
    prof, link = [(0.93 * math.sin(t), -0.93 * math.cos(t)) for t in np.linspace(0, math.pi / 2 - 0.2, 6)], [7] * 6
    for i in range(7):
        a, b = 6.4 * i / 7, 6.4 * (i + 1) / 7
        prof += fat(r_at(a) * 0.90, a + 0.02, r_at(b) * 0.90, b - 0.02, 0.13 * r_at(a), 6)
        link += [i] * 6
    prof += [(0.49 * math.cos(t), 6.4 + 0.49 * math.sin(t)) for t in np.linspace(0.12, math.pi / 2, 6)]
    link += [7] * 6
    arm = lathe(prof, 22, col=lambda i, j: RED if link[i] == 7 else (GOLD if link[i] % 2 else CREAM)).turn("y", math.pi / 2).size(1, 1, 0.75).move(0, 0, 0.5)
    done("flipper", [arm], reach=0.6, sharp=60)
    done("flipper_hub", [lathe([(0.60, 0.98), (0.74, 1.04), (0.76, 1.18), (0.64, 1.26), (0.58, 1.28), (0.55, 1.42), (0.40, 1.58), (0.2, 1.66), (0, 1.68)], 24, col=lambda i, j: GOLD if i < 4 else PURPLE), pillow_star(0.30, 0.14, 0.5, col=WHITE).turn("x", -math.pi / 2).move(0, 0, 1.66)], reach=0.4)

# Teacups on the big wheel's landing: striped cup with cocoa on a saucer of radius 3.1
if wants("teacup"):
    plate = [(0, -1.12), (1.35, -1.12), (1.50, -1.06), (1.54, -0.95), (1.70, -0.88), (2.40, -0.62), (2.90, -0.38), (3.06, -0.30), (3.14, -0.18), (3.10, -0.05), (2.96, 0.0), (2.62, 0.0), (2.42, 0.0), (0, 0.0)]
    p = [lathe(plate, 48, col=lambda i, j: GOLD if i in (7, 8, 9) else ("efe6f4" if i < 7 or i == 11 else CREAM), dye=lambda i, j: 1.0 if i < 7 or i == 11 else 0.0)]
    p += [ball(0.24, 12, 6, col=WHITE, dye=1.0).size(1, 1, 0.05).move(2.02 * math.cos(TAU * i / 12), 2.02 * math.sin(TAU * i / 12), 0.003) for i in range(12)]
    cup = [(0.62, 0), (0.76, 0.04), (0.76, 0.13), (0.68, 0.20), (0.82, 0.34), (1.00, 0.60), (1.11, 0.90), (1.15, 1.12), (1.22, 1.17), (1.25, 1.25), (1.20, 1.32), (1.10, 1.32), (1.04, 1.24), (1.02, 1.20), (0, 1.20)]
    p.append(lathe(cup, 32, col=lambda i, j: GOLD if i < 3 or 7 <= i <= 11 else ("8a4b2e" if i >= 13 else (WHITE if (j // 4) % 2 else CREAM)), dye=lambda i, j: 1.0 if 3 <= i < 7 and (j // 4) % 2 else 0.0))
    p.append(sweep(curve([(0.98, 0, 0.98), (1.30, 0, 1.08), (1.52, 0, 0.82), (1.40, 0, 0.50), (0.92, 0, 0.42)], 14), 0.14, 10, col=GOLD))
    p += [box(0.42, 0.38, 0.30, 0.11, 2, col="fff6f2").turn("x", 0.2).turn("z", 0.6).move(0.35, 0.25, 1.26), box(0.36, 0.38, 0.28, 0.11, 2, col="ffd9e8").turn("y", 0.25).turn("z", -0.5).move(-0.32, -0.12, 1.25)]
    p.append(ring(0.62, 0.035, 26, 6, col="b0693f").size(1, 1, 0.5).move(0, 0, 1.205))
    done("teacup", p, reach=0.8)

# Flume: the marker that stands in the middle of the water
if wants("flume_buoy"):
    p = [lathe([(1.60, -0.10), (1.76, 0.0), (1.80, 0.12), (1.70, 0.32), (1.54, 0.44), (1.42, 0.50), (1.48, 0.72), (1.53, 0.80), (1.55, 0.95), (1.53, 1.10), (1.49, 1.18), (1.40, 1.50), (1.16, 1.90), (0.80, 2.20), (0.44, 2.31), (0.47, 2.36), (0.40, 2.43), (0, 2.45)], 34,
               col=lambda i, j: (GOLD if (j // 4) % 2 == 0 or j > 31 else WHITE) if i < 5 else (WHITE if 6 <= i <= 9 else (GOLD if i >= 14 else PURPLE)))]
    p += [pillow_star(0.24, 0.05, 0.52, col=GOLD).move(0, -1.53, 0.95).turn("z", TAU * i / 6) for i in range(6)]
    p.append(bulbs([(0, 0, 2.44)], 0.20, col="fff0b8"))
    done("flume_buoy", p, reach=0.7)

# Puffer Pond: a round fish with a drum skin on its back to stand on
if wants("step_fish"):
    def fish_(x, y, z):
        s = orb(x, y, z, G(0, -1.62, 0), (2.36, 2.30, 1.50))
        s = smin(s, orb(x, y, z, G(0, -1.55, -2.35), (0.55, 0.75, 0.6)), 0.5)
        s = smin(s, orb(x, y, z, G(0, -1.82, 2.12), (0.62, 0.42, 0.40)), 0.25)
        for i in range(10):
            a = TAU * (i + 0.5) / 10
            d = np.array(G(math.cos(a), -0.12, math.sin(a)))
            if math.sin(a) > 0.75 or math.sin(a) < -0.9:
                continue
            at = np.array(G(0, -1.45, 0)) + d * 2.15
            s = smin(s, stick(x, y, z, at, at + d * 0.62, 0.30, 0.09), 0.22)
        for w in (-1, 1):
            s = smin(s, orb(x, y, z, G(w * 2.45, -1.95, 0.35), (0.62, 0.50, 0.20)), 0.25)
        return smax(s, z + 0.24, 0.12)
    b = thin(clay(fish_, (-3.4, -2.9, -3.4), (3.4, 3.4, 0.2), 0.19), 1150)
    def fish_skin(v, n):
        low = np.clip((-1.98 - v[:, 2]) / 0.25, 0, 1)
        far = np.clip((np.linalg.norm(v[:, :2], axis=1) - 2.42) / 0.3, 0, 1)          # spikes and fins are deeper in colour
        c = np.outer(1 - far, rgb("ffffff")) + np.outer(far, rgb("e59aa8"))
        return c * (1 - low)[:, None] + np.outer(low, rgb("fff6ea")), 1 - low
    tint(b, fish_skin)
    p = [b, lathe([(2.06, -0.40), (2.24, -0.34), (2.32, -0.20), (2.26, -0.04), (2.12, 0.0), (1.58, 0.0), (1.20, 0.0), (0.42, 0.0), (0, 0.0)], 30, col=lambda i, j: "e6c0cc" if i in (5, 7) else (CREAM if i > 1 else GOLD), dye=lambda i, j: 1.0 if i in (5, 7) else 0.0)]
    tail = slab([(0, -0.18), (0.5, -0.8), (1.0, -0.72), (0.84, 0), (1.0, 0.72), (0.5, 0.8), (0, 0.18)], 0.28, 0.12, 2, col="e59aa8", dye=1.0).turn("z", math.pi / 2).move(0, 2.62, -1.35)
    p += [tail, ring(0.27, 0.13, 18, 8, col="ff5f8f").size(1.3, 0.8, 0.85).turn("x", math.pi / 2).move(*G(0, -1.82, 2.52)), ball(0.24, 12, 6, col="5c2450").size(1.2, 0.35, 0.75).move(*G(0, -1.82, 2.50))]
    for w in (-1, 1):
        p += [ball(0.48, 16, 10, col=WHITE).move(*G(w * 0.98, -1.02, 1.88)), ball(0.29, 12, 8, col=INK).size(0.95, 0.6, 1.1).move(*G(w * 0.98, -1.03, 2.24)), ball(0.09, 7, 5, col=WHITE).move(*G(w * 0.98 + 0.1, -0.88, 2.42))]
        p.append(ball(0.26, 10, 6, col="ff8fa8").size(1, 0.4, 0.6).move(*G(w * 1.52, -1.62, 1.86)))
    done("step_fish", p, reach=0.9, sharp=70)

# Shells: a scallop with a flat floor (radius 2.9) and its lid
if wants("shell_dish", "shell_lid"):
    pearl, rose, blush = "fff1f8", "ff8ec2", "ffd3e6"
    def ribs(v, deep):
        a = np.arctan2(v[:, 1], v[:, 0])
        r = np.linalg.norm(v[:, :2], axis=1)
        return 1 + deep * np.cos(a * 18) * np.clip((r - 0.8) / 2.0, 0, 1)
    dish = lathe([(0, -1.30), (0.7, -1.27), (1.5, -1.05), (2.2, -0.72), (2.66, -0.38), (2.86, -0.14), (2.90, -0.02), (2.80, 0.05), (2.66, 0.05), (2.56, 0.0), (1.9, 0.0), (0, 0.0)], 72, col=lambda i, j: (rose if i < 6 else (blush if i < 9 else pearl)))
    keep = dish.v[:, 2] < -0.001
    dish.v[:, 0:2] *= np.where(keep | (np.linalg.norm(dish.v[:, :2], axis=1) > 2.6), ribs(dish.v, 0.022), 1.0)[:, None]
    done("shell_dish", [dish, ring(2.12, 0.05, 40, 6, col=blush).size(1, 1, 0.3)], reach=0.6)
    lid = lathe([(2.55, 0.02), (2.74, 0.0)] + [(2.70 * math.cos(t), 1.66 * math.sin(t)) for t in np.linspace(0.06, math.pi / 2, 12)], 72, col=rose)
    k_ = ribs(lid.v, 0.045)
    lid.v = lid.v * k_[:, None]
    tint(lid, lambda v, n: pick(np.cos(np.arctan2(v[:, 1], v[:, 0]) * 18) > 0.1, blush, rose) if False else np.where((np.cos(np.arctan2(v[:, 1], v[:, 0]) * 18) > 0.15)[:, None], np.array(rgb(blush)), np.array(rgb(rose))))
    knob = [lathe([(0.52, 1.58), (0.60, 1.66), (0.52, 1.76), (0.30, 1.80)], 20, col=GOLD), ball(0.34, 16, 10, col=pearl).move(0, 0, 2.0)]
    done("shell_lid", [lid, *knob], reach=0.8, sharp=70)


print("TOTAL", total)
export(os.path.abspath(argv[0]))
