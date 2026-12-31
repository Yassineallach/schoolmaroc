"""The scenery of the Skyline Arena: a harbour at night with a stadium, towers, rides and LED walls. All designs are original.

  blender -b --factory-startup --python tools/blender/world_fair.py -- assets/worlds/fair.glb
"""
import math
import os
import sys

import numpy as np

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from world_kit import *  # noqa: E402,F403
from sculpt import *  # noqa: E402,F403

SHOW["on"] = False                 # these colours are meant as they are
DARK, SLATE, PALE = "1e2250", "3a4384", "aab6ee"
COOL, CYAN, ROSE, AMBER = "e6f6ff", "7fe0ff", "ff5a96", "ffc06a"
total = 0


def done(name, parts, **kw):
    global total
    total += finish(name, parts, **kw)


def light_line(a, b, r=0.12, col=COOL, phase=0.0, kind=STEADY):
    """A tube of light."""
    return sweep([a, b], r, 4, col=col, glow=(phase, kind))


def light_ring(R, z, r=0.12, col=COOL, n=48, phase=0.0, kind=STEADY):
    return ring(R, r, n, 4, col=col, glow=(phase, kind)).move(0, 0, z)


def windows(g, x, y, z0, z1, storey, share=0.55, cols=(AMBER, COOL, "ffe2ae"), sides=((0, -1), (1, 0), (-1, 0))):
    """Lit rows of windows on the sides of a block x wide and y deep, standing on z0."""
    out = []
    for k in range(int((z1 - z0) / storey)):
        z = z0 + (k + 0.55) * storey
        for sx, sy in sides:
            w = x if sy else y
            u = -w / 2 + 0.6
            while u < w / 2 - 1.0:
                long = min(g.uniform(1.2, 4.5), w / 2 - 0.5 - u)
                if g.random() < share and long > 0.7:
                    q = box(long, 0.10, storey * 0.42, 0.0, 1, col=cols[int(g.integers(len(cols)))], glow=(g.random(), STEADY))
                    m = u + long / 2
                    out.append(q.move(m, -y / 2 - 0.03, z) if sy else q.turn("z", math.pi / 2).move(sx * (x / 2 + 0.03), m, z))
                u += long + g.uniform(0.35, 1.2)
    return out


# ------------------------------------------------------------------ rides

def ferris():
    R, H = 21.0, 27.0
    p = [box(26, 12, 2.0, 0.3, 1, col=DARK).move(0, 0, 1.0), box(24, 10.4, 0.6, 0.15, 1, col=SLATE).move(0, 0, 2.2), light_line((-12.6, -6.05, 1.2), (12.6, -6.05, 1.2), 0.16, CYAN)]
    for y in (-4.3, 4.3):
        s = 1 if y > 0 else -1
        for x in (-10.5, 10.5):
            a, b = np.array((x, y * 1.05, 2.4)), np.array((x * 0.05, s * 3.0, H))
            p.append(capsule(a, b, 0.95, 10, 0.7, col=PALE))
            p.append(box(3.0, 2.2, 1.0, 0.2, 1, col=NAVY).move(a[0], a[1], 2.8))
            if s < 0:
                p.append(light_line(a + (0, -0.95, 1.5), b + (0, -0.75, -2.0), 0.13, COOL))
        for z, half in ((10.0, 7.7), (18.0, 3.9)):
            p.append(capsule((-half, s * 4.0, z), (half, s * 4.0, z), 0.42, 8, col=SLATE))
    p.append(tube(1.5, 1.5, 9.4, 16, 0.3, col=NAVY).turn("x", math.pi / 2).move(0, 4.7, H))
    p += [box(9.0, 3.2, 3.6, 0.2, 1, col=SLATE).move(0, -3.4, 4.3), box(9.6, 3.8, 0.4, 0.1, 1, col=DARK).move(0, -3.4, 6.2), box(7.8, 0.12, 1.5, 0.0, 1, col=AMBER, glow=(0, STEADY)).move(0, -5.05, 4.5)]
    done("ferris_stand", p, ground=0.0)

    w = []
    for y in (-1.7, 1.7):
        s = 1 if y > 0 else -1
        w += [ring(R, 0.42, 64, 8, col=PALE).turn("x", math.pi / 2).move(0, y, 0), ring(R * 0.62, 0.26, 48, 6, col=SLATE).turn("x", math.pi / 2).move(0, y, 0)]
        w.append(ring(R, 0.16, 72, 4, col=CYAN, glow=(0, STEADY)).turn("x", math.pi / 2).move(0, y + s * 0.46, 0))
        for k in range(12):
            a = TAU * k / 12
            d = np.array((math.sin(a), 0, math.cos(a)))
            w.append(capsule((d[0] * 2.2, y, d[2] * 2.2), (d[0] * R, y, d[2] * R), 0.2, 6, col=PALE))
            # light runs out along the spokes
            w.append(bulbs([(d[0] * q, y + s * 0.28, d[2] * q) for q in np.linspace(4.4, R - 1.2, 9)], 0.26, ROSE if k % 3 == 0 else COOL, phase=lambda i, n: 1 - i / 9.0))
        w += [lathe([(3.2, 0), (3.2, 0.5), (2.6, 0.8), (0, 0.8)], 24, col=NAVY).turn("x", math.pi / 2 if s < 0 else -math.pi / 2).move(0, y, 0), ring(2.7, 0.16, 32, 4, col=CYAN, glow=(0, STEADY)).turn("x", math.pi / 2).move(0, y + s * 0.82, 0)]
    for k in range(12):
        a = TAU * (k + 0.5) / 12
        w.append(capsule((math.sin(a) * R, -1.7, math.cos(a) * R), (math.sin(a) * R, 1.7, math.cos(a) * R), 0.2, 6, col=SLATE))
    done("ferris_ring", w, reach=3.0)

    # a closed cabin with a band of lit windows
    c = [lathe([(0, -4.1), (1.5, -4.05), (2.05, -3.5), (2.1, -2.7)], 18, col=WHITE, dye=1.0), lathe([(2.0, -2.7), (2.0, -1.3)], 18, col="ffe9c4", glow=(0, STEADY)), lathe([(2.1, -1.3), (2.05, -0.8), (1.4, -0.3), (0, -0.15)], 18, col=WHITE, dye=1.0), tube(0.2, 0.2, 0.7, 8, col=SLATE).move(0, 0, -0.3)]
    c += [box(0.18, 0.18, 1.5, 0.03, 1, col=NAVY).move(2.03 * math.cos(TAU * k / 6), 2.03 * math.sin(TAU * k / 6), -2.0) for k in range(6)]
    done("ferris_cabin", c, reach=1.6)


def swings():
    p = [tube(7.0, 6.4, 1.4, 32, 0.2, col=DARK), light_ring(6.95, 0.9, 0.16, CYAN)]
    p.append(lathe([(3.2, 1.3), (3.2, 2.0), (2.1, 2.8), (1.9, 17.8), (2.8, 18.6)], 12, col=lambda i, j: SLATE if j % 3 else NAVY))
    for k in range(4):
        a = TAU * k / 4 + 0.26
        p.append(light_line((math.cos(a) * 2.15, math.sin(a) * 2.15, 3.2), (math.cos(a) * 1.98, math.sin(a) * 1.98, 17.2), 0.13, COOL))
    done("swing_stand", p, ground=0.0)
    t = [lathe([(0, 18.4), (9.4, 18.8), (9.9, 19.3), (9.6, 19.9), (3.2, 20.9), (2.6, 23.0), (0, 23.3)], 32, col=lambda i, j: DARK if i == 0 else (SLATE if (j // 4) % 2 else NAVY)), light_ring(9.95, 19.35, 0.2, ROSE, 48), light_ring(6.6, 18.52, 0.16, COOL, 40)]
    t += [sweep([(0, 0, 23.0), (0, 0, 27.0)], [0.4, 0.12], 8, col=PALE), ball(0.45, 8, 6, col=ROSE, glow=(0, TWINKLE)).move(0, 0, 27.2)]
    done("swing_top", t, reach=3.0)
    c = [box(1.5, 1.3, 0.35, 0.1, 1, col=WHITE, dye=1.0).move(0, 0, -7.6), box(1.5, 0.3, 1.3, 0.1, 1, col=WHITE, dye=1.0).move(0, 0.55, -7.0)]
    c += [capsule((x, y, -7.4), (0, 0, 0), 0.05, 4, col=PALE) for x in (-0.7, 0.7) for y in (-0.5, 0.5)]
    done("swing_chair", c, reach=0.9)


# ------------------------------------------------------------------ the roller coaster (same track formula in scripts/worlds/fair.gd)

def track(u):
    """A closed loop beside the course; u runs from 0 to 1."""
    a = TAU * u
    x = 9.0 * math.sin(a) + 4.0 * math.sin(3 * a + 0.6)
    y = 62.0 * math.cos(a) + 3.0 * math.sin(2 * a)
    z = 15.0 + 8.5 * math.sin(3 * a + 1.1) + 4.2 * math.sin(5 * a + 0.4) + 1.4 * math.cos(a)
    return np.array((x, y, z))


def coaster():
    n = 220
    P = np.array([track(i / n) for i in range(n)])
    T = np.roll(P, -1, 0) - np.roll(P, 1, 0)
    T /= np.linalg.norm(T, axis=1, keepdims=True)
    S = np.cross(T, (0, 0, 1.0))
    S /= np.linalg.norm(S, axis=1, keepdims=True)
    U = np.cross(S, T)
    p = [sweep(P - U * 0.75, 0.42, 7, col=SLATE, closed=True)]
    for s in (-1, 1):
        p.append(sweep(P + S * 0.95 * s, 0.17, 5, col=PALE, closed=True))
    for i in range(0, n, 2):
        p.append(capsule(P[i] - S[i] * 1.0 - U[i] * 0.1, P[i] + S[i] * 1.0 - U[i] * 0.1, 0.11, 4, col=NAVY))
        p.append(capsule(P[i] - U[i] * 0.8, P[i] - U[i] * 0.05, 0.13, 4, col=NAVY))
    for i in range(0, n, 11):                                         # steel legs
        top = P[i] - U[i] * 0.95
        h = top[2]
        p.append(lathe([(0.75, 0), (0.42, 1.2), (0.42, h)], 8, col=PALE).move(top[0], top[1], 0))
        p.append(tube(1.1, 1.0, 0.7, 10, 0.1, col=DARK).move(top[0], top[1], -0.2))
    p.append(bulbs([tuple(P[i] + S[i] * 1.2 * s) for i in range(0, n, 4) for s in (-1, 1)], 0.2, [COOL, COOL, CYAN], phase=lambda i, m: (i // 2) / 6.0))
    done("coaster", p, reach=4.0, spill=5.0)
    c = [box(1.9, 2.7, 0.8, 0.25, 2, col=WHITE, dye=1.0).move(0, 0, 0.75), box(1.55, 1.9, 0.3, 0.08, 1, col=DARK).move(0, 0.1, 1.12), light_line((-0.7, -1.38, 0.8), (0.7, -1.38, 0.8), 0.08, COOL)]
    for x in (-0.42, 0.42):
        c += [box(0.66, 0.24, 1.25, 0.1, 1, col=NAVY).turn("x", -0.18).move(x, 0.75, 1.75), box(0.5, 0.7, 0.22, 0.08, 1, col=NAVY).move(x, 0.3, 1.3), capsule((x - 0.2, 0.62, 2.1), (x - 0.2, 0.1, 1.5), 0.07, 5, col=GOLD), capsule((x + 0.2, 0.62, 2.1), (x + 0.2, 0.1, 1.5), 0.07, 5, col=GOLD)]
    c += [tube(0.3, 0.3, 0.24, 10, 0.05, col=SLATE).turn("y", math.pi / 2).move(x - 0.12, y, 0.3) for x in (-0.98, 0.98) for y in (-0.8, 0.8)]
    done("coaster_car", c, reach=0.9)


# ------------------------------------------------------------------ buildings

def stadium():
    """An open bowl with a ring of light on its roof; you look into it from above."""
    p = [lathe([(15.5, -2.0), (15.5, 1.2), (15.0, 1.4), (17.6, 9.6), (18.0, 9.9), (18.0, 10.6), (13.2, 11.6), (13.0, 11.2), (16.0, 10.2)], 48, col=lambda i, j: DARK if i in (0, 1) else (SLATE if i == 2 else NAVY))]
    # rows of seats, two colours by the block, and the field
    rows = [(14.8, 8.8)]
    for k in range(7):
        r = 14.8 - k * 1.15
        rows += [(r, 8.8 - k * 1.1), (r - 1.15, 8.8 - k * 1.1)]
    rows += [(6.7, 0.6), (0, 0.6)]
    p.append(lathe(rows, 48, col=lambda i, j: "2b6f8f" if i >= 15 else ("4f66d8" if (j // 6) % 2 else "ff5a7e") if i % 2 == 0 else SLATE))
    for k in range(24):                                        # ribs that carry the roof
        a = TAU * k / 24
        p.append(sweep([(15.3, 0, 0.2), (17.9, 0, 9.4), (17.0, 0, 10.9)], 0.22, 5, col=PALE).turn("z", a))
    p += [light_ring(18.1, 10.25, 0.24, CYAN, 60), light_ring(13.1, 11.3, 0.18, COOL, 48)]
    # a running text of light around the wall
    for k in range(48):
        a = TAU * k / 48
        p.append(box(1.7, 0.12, 0.9, 0.0, 1, col=[ROSE, AMBER, COOL][k // 4 % 3], glow=(k / 12.0, CHASE)).turn("x", -0.3).move(0, -16.55, 5.6).turn("z", a))
    for k in range(4):
        a = TAU * (k + 0.5) / 4
        q = [sweep([(0, -17.0, 9.0), (0, -18.6, 22.0)], [0.5, 0.3], 8, col=PALE), box(5.4, 0.5, 3.0, 0.1, 1, col=NAVY).turn("x", 0.35).move(0, -18.5, 23.0)]
        q += [tube(0.52, 0.52, 0.2, 10, col=COOL, glow=(0, STEADY)).turn("x", -math.pi / 2 + 0.35).move(x, -18.15 + 0.18 * z, 23.0 + z) for x in (-1.9, -0.63, 0.63, 1.9) for z in (-0.7, 0.7)]
        p += [x.turn("z", a) for x in q]
    done("stadium", p, ground=0.0, spill=9.0, reach=4.0)


def hall():
    """A low hall with a slanted roof and a wall of glass."""
    p = [box(17, 11, 0.8, 0.1, 1, col=DARK).move(0, 0, 0.4), box(15, 9, 5.4, 0.12, 1, col=NAVY).move(0, 0.4, 3.4)]
    p.append(slab([(-6.2, 5.4), (5.6, 7.9), (5.6, 8.6), (-6.2, 6.1)], 17.0, 0.0, 1, col=WHITE, dye=1.0).turn("z", math.pi / 2))
    p.append(slab([(-4.4, 5.6), (4.8, 5.6), (4.8, 7.6)], 14.6, 0.0, 1, col=SLATE).turn("z", math.pi / 2))
    for k in range(7):
        p.append(box(1.7, 0.12, 3.6, 0.0, 1, col=["ffe2ae", AMBER, "ffe2ae"][k % 3], glow=(k * 0.3, STEADY)).move(-6.0 + 2.0 * k, -4.2, 2.9))
    p += [box(0.22, 0.4, 4.6, 0.0, 1, col=PALE).move(-7.0 + 2.0 * k, -4.3, 3.0) for k in range(8)]
    p += [light_line((-8.4, -6.1, 5.75), (8.4, -6.1, 5.75), 0.14, CYAN), light_line((-8.4, -5.6, 0.85), (8.4, -5.6, 0.85), 0.10, COOL)]
    p += [x.move(-5.5, 2.0, 7.0) for x in (sweep([(0, 0, 0), (0, 0, 7.0)], [0.2, 0.08], 6, col=PALE), ball(0.3, 8, 5, col=ROSE, glow=(0.3, TWINKLE)).move(0, 0, 7.1))]
    done("hall", p, ground=0.0, spill=5.0)


def screen():
    """A wall of LED panels on two lattice towers; colours run across it."""
    p = [box(13, 5, 0.8, 0.1, 1, col=DARK).move(0, 0.6, 0.4), box(12.6, 0.7, 7.2, 0.1, 1, col=NAVY).move(0, 0.3, 7.4)]
    for x in (-5.6, 5.6):
        p.append(truss((x, 1.4, 0.8), (x, 1.4, 12.4), 1.2, 0.11, col=PALE))
    n, m = 14, 8
    for i in range(n):
        for j in range(m):
            wave = math.sin(i * 0.55 + j * 0.35) + math.sin(i * 0.23 - j * 0.6)
            c, d = (WHITE, 1.0) if wave > 0.1 else ("4a5cff", 0.0) if wave > -0.8 else (COOL, 0.0)
            p.append(box(0.80, 0.10, 0.80, 0.0, 1, col=c, dye=d, glow=((i / n + 0.35 * j / m) % 1, CHASE)).move((i - (n - 1) / 2) * 0.87, -0.09, 7.4 + (j - (m - 1) / 2) * 0.86))
    for x in (-4.5, -1.5, 1.5, 4.5):
        p += [q.turn("x", 0.5).move(x, -0.4, 11.7) for q in lamp(0.42, 0.42, COOL)]
    done("screen", p, ground=0.0, spill=4.0)


def towers():
    g = np.random.default_rng(11)
    # three houses of a skyline of our own: a stepped one, a slanted one and a round one
    p = [box(10, 9, 34, 0.0, 1, col=NAVY).move(0, 0, 15), box(7.4, 6.6, 12, 0.0, 1, col=SLATE).move(0.6, 0.4, 37.5), box(11, 10, 1.0, 0.0, 1, col=DARK).move(0, 0, 32), box(12.4, 11.4, 3.0, 0.1, 1, col=DARK).move(0, 0, -0.6)]
    p += windows(g, 10, 9, 2.0, 31, 1.9) + [q.move(0.6, 0.4, 0) for q in windows(g, 7.4, 6.6, 33.0, 43, 1.9, 0.65)]
    p += [sweep([(0.6, 0.4, 43.0), (0.6, 0.4, 53.0)], [0.35, 0.1], 6, col=PALE), ball(0.45, 8, 5, col=ROSE, glow=(0.1, TWINKLE)).move(0.6, 0.4, 53.2), light_line((-5.05, -4.55, 0.5), (-5.05, -4.55, 31.5), 0.14, CYAN)]
    done("tower_a", p, ground=0.0, reach=5.0, spill=2.5)
    p = [slab([(-6, -2), (6, -2), (6, 27), (-6, 36)], 9.0, 0.0, 1, col=SLATE), slab([(-6.3, 36.1), (6.3, 26.65), (6.3, 27.4), (-6.3, 36.9)], 9.6, 0.0, 1, col=WHITE, dye=1.0), box(14, 11, 3.0, 0.1, 1, col=DARK).move(0, 0, -0.6)]
    p += windows(g, 12, 9, 2.0, 26, 2.1, 0.6)
    p += [light_line((-6.2, -4.75, 36.0), (6.2, -4.75, 26.6), 0.15, COOL)]
    done("tower_b", p, ground=0.0, reach=5.0, spill=2.5)
    p = [lathe([(5.6, -2), (5.6, 23.0), (6.6, 24.0), (6.6, 27.6), (5.0, 28.6), (0, 28.8)], 20, col=lambda i, j: NAVY if i != 2 else DARK), lathe([(6.8, -2), (6.8, 1.0), (5.6, 1.2)], 20, col=DARK)]
    for k in range(10):
        a0 = g.uniform(0, TAU)
        for q in range(3):
            a, w = a0 + q * TAU / 3, g.uniform(0.5, 1.5)
            pts = [(5.66 * math.cos(a + w * t), 5.66 * math.sin(a + w * t), 2.6 + k * 2.05) for t in np.linspace(0, 1, 5)]
            p.append(sweep(pts, 0.34, 4, col=[AMBER, "ffe2ae", COOL][(k + q) % 3], glow=(0, STEADY), cap=False))
    p += [light_ring(6.65, 25.8, 0.75, "ffe2ae", 24), light_ring(5.2, 28.8, 0.16, ROSE, 28), sweep([(0, 0, 28.6), (0, 0, 37.0)], [0.4, 0.08], 6, col=PALE), ball(0.4, 8, 5, col=ROSE, glow=(0.6, TWINKLE)).move(0, 0, 37.1)]
    done("tower_c", p, ground=0.0, reach=5.0, spill=2.5)


def small():
    # a floodlight mast of its own, for the piers
    p = [box(3.4, 3.4, 1.2, 0.15, 1, col=DARK).move(0, 0, 0.6), truss((0, 0, 1.0), (0, 0, 17.0), 1.5, 0.13, col=PALE), box(7.2, 0.6, 4.2, 0.12, 1, col=NAVY).turn("x", 0.3).move(0, -0.3, 18.6)]
    for x in (-2.6, -0.87, 0.87, 2.6):
        for z in (-1.0, 1.0):
            p += [q.turn("x", 0.3).move(x, -0.55 + 0.31 * z, 18.5 + z) for q in lamp(0.7, 0.35, COOL)]
    done("flood", p, ground=0.0, spill=6.0)

    p = [tube(0.55, 0.45, 0.7, 10, 0.08, col=DARK), sweep([(0, 0, 0.5), (0, 0, 7.6), (0.35, 0, 8.7), (1.2, 0, 9.1), (3.0, 0, 9.15)], [0.22, 0.18, 0.16, 0.14, 0.12], 8, col=PALE), box(1.9, 0.6, 0.2, 0.05, 1, col=NAVY).move(3.0, 0, 9.12), box(1.6, 0.42, 0.06, 0.0, 1, col=COOL, glow=(0, STEADY)).move(3.0, 0, 9.0)]
    done("lamp", p, ground=0.0, spill=5.0)

    # one length of cable with small lamps between two street lamps, 26 m along the course
    rope = [(0, 26.0 * u, -2.6 * 4 * u * (1 - u)) for u in np.linspace(0, 1, 23)]
    done("garland", [sweep(rope, 0.05, 4, col=DARK), bulbs([(x, y, z - 0.28) for x, y, z in rope[1:-1]], 0.2, COOL, STEADY)], reach=1.0)

    sail = [(0.0, 1.2), (1.5, 1.0), (1.75, 3.4), (1.55, 5.6), (1.0, 7.0), (0.25, 7.7), (0.0, 7.6)]
    p = [tube(0.6, 0.5, 0.5, 8, 0.05, col=DARK), sweep([(0, 0, 0.3), (0, 0, 6.6), (0.12, 0, 7.4), (0.6, 0, 7.7)], [0.08, 0.06, 0.05, 0.03], 6, col=PALE), slab(sail, 0.05, 0.0, 1, col=WHITE, dye=1.0), slab([(0.02, 2.4), (1.66, 2.9), (1.72, 3.7), (0.02, 3.2)], 0.08, 0.0, 1, col=NAVY), slab([(0.02, 3.6), (1.72, 4.1), (1.68, 4.5), (0.02, 4.0)], 0.08, 0.0, 1, col=WHITE)]
    done("flag", p, ground=0.0, reach=0.8)

    # a speedboat, its bow towards +y
    def hull(v):
        t = np.clip((v[:, 1] + 1.0) / 4.8, 0, 1)
        v[:, 0] *= 1 - 0.86 * t ** 2.6
        v[:, 2] += 0.42 * t ** 2
        v[:, 0] *= np.where(v[:, 2] < 0.2, 0.72, 1.0)
        return v
    p = [box(2.7, 7.6, 1.2, 0.18, 6, col=WHITE, dye=1.0).warp(hull), box(2.3, 6.9, 0.2, 0.05, 6, col=PALE).move(0, 0, 0.62).warp(hull), box(1.9, 1.6, 0.9, 0.2, 2, col=NAVY).move(0, -0.4, 1.05), box(1.7, 0.12, 0.6, 0.0, 1, col=CYAN, glow=(0, STEADY)).turn("x", 0.5).move(0, 0.55, 1.25)]
    p += [box(0.5, 0.7, 1.0, 0.1, 1, col=DARK).move(x, -3.9, 0.4) for x in (-0.6, 0.6)] + [sweep([(0, -1.2, 1.4), (0, -1.6, 2.5)], 0.06, 5, col=PALE), ball(0.13, 6, 4, col=COOL, glow=(0, STEADY)).move(0, -1.6, 2.6)]
    done("speedboat", p, reach=1.6)

    p = [lathe([(0, -0.7), (1.1, -0.6), (1.25, 0.0), (1.05, 0.45), (0.5, 0.6)], 14, col=WHITE, dye=1.0), *[capsule((0.75 * math.cos(a), 0.75 * math.sin(a), 0.5), (0.2 * math.cos(a), 0.2 * math.sin(a), 2.9), 0.07, 5, col=PALE) for a in (0, TAU / 3, 2 * TAU / 3)], tube(0.34, 0.34, 0.2, 10, col=NAVY).move(0, 0, 2.85), ball(0.3, 10, 6, col=COOL, glow=(0, TWINKLE)).move(0, 0, 3.25)]
    done("buoy", p, reach=1.0)

    # steel platforms on columns, for everything to stand on
    for name, r in (("pier_big", 15.0), ("pier_small", 9.5)):
        k = 40
        p = [lathe([(0, -0.9), (r - 0.4, -0.9), (r, -0.5), (r, 0.12), (r - 0.5, 0.14), (r - 0.55, 0.0)], k, col=lambda i, j: DARK if i < 3 else PALE)]
        q = np.linspace(r - 0.55, 0, 5 if r > 12 else 4)
        for i in range(len(q) - 1):
            p.append(lathe([(q[i], 0.0), (q[i + 1], 0.0)], k, col=lambda a, j, i=i: "5a66b0" if ((j // 5) + i) % 2 else "515da6"))
        p += [tube(0.9, 0.8, 7.0, 10, col=SLATE).move(math.cos(a) * (r - 1.6), math.sin(a) * (r - 1.6), -7.6) for a in np.linspace(0, TAU, 9)[:-1]]
        p.append(light_ring(r + 0.06, -0.2, 0.13, CYAN, k))
        done(name, p, reach=4.0)


def shore():
    """The other side of the water: a city at night, low hills behind it."""
    for name, seed in (("shore_a", 4), ("shore_b", 6)):
        g = np.random.default_rng(seed)
        parts = [slab([(-92, -3)] + [(x, 9 + 5 * math.sin(x * 0.05 + seed) + 3 * math.sin(x * 0.13 + seed * 2)) for x in np.linspace(-92, 92, 24)] + [(92, -3)], 14.0, 0.0, 1, col=SLATE).move(0, 14, 0), box(186, 20, 4.0, 0.0, 1, col=DARK).move(0, 0, -1.0)]
        x = -88.0
        while x < 84:
            w, d = g.uniform(7, 13), g.uniform(7, 11)
            near = 1 - abs(x) / 100                              # taller towards the middle
            h = g.uniform(9, 20) + near * g.uniform(4, 30)
            q = [box(w, d, h + 2, 0.0, 1, col=[NAVY, SLATE, "31376f"][int(g.integers(3))]).move(0, 0, h / 2 - 1)]
            if g.random() < 0.4:
                q.append(box(w * 0.6, d * 0.6, 5, 0.0, 1, col=NAVY).move(0, 0, h + 2.4))
            q += windows(g, w, d, 1.5, h, 3.0, 0.42, sides=((0, -1),))
            parts += [y.move(x + w / 2, g.uniform(-5, 4), 0) for y in q]
            x += w + g.uniform(0.6, 5.0)
        done(name, parts, reach=8.0, sharp=70, spill=3.0)


if __name__ == "__main__":
    out = sys.argv[sys.argv.index("--") + 1]
    fresh()
    for job in (ferris, swings, coaster, stadium, hall, screen, towers, small, shore):
        job()
    print("TOTAL", total)
    export(os.path.abspath(out))
