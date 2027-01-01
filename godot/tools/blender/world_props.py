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

argv = sys.argv[sys.argv.index("--") + 1:]
only = set(argv[1:])
total = 0
SHOW["on"] = True
SHOW["keep"] = {"storm_cloud", "boulder", "bush", "bush_big", "reef_a", "reef_b", "reef_c", "coral_a", "coral_b", "coral_c", "kelp", "shell_dish", "shell_lid"}
fresh()


def done(name, parts, **kw):
    global total
    if not only or name in only:
        total += finish(name, parts, **kw)


def wants(*names):
    return not only or only & set(names)


# ================================================================== pieces that many rounds share

# the post in the middle of a spinner: a foot plate, a smooth column with one dark band, a bolted collar
prof = [(0, 0), (0.78, 0), (0.88, 0.05), (0.90, 0.15), (0.84, 0.27), (0.70, 0.31), (0.70, 0.98), (0.73, 1.00), (0.73, 1.42), (0.70, 1.44), (0.70, 2.08), (0.78, 2.12), (0.80, 2.20), (0.78, 2.30), (0.66, 2.36), (0, 2.38)]
b = lathe(prof, 32, col=lambda i, j: NAVY if i < 5 or 6 <= i <= 8 or i >= 10 else WHITE, dye=lambda i, j: 0.0 if i < 5 or 6 <= i <= 8 or i >= 10 else 1.0)
done("spin_post", [b, bolts(0.72, 8, 1.21, 0.07, up=False), bolts(0.79, 8, 0.25, 0.06)], reach=0.6)

# the knob on top: six soft ribs and a star button
seg = 36
rib = lambda a: 1 - 0.045 * (1 - abs(math.sin(a * 3)) ** 0.5)
b = ball(0.75, seg, 14, col=WHITE, dye=1.0)
b.warp(lambda v: v * np.array([rib(math.atan2(y, x)) for x, y, _z in v])[:, None])
done("spin_knob", [b, *[p.move(0, 0, 0.66) for p in button(0.30, 0.12)]], reach=0.4)

# the ring that carries the arms, turns with them
done("spin_ring", [lathe([(0.60, -0.34), (0.80, -0.36), (0.87, -0.28), (0.895, -0.12), (0.90, 0.0), (0.895, 0.12), (0.87, 0.28), (0.80, 0.36), (0.60, 0.34)], 28, col=lambda i, j: GOLD if i in (0, 1, 6, 7) else WHITE, dye=lambda i, j: 0.0 if i in (0, 1, 6, 7) else 1.0)], reach=0.4)

# a wrecking ball: one colour, a dark belt with bolts, dark caps at both ends
p = [ball(1.0, 48, 18, col=WHITE, dye=1.0), lathe([(0.96, -0.20), (1.025, -0.17), (1.035, 0.0), (1.025, 0.17), (0.96, 0.20)], 40, col=lambda i, j: NAVY)]
p += [ball(0.075, 10, 6, col=GOLD).move(1.03 * math.cos(TAU * k / 10), 1.03 * math.sin(TAU * k / 10), 0) for k in range(10)]
for s in (-1, 1):
    c = lathe([(0.42, 0.890), (0.42, 0.945), (0.38, 0.985), (0.16, 1.030), (0, 1.035)], 24, col=lambda i, j: NAVY)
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

# ================================================================== start and finish: a gate of two posts and a beam. The post stands on 0, 6 m high (pulled longer in its middle),
# 1.5 wide; the beam is 8 m long (pulled longer in its middle), 2.0 high, 1.3 deep, its middle at 0
if wants("gate_post", "gate_beam", "mast_head"):
    p = [box(1.9, 1.9, 0.50, 0.10, 2, col=NAVY).move(0, 0, 0.25), box(1.30, 1.30, 5.6, 0.10, 2, col=NAVY).move(0, 0, 3.2), box(1.62, 1.62, 0.44, 0.10, 2, col=NAVY).move(0, 0, 5.78)]
    for q in range(4):
        side = [box(0.86, 0.10, 4.5, 0.04, 1, col=WHITE, dye=1.0).move(0, -0.64, 3.0), slab([(-0.05, 0.70), (0.05, 0.70), (0.05, 5.35), (-0.05, 5.35)], 0.06, 0.0, 1, col="e6f6ff", glow=(0.0, STEADY)).move(0, -0.70, 0),
                lathe([(0.12, 0), (0.12, 0.08), (0, 0.10)], 6, col=GOLD).move(-0.72, -0.72, 0.50)]
        p += [x.turn("z", q * math.pi / 2) for x in side]
    done("gate_post", p, reach=0.9, sharp=40)
    p = [box(8.0, 1.10, 2.0, 0.10, 2, col=NAVY)]
    for s in (-1, 1):
        p += [box(7.6, 0.14, 1.28, 0.05, 1, col=WHITE, dye=1.0).move(0, s * 0.54, 0)]
        p += [slab([(-3.85, -0.05), (3.85, -0.05), (3.85, 0.05), (-3.85, 0.05)], 0.06, 0.0, 1, col="e6f6ff", glow=(0.0, STEADY)).move(0, s * 0.56, h) for h in (-0.82, 0.82)]
    done("gate_beam", p, reach=0.9, sharp=40)
    # the head of a light mast: four floodlights in a frame, they look towards -y and a little down
    p = [lathe([(0.16, -1.6), (0.16, 0.0)], 12, col=NAVY), box(2.5, 0.22, 0.20, 0.05, 1, col=STEEL).move(0, 0, 0.0), box(2.5, 0.22, 0.20, 0.05, 1, col=STEEL).move(0, 0, 0.95), *[box(0.20, 0.22, 1.15, 0.05, 1, col=STEEL).move(x, 0, 0.47) for x in (-1.2, 0, 1.2)], box(0.5, 0.12, 0.5, 0.04, 1, col=WHITE, dye=1.0).move(0, 0.12, -0.5)]
    for x in (-0.62, 0.62):
        for z in (0.02, 0.92):
            p += [q.turn("x", 0.30).move(x, -0.10, z) for q in lamp(0.44, 0.46, "fff6d8")]
    done("mast_head", p, reach=0.6, sharp=40)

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
p += [bolts(1.13, 10, 0.05, 0.07, up=False), *[q.move(0, -0.90, 0.62) for q in lamp(0.20, 0.14, "ff9a3d")]]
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
    prof = [(1.76, 0), (1.82, 0.08), (1.82, 0.34), (1.70, 0.44), (1.62, 0.50), (1.62, 1.42), (1.80, 1.50), (1.82, 1.66), (1.62, 1.74), (1.40, 1.78), (1.40, 4.00), (1.52, 4.08), (1.52, 4.30), (1.30, 4.40), (0, 4.42)]
    p = [lathe(prof, 40, col=lambda i, j: GOLD if i in (6, 7) else (STEEL if 9 <= i < 11 else NAVY)), bolts(1.72, 12, 0.44, 0.07)]
    for i in range(6):                                         # loudspeakers all round
        p += [q.move(0, -1.38, h).turn("z", TAU * i / 6) for h, r in ((2.42, 0.56), (3.50, 0.40)) for q in speaker(r)]
        p.append(slab([(-0.42, -0.24), (0.42, -0.24), (0.42, 0.24), (-0.42, 0.24)], 0.06, 0.0, 1, col=["35c9ff", "ffb52e"][i % 2], glow=(i / 6, CHASE)).move(0, -1.63, 0.95).turn("z", TAU * i / 6))
    p.append(truss((0, 0, 4.4), (0, 0, 9.0), 0.78, 0.075, 6, up=(0, 1, 0)))
    p += [box(1.0, 1.0, 0.16, 0.04, 1, col=NAVY).move(0, 0, h) for h in (6.7, 9.1)]
    done("organ", p, reach=0.7)

# its roof: a scalloped tent, hollow side at 0
if wants("tent"):
    # a ring of lamps under six girders
    p = [ring(6.45, 0.13, 60, 8, col=STEEL).move(0, 0, 0.0), ring(6.45, 0.10, 60, 7, col=STEEL).move(0, 0, 0.85), ring(5.75, 0.10, 60, 7, col=STEEL).move(0, 0, 0.42)]
    n = 24
    for i in range(n):
        a, b = TAU * i / n, TAU * (i + 1) / n
        at = lambda q, r, z: (r * math.cos(q), r * math.sin(q), z)
        p += [sweep([at(a, 6.45, 0.0), at(b, 6.45, 0.85)], 0.055, 5, col=STEEL), sweep([at(a, 6.45, 0.85), at(a, 5.75, 0.42)], 0.05, 5, col=STEEL), sweep([at(a, 6.45, 0.0), at(a, 5.75, 0.42)], 0.05, 5, col=STEEL)]
    for i in range(6):
        a = TAU * i / 6
        p.append(truss((0.9 * math.cos(a), 0.9 * math.sin(a), 2.7), (6.1 * math.cos(a), 6.1 * math.sin(a), 0.62), 0.52, 0.06, 7))
    p.append(lathe([(0, 1.9), (0.9, 1.95), (1.25, 2.2), (1.30, 2.9), (1.05, 3.3), (0.5, 3.45), (0.28, 3.6), (0.22, 4.3), (0.10, 4.6), (0, 4.66)], 32, col=lambda i, j: GOLD if i > 5 else NAVY))
    p.append(ring(1.28, 0.07, 32, 6, col="35c9ff", glow=(0.0, STEADY)).move(0, 0, 2.55))
    for i in range(12):
        c = ["35c9ff", "ffb52e", "ff4f6d"][i % 3]
        q = [x.turn("x", 0.9) for x in lamp(0.36, 0.52, c, phase=i / 12, kind=CHASE)] + [box(0.09, 0.09, 0.5, 0.02, 1, col=RIM).move(0, 0.05, 0.25)]
        p += [x.move(0, -6.2, -0.42).turn("z", TAU * (i + 0.5) / 12) for x in q]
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
    # a pressure balloon, 10 m across, that grows with every pump: twelve cloths, a strap with buckles, a valve below
    b = ball(5.0, 72, 30, col=lambda i, j: BAND if 13 <= i <= 16 else WHITE, dye=1.0)
    b.warp(lambda v: v * (1 - 0.030 * (1 - np.clip(np.abs(np.sin(np.arctan2(v[:, 1], v[:, 0]) * 6)) * 3.0, 0, 1)) ** 2 * np.clip(np.hypot(v[:, 0], v[:, 1]) / 3, 0, 1))[:, None])
    p = [b]
    for s in (-1, 1):
        p.append(ring(4.93, 0.10, 72, 7, col=NAVY).move(0, 0, s * 0.92).size(0.985, 0.985, 1))
    for i in range(12):
        a = TAU * (i + 0.5) / 12
        p.append(join([box(0.70, 0.16, 1.5, 0.06, 1, col=NAVY), box(0.42, 0.22, 0.42, 0.05, 1, col=GOLD)]).move(0, -4.98, 0).turn("z", a))
    p.append(lathe([(1.5, 4.62), (1.55, 4.80), (1.30, 4.98), (0.62, 5.06), (0.55, 5.14), (0, 5.14)], 32, col=lambda i, j: NAVY if i < 3 else GOLD))
    p.append(lathe([(0, -5.6), (0.55, -5.6), (0.62, -5.35), (0.62, -5.12), (1.35, -5.0), (1.60, -4.78), (1.52, -4.55)], 32, col=lambda i, j: GOLD if i < 3 else NAVY))
    for s in (-1, 1):                                          # the plate of the team on both sides
        q = [plate(1.65, 0.22, 6, col=NAVY), plate(1.32, 0.28, 6, col=WHITE, dye=0.3), slab([(-0.62, -0.42), (0, 0.10), (0.62, -0.42), (0.62, 0.06), (0, 0.58), (-0.62, 0.06)], 0.10, 0.02, 1, col=NAVY).turn("x", -math.pi / 2).move(0, 0, 0.14)]
        p += [x.turn("x", math.pi / 2 - 0.45).move(0, -4.55, 2.15).turn("z", 0.0 if s < 0 else math.pi) for x in q]
    done("puffer", p, reach=1.8, sharp=60)

# Tilting raft: a mast like a stick of rock with a pennant, and the swimming ring under the deck
if wants("raft_mast"):
    mast = lathe([(0.50 - 0.15 * t, 7.0 * t) for t in np.linspace(0, 1, 30)], 16, col=lambda i, j: NAVY if 9 <= i <= 14 else RED)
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
    mast = lathe([(0.32 - 0.10 * t, 0.4 + 6.6 * t) for t in np.linspace(0, 1, 30)], 14, col=lambda i, j: NAVY if 8 <= i <= 12 else "8fa0e8")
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
    done("storm_cloud", [b], reach=1.0, sharp=80)

# rovers: a low hull on four wheels with a strip of light in front, the plain one and the golden one, and the fan at their back
if wants("rover", "rover_gold", "rover_fan"):
    for name, hull, trim in (("rover", "ffc21f", NAVY), ("rover_gold", "ff7a1a", "ffffff")):
        p = [box(0.86, 1.26, 0.40, 0.14, 2, col=hull).move(0, 0.02, 0.50), box(0.66, 0.62, 0.34, 0.12, 2, col=hull).move(0, 0.10, 0.80)]
        p += [box(0.72, 1.34, 0.16, 0.06, 1, col=NAVY).move(0, 0.02, 0.33), box(0.58, 0.10, 0.20, 0.04, 1, col=NAVY).move(0, -0.20, 0.84)]
        p += [box(0.46, 0.05, 0.08, 0.02, 1, col="9ff4ff", glow=(0.0, STEADY)).move(0, -0.255, 0.85), box(0.90, 0.16, 0.12, 0.05, 1, col=trim).move(0, -0.62, 0.40)]
        p += [box(0.10, 0.90, 0.05, 0.02, 1, col=trim).move(s * 0.30, 0.02, 0.705) for s in (-1, 1)]
        p += [capsule((0.22, 0.30, 0.95), (0.22, 0.34, 1.52), 0.022, 6, col="c9d3f5"), ball(0.06, 10, 6, col="ff3b52", glow=(0.0, TWINKLE)).move(0.22, 0.34, 1.55)]
        for s in (-1, 1):
            for y in (-0.42, 0.46):
                w = lathe([(0.10, -0.11), (0.23, -0.11), (0.27, -0.07), (0.27, 0.07), (0.23, 0.11), (0.13, 0.11), (0.12, 0.07), (0, 0.08)], 18, col=lambda i, j: "20244f" if i < 5 else trim)
                p.append(w.turn("y", s * math.pi / 2).move(s * 0.47, y, 0.27))
        done(name, p, reach=0.4, sharp=45)
    p = [ring(0.27, 0.035, 20, 7, col=NAVY).turn("x", math.pi / 2).move(0, 0.16, 0), ball(0.07, 10, 6, col=GOLD).move(0, 0.16, 0), capsule((0, 0, 0), (0, 0.16, 0), 0.035, 7, col=NAVY)]
    p += [box(0.07, 0.03, 0.44, 0.012, 1, col="c9d3f5").turn("y", TAU * i / 6).move(0, 0.16, 0) for i in range(3)]
    done("rover_fan", p, reach=0.3)

# bushes that spring: a big one and a small one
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

# barriers for the water fight (5 and 6 m long): padded blocks with a dark foot, and the tubs full of water balloons
for name, long in (("sand_wall_a", 5.0), ("sand_wall_b", 6.0)):
    if not wants(name):
        continue
    n = 4
    w = long / n
    p = [box(long, 1.30, 0.34, 0.08, 2, col=NAVY).move(0, 0, 0.15)]
    for i in range(n):
        x = -long / 2 + w * (i + 0.5)
        p += [box(w - 0.05, 1.18, 1.16, 0.14, 2, col=["2f7bff", "ffb52e"][i % 2]).move(x, 0, 0.90), box(0.76, 0.74, 0.60, 0.12, 2, col=["2566d8", "ee9c14"][i % 2]).move((i - 1.5) * 1.25, 0, 1.66)]
        for s in (-1, 1):
            p.append(box(w - 0.42, 0.06, 0.62, 0.03, 1, col=["2566d8", "ee9c14"][i % 2]).move(x, s * 0.60, 0.90))
    done(name, p, reach=0.7, sharp=45)
p = puffs(circle(1.32, 14), 0.24, cols=(BLUE, "7cc4ff"), sides=9, steps=4)
p = [q.move(0, 0, 0.20) for q in p] + [q.move(0, 0, 0.52) for q in puffs(circle(1.40, 14, 0, 0.22), 0.24, cols=(WHITE, "d8ecff"), sides=9, steps=4)] + [q.move(0, 0, 0.82) for q in puffs(circle(1.49, 14), 0.24, cols=(BLUE, "7cc4ff"), sides=9, steps=4)]
p.append(lathe([(1.45, 0.86), (0, 0.92)], 24, col="a8ecff"))
for i in range(9):
    a, r = -i * 2.4, 0.32 * math.sqrt(i) * 1.15
    c = [HOT, GOLD, MINT, PURPLE, ORANGE][i % 5]
    lean = (math.cos(a) * r * 0.5, math.sin(a) * r * 0.5, 1.0)
    q = [ball(0.42, 12, 8, col=c).size(1, 1, 1.1), lathe([(0.03, 0.42), (0.05, 0.48), (0.13, 0.58), (0, 0.55)], 8, col=mixc(c, "000000", 0.15))]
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
    # an arrow of light on a steel post
    p = [lathe([(0.34, 0), (0.36, 0.06), (0.30, 0.14), (0.10, 0.18), (0.10, 2.0)], 16, col=lambda i, j: NAVY if i < 3 else STEEL), box(2.2, 0.16, 1.0, 0.07, 2, col=NAVY).move(0, 0, 2.12), box(2.24, 0.10, 0.10, 0.03, 1, col=GOLD).move(0, 0, 2.64)]
    for i in range(3):
        x = -0.62 + 0.62 * i
        p.append(slab([(x - 0.26, 1.78), (x + 0.02, 1.78), (x + 0.32, 2.12), (x + 0.02, 2.46), (x - 0.26, 2.46), (x + 0.04, 2.12)], 0.06, 0.0, 1, col="ffb52e", glow=(1 - i / 3, CHASE)).move(0, -0.10, 0))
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
    # the beat machine: two towers of loudspeakers, a wall of light that jumps with the music, a girder with lamps
    BODY = "2b3470"
    p = [box(12.6, 6.4, 1.2, 0.14, 2, col=BODY).move(0, -0.3, 0.55), box(12.9, 6.7, 0.22, 0.07, 1, col=NAVY).move(0, -0.3, 1.18)]
    p += [slab([(-0.42, -0.09), (0.42, -0.09), (0.42, 0.09), (-0.42, 0.09)], 0.05, 0.0, 1, col=["35c9ff", "ffb52e"][i % 2], glow=(i / 12, CHASE)).move(-5.5 + i, -3.52, 0.55) for i in range(12)]
    for s in (-1, 1):
        for z0, h in ((1.3, 3.5), (4.85, 2.7), (7.6, 1.5)):
            p.append(box(3.5, 3.0, h, 0.16, 2, col=BODY).move(s * 4.45, 0.5, z0 + h / 2))
            p.append(box(3.62, 0.24, h + 0.02, 0.05, 1, col=NAVY).move(s * 4.45, 2.0, z0 + h / 2))
        for z, r in ((3.05, 1.42), (6.2, 1.12)):
            p += [q.move(s * 4.45, -1.02, z) for q in speaker(r)]
            p.append(join([bolts(r + 0.08, 8, 0, 0.07)]).turn("x", math.pi / 2).move(s * 4.45, -1.02, z))
        p += [q.move(s * 4.45 + d * 0.78, -1.02, 8.35) for d in (-1, 1) for q in speaker(0.52, cap="35c9ff")]
        # the shoulder that carries the arm
        p += [box(1.15, 1.15, 1.9, 0.12, 2, col=RIM).move(s * 3.2, -2.35, 2.1), lathe([(0.78, -0.2), (0.86, 0), (0.78, 0.2), (0, 0.22)], 24, col=GOLD).move(s * 3.2, -2.35, 3.0)]
        # his two pads
        d = [lathe([(0.9, 0), (1.0, 0.1), (0.62, 0.5), (0.62, 0.9), (1.60, 1.15), (1.76, 1.24), (1.76, 1.44), (1.62, 1.52), (1.40, 1.50), (0, 1.50)], 32, col=lambda i, j: NAVY if i < 5 else (RIM if i < 8 else ("ffb52e" if s < 0 else "ff4f6d"))),
             ring(1.44, 0.06, 32, 6, col="fff0c0", glow=(0.0 if s < 0 else 0.5, CHASE)).move(0, 0, 1.52)]
        p += [q.move(s * 4.6, -5.2, 0) for q in d]
    p += [box(5.0, 1.1, 6.6, 0.12, 2, col=NAVY).move(0, 0.75, 4.6)]
    for i in range(8):                                        # the wall of light
        for j in range(9):
            on = j < [4, 7, 5, 8, 6, 9, 5, 3][i]
            c = "3affa0" if j < 5 else ("ffd23f" if j < 7 else "ff4f6d")
            q = slab([(-0.24, -0.24), (0.24, -0.24), (0.24, 0.24), (-0.24, 0.24)], 0.06, 0.0, 1, col=c if on else "2a3470", glow=((i * 0.37 + j * 0.05) % 1.0, TWINKLE) if on else None)
            p.append(q.move(-2.06 + 0.59 * i, 0.17, 2.2 + 0.62 * j))
    desk = [box(5.0, 1.5, 1.0, 0.10, 2, col=BODY).move(0, -2.3, 1.7), box(4.7, 1.45, 0.16, 0.05, 1, col=NAVY).turn("x", 0.35).move(0, -2.35, 2.35)]
    for i in range(8):
        for j in range(2):
            desk.append(box(0.42, 0.42, 0.10, 0.03, 1, col=["35c9ff", "ff4f6d", "ffb52e", "3affa0"][(i + j) % 4], glow=((i * 0.21 + j * 0.5) % 1.0, TWINKLE)).move(-1.95 + 0.56 * i, -0.30 + 0.60 * j, 0.12).turn("x", 0.35).move(0, -2.35, 2.35))
    p += desk
    p.append(truss((-6.2, 0.4, 9.75), (6.2, 0.4, 9.75), 0.75, 0.08, 14))
    for i in range(6):
        p += [q.turn("x", 0.75).move(-5.0 + 2.0 * i, -0.35, 9.35) for q in lamp(0.40, 0.55, ["35c9ff", "ffb52e", "ff4f6d"][i % 3], phase=i / 6, kind=CHASE)]
    done("octopus", p, reach=1.6, sharp=50)

    # the arm with the stick (made for the right side, mirrored in the script)
    elbow, hand = G(0.95, 1.35, 1.25), G(1.4, 0.24, 2.75)
    p = [ball(0.62, 20, 12, col=NAVY), capsule((0, 0, 0), elbow, 0.40, 14, col=ORANGE), ball(0.52, 18, 11, col=NAVY).move(*elbow), capsule(elbow, hand, 0.32, 14, col=ORANGE), ball(0.40, 16, 10, col=NAVY).move(*hand)]
    p += [capsule(np.array(G(-0.3, 0.55, 0.1)), np.array(elbow) + (-0.28, 0, 0.12), 0.11, 8, col=RIM), capsule(hand, G(1.4, -0.26, 3.95), 0.13, 10, col="c9d2f5"), ball(0.36, 16, 10, col="ff4f6d").move(*G(1.4, -0.25, 4.0))]
    done("octo_arm", p, reach=0.7, sharp=60)

    # the boom that sweeps over everybody's heads: a padded bar with dark bands and a lamp at its tip
    n = 46
    us = np.linspace(0, 1, n)
    path = [G(0, 3.0, 6.0 + u * 27.0) for u in us]
    rad = [1.0 - 0.45 * u for u in us]
    p = [sweep(path, rad, 18, col=lambda i, j: NAVY if i % 9 in (0, 1) else "ff5a36"), ball(0.55, 16, 10, col=NAVY).move(*path[-1]), ball(1.0, 18, 11, col=NAVY).move(*path[0])]
    p.append(ring(0.56, 0.09, 24, 7, col="fff0c0", glow=(0.0, STEADY)).turn("x", math.pi / 2).move(*path[-1]))
    done("tentacle", p, reach=1.0, sharp=60)

# King Crab: a machine with a painted shell, headlights on stalks, legs like pistons and a crown of steel
if wants("crab", "crab_claw", "crab_boom", "crab_joint", "crab_eye", "crab_lid"):
    red, dark, lite, belly = "ff5230", "2b3470", "ff7a4a", NAVY
    b = ball(1.0, 72, 34, col=WHITE).size(6.72, 4.80, 4.44).move(0, 0, 3.4)
    b.warp(lambda v: np.column_stack([v[:, 0], v[:, 1], np.maximum(v[:, 2], -0.55)]))
    def crab_skin(v, n):
        c = ramp(np.clip((v[:, 2] - 2.0) / 6.0, 0, 1), [(0, "e8431f"), (0.5, red), (1, "ff7442")])
        return np.where((v[:, 2] < 2.7)[:, None], np.array(rgb(NAVY)), c)
    tint(b, crab_skin)
    p = [b]
    rim = [(6.80 * math.cos(t), 4.92 * math.sin(t), 2.75) for t in np.linspace(0, TAU, 49)[:-1]]
    p.append(sweep(rim, 0.42, 10, col=lambda i, j: "ffc22e" if i % 6 == 0 else NAVY, closed=True))
    p += [bolts(0.0, 1, 0, 0.16).aim((x / 6.72 ** 2, y / 4.8 ** 2, (z - 3.4) / 4.44 ** 2)).move(x, y, z) for x, y, z in [(6.72 * math.cos(a) * 0.86, 4.8 * math.sin(a) * 0.86, 3.4 + 4.44 * math.sqrt(1 - 0.86 ** 2)) for a in np.linspace(0, TAU, 17)[:-1] if abs(math.cos(a)) > 0.3]]
    for x in (-1.25, 1.25):                                    # two stripes over the shell
        k = math.sqrt(1 - (x / 6.72) ** 2)
        for d in (-0.26, 0.0, 0.26):
            p.append(sweep([(x + d, 4.80 * k * math.cos(t), 3.4 + 4.44 * k * math.sin(t) - 0.06) for t in np.linspace(0.02, math.pi - 0.02, 30)], 0.17, 7, col="ffc22e"))
    p += [box(3.6, 0.7, 1.15, 0.12, 2, col=dark).move(0, -4.72, 1.75), *[box(0.20, 0.30, 0.84, 0.05, 1, col="8fa0e8").move(-1.44 + 0.48 * i, -5.08, 1.75) for i in range(7)]]
    for s in (-1, 1):
        p += [q.turn("z", s * 0.42).move(s * 3.05, -4.35, 1.95) for q in lamp(0.62, 0.55, "ffe08a")]
        for i in range(3):
            z = -1.6 + i * 1.8
            hip, knee, foot = np.array(G(s * 5.4, 2.1, z)), np.array(G(s * 7.4, 2.9 - 0.3 * i, z * 1.25)), np.array(G(s * 8.9, -1.6, z * 1.55 + 0.4))
            p += [capsule(hip, knee, 0.46, 12, r1=0.40, col=dark), capsule(knee, knee * 0.45 + foot * 0.55, 0.36, 12, col=red), capsule(knee * 0.5 + foot * 0.5, foot, 0.20, 10, col="8fa0e8"), ball(0.52, 16, 10, col=NAVY).move(*knee), ball(0.34, 12, 8, col=NAVY).size(1.25, 1.25, 0.7).move(*foot)]
        p += [capsule(G(s * 1.62, 7.0, 1.7), G(s * 1.92, 9.1, 1.75), 0.40, 14, r1=0.34, col=dark), *[ring(0.42, 0.08, 18, 6, col="ffc22e").move(*(np.array(G(s * 1.62, 7.0, 1.7)) * (1 - u) + np.array(G(s * 1.92, 9.1, 1.75)) * u)) for u in (0.35, 0.65)]]
    crown = [lathe([(1.86, -0.45), (2.02, -0.38), (2.02, -0.10), (1.86, -0.03), (1.76, 0.30), (1.60, 0.34), (0, 0.2)], 28, col=lambda i, j: NAVY if i < 3 else GOLD), bolts(2.00, 14, -0.24, 0.10, up=False)]
    p += [q.move(*G(0, 8.1, -0.6)) for q in crown]
    for i in range(7):
        a = TAU * i / 7
        fin = slab([(-0.52, 0), (0.52, 0), (0.40, 0.75), (0, 1.75), (-0.40, 0.75)], 0.22, 0.06, 1, col=GOLD)
        p.append(fin.turn("z", a + math.pi / 2).move(math.cos(a) * 1.62, 0.6 + math.sin(a) * 1.62, 8.3))
    done("crab", p, reach=2.0, sharp=40)
    eye_ = [ball(1.12, 26, 16, col=NAVY).warp(lambda v: np.column_stack([v[:, 0], np.maximum(v[:, 1], -0.62), v[:, 2]])), ring(0.94, 0.13, 32, 8, col="8fa0e8").turn("x", math.pi / 2).move(0, -0.64, 0)]
    eye_.append(lathe([(0.86, 0), (0.80, 0.12), (0.50, 0.24), (0, 0.30)], 26, col=lambda i, j: "ffdf70" if i < 2 else "fff6d0", glow=(0.0, STEADY)).turn("x", math.pi / 2).move(0, -0.64, 0))
    done("crab_eye", eye_, reach=0.6)
    lid = lathe([(1.27 * math.cos(t), 1.27 * math.sin(t)) for t in np.linspace(0.22, math.pi / 2, 9)], 28, col=red)
    done("crab_lid", [lid, ring(1.235, 0.09, 30, 7, col=NAVY).move(0, 0, 0.27)], reach=0.5)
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
        return np.where((v[:, 1] < -1.75)[:, None], np.array(rgb(NAVY)), c)
    b = thin(clay(claw, (-2.8, -3.4, -0.6), (2.6, 3.3, 2.2), 0.12), 1500)
    tint(b, claw_skin)
    teeth = []
    for (sx, big), row in zip(((-1.0, 1.0), (1.0, 0.72)), fingers):
        for a, r in row[1:5]:
            teeth.append(box(0.36, 0.40, 0.36, 0.08, 1, col="8fa0e8").move(a[0] - sx * r * 0.90, a[1], 0.92))
    wrist = lathe([(0.62, -0.34), (0.84, -0.26), (0.90, 0.0), (0.84, 0.26), (0.62, 0.34)], 20, col="ffc22e").turn("x", math.pi / 2).move(0, 2.9, 0.9)
    done("crab_claw", [b, *teeth, wrist, ball(0.78, 14, 9, col=dark).move(0, 2.95, 0.9)], reach=0.9, sharp=70)
    done("crab_joint", [ball(0.96, 18, 11, col=WHITE, dye=1.0).size(1, 1, 0.96), ring(0.88, 0.14, 24, 7, col=NAVY)], reach=0.4)


# Hothead and his furnace. What has dye 1 turns red with him.
if wants("kettle", "kettle_lid", "kettle_eye", "kettle_brow", "stove"):
    # Hothead: a boiler with a steam gun, warning lamps behind steel visors, pipes at the sides
    enamel, steel = "ff6a55", "8fa0e8"
    skin_ = lambda i, j: enamel if 5 <= i <= 9 or 14 <= i <= 19 else NAVY
    prof = [(2.9, 1.60), (3.30, 1.66), (3.46, 1.80), (3.46, 1.94), (3.34, 2.06), (3.26, 2.10), (3.42, 2.45), (3.68, 3.05), (3.84, 3.70), (3.88, 4.20),
            (3.98, 4.26), (4.05, 4.42), (4.05, 4.60), (3.98, 4.74), (3.88, 4.80), (3.80, 5.30), (3.58, 6.05), (3.16, 6.85), (2.60, 7.45), (2.14, 7.74), (2.22, 7.78), (2.34, 7.90), (2.32, 8.06), (2.14, 8.16), (0, 8.18)]
    p = [lathe(prof, 48, col=skin_, dye=lambda i, j: 1.0 if 5 <= i <= 9 or 14 <= i <= 19 else 0.0), bolts(4.05, 24, 4.51, 0.13, up=False)]
    nose = [G(*q) for q in ((0, 4.10, 3.35), (0, 4.42, 4.15), (0, 4.78, 4.92), (0, 5.24, 5.44), (0, 5.72, 5.84))]
    p += [sweep(curve(nose, 14), [1.08 - 0.44 * u ** 0.7 for u in np.linspace(0, 1, 14)], 22, col=lambda i, j: "ffc22e" if i in (6, 7) else "3a4384"),
          lathe([(0.60, -0.40), (0.88, -0.34), (0.94, -0.10), (0.94, 0.10), (0.84, 0.18), (0.66, 0.18), (0.56, 0.04), (0, 0.0)], 24, col=lambda i, j: NAVY if i < 5 else "ff8a2e").aim(G(0, 0.765, 0.644)).move(*G(0, 5.72, 5.84)),
          ring(1.12, 0.15, 26, 8, col=NAVY).aim(G(0, 0.36, 0.93)).move(*G(0, 4.17, 3.60))]
    # a fire door under the gun
    p += [slab([(-1.05, -0.42), (1.05, -0.42), (1.05, 0.30), (0.80, 0.52), (-0.80, 0.52), (-1.05, 0.30)], 0.34, 0.07, 2, col=NAVY).move(0, -3.42, 2.92)]
    p += [box(0.16, 0.10, 0.66, 0.03, 1, col="ff8a2e", glow=(i * 0.23 % 1.0, TWINKLE)).move(-0.72 + 0.36 * i, -3.62, 2.92) for i in range(5)]
    for s_ in (-1, 1):
        arm = [G(s_ * (3.55 + math.cos(b) * 1.20), 4.3 + math.sin(b) * 1.20, 0.2) for b in np.linspace(-1.5, 1.5, 13)]
        p += [sweep(arm, 0.38, 16, col=lambda i, j: "ffc22e" if i in (5, 6) else "3a4384"), *[ring(0.42, 0.12, 18, 7, col=NAVY).turn("y", math.pi / 2).move(*G(s_ * 3.86, h, 0.2)) for h in (3.15, 5.45)]]
        p.append(lathe([(0.62, -0.20), (0.66, -0.05), (0.56, 0.16), (0.40, 0.24)], 18, col=NAVY).aim((s_ * 0.75, 0, 0.66)).move(*G(s_ * 2.92, 7.02, -0.9)))
    hoop_ = [G(math.cos(a) * 3.1, 7.1 + math.sin(a) * 3.4, -0.9) for a in np.linspace(0.02, math.pi - 0.02, 33)]
    p.append(sweep(hoop_, [0.46 if 10 <= i <= 22 else 0.36 for i in range(33)], 16, col=lambda i, j: NAVY if 10 <= i <= 21 else steel))
    done("kettle", p, reach=1.5, sharp=45)
    dome = [(1.90, -0.10), (2.02, -0.02), (2.00, 0.10), (1.84, 0.18)] + [(1.84 * math.cos(t), 0.16 + 0.68 * math.sin(t)) for t in np.linspace(0.18, 1.30, 7)] + [(0.34, 0.86), (0.22, 0.92), (0.24, 1.02)]
    p = [lathe(dome, 34, col=lambda i, j: NAVY if i < 3 or i > 9 else enamel, dye=lambda i, j: 0.0 if i < 3 or i > 9 else 1.0), lathe([(0.24, 0.95), (0.30, 1.0), (0.30, 1.35), (0.62, 1.42), (0.66, 1.58), (0.62, 1.80), (0.44, 1.88), (0, 1.88)], 24, col=lambda i, j: steel if i < 2 else NAVY)]
    p.append(bolts(1.25, 6, 0.66, 0.12))
    done("kettle_lid", p, reach=0.8)
    p = [ball(0.93, 24, 14, col=NAVY).warp(lambda v: np.column_stack([v[:, 0], np.maximum(v[:, 1], -0.52), v[:, 2]])), ring(0.78, 0.11, 28, 8, col=steel).turn("x", math.pi / 2).move(0, -0.54, 0)]
    p.append(lathe([(0.72, 0), (0.66, 0.14), (0.40, 0.26), (0, 0.32)], 24, col=lambda i, j: "ff9a2e" if i < 2 else "fff0b0", glow=(0.0, STEADY)).turn("x", math.pi / 2).move(0, -0.54, 0))
    done("kettle_eye", p, reach=0.5)
    done("kettle_brow", [slab([(-0.99, -0.14), (0.99, -0.14), (0.86, 0.20), (-0.86, 0.20)], 0.52, 0.08, 2, col=NAVY), box(1.5, 0.08, 0.10, 0.02, 1, col="ffc22e").move(0, -0.27, 0.02)], reach=0.4)
    iron, plate_ = "232a5c", "3a4384"
    p = [lathe([(3.60, 0), (3.90, 0.05), (4.00, 0.16), (3.96, 0.30), (3.78, 0.38), (3.64, 0.42), (3.60, 1.22), (3.76, 1.28), (3.86, 1.40), (3.82, 1.54), (3.66, 1.64), (3.40, 1.66), (3.36, 1.62), (0, 1.62)], 50, col=lambda i, j: NAVY if i < 5 else (iron if i < 7 else plate_))]
    for i in range(10):
        a = TAU * i / 10
        w = [slab([(0.66 * c, 0.42 * d) for c, d in ((-1, -1), (1, -1), (1, 0.3), (0.72, 0.85), (0.3, 1.05), (-0.3, 1.05), (-0.72, 0.85), (-1, 0.3))], 0.24, 0.08, 2, col=plate_).move(0, -3.60, 0.80),
             slab([(0.50 * c, 0.30 * d) for c, d in ((-1, -1), (1, -1), (1, 0.3), (0.72, 0.85), (0.3, 1.05), (-0.3, 1.05), (-0.72, 0.85), (-1, 0.3))], 0.28, 0.02, 1, col="3a1626").move(0, -3.61, 0.80)]
        for j, (x, h, c) in enumerate(((-0.27, 0.20, "ff7a1a"), (0.0, 0.29, "ffd23f"), (0.27, 0.20, "ff5a2a"))):
            w.append(lathe([(0.0, -0.10), (0.13, -0.05), (0.15, 0.05), (0.09, 0.19), (0, h + 0.05)], 8, col=c, glow=((i * 0.37 + j * 0.31) % 1.0, TWINKLE)).size(1, 0.45, 1).move(x, -3.75, 0.66))
        p += [q.turn("z", a) for q in w]
        p.append(lathe([(0.14, 0), (0.14, 0.10), (0, 0.11)], 6, col=GOLD).turn("y", math.pi / 2).turn("z", a + 0.31).move(3.93 * math.cos(a + 0.31), 3.93 * math.sin(a + 0.31), 0.19))
    done("stove", p, reach=0.6)

# Smash Plaza: padded targets, 1 m from the middle to the skin, with a bull's eye on four sides; and the steel hoop around them, which is not solid
if wants("target_a", "target_b", "target_c", "target_gold", "target_hoop"):
    for name, skin, eye in (("a", HOT, "ffffff"), ("b", "2f86ff", "ffffff"), ("c", "14c9a4", "ffffff"), ("gold", GOLD, "ff3b4e")):
        b = ball(1.0, 40, 20, col=lambda i, j, skin=skin: NAVY if i in (0, 1, 2, 17, 18, 19) else skin)
        b.warp(lambda v: v * (1 - 0.030 * (1 - np.clip(np.abs(np.sin(np.arctan2(v[:, 1], v[:, 0]) * 2 + math.pi / 4)) * 4.0, 0, 1)) ** 2)[:, None])
        p = [b, lathe([(0.30, 0.95), (0.32, 1.02), (0.20, 1.08), (0.14, 1.20), (0, 1.22)], 18, col=lambda i, j: GOLD)]
        for q in range(4):
            for r, up, c in ((0.60, 0.80, NAVY), (0.48, 0.90, eye), (0.31, 0.965, NAVY), (0.17, 1.005, eye)):
                p.append(lathe([(r, up - 0.16), (r, up + 0.01), (r * 0.55, up + 0.035), (0, up + 0.045)], 28, col=lambda i, j, c=c: c).turn("x", math.pi / 2).turn("z", TAU * q / 4))
        done("target_" + name, p, reach=0.5, sharp=50)
    p = [ring(1.32, 0.055, 48, 8, col="c9d3f5")] + [box(0.20, 0.16, 0.20, 0.05, 1, col=GOLD).move(1.32, 0, 0).turn("z", TAU * (i + 0.5) / 4) for i in range(4)]
    p += [capsule((0.98, 0, 0), (1.30, 0, 0), 0.045, 8, col=NAVY).turn("z", TAU * (i + 0.5) / 4) for i in range(4)]
    done("target_hoop", p, reach=0.3, sharp=50)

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
    # a turntable with a drum in the middle that is in everybody's way
    deck = [(0, -1.12), (1.35, -1.12), (1.50, -1.06), (1.54, -0.95), (1.70, -0.88), (2.40, -0.62), (2.90, -0.38), (3.06, -0.30), (3.14, -0.18), (3.10, -0.05), (2.96, 0.0), (2.50, 0.0), (1.55, 0.0), (0, 0.0)]
    p = [lathe(deck, 48, col=lambda i, j: NAVY if i < 5 or 7 <= i <= 9 else (WHITE if i < 11 else (BAND if (j // 4) % 2 else WHITE)), dye=lambda i, j: 0.0 if i < 5 or 7 <= i <= 9 else 1.0)]
    p.append(bolts(2.78, 12, 0.0, 0.09))
    drum = [(1.02, 0), (1.12, 0.05), (1.12, 0.22), (0.98, 0.28), (0.98, 0.52), (1.04, 0.55), (1.04, 0.78), (0.98, 0.81), (0.98, 1.05), (1.16, 1.10), (1.22, 1.18), (1.20, 1.30), (1.06, 1.34), (0, 1.30)]
    p += [lathe(drum, 32, col=lambda i, j: NAVY if i < 3 or i >= 8 else (GOLD if i == 5 else WHITE), dye=lambda i, j: 0.0 if i < 3 or i >= 8 or i == 5 else 1.0), bolts(0.95, 8, 1.31, 0.08)]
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
    # a buoy to jump on: a flat deck with a grip ring and a lamp ring, a float below
    prof = [(0, 0.0), (1.10, 0.0), (1.30, 0.0), (1.95, 0.0), (2.18, -0.04), (2.34, -0.20), (2.38, -0.52), (2.28, -0.82), (2.05, -0.95), (1.98, -1.10), (1.85, -1.60), (1.35, -2.25), (0.60, -2.60), (0.35, -2.66), (0.30, -3.05), (0, -3.10)][::-1]
    n = len(prof)
    p = [lathe(prof, 44, col=lambda i, j: NAVY if i < 3 or n - 8 <= i < n - 5 or i == n - 3 else WHITE, dye=lambda i, j: 0.0 if i < 3 or n - 8 <= i < n - 5 or i == n - 3 else 1.0)]
    p.append(ring(2.30, 0.07, 44, 6, col="fff0c0", glow=(0.0, STEADY)).move(0, 0, -0.24))
    for i in range(8):
        p.append(box(0.34, 0.20, 0.42, 0.06, 1, col=GOLD).move(0, -2.34, -0.55).turn("z", TAU * (i + 0.5) / 8))
    done("step_fish", p, reach=0.9, sharp=45)

# Shells: a scallop with a flat floor (radius 2.9) and its lid
if wants("shell_dish", "shell_lid"):
    pearl, rose, blush = "dfe8ff", "2f6be8", "7aa8ff"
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
