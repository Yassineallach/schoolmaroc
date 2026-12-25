"""Big parts of the finals, sized to fit the solid shapes in the scripts. All designs are original.

  blender -b --factory-startup --python tools/blender/world_finals.py -- assets/worlds/finals.glb

A part with dye 1 takes the colour the script asks for.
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


# ================================================================== a giant snowball that has rolled over a few things (radius 1)
if wants("snowball"):
    b = thin(clay(lambda x, y, z: orb(x, y, z, (0, 0, 0), 0.985) + 0.030 * waves(x, y, z, 0.42, 4, 8) + 0.012 * waves(x, y, z, 0.16, 9, 8), (-1.2, -1.2, -1.2), (1.2, 1.2, 1.2), 0.055), 3000)
    grain = lambda v: waves(v[:, 0], v[:, 1], v[:, 2], 0.42, 4, 8)
    tint(b, lambda v, n: ramp(np.clip(0.55 - 0.5 * grain(v), 0, 1), [(0, "a9c6fa"), (0.45, "e2edff"), (1, "ffffff")]))
    p = [b]

    def stuck(q, lat, lon, up=0.0):
        """Lays a thing that was made lying on z = 0 onto the ball."""
        return q.move(0, 0, 0.955 + up).turn("y", math.pi / 2 - lat).turn("z", lon)
    p.append(stuck(join([capsule((-0.34, 0, 0.03), (0.34, 0.04, 0.03), 0.035, 7, col="9a6238"), capsule((0.02, 0.02, 0.03), (0.22, 0.25, 0.05), 0.026, 6, col="9a6238"), capsule((-0.12, 0.0, 0.03), (-0.26, -0.18, 0.05), 0.026, 6, col="9a6238")]), 0.5, 0.4))
    p.append(stuck(join([ball(0.17, 12, 8, col=RED).size(1, 1.15, 0.42), capsule((0.13, -0.05, 0.02), (0.24, 0.06, 0.02), 0.065, 8, col=RED), ring(0.12, 0.055, 16, 7, col=WHITE).move(0, -0.20, 0.0)]), -0.3, 2.3))
    p.append(stuck(sweep([(-0.26, 0, 0.05), (-0.10, 0, 0.06), (0.10, 0, 0.05), (0.27, 0.02, 0.03)], [0.085, 0.075, 0.05, 0.015], 9, col=lambda i, j: "ff8c42"), 0.1, 4.1))
    p.append(stuck(join([box(0.36, 0.36, 0.09, 0.04, 2, col="2f7fe0"), box(0.13, 0.36, 0.10, 0.04, 1, col=WHITE).move(0, 0, 0.005)]), -0.9, 5.2))
    p.append(stuck(join([capsule((0, -0.16, 0.03), (0, 0.16, 0.03), 0.03, 7, col="9a6238"), *[capsule((0, y, 0.03), (s * 0.13, y + 0.11, 0.05), 0.045, 7, col="2f9e6e") for y in (-0.05, 0.06) for s in (-1, 1)]]), 0.95, 3.0))
    done("snowball", p, reach=0.35, sharp=60)

# ================================================================== the whale calf: solid part 1.45 x 2.3 x 1.25 round its middle; it looks along +y
BACK, SIDE, LOW, PALE, BELLY = "9cc8ff", "6ba1fb", "4c80ea", "c3deff", "fff1dc"
if wants("calf"):
    def bod(x, y, z):
        ax = np.abs(x)
        b = orb(x, y, z, (0, 0, 0), (1.50, 2.25, 1.28))
        t = stick(x, y, z, (0, -1.4, 0.05), (0, -2.75, 0.55), 0.80, 0.26)
        b = smin(b, t, 0.55)
        h = (z + 0.55) / 0.42
        fin = stick(ax, y, h, (1.15, 0.45, 0), (2.05, -0.15, 0), 0.52, 0.26) * 0.45
        b = smin(b, fin, 0.25)
        q = (z - 0.68 - 0.10 * ax) / 0.52
        fluke = smin(stick(ax, y, q, (0.0, -2.70, 0), (0.62, -3.02, 0), 0.34, 0.36), stick(ax, y, q, (0.62, -3.02, 0), (1.05, -3.45, 0), 0.36, 0.14), 0.2) * 0.42
        return smin(b, fluke, 0.18)

    b = thin(clay(bod, (-2.5, -3.9, -1.6), (2.5, 2.6, 1.6), 0.07), 4400)

    def look(v, n):
        x, y, z = v.T
        c = ramp(np.clip((z + 1.0) / 2.2, 0, 1), [(0, LOW), (0.4, SIDE), (1, BACK)])
        w = np.clip((-0.28 - z + 0.20 * np.clip(y, 0, 3)) / 0.10, 0, 1) * (np.abs(x) < 1.38) * np.clip((y + 1.9) / 0.4, 0, 1)
        pl = np.abs(np.cos(x * 5.2)) ** 8 * 0.30
        c = c * (1 - w[:, None]) + (np.array(rgb(BELLY)) * (1 - pl[:, None]) + np.array(rgb("e6bfa6")) * pl[:, None]) * w[:, None]
        spot = np.clip((0.33 - np.sqrt((np.abs(x) - 1.05) ** 2 + (y - 1.35) ** 2 + (z - 0.02) ** 2)) * 5, 0, 1)[:, None] * 0.85
        return c * (1 - spot) + np.array(rgb("ff93b8")) * spot
    tint(b, look)
    p = [b]
    for s in (-1, 1):
        e, d = np.array((s * 0.72, 1.60, 0.52)), np.array((s * 0.38, 0.85, 0.32))
        d /= np.linalg.norm(d)
        p.append(ball(0.40, 20, 12, col=WHITE).move(*e))
        p.append(ball(1.0, 18, 8, col=INK).size(0.27, 0.30, 0.10).aim(d).move(*(e + d * 0.335)))
        p.append(ball(0.09, 8, 6, col=WHITE).move(*(e + d * 0.415 + np.array((-0.07, 0, 0.13)))))
    p.append(sweep(curve([(-0.42, 2.02, -0.02), (-0.2, 2.17, -0.14), (0, 2.21, -0.17), (0.2, 2.17, -0.14), (0.42, 2.02, -0.02)], 14), 0.045, 7, col=INK))
    p.append(ring(0.17, 0.06, 18, 7, col=LOW).move(0, 0.35, 1.27))                              # the blowhole
    # a knitted cap with a bobble, tied for a baby
    cap = lathe([(0.60, 0.0), (0.66, 0.08), (0.62, 0.20), (0.56, 0.24), (0.50, 0.42), (0.32, 0.58), (0, 0.64)], 24, col=lambda i, j: WHITE if i < 3 else (HOT if (j // 3) % 2 else "ffd1e6"))
    p.append(join([cap, ball(0.17, 12, 8, col=GOLD).move(0, 0, 0.72)]).turn("x", 0.25).move(0, -0.62, 1.10))
    done("calf", p, reach=0.7, sharp=60, dark=0.6)

# ================================================================== a rock of barnacles on the whale's back: top 1.42 wide, 1.25 high
if wants("barnacles"):
    def rock(x, y, z):
        d = np.hypot(x, y)
        r = np.interp(z, [-0.4, 0.25, 0.9, 1.25], [1.95, 1.78, 1.52, 1.44])
        return smax(d - r + 0.05 * waves(x, y, z, 0.7, 3, 7) * np.clip((1.15 - z) * 3, 0, 1), z - 1.24, 0.10)
    b = thin(clay(rock, (-2.3, -2.3, -0.45), (2.3, 2.3, 1.5), 0.10), 1500)
    tint(b, lambda v, n: ramp(np.clip(v[:, 2] / 1.2, 0, 1), [(0, "7a68c8"), (0.5, "a08cf0"), (0.97, "cdbfff"), (1, "fff4d6")]))
    p = [b]
    g = np.random.default_rng(5)
    for i in range(17):
        a = TAU * i / 17 + g.uniform(-0.1, 0.1)
        z = [0.12, 0.55, 0.30][i % 3] + g.uniform(-0.05, 0.05)
        r = float(np.interp(z, [-0.4, 0.25, 0.9, 1.25], [1.95, 1.78, 1.52, 1.44])) - 0.05
        s = g.uniform(0.17, 0.27)
        cone = lathe([(1.0, 0), (0.92, 0.35), (0.62, 1.0), (0.46, 1.06), (0.36, 0.98), (0.30, 0.55), (0, 0.5)], 10, col=lambda i, j: ("fff1dc" if j % 2 else "ffdcb8") if i < 3 else (WHITE if i < 4 else "8a5a86"))
        p.append(cone.size(s, s, s * 1.05).turn("y", math.pi / 2 - 0.35).turn("z", a).move(r * math.cos(a), r * math.sin(a), z))
    # where to stand: a golden target on top
    p.append(lathe([(1.26, 1.235), (1.24, 1.262), (1.02, 1.264), (0.80, 1.264), (0.38, 1.264), (0, 1.264)], 32, col=lambda i, j: ["ffb52e", "ffb52e", "fff4d6", "ffcf5e", "fff4d6"][i]))
    st = pillow_star(0.42, 0.16, inner=0.5, col="ff7a59")
    p.append(st.turn("x", 0.12).turn("z", 0.6).move(1.72 * math.sin(0.6), -1.72 * math.cos(0.6), 0.62))
    done("barnacles", p, reach=0.6, sharp=45)

# ================================================================== the bob of the big pendulum (radius 1.7 round its middle), hangs from its cap
if wants("bob"):
    b = lathe([(0, -2.05), (0.16, -1.98), (0.30, -1.72), (0.62, -1.60), (1.10, -1.30), (1.48, -0.84), (1.66, -0.40), (1.74, -0.34), (1.80, -0.17), (1.80, 0.17), (1.74, 0.34), (1.66, 0.40), (1.48, 0.84), (1.10, 1.30), (0.66, 1.56), (0.62, 1.74), (0.46, 1.82), (0.30, 2.05), (0, 2.1)], 48,
              col=lambda i, j: GOLD if i < 3 or i >= 14 else (PURPLE if 6 <= i < 11 else (("ffd23f" if (j // 6) % 2 else "fff3c9"))))
    p = [b]
    for i in range(8):
        a = TAU * i / 8
        p.append(pillow_star(0.30, 0.14, inner=0.52, col=GOLD).turn("z", a + math.pi / 2).move(1.80 * math.cos(a), 1.80 * math.sin(a), 0))
    done("bob", p, reach=0.7, sharp=35)

# ================================================================== the tower inside the winding ramp: radius 4.4, from the clouds up to 5 above the floor
if wants("tower"):
    STONE, STONE2, TRIM = "8f7be8", "7d69da", "fff3dc"
    prof = [(0, -36), (4.9, -36)]
    for h in np.arange(-33.0, 3.0, 2.0):                                     # rows of blocks with a groove between them
        prof += [(4.30, h + 0.06), (4.40, h + 0.20), (4.42, h + 1.0), (4.40, h + 1.86), (4.30, h + 1.98)]
    prof += [(4.30, 3.1), (4.75, 3.3), (4.95, 3.7), (4.95, 4.2), (4.75, 4.5), (4.2, 4.6)]
    n = len(prof)

    def stone(i, j):
        if i > n - 8:
            return TRIM
        row = (i - 2) // 5
        return mixc(STONE, STONE2, ((row * 7 + (j + (row % 2) * 2) // 4 * 5) % 5) / 4)
    body = lathe(prof, 48, col=stone)
    p = [body]
    # the roof: a tall cap with snow on it and a star
    roof = lathe([(5.35, 4.35), (5.55, 4.55), (5.35, 4.95), (4.6, 5.5), (3.4, 6.7), (2.3, 8.2), (1.3, 9.7), (0.45, 10.9), (0, 11.1)], 48, col=lambda i, j: "fffaf4" if i < 2 else (HOT if (j // 6) % 2 else "ff86bd"))
    p.append(roof)
    snow = thin(clay(lambda x, y, z: smax(np.hypot(x, y) - np.interp(z, [5.4, 6.7, 8.2, 9.7, 11.1], [4.85, 3.62, 2.52, 1.50, 0.30]) , (7.4 + 0.75 * np.sin(np.arctan2(y, x) * 5) + 0.35 * np.sin(np.arctan2(y, x) * 9 + 1)) - z, 0.15), (-4.2, -4.2, 6.0), (4.2, 4.2, 11.6), 0.26), 1500)
    tint(snow, lambda v, n: ramp(np.clip(n[:, 2] * 0.6 + 0.4, 0, 1), [(0, "bcd2ff"), (1, "ffffff")]))
    p.append(snow)
    p.append(pillow_star(1.15, 0.45, inner=0.5, col=GOLD).move(0, 0, 12.2))
    # lit windows that wind down with the ramp, each with a little roof of snow
    for i in range(19):
        u = i / 19 * 3
        a, h = -TAU * (u % 1.0), 2.5 - 7.0 * u
        q = [box(1.25, 0.34, 1.7, 0.14, 2, col=TRIM), ball(1.0, 18, 10, col="ffcf6b", glow=(0, STEADY)).size(0.46, 0.08, 0.66).move(0, -0.16, 0),
             box(0.10, 0.12, 1.30, 0.03, 1, col=TRIM).move(0, -0.20, 0), box(0.90, 0.12, 0.10, 0.03, 1, col=TRIM).move(0, -0.20, 0.05), ball(1.0, 16, 8, col="ffffff").size(0.80, 0.32, 0.22).move(0, -0.10, 0.92)]
        for m in q:
            p.append(m.move(0, -4.42, 0).turn("z", a + math.pi / 2).move(0, 0, h))
    done("tower", p, reach=1.6, sharp=40, spill=2.0)

# ================================================================== two turning floors round the hill of the conch
seg = 96


def arrows(prof, band, light, dark, extra=None):
    """Sweeping stripes on the band between two rows, so everybody sees which way the floor turns."""
    return lathe(prof, seg, col=lambda i, j: (light if (j // 6) % 2 else dark) if band[0] <= i < band[1] else extra(i, j))


# outside: from 9.72 to 17, 1.2 thick, turns to the left (seen from above: against the clock)
prof = [(9.72, -1.0), (9.70, -0.10), (9.80, 0.0), (10.4, 0.0), *[(10.4 + 0.7 * n, 0.0) for n in range(1, 9)], (16.5, 0.0), (16.72, -0.02), *fat(16.80, -0.08, 16.70, -1.0, 0.28, 8), (15.5, -1.3), (9.72, -1.0)]
p = arrows(prof, (3, 11), "d9ebff", "b9d6ff", lambda i, j: GOLD if i < 2 else (WHITE if i in (2, 11, 12) else ((PURPLE if (j // 4) % 2 else WHITE) if i < len(prof) - 3 else "5f49b8")))


def bend(p, inner, outer, by):
    """Pushes the middle of the stripes forward, so that they look like arrow heads."""
    d = np.hypot(p.v[:, 0], p.v[:, 1])
    u = np.clip((d - inner) / (outer - inner), 0, 1)
    a = by * (1 - np.abs(2 * u - 1)) * (p.v[:, 2] > np.max(p.v[:, 2]) - 0.01)
    x, y = p.v[:, 0].copy(), p.v[:, 1].copy()
    p.v[:, 0], p.v[:, 1] = x * np.cos(a) - y * np.sin(a), x * np.sin(a) + y * np.cos(a)
    return p


def inside_out(p):
    p.f = [f[::-1] for f in p.f]
    return p


done("whirl_out", [inside_out(bend(p, 10.4, 16.0, 0.20))], reach=1.2, sharp=32)

# inside: from 3.72 to 9.5, its top 1.5 high, turns the other way
prof = [(3.72, 0.5), (3.70, 1.40), (3.80, 1.50), (4.2, 1.50), *[(4.2 + 0.72 * n, 1.50) for n in range(1, 7)], (8.9, 1.50), (9.12, 1.46), *fat(9.20, 1.40, 9.20, 0.75, 0.26, 7), *fat(9.20, 0.75, 9.20, 0.08, 0.26, 7)[1:], (8.8, -0.2), (3.72, 0.5)]
k = 9
p = arrows(prof, (3, k), "ffe6f3", "ffc4e0", lambda i, j: GOLD if i < 2 else (WHITE if i in (2, k, k + 1) else ((HOT if (j // 4) % 2 else WHITE) if i < len(prof) - 3 else "b83a7a")))
done("whirl_in", [inside_out(bend(p, 4.2, 8.52, -0.30))], reach=1.0, sharp=32)

print("TOTAL", total)
export(os.path.abspath(argv[0]))
