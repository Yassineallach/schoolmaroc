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
SHOW["on"] = True
SHOW["keep"] = {"tunnels", "picnic"}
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
        p.append(flat_star(0.42, 0.02, col="8fa0e8").move(4.3, 0, 0.312).turn("z", TAU * (i + 0.5) / 8))
    done("carousel", p, reach=0.8, sharp=30)
if wants("carousel_rim"):
    rim = lathe([(12.4, 0.0), (12.36, 0.02), (11.35, 0.27), (11.2, 0.30), (11.04, 0.30), (11.04, -0.2)][::-1], 96, col=lambda i, j: (RED if (j // 4) % 2 else WHITE) if i in (2, 3) else GOLD)
    rim.f = [f[::-1] for f in rim.f]
    done("carousel_rim", [rim], reach=0.6, sharp=25)

# ================================================================== Starfall Garden: a meteor with a tail of fire (flies along -y), a planet, a trampoline (radius 2.4)
if wants("comet", "comet_tail"):
    def rock(x, y, z):
        return orb(x, y, z, (0, 0, 0), (1.00, 0.72, 0.90)) + 0.10 * waves(x, y, z, 0.62, 9)
    b = thin(clay(rock, (-1.3, -1.0, -1.2), (1.3, 1.0, 1.2), 0.07), 700)
    tint(b, lambda v, n: np.where((np.abs(np.sin(v[:, 0] * 3.9 + 1.3 * np.sin(v[:, 2] * 3.1)) * np.cos(v[:, 2] * 3.3 + 0.8 * v[:, 0])) < 0.20)[:, None], np.array(rgb("ffb52e")), ramp(np.clip(n[:, 2] * 0.5 + 0.5, 0, 1), [(0, "4a2230"), (1, "8a3b34")])))
    done("comet", [b], reach=0.8, sharp=30)
    p = []                                                                # the tail is only light: one runs through it
    for k, (c, up, side, long) in enumerate((("ff5a2a", 0.45, 0.0, 5.2), ("ff8c2e", 0.10, 0.36, 4.4), ("ff8c2e", 0.10, -0.36, 4.4), ("ffc93a", -0.30, 0.18, 3.7), ("ffc93a", -0.30, -0.18, 3.7))):
        P = [(side + 0.12 * math.sin(t * 5.0 + k) * t, 0.3 + long * t, up + 0.10 * math.sin(t * 6.0 + k * 1.7) * t) for t in np.linspace(0, 1, 16)]
        p.append(sweep(P, [0.50 * (1 - t) ** 0.8 + 0.03 for t in np.linspace(0, 1, 16)], 9, col=c, glow=(k / 5, TWINKLE)))
    done("comet_tail", p, reach=0.8, sharp=60)
if wants("planet"):
    q = lambda z: 0.5 * math.sin(z * 3.1) + 0.5 * math.sin(z * 5.3 + 1)
    b = ball(2.6, 48, 26, col=lambda i, j: "ffffff")
    tint(b, lambda v, n: ramp(np.clip(0.5 + 0.5 * np.sin(v[:, 2] * 3.0 + 0.35 * np.sin(np.arctan2(v[:, 1], v[:, 0]) * 3)), 0, 1), [(0, "1f8fb8"), (0.45, "27b7c9"), (0.75, "5fd8d0"), (1, "bff4e6")]))
    p = [b.move(0, 0, 1.9)]
    p.append(lathe([(3.35, 1.80), (3.95, 1.86), (4.0, 1.96), (3.95, 2.06), (3.35, 2.10), (3.35, 1.80)], 64, col=lambda i, j: GOLD if i in (1, 2) else ("ffb52e" if (j // 2) % 2 else "ffc93a")))
    for i in range(6):
        a = TAU * i / 6
        p.append(capsule((2.45 * math.cos(a), 2.45 * math.sin(a), 1.95), (3.4 * math.cos(a), 3.4 * math.sin(a), 1.95), 0.12, 7, col="ffc93a"))
    p.append(lathe([(2.35, 0), (2.4, 0.16), (2.2, 0.36), (1.9, 0.42)], 40, col=lambda i, j: GOLD if i < 2 else NAVY))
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
if wants("token_machine"):
    # a drum full of tokens behind glass bars; what is hit throws them out
    p = [lathe([(3.0, 0), (3.06, 0.10), (3.0, 0.40), (2.72, 0.50), (2.62, 0.62), (2.62, 1.60), (2.74, 1.68), (2.78, 1.88), (2.66, 2.02), (2.30, 2.10), (0, 2.14)], 44, col=lambda i, j: "2f6be8" if 3 < i < 6 else NAVY), bolts(2.86, 16, 0.42, 0.10)]
    g = np.random.default_rng(3)
    for i in range(120):                                      # the tokens
        a, h, r = i * 2.399963, 2.22 + 2.9 * i / 120, 1.95 + 0.12 * g.random()
        p.append(lathe([(0.30, -0.05), (0.33, 0), (0.30, 0.05), (0, 0.06)], 10, col=("ffc93a", "ffd970", "f5a81e")[i % 3]).aim((math.cos(a) + g.uniform(-0.5, 0.5), math.sin(a) + g.uniform(-0.5, 0.5), g.uniform(-0.6, 0.9))).move(r * math.cos(a), r * math.sin(a), h))
    p.append(lathe([(1.90, 2.1), (1.90, 5.2), (0, 5.25)], 24, col="d9921a"))
    for i in range(12):
        a = TAU * i / 12
        p.append(box(0.18, 0.26, 3.3, 0.05, 1, col=STEEL).move(0, -2.38, 3.75).turn("z", a))
    p += [ring(2.36, 0.12, 44, 7, col=STEEL).move(0, 0, h) for h in (3.2, 4.3)]
    p.append(lathe([(2.50, 5.30), (2.62, 5.36), (2.62, 5.72), (2.40, 5.84), (1.50, 6.20), (0.70, 6.36), (0.62, 6.50), (0.62, 6.86), (0.44, 7.02), (0, 7.02)], 40, col=lambda i, j: NAVY if i < 4 else ("2f6be8" if i < 5 else ("ff4f6d" if i > 5 else NAVY))))
    p.append(ring(2.60, 0.06, 44, 6, col="7fe0ff", glow=(0.0, STEADY)).move(0, 0, 5.54))
    for i in range(4):                                                    # a chute on every side
        a = TAU * i / 4
        chute = [lathe([(0.66, 0), (0.78, 0.10), (0.78, 0.40), (0.62, 0.46), (0.56, 0.20), (0, 0.10)], 24, col=lambda i, j: "ffb52e" if i < 3 else "1a2048").turn("y", math.pi / 2).move(2.52, 0, 1.08)]
        p.append(join(chute).turn("z", a))
    done("token_machine", p, reach=1.2, sharp=45)

# ================================================================== Runaway Rovers: the guard, a heavy rover with a tower (solid as in ducks.gd), and a bench to jump on
if wants("guard"):
    p = [box(2.10, 3.10, 0.95, 0.26, 3, col=RED).move(0, 0.05, 1.05), box(1.80, 3.20, 0.34, 0.10, 2, col=NAVY).move(0, 0.05, 0.56), box(1.50, 1.55, 0.80, 0.22, 3, col=RED).move(0, 0.10, 1.80)]
    p += [box(1.30, 0.20, 0.44, 0.08, 2, col=NAVY).move(0, -0.66, 1.88), box(1.06, 0.06, 0.16, 0.03, 1, col="ffe27a", glow=(0.0, STEADY)).move(0, -0.76, 1.90)]
    # a ram in front with slanting bars
    p.append(box(2.36, 0.34, 0.62, 0.12, 2, col=GOLD).move(0, -1.66, 0.72))
    p += [box(0.20, 0.36, 0.66, 0.02, 1, col=NAVY).turn("y", 0.45).move(x, -1.66, 0.72) for x in (-0.80, -0.27, 0.27, 0.80)]
    p += [lathe([(0.52, 2.16), (0.58, 2.22), (0.50, 2.34), (0.30, 2.40), (0.26, 2.92), (0.40, 2.98), (0.44, 3.10), (0.40, 3.40), (0.20, 3.48), (0, 3.48)], 24, col=lambda i, j: NAVY if i < 5 else "ff5a3c", glow=None).move(0, 0.10, 0)]
    p += [ring(0.45, 0.05, 24, 7, col="ffd970", glow=(0.0, CHASE)).move(0, 0.10, 3.22)]
    for s in (-1, 1):
        p += [box(0.12, 1.90, 0.10, 0.03, 1, col="ffffff").move(s * 1.03, 0.05, 1.20), capsule((s * 0.62, 1.30, 1.5), (s * 0.62, 1.42, 2.35), 0.10, 9, col=STEEL)]
        for y in (-0.98, 0.10, 1.18):
            w = lathe([(0.20, -0.20), (0.46, -0.20), (0.53, -0.13), (0.53, 0.13), (0.46, 0.20), (0.27, 0.20), (0.24, 0.12), (0, 0.14)], 22, col=lambda i, j: "20244f" if i < 5 else GOLD)
            p.append(w.turn("y", s * math.pi / 2).move(s * 1.05, y, 0.53))
    done("guard", p, reach=0.9, sharp=45)
if wants("picnic"):
    # a steel table, top 6.4 x 2.8, 1.05 to 1.25 high, room for ducks below
    p = [box(6.4, 2.8, 0.20, 0.07, 2, col="3f7ff0").move(0, 0, 1.15), box(6.0, 2.4, 0.03, 0.01, 1, col="5b95ff").move(0, 0, 1.255), box(6.46, 2.86, 0.09, 0.03, 1, col=NAVY).move(0, 0, 1.10)]
    for s in (-1, 1):
        for t in (-1, 1):
            p += [box(0.24, 0.24, 1.06, 0.05, 1, col=STEEL).move(s * 2.75, t * 1.05, 0.53), box(0.42, 0.42, 0.10, 0.03, 1, col=NAVY).move(s * 2.75, t * 1.05, 0.05), lathe([(0.10, 0), (0.10, 0.05), (0, 0.06)], 6, col=GOLD).move(s * 2.95, t * 1.18, 1.25)]
        p.append(box(0.14, 1.9, 0.14, 0.04, 1, col=STEEL).move(s * 2.75, 0, 0.42))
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
