"""Big parts of the team, points and chase rounds, sized to fit the solid shapes in the scripts. All designs are original.

  blender -b --factory-startup --python tools/blender/world_games.py -- assets/worlds/games.glb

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
WOOD, WOOD2, SNOW = "d9955c", "b9743f", "ffffff"


def done(name, parts, **kw):
    global total
    if not only or name in only:
        total += finish(name, parts, **kw)


def wants(*names):
    return not only or bool(only & set(names))


def flat_star(r, thick, inner=0.5, **kw):
    """A star lying on the floor."""
    return slab(star(r, inner), thick, thick * 0.3, 1, **kw).turn("x", -math.pi / 2)


# ================================================================== Tile Tussle: a paint roller, axle along x, fleece 7.0 long, radius 1.2
if wants("drum"):
    n = 14
    prof = [(0, -3.5), (1.06, -3.5), (1.16, -3.44)]
    for k in range(n):
        a, b = -3.40 + 6.8 * k / n, -3.40 + 6.8 * (k + 1) / n
        prof += fat(1.13, a, 1.13, b, 0.075, 5)[0 if k == 0 else 1:]
    prof += [(1.16, 3.44), (1.06, 3.5), (0, 3.5)]
    fleece = lathe(prof, 36, col=lambda i, j: "ffffff" if (i // 2 + j // 3) % 2 else "e9e2f7", dye=1.0)
    p = [fleece.turn("y", math.pi / 2)]
    for s in (-1, 1):
        cap = [lathe([(0, 0), (0.98, 0), (1.02, 0.06), (0.98, 0.16), (0.80, 0.20), (0.74, 0.14), (0.34, 0.14), (0.30, 0.34), (0.22, 0.40), (0, 0.40)], 30, col=lambda i, j: GOLD if i < 4 else (CREAM if i < 6 else RED))]
        cap += [ball(0.10, 10, 6, col=GOLD).move(0.54 * math.cos(TAU * i / 6), 0.54 * math.sin(TAU * i / 6), 0.14) for i in range(6)]
        p.append(join(cap).turn("y", s * math.pi / 2).move(s * 3.48, 0, 0))
    done("drum", p, reach=0.4, sharp=40)

# ================================================================== Harbour Hold: a round ferry, deck radius 4.9 at height 0, and the containers
if wants("ferry"):
    def deck(i, j):
        if i < 3:
            return "e0445a" if i < 2 else "fff3dc"
        if i < 6:
            return "fff3dc" if i == 4 else "2f7fe0"
        if i == 7:
            return GOLD
        return [WOOD, "e5a76e", "cf8850"][(j // 2 + i) % 3] if i > 7 else "fff3dc"
    hull = lathe([(3.6, -1.7), (4.3, -1.45), (4.72, -1.0), (4.84, -0.62), (4.90, -0.55), (4.90, -0.16), (4.86, -0.04), (4.74, 0.0), (4.42, 0.0), (4.38, 0.0), (3.4, 0.0), (2.4, 0.0), (1.4, 0.0), (0, 0.0)], 48, col=deck)
    p = [hull]
    for i in range(12):                                                   # old tyres as fenders
        a = TAU * (i + 0.5) / 12
        p.append(ring(0.34, 0.14, 18, 8, col="3b3560" if i % 2 else "4c4676").turn("y", math.pi / 2).move(4.98, 0, -0.62).turn("z", a))
        p.append(capsule((4.93, 0, -0.30), (4.93, 0, -0.10), 0.05, 6, col=CREAM).turn("z", a))
    # arrows on the planks, both ways, and a ring of rivets
    for s in (-1, 1):
        p.append(slab([(-0.9, 0), (0, 0.8), (0.9, 0), (0.9, -0.5), (0, 0.3), (-0.9, -0.5)], 0.02, 0, 1, col=WHITE).turn("x", -math.pi / 2).turn("z", -s * math.pi / 2).move(s * 3.0, 0, 0.012))
    done("ferry", p, reach=0.8, sharp=35)

if wants("container"):
    # 7.8 long (x), 2.6 deep, 1.6 high round its middle
    X, Y, Z = 7.8, 2.6, 1.6
    p = [box(X - 0.16, Y - 0.16, Z - 0.10, 0.05, 1, col="ffffff", dye=1.0)]
    for s in (-1, 1):
        for i in range(17):                                               # corrugated sides
            p.append(box(0.20, 0.12, Z - 0.34, 0.05, 1, col="e6e1f2", dye=1.0).move(-3.6 + 0.45 * i, s * (Y / 2 - 0.07), 0))
        p += [box(X, 0.20, 0.16, 0.05, 1, col="ffffff", dye=0.8).move(0, s * (Y / 2 - 0.10), z) for z in (-Z / 2 + 0.08, Z / 2 - 0.09)]
        p += [box(0.18, Y, 0.16, 0.05, 1, col="ffffff", dye=0.8).move(s * (X / 2 - 0.09), 0, z) for z in (-Z / 2 + 0.08, Z / 2 - 0.09)]
        p += [box(0.22, 0.22, Z, 0.05, 1, col=CREAM).move(s * (X / 2 - 0.11), t * (Y / 2 - 0.11), 0) for t in (-1, 1)]
    for t in (-1, 1):                                                     # the doors with their bars
        p.append(box(0.10, Y / 2 - 0.22, Z - 0.36, 0.04, 1, col="f3eefc", dye=1.0).move(X / 2 - 0.05, t * 0.58, 0))
        p.append(box(0.10, Y / 2 - 0.22, Z - 0.36, 0.04, 1, col="f3eefc", dye=1.0).move(-X / 2 + 0.05, t * 0.58, 0))
        for s in (-1, 1):
            p.append(capsule((s * X / 2, t * 0.38, -0.56), (s * X / 2, t * 0.38, 0.56), 0.05, 6, col=GOLD))
            p.append(box(0.10, 0.30, 0.10, 0.03, 1, col=RED).move(s * (X / 2 + 0.02), t * 0.38, -0.12))
    p += [box(0.06, Y - 0.4, 0.03, 0.01, 1, col="d9d0f0", dye=1.0).move(-3.3 + 0.60 * i, 0, Z / 2 - 0.045) for i in range(12)]
    done("container", p, reach=0.3, sharp=30, dark=0.9)

if wants("crane_leg", "crane_beam", "crane_load"):
    # a portal of two legs (each stands on two feet 3.2 apart along y) and a beam of 23 m along x, 11 high
    p = []
    for s in (-1, 1):
        p += [lathe([(0.95, 0), (0.95, 0.22), (0.80, 0.34), (0.40, 0.44)], 20, col=lambda i, j: "4a4a78" if i < 1 else GOLD).move(0, s * 1.6, 0)]
        p += [sweep([(0, s * 1.6, 0.2), (0, s * 1.45, 3.0), (0, s * 0.95, 7.0), (0, s * 0.62, 10.6)], [0.42, 0.38, 0.34, 0.32], 10, col=lambda i, j: "ffc93a" if i != 1 else "fff3dc")]
    p += [sweep(line((0, a, z), (0, -b, y), 3), 0.14, 7, col="ff8c33") for a, z, b, y in ((1.42, 3.2, 1.12, 5.6), (-1.42, 3.2, -1.12, 5.6), (1.06, 6.1, 0.82, 8.4), (-1.06, 6.1, -0.82, 8.4))]
    done("crane_leg", p, reach=1.2, sharp=45)
    p = []
    for s in (-1, 1):
        p.append(box(24.4, 0.42, 0.62, 0.12, 2, col=GOLD).move(0, s * 0.62, 11.0))
        p += [box(1.0, 0.45, 0.64, 0.06, 1, col="4a4a78").move(x, s * 0.62, 11.0) for x in (-12.0, 12.0)]
    p += [box(0.24, 1.0, 0.24, 0.05, 1, col="ff8c33").move(-10.5 + 3.0 * i, 0, 11.0) for i in range(8)]
    # the cabin, where a gull drives, and a striped flag
    p += [box(2.2, 1.9, 1.7, 0.3, 3, col="ff5a64").move(9.2, 0, 12.1), box(1.7, 1.96, 0.8, 0.12, 2, col="bfeaff").move(9.2, 0, 12.25), box(2.5, 2.2, 0.22, 0.1, 2, col=CREAM).move(9.2, 0, 13.0)]
    p += [ball(0.42, 14, 8, col=WHITE).size(1, 1.2, 0.95).move(9.2, 0, 13.45), ball(0.30, 12, 8, col=WHITE).move(9.2, -0.42, 13.85), lathe([(0.12, 0), (0, 0.34)], 8, col=ORANGE).turn("x", math.pi / 2).move(9.2, -0.68, 13.82)]
    p += [ball(0.05, 6, 4, col=INK).move(9.2 + s * 0.14, -0.67, 13.93) for s in (-1, 1)]
    p += [box(1.5, 1.7, 0.5, 0.15, 2, col="4a4a78").move(0, 0, 10.75), lathe([(0.34, -0.12), (0.34, 0.12)], 14, col=ORANGE).turn("x", math.pi / 2).move(0, 0, 10.4)]
    done("crane_beam", p, reach=1.0, sharp=40)
    # the load hangs 6.6 below the turning point: a crate 2.6 x 2.6 x 1.7 on four ropes
    p = [box(2.6, 2.6, 1.7, 0.10, 2, col=WOOD).move(0, 0, -6.6)]
    for s in (-1, 1):
        p += [box(2.66, 0.16, 0.24, 0.05, 1, col=WOOD2).move(0, s * 1.28, -6.6 + z) for z in (-0.72, 0.0, 0.72)]
        p += [box(0.16, 2.66, 0.24, 0.05, 1, col=WOOD2).move(s * 1.28, 0, -6.6 + z) for z in (-0.72, 0.0, 0.72)]
        p += [box(0.26, 0.26, 1.74, 0.05, 1, col="e5a76e").move(s * 1.24, t * 1.24, -6.6) for t in (-1, 1)]
        p += [sweep(line((s * 1.05, t * 1.05, -5.76), (0, 0, -4.1), 3), 0.055, 6, col=CREAM) for t in (-1, 1)]
        p.append(slab(star(0.52), 0.10, 0.03, 1, col=RED).move(0, s * 1.36, -6.6))
        p.append(slab(star(0.52), 0.10, 0.03, 1, col=RED).turn("z", math.pi / 2).move(s * 1.36, 0, -6.6))
    p += [sweep(line((0, 0, -4.1), (0, 0, 0), 4), 0.075, 7, col=CREAM), ring(0.26, 0.10, 16, 7, col=GOLD).turn("x", math.pi / 2).move(0, 0, -4.0), ball(0.22, 10, 6, col=RED).move(0, 0, -3.55)]
    done("crane_load", p, reach=0.35, sharp=35, dark=0.8)

# ================================================================== Pump Party: the turning floor, from 2.9 to 11.0 m, its top at 0.3, and the slope around it
if wants("carousel"):
    def tone(i, j):
        if i in (0, 1):
            return "8a5cf6"
        if i == 2 or i == 8:
            return GOLD
        w = j // 6
        return ("ffd3e6", "fff3dc")[w % 2] if i not in (4, 6) else ("ffbcd9", "ffe6b8")[w % 2]
    disc = lathe([(2.92, -0.2), (2.92, 0.24), (3.0, 0.30), (3.3, 0.30), (5.0, 0.30), (6.6, 0.30), (8.2, 0.30), (9.8, 0.30), (10.7, 0.30), (10.95, 0.26), (11.0, -0.2)], 96, col=tone)
    disc.f = [f[::-1] for f in disc.f]
    p = [disc]
    for i in range(8):                                                    # which way it turns
        p.append(slab([(-0.55, 0), (0, 0.55), (0.55, 0), (0.55, -0.35), (0, 0.2), (-0.55, -0.35)], 0.02, 0, 1, col=WHITE).turn("x", -math.pi / 2).move(9.95, 0, 0.312).turn("z", TAU * (i + 0.5) / 8))
        p.append(flat_star(0.42, 0.02, col="ffb7d9").move(4.3, 0, 0.312).turn("z", TAU * (i + 0.5) / 8))
    done("carousel", p, reach=0.8, sharp=30)
if wants("carousel_rim"):
    rim = lathe([(12.4, 0.0), (12.36, 0.02), (11.35, 0.27), (11.2, 0.30), (11.04, 0.30), (11.04, -0.2)][::-1], 96, col=lambda i, j: (RED if (j // 4) % 2 else WHITE) if i in (2, 3) else GOLD)
    rim.f = [f[::-1] for f in rim.f]
    done("carousel_rim", [rim], reach=0.6, sharp=25)

# ================================================================== Starfall Garden: a comet with a long tail (flies along -y), a planet, a trampoline (radius 2.4)
if wants("comet", "comet_tail"):
    core = pillow_star(1.25, 1.25, inner=0.60, col="ffd23f")
    p = [core]
    for s in (-1, 1):
        p += [ball(0.13, 12, 8, col=INK).size(0.8, 0.5, 1.5).move(s * 0.27, -0.64, 0.12), ball(0.045, 6, 4, col=WHITE).move(s * 0.27 + 0.03, -0.70, 0.24), ball(0.13, 10, 6, col="ff8fb0").size(1.2, 0.4, 0.8).move(s * 0.52, -0.52, -0.12)]
    p.append(sweep(curve([(-0.20, -0.63, -0.12), (0, -0.66, -0.22), (0.20, -0.63, -0.12)], 8), 0.04, 6, col=INK))
    done("comet", p, reach=0.8, sharp=60)
    p = []                                                                # the tail is only light: one runs through it
    for k, (c, up, side, long) in enumerate((("ff5fa2", 0.55, 0.0, 5.2), ("ff9f3f", 0.12, 0.42, 4.4), ("ff9f3f", 0.12, -0.42, 4.4), ("8a6bff", -0.35, 0.2, 3.7), ("39c6f0", -0.35, -0.2, 3.7))):
        P = [(side + 0.22 * math.sin(t * 5.0 + k) * t, 0.3 + long * t, up + 0.20 * math.sin(t * 6.0 + k * 1.7) * t) for t in np.linspace(0, 1, 16)]
        p.append(sweep(P, [0.50 * (1 - t) ** 0.8 + 0.03 for t in np.linspace(0, 1, 16)], 9, col=lambda i, j, c=c: mixc(c, "ffffff", 0.28 * (i % 3 == 0))))
    done("comet_tail", p, reach=0.8, sharp=60)
if wants("planet"):
    q = lambda z: 0.5 * math.sin(z * 3.1) + 0.5 * math.sin(z * 5.3 + 1)
    b = ball(2.6, 48, 26, col=lambda i, j: "ffffff")
    tint(b, lambda v, n: ramp(np.clip(0.5 + 0.5 * np.sin(v[:, 2] * 3.0 + 0.35 * np.sin(np.arctan2(v[:, 1], v[:, 0]) * 3)), 0, 1), [(0, "7a4ff0"), (0.45, "a37bff"), (0.75, "ff8fd0"), (1, "ffd9f0")]))
    p = [b.move(0, 0, 1.9)]
    p.append(lathe([(3.35, 1.80), (3.95, 1.86), (4.0, 1.96), (3.95, 2.06), (3.35, 2.10), (3.35, 1.80)], 64, col=lambda i, j: GOLD if i in (1, 2) else ("ffe9a8" if (j // 2) % 2 else "ffc93a")))
    for i in range(6):
        a = TAU * i / 6
        p.append(capsule((2.45 * math.cos(a), 2.45 * math.sin(a), 1.95), (3.4 * math.cos(a), 3.4 * math.sin(a), 1.95), 0.12, 7, col="ffc93a"))
    p.append(lathe([(2.35, 0), (2.4, 0.16), (2.2, 0.36), (1.9, 0.42)], 40, col=lambda i, j: GOLD if i < 2 else "5b3fc0"))
    done("planet", p, reach=1.5, sharp=50)
if wants("tramp"):
    p = [lathe([(2.36, 0.0), (2.42, 0.06), (2.42, 0.30), (2.34, 0.40), (2.18, 0.44), (2.02, 0.40), (1.98, 0.33)], 48, col=lambda i, j: "ffffff" if (j // 6) % 2 or i < 2 else "fff3dc", dye=lambda i, j: 0.0 if (j // 6) % 2 or i < 2 else 1.0)]
    p.append(lathe([(2.0, 0.30), (1.86, 0.335), (1.50, 0.33), (1.46, 0.345), (1.30, 0.345), (0.75, 0.33), (0, 0.325)], 48, col=lambda i, j: WHITE if i in (2, 3) else ("d7ccff" if i > 3 else "b9a8ff"), dye=lambda i, j: 0.0 if i in (2, 3) else 0.75))
    p.append(flat_star(0.62, 0.02, inner=0.52, col=WHITE).move(0, 0, 0.345))
    for i in range(24):                                                   # springs
        a = TAU * i / 24
        p.append(capsule((1.90 * math.cos(a), 1.90 * math.sin(a), 0.345), (2.06 * math.cos(a), 2.06 * math.sin(a), 0.385), 0.045, 5, col="e7e9f5"))
    done("tramp", p, reach=0.5, sharp=35)

# ================================================================== Piñata Plaza: the round rail (radius 11.6), its trolley, and the sweet machine
if wants("rail"):
    # one sixth of it, from one hook to the next
    P = [(11.6 * math.cos(a), 11.6 * math.sin(a), 0) for a in np.linspace(-TAU / 12, TAU / 12, 25)]
    p = [sweep(P, 0.20, 10, col=lambda i, j: ("fffaf0", HOT)[((i + j // 2) // 3) % 2])]
    p.append(ring(0.27, 0.13, 14, 8, col=GOLD).turn("x", math.pi / 2).move(11.6, 0, 0).turn("z", TAU / 12))
    done("rail", p, reach=0.6, sharp=60, spill=3.0)
if wants("trolley"):
    p = [box(0.62, 0.34, 0.30, 0.12, 2, col=GOLD).move(0, 0, 0.36), *[lathe([(0, -0.10), (0.17, -0.09), (0.21, -0.03), (0.21, 0.03), (0.17, 0.09), (0, 0.10)], 14, col=RED).turn("x", math.pi / 2).move(s * 0.20, 0, 0.30) for s in (-1, 1)]]
    p += [box(0.16, 0.08, 0.66, 0.03, 1, col=GOLD).move(0, t * 0.29, 0.04) for t in (-1, 1)] + [box(0.24, 0.66, 0.12, 0.04, 1, col=GOLD).move(0, 0, -0.30), ball(0.12, 10, 6, col=RED).move(0, 0, -0.40)]
    done("trolley", p, reach=0.3, sharp=40)
if wants("sweet_machine"):
    cols = ("ff4f8f", "ffc93a", "4bb4ff", "56d99a", "a97bff", "ff8c42")
    p = [lathe([(3.0, 0), (3.06, 0.10), (3.0, 0.24), (2.72, 0.42), (2.62, 0.62), (2.55, 1.60), (2.70, 1.72), (2.78, 1.88), (2.66, 2.02), (2.30, 2.10), (0, 2.14)], 40, col=lambda i, j: GOLD if i in (0, 1, 6, 7) else (("ff4757", "fff3dc")[(j // 5) % 2] if 3 <= i <= 5 else "e03350"))]
    # the glass full of sweets: a heap of balls, and a shine on it
    R, C = 2.35, 3.70
    g = np.random.default_rng(3)
    n = 170
    for i in range(n):
        c = 1 - 2 * (i + 0.5) / n
        a = i * 2.399963
        s = math.sqrt(1 - c * c)
        if C + c * R < 1.7 or c > 0.86:
            continue
        p.append(ball(0.31, 8, 5, col=cols[int(g.integers(6))]).move((R - 0.22) * s * math.cos(a), (R - 0.22) * s * math.sin(a), C + (R - 0.22) * c))
    p.append(ball(R - 0.2, 24, 14, col="ff9cc4").move(0, 0, C))
    for s in (0.55, 0.86):
        P = [((R + 0.12) * math.cos(t) * math.sin(-2.2 + s * 0.2), -(R + 0.12) * math.cos(t) * math.cos(-2.2 + s * 0.2) * -1, C + (R + 0.12) * math.sin(t)) for t in np.linspace(0.1, s + 0.2, 9)]
        p.append(sweep(P, [0.03, 0.08, 0.10, 0.10, 0.10, 0.10, 0.10, 0.08, 0.03], 7, col=WHITE))
    p.append(lathe([(1.45, 5.55), (1.62, 5.62), (1.62, 5.82), (1.30, 6.05), (0.55, 6.30), (0.30, 6.42), (0.30, 6.52), (0.42, 6.66), (0.38, 6.90), (0, 7.02)], 32, col=lambda i, j: GOLD if i in (0, 1) or i > 5 else ("ff4757" if (j // 4) % 2 else "fff3dc")))
    for i in range(4):                                                    # a chute on every side
        a = TAU * i / 4
        chute = [lathe([(0.62, 0), (0.74, 0.12), (0.74, 0.40), (0.60, 0.46), (0.52, 0.20), (0, 0.10)], 20, col=lambda i, j: GOLD if i < 3 else "7a2036").turn("y", math.pi / 2).move(2.48, 0, 1.05)]
        p.append(join(chute).turn("z", a))
        p.append(slab(star(0.34), 0.10, 0.03, 1, col=GOLD).move(0, -2.63, 1.12).turn("z", a + math.pi / 4))
    done("sweet_machine", p, reach=1.2, sharp=50)

# ================================================================== Runaway Ducks: the wind-up mother goose (solid: radius 1.15, 2.9 high), and a picnic table
if wants("goose"):
    def goose(x, y, z):
        s = orb(x, y, z, (0, 0.10, 1.08), (1.08, 1.32, 0.90))
        s = smin(s, stick(x, y, z, (0, 1.05, 1.45), (0, 1.62, 2.02), 0.42, 0.12), 0.28)
        s = smin(s, stick(x, y, z, (0, -0.72, 1.45), (0, -0.86, 2.75), 0.46, 0.34), 0.34)
        return smin(s, orb(x, y, z, (0, -0.92, 2.98), (0.52, 0.55, 0.50)), 0.12)
    b = thin(clay(goose, (-1.4, -1.8, 0.0), (1.4, 2.0, 3.7), 0.09), 1500)
    tint(b, lambda v, n: ramp(np.clip((v[:, 2] - 0.2) / 1.6, 0, 1), [(0, "ddd2f5"), (0.5, "ffffff"), (1, "ffffff")]))
    p = [b]
    # the beak, wide open: she is cross
    p += [ball(0.30, 16, 8, col="ff8c1a").size(1.05, 1.75, 0.42).turn("x", 0.20).move(0, -1.62, 2.98), ball(0.25, 14, 7, col="f06f0a").size(1.0, 1.6, 0.36).turn("x", -0.30).move(0, -1.50, 2.72), ball(0.17, 10, 6, col="c22a4a").size(1.0, 1.7, 0.6).move(0, -1.46, 2.84)]
    for s in (-1, 1):
        p += [ball(0.16, 14, 9, col=WHITE).size(0.8, 0.6, 1.1).move(s * 0.25, -1.36, 3.14), ball(0.10, 12, 8, col=INK).size(0.8, 0.7, 1.2).move(s * 0.24, -1.44, 3.12), ball(0.03, 5, 3, col=WHITE).move(s * 0.24 + 0.03, -1.51, 3.18)]
        p.append(capsule((s * 0.10, -1.45, 3.24), (s * 0.40, -1.32, 3.42), 0.055, 7, col="5b3fa8"))
        p.append(ball(0.12, 10, 6, col="ff9ab8").size(1.1, 0.5, 0.8).move(s * 0.42, -1.24, 2.92))
        # wings held out a little, in three rows of feathers
        for k, (y, l) in enumerate(((-0.10, 0.92), (0.28, 0.80), (0.62, 0.62))):
            p.append(ball(1.0, 14, 8, col=("ffffff", "efe6ff", "dccdf8")[k]).size(0.17, l * 0.62, 0.36 - 0.05 * k).turn("x", 0.42).turn("z", s * 0.12).move(s * (1.02 + 0.03 * k), y + 0.12, 1.30 + 0.10 * k))
        p.append(ball(0.36, 16, 8, col="ff8c1a").size(1.0, 1.45, 0.36).move(s * 0.46, -0.30, 0.13))
        p.append(capsule((s * 0.46, -0.05, 0.12), (s * 0.44, 0.0, 0.5), 0.12, 8, col="ff8c1a"))
    # a bonnet with a flower, tied with a bow
    p.append(lathe([(0.66, 0), (0.74, 0.05), (0.70, 0.12), (0.54, 0.14), (0.52, 0.20), (0.50, 0.24), (0.42, 0.42), (0.22, 0.54), (0, 0.57)], 28, col=lambda i, j: HOT if i in (4,) else ("ffe27a" if i < 3 else ("ffd45a" if (j // 2) % 2 else "ffe27a"))).turn("x", -0.22).move(0, -0.80, 3.28))
    fl = [ball(0.13, 8, 5, col=WHITE).size(1, 1, 0.5).move(0.15 * math.cos(TAU * t / 5), 0.15 * math.sin(TAU * t / 5), 0) for t in range(5)] + [ball(0.10, 8, 5, col=RED)]
    p.append(join(fl).turn("x", math.pi / 2 - 0.2).move(0.34, -1.30, 3.60))
    for s in (-1, 1):
        p.append(ball(0.20, 12, 7, col=HOT).size(1.3, 0.5, 0.8).turn("y", s * 0.4).move(s * 0.25, -1.24, 2.38))
    p.append(ball(0.11, 10, 6, col="ffd1e6").move(0, -1.30, 2.38))
    done("goose", p, reach=0.9, sharp=65, dark=0.6)
if wants("picnic"):
    # top 6.4 x 2.8, 1.05 to 1.25 high; a chequered cloth, trestles below, room for ducks
    p = [box(6.4, 2.8, 0.20, 0.07, 2, col=WOOD).move(0, 0, 1.15)]
    n, m = 14, 6
    v, f, c = [], [], []
    for i in range(n + 1):
        for j in range(m + 1):
            x, y = -2.45 + 4.9 * i / n, -1.42 + 2.84 * j / m
            v.append((x, y, 1.262))
    for i in range(n):
        for j in range(m):
            a = i * (m + 1) + j
            f.append((a, a + m + 1, a + m + 2, a + 1))
            c.append("ff5a6e" if (i + j) % 2 else "fff6ee")
    p.append(Part(v, f, c))
    for s in (-1, 1):                                                     # the cloth hangs over the long edges
        v = [(-2.45 + 4.9 * i / n, s * (1.425 + 0.02 * k + 0.03 * k * math.sin(i * 1.7)), 1.262 - 0.20 * k + 0.02 * k * math.cos(i * 2.1)) for i in range(n + 1) for k in range(3)]
        f, c = [], []
        for i in range(n):
            for k in range(2):
                a = i * 3 + k
                q = (a, a + 1, a + 4, a + 3)
                f.append(q)
                c.append("ff5a6e" if (i + k + (m if s > 0 else 1)) % 2 else "fff6ee")
        p += [Part(v, f, c), Part(np.array(v) - (0, s * 0.012, 0), [q[::-1] for q in f], c)]
        for t in (-1, 1):                                                 # crossed legs
            p.append(capsule((s * 2.75, t * 0.95, 0.08), (s * 2.75, -t * 0.62, 1.06), 0.10, 8, col=WOOD2))
        p.append(capsule((s * 2.75, -0.62, 1.0), (s * 2.75, 0.62, 1.0), 0.10, 8, col=WOOD2))
    # what is left of the picnic, flat enough to run over
    for x, y, c in ((-1.6, -0.6, "4bb4ff"), (0.4, 0.7, "56d99a"), (1.7, -0.5, "ffc93a")):
        p.append(lathe([(0.40, 1.262), (0.44, 1.30), (0.36, 1.305), (0.30, 1.285), (0, 1.285)], 22, col=lambda i, j, c=c: c if i < 2 else WHITE).move(x, y, 0))
    p += [ball(0.13, 10, 6, col="d98a4a").size(1.3, 1, 0.5).move(-1.62, -0.58, 1.31), ball(0.12, 10, 6, col=RED).size(1, 1, 0.5).move(0.35, 0.72, 1.31), ball(0.12, 10, 6, col="ffe27a").size(1.5, 0.8, 0.5).move(1.7, -0.5, 1.31)]
    done("picnic", p, reach=0.7, sharp=35)

# ================================================================== Marmot Meadow: a sledge for a marmot (rides along -y), and the snow bank with five tunnels where they start
if wants("sled"):
    p = [box(1.15, 0.26, 0.09, 0.04, 1, col=WOOD if k % 2 else "e8ab72").move(0, -0.62 + 0.31 * k, 0.40) for k in range(5)]
    for s in (-1, 1):
        p.append(sweep(curve([(s * 0.44, 0.92, 0.08), (s * 0.44, 0.2, 0.07), (s * 0.44, -0.72, 0.07), (s * 0.44, -1.10, 0.18), (s * 0.44, -1.26, 0.46), (s * 0.44, -1.08, 0.66)], 18), 0.075, 7, col="ffffff", dye=1.0))
        p += [capsule((s * 0.44, y, 0.08), (s * 0.44, y, 0.38), 0.055, 6, col=GOLD) for y in (-0.55, 0.1, 0.62)]
    p += [capsule((-0.44, -1.08, 0.66), (0.44, -1.08, 0.66), 0.07, 7, col=GOLD), sweep(curve([(-0.40, -1.10, 0.66), (0, -0.62, 0.98), (0.40, -1.10, 0.66)], 10), 0.03, 5, col=RED)]
    done("sled", p, reach=0.35, sharp=45)
if wants("tunnels"):
    W, SPOTS = 17.6, (-13.2, -6.6, 0.0, 6.6, 13.2)

    def bank(x, y, z):
        top = 3.0 + 0.35 * np.sin(x * 0.9) + 0.25 * np.sin(x * 2.1 + 1)
        s = smax(brick(x, y, z, (0, 0.6, 1.2), (W, 1.5, 2.4), 0.8), z - top - 0.35 * np.cos(y * 1.2), 0.5)
        for c in SPOTS:
            s = smin(s, stick(x, y, z, (c, -0.6, 0.9), (c, 1.6, 0.9), 2.15), 0.5)
        for c in SPOTS:
            hole = np.where(z > 0.75, np.hypot(x - c, z - 0.75) - 1.45, np.abs(x - c) - 1.45)
            s = smax(s, -np.maximum(hole, y - 1.7), 0.15)
        return s + 0.05 * waves(x, y, z, 1.3, 4, 6)
    b = thin(clay(bank, (-W - 1, -2.4, -0.3), (W + 1, 3.0, 4.2), 0.17), 5200)

    def look(v, n):
        x, y, z = v.T
        deep = np.zeros(len(v))
        for c in SPOTS:
            inside = (np.hypot(x - c, np.maximum(z - 0.75, 0)) < 1.62) & (y > -2.3)
            deep = np.maximum(deep, inside * np.clip((y + 1.9) / 2.6, 0, 1))
        base = ramp(np.clip(0.35 + 0.4 * n[:, 2] + 0.12 * z, 0, 1), [(0, "a9c6fa"), (0.5, "e6f0ff"), (1, "ffffff")])
        return base * (1 - deep[:, None]) + np.array(rgb("3f4f9a")) * deep[:, None]
    tint(b, look)
    p = [b]
    for k, c in enumerate(SPOTS):                                         # wooden arches with a number of dots
        P = [(c + 1.62 * math.cos(t), -2.12, 0.75 + 1.62 * math.sin(t)) for t in np.linspace(0, math.pi, 13)]
        P = [(c + 1.62, -2.12, -0.3)] + P + [(c - 1.62, -2.12, -0.3)]
        p.append(sweep(P, 0.21, 8, col=lambda i, j: (RED, CREAM)[(i // 2) % 2]))
        p.append(ball(0.34, 14, 8, col=GOLD).size(1, 0.45, 1).move(c, -2.26, 2.42))
    done("tunnels", p, reach=1.6, sharp=60)

print("TOTAL", total)
export(os.path.abspath(argv[0]))
