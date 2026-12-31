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
SHOW["on"] = True
SHOW["keep"] = {"thief", "crabling", "firefly", "sugar", "soap_machine", "storey"}
fresh()


def done(name, parts, **kw):
    global total
    if not only or name in only:
        total += finish(name, parts, **kw)


def wants(*names):
    return not only or bool(only & set(names))


# ================================================================== Picture Panic: a drone that carries a searchlight, about 2.4 m wide
if wants("firefly"):
    p = [lathe([(0, 0.02), (0.42, 0.06), (0.60, 0.20), (0.62, 0.36), (0.46, 0.52), (0.22, 0.60), (0, 0.62)], 28, col=lambda i, j: NAVY if i in (0, 1) else WHITE, dye=lambda i, j: 0.0 if i in (0, 1) else 1.0), ring(0.61, 0.05, 28, 6, col=NAVY).move(0, 0, 0.30)]
    for i in range(4):
        a = TAU * (i + 0.5) / 4
        c, s = math.cos(a), math.sin(a)
        p += [capsule((0.45 * c, 0.45 * s, 0.32), (1.05 * c, 1.05 * s, 0.42), 0.075, 8, col=STEEL), lathe([(0.10, 0.30), (0.13, 0.34), (0.13, 0.52), (0.07, 0.58), (0, 0.58)], 12, col=NAVY).move(1.05 * c, 1.05 * s, 0)]
        p += [ring(0.50, 0.045, 26, 6, col=WHITE, dye=1.0).move(1.05 * c, 1.05 * s, 0.50), box(0.92, 0.09, 0.02, 0.005, 1, col="c9d2f5").turn("z", i * 0.9).move(1.05 * c, 1.05 * s, 0.55)]
    p += [ball(0.07, 8, 5, col="35ffb0", glow=(0.0, STEADY)).move(s * 0.20, -0.60, 0.34) for s in (-1, 1)]
    # the searchlight below, on a fork
    p += [capsule((s * 0.42, 0, 0.10), (s * 0.40, 0, -0.55), 0.05, 7, col=STEEL) for s in (-1, 1)]
    p += [lathe([(0, -0.30), (0.20, -0.30), (0.30, -0.42), (0.36, -0.95), (0.40, -1.0), (0.40, -1.10), (0.34, -1.12)], 24, col=NAVY), lathe([(0.34, -1.08), (0.20, -1.18), (0, -1.22)], 24, col="fff2c0", glow=(0.0, STEADY))]
    done("firefly", p, reach=0.4, sharp=45)

# ================================================================== Shell Shuffle: a crab of steel that steals a pearl, 2.1 m high, room for it on his back
def leg_robot(s, y, k, reach, high):
    """One bent leg on the side s."""
    hip, knee, foot = (s * 0.45 * k, y, high * 0.8), (s * reach * 0.82, y * 1.15, high * 1.25), (s * reach, y * 1.35, 0.05)
    return [capsule(hip, knee, 0.085 * k, 8, col=STEEL), capsule(knee, foot, 0.075 * k, 8, r1=0.045 * k, col=NAVY), ball(0.115 * k, 10, 7, col=GOLD).move(*knee)]


def grab(s, at, k, col, dye):
    """A gripper with two jaws that points to the front."""
    x, y, z = at
    out = [ball(0.17 * k, 14, 9, col=NAVY).move(x, y, z)]
    for d in (-1, 1):
        jaw = [(0.02, 0.0), (0.20, -0.05), (0.27, -0.24), (0.20, -0.50), (0.06, -0.62), (0.12, -0.36), (0.02, -0.16)]
        q = slab([(d * a * k, b * k) for a, b in (jaw if d > 0 else jaw[::-1])], 0.17 * k, 0.04 * k, 2, col=col, dye=dye).turn("x", -math.pi / 2)
        out.append(q.move(x, y, z))
    return out


if wants("thief"):
    prof = [(0, 0.30), (0.62, 0.32), (0.84, 0.50), (0.90, 0.72), (0.84, 0.90), (0.80, 0.94), (0.86, 1.10), (0.80, 1.40), (0.60, 1.64), (0.50, 1.70), (0.44, 1.66), (0, 1.60)]
    p = [lathe(prof, 32, col=lambda i, j: NAVY if i < 2 or i in (4, 9, 10) else ("ff5a36" if i < 4 else "7a5cff")).move(0, 0.25, 0), bolts(0.86, 10, 0.70, 0.06, up=False).move(0, 0.25, 0)]
    p += [box(1.02, 0.34, 0.34, 0.12, 2, col=NAVY).move(0, -0.58, 0.78)]
    for s in (-1, 1):
        p += [q.move(s * 0.25, -0.70, 0.80) for q in lamp(0.13, 0.12, "ff9a2e")]
        for i in range(3):
            p += leg_robot(s, -0.20 + i * 0.42, 1.1, 1.16, 0.50)
        k = 1.05 if s < 0 else 0.85
        p.append(capsule((s * 0.55, -0.42, 0.62), (s * 0.82, -0.92, 0.66), 0.11, 9, col=STEEL))
        p += grab(s, (s * 0.84, -0.98, 0.66), k, "ff5a36", 0.0)
    done("thief", p, reach=0.6, sharp=45)

# ================================================================== King Crab: one of his little ones, 0.95 m high, 2 m from claw to claw
if wants("crabling"):
    p = [ball(1.0, 32, 16, col=WHITE, dye=1.0).size(0.74, 0.56, 0.42).move(0, 0, 0.48), ring(1.0, 0.09, 32, 7, col=NAVY).size(0.72, 0.55, 0.9).move(0, 0, 0.42), box(0.30, 0.86, 0.10, 0.04, 1, col=BAND, dye=1.0).move(0, 0.06, 0.88)]
    p.append(box(0.66, 0.12, 0.13, 0.04, 1, col=NAVY).move(0, -0.50, 0.30))
    for s in (-1, 1):
        p.append(capsule((s * 0.20, -0.22, 0.78), (s * 0.24, -0.28, 1.02), 0.05, 7, col=STEEL))
        p += [q.move(s * 0.24, -0.30, 1.08) for q in lamp(0.15, 0.16, "fff2c0")]
        for i in range(3):
            p += leg_robot(s, -0.20 + i * 0.24, 0.8, 1.0, 0.34)
        p.append(capsule((s * 0.55, -0.28, 0.46), (s * 0.78, -0.42, 0.66), 0.075, 8, col=STEEL))
        p += [q.move(-s * 0.80, 0.46, -0.70).turn("x", -0.95).move(s * 0.80, -0.46, 0.70) for q in grab(s, (s * 0.80, -0.46, 0.70), 0.62, WHITE, 1.0)]
    done("crabling", p, reach=0.4, sharp=45)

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
    p = [lathe([(1.55, 0), (1.86, 0.04), (1.92, 0.16), (1.80, 0.30), (1.70, 0.42), (1.78, 1.10), (1.94, 1.18), (2.02, 1.32), (1.94, 1.46), (1.74, 1.48), (1.66, 1.36), (0, 1.30)], 36, col=lambda i, j: NAVY if i < 4 or 5 < i < 10 else "19b5b0")]
    g = np.random.default_rng(8)
    for i in range(46):                                       # suds
        a, r = i * 2.399963, 1.62 * math.sqrt((i + 0.5) / 46)
        q = 0.20 + 0.20 * g.random()
        p.append(ball(q, 9, 6, col=("ffffff", "eaf6ff", "f6ecff")[i % 3]).move(r * math.cos(a), r * math.sin(a), 1.42 + 0.34 * (1 - (r / 1.7) ** 2) + 0.12 * g.random()))
    for i in range(7):                                        # some run over the rim
        a = TAU * i / 7 + 0.3
        p += [ball(0.24 - 0.05 * k, 9, 6, col="ffffff").move((1.92 + 0.05 * k) * math.cos(a + 0.05 * k), (1.92 + 0.05 * k) * math.sin(a + 0.05 * k), 1.40 - 0.27 * k) for k in range(2 + i % 2)]
    p.append(lathe([(0.26, 1.3), (0.24, 2.2), (0.34, 2.3), (0.34, 2.45), (0.20, 2.55), (0, 2.55)], 16, col=lambda i, j: STEEL if i < 1 else NAVY))
    p.append(ring(0.96, 0.15, 34, 10, col=HOT).turn("x", math.pi / 2).move(0, 0, 3.50))
    for s_ in (-1, 1):
        p += [capsule((s_ * 0.55, 0, 2.38), (s_ * 0.90, 0.0, 2.62), 0.10, 8, col=STEEL)]
    done("soap_machine", p, reach=0.8, sharp=60)

# ================================================================== a flat wagon for houses and tubs: 4.7 by 4.1, its top at 0.55
if wants("wagon"):
    p = [box(4.7, 4.1, 0.26, 0.09, 2, col=STEEL).move(0, 0, 0.42)]
    for i in range(7):
        p.append(box(0.60, 3.98, 0.05, 0.02, 1, col=("3a4384", "46509a")[i % 2]).move(-1.95 + 0.65 * i, 0, 0.545))
    p += puffs([(x, y, 0.42) for x, y in [(-2.28 + 0.57 * i, -2.05) for i in range(9)] + [(2.30, -1.55 + 0.62 * i) for i in range(6)] + [(2.28 - 0.57 * i, 2.05) for i in range(9)] + [(-2.30, 1.55 - 0.62 * i) for i in range(6)]], 0.15, cols=(WHITE,), dyes=(1.0,), sides=8, steps=3, squash=0.95)
    for sx in (-1, 1):
        for sy in (-1, 1):
            w = lathe([(0, -0.13), (0.24, -0.15), (0.36, -0.13), (0.42, -0.06), (0.42, 0.06), (0.36, 0.13), (0.30, 0.10), (0.16, 0.12), (0.12, 0.19), (0, 0.20)], 22, col=lambda i, j: NAVY if 1 < i < 5 else (GOLD if i > 6 else "8fa0e8"))
            p.append(w.turn("x", -sy * math.pi / 2).move(sx * 1.55, sy * 2.10, 0.42) if sy < 0 else w.turn("x", -math.pi / 2).move(sx * 1.55, 2.10, 0.42))
    done("wagon", p, reach=0.7, sharp=45)

# ================================================================== Hothead: a block of ice, 3.4 wide, 1.5 high
if wants("sugar"):
    b = box(3.40, 3.40, 1.50, 0.16, 2, col=WHITE).move(0, 0, 0.75)
    tint(b, lambda v, n: ramp(np.clip(v[:, 2] / 1.5, 0, 1), [(0, "4aa8f0"), (0.5, "8fd4ff"), (1, "d6f3ff")]))
    p = [b]
    for q in range(4):                                         # cut faces that catch the light, a dark frame at the edges
        for x, w, z, h in ((-0.95, 0.9, 0.78, 0.72), (0.15, 0.55, 0.62, 0.40), (0.98, 0.7, 0.90, 0.5)):
            p.append(slab([(x - w / 2 + 0.12, z - h / 2), (x + w / 2, z - h / 2), (x + w / 2 - 0.12, z + h / 2), (x - w / 2, z + h / 2)], 0.03, 0.01, 1, col="c4ecff").move(0, -1.705, 0).turn("z", q * math.pi / 2))
    p += [slab([(-0.9, -0.5), (0.2, -0.9), (0.7, -0.2), (-0.2, 0.3)], 0.02, 0.0, 1, col="ffffff").turn("x", -math.pi / 2).move(-0.4, 0.5, 1.505), slab([(0.1, -0.2), (0.8, -0.3), (0.7, 0.2)], 0.02, 0.0, 1, col="ffffff").turn("x", -math.pi / 2).move(0.3, -0.7, 1.505)]
    done("sugar", p, reach=0.7, sharp=40)

# ================================================================== Balloon Bash: a block tower, 11 by 11, its roof at 3.0, a turret on every corner
if wants("fort"):
    H, W = 3.0, 5.5
    p = [box(2 * W - 0.12, 2 * W - 0.12, H + 0.3, 0.12, 2, col="2f6be8").move(0, 0, H / 2 - 0.15), box(2 * W + 0.10, 2 * W + 0.10, 0.42, 0.08, 1, col=NAVY).move(0, 0, 0.15)]
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.append(lathe([(1.22, -0.1), (1.22, 0.36), (1.08, 0.44), (1.08, 3.30), (1.24, 3.42), (1.24, 4.05), (1.12, 4.12), (1.02, 4.05), (1.00, 3.90), (0, 3.88)], 28, col=lambda i, j: NAVY if i < 2 or i > 5 else ("ffb52e" if i in (3, 4) else "2f6be8")).move(sx * W, sy * W, 0))
            p.append(bolts(1.17, 8, 4.10, 0.08).move(sx * W, sy * W, 0))
            p += [capsule((sx * W, sy * W, 3.9), (sx * W, sy * W, 5.55), 0.07, 8, col=STEEL), *[q.turn("z", math.atan2(sx, -sy)).move(sx * W, sy * W, 5.6) for q in lamp(0.34, 0.42, "fff2c0")]]
    for q in range(4):                                        # on every side: low battlements with a wide gap, panels, a stripe of light
        side = []
        for s_ in (-1, 1):
            side += [box(0.92, 0.62, 0.72, 0.10, 2, col="ffb52e").move(s_ * (2.72 + 1.30 * k), -W + 0.36, H + 0.28) for k in range(2)]
            side += [box(1.9, 0.10, 1.5, 0.05, 1, col="2458c8").move(s_ * (1.15 + 2.1 * k), -W + 0.03, 1.35) for k in range(2)]
        side.append(slab([(-4.2, -0.07), (4.2, -0.07), (4.2, 0.07), (-4.2, 0.07)], 0.06, 0.0, 1, col="7fe0ff", glow=(q / 4, STEADY)).move(0, -W + 0.02, 2.45))
        p.append(join(side).turn("z", q * math.pi / 2))
    done("fort", p, reach=1.6, sharp=40, dark=0.55)

# ================================================================== Brolly Drop: round towers up into the sky. A storey is 6 high and 3.3 in radius, the crown 2.4 high and 5.1 in radius
if wants("storey"):
    p = [lathe([(3.24, 0.0), (3.24, 6.0)], 32, col=lambda i, j: "2b3470"), ring(3.26, 0.26, 32, 8, col=WHITE, dye=1.0).move(0, 0, 0.0), ring(3.24, 0.12, 32, 6, col=NAVY).move(0, 0, 3.0)]
    g = np.random.default_rng(2)
    for i in range(16):
        a = TAU * i / 16
        p.append(box(0.16, 0.24, 5.6, 0.04, 1, col=RIM).move(0, -3.24, 3.0).turn("z", a))
        for z in (1.5, 4.5):
            on = g.random() < 0.45
            w = slab([(-0.42, -1.0), (0.42, -1.0), (0.42, 1.0), (-0.42, 1.0)], 0.06, 0.0, 1, col="ffd98a" if on else "4a62b8", glow=(0.0, STEADY) if on else None)
            p.append(w.move(0, -3.25, z).turn("z", a + TAU / 32))
    done("storey", p, reach=0.9, sharp=45)

if wants("crown"):
    p = [lathe([(3.30, 0.0), (3.50, 0.4), (4.30, 1.3), (5.00, 1.7), (5.08, 2.05), (5.08, 2.4), (4.9, 2.42)], 40, col=lambda i, j: "2b3470" if i < 3 else (WHITE if i < 5 else NAVY), dye=lambda i, j: 1.0 if 3 <= i < 5 else 0.0), ring(3.34, 0.20, 32, 8, col=NAVY).move(0, 0, 0.1)]
    for i in range(16):
        p.append(box(0.18, 1.9, 0.24, 0.05, 1, col=RIM).turn("x", -0.72).move(0, -4.05, 1.0).turn("z", TAU * i / 16))
        p.append(slab([(-0.62, -0.09), (0.62, -0.09), (0.62, 0.09), (-0.62, 0.09)], 0.05, 0.0, 1, col="fff0c0", glow=(i / 16, CHASE)).move(0, -5.04, 1.92).turn("z", TAU * i / 16))
    done("crown", p, reach=0.9, sharp=45)

print("TOTAL", total)
export(os.path.abspath(argv[0]))
