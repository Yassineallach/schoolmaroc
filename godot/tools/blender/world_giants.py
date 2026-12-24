"""The biggest things on the courses: the whale, the parcel houses, the snowmen, the wheels of the funfair and the seesaws.
Sizes fit the solid shapes in the scripts. All designs are original.

  blender -b --factory-startup --python tools/blender/world_giants.py -- assets/worlds/giants.glb [names]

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
    total += finish(name, parts, **kw)


def wants(*names):
    return not only or only & set(names)


def spots(v, at, r):
    """How deep each corner lies in the nearest of some round spots: above 0 inside."""
    return np.max([1 - np.linalg.norm(v - np.array(c), axis=1) / (r * k) for c, k in at], 0)


# ================================================================== the whale: its back is the floor, 12.5 m around the middle

BACK, SIDE, LOW, PALE, BELLY = "7db4ff", "4d84f3", "3560cf", "a9d0ff", "fff1dc"
flank = ([-12, -9.5, -7.5, -4.5, -2.4, -1.0, -0.4, 0.5], [8.0, 11.6, 12.75, 13.05, 12.95, 12.62, 12.35, 12.0])


def barrel(x, y, z):
    return smax(np.hypot(x, y) - np.interp(z, *flank), z + 0.12, 0.5)


def head(x, y, z):
    # what stands above the floor is solid, so it keeps the shape the script knows
    return orb(x, y, z, (0, 15.5, -3.2), (8.9, 6.6, 5.4))


def pleats(x, y, z):
    return np.abs(np.cos(x * 1.45)) ** 6 * np.clip((y - 12) / 6, 0, 1) * np.clip((-5.0 - z) / 1.2, 0, 1)


def jaw(x, y, z):
    """The lower lip sticks out: this whale is in a bad mood."""
    j = smax(orb(x, y, z, (0, 14.4, -7.2), (9.9, 9.5, 4.4)), z + 4.00 + 0.014 * x ** 2, 0.7)
    return smax(j, -10.0 - z, 0.5) + 0.07 * pleats(x, y, z)


def stock(x, y, z):
    rump = orb(x, y, z, (0, -5.5, -7.4), (11.6, 11.2, 4.4))
    return smin(rump, stick(x, y, z, (0, -9.0, -6.9), (0, -15.4, -4.9), 4.6, 2.35), 2.6)


def fins(x, y, z):
    ax = np.abs(x)
    h = (z + 5.6 + 0.012 * (ax - 12) ** 2 * 1.6) / 0.30
    f = smin(stick(ax, y, h, (11.6, 4.6, 0), (16.4, 3.0, 0), 2.7, 2.3), stick(ax, y, h, (16.4, 3.0, 0), (20.4, -1.3, 0), 2.3, 1.25), 1.0)
    return f * 0.42


def whale(x, y, z):
    soft = np.interp(z, [-3.4, -0.9], [3.6, 0.25])
    b = smin(barrel(x, y, z), stock(x, y, z), 2.6)
    b = smin(b, fins(x, y, z), 0.9)
    b = smax(b, z + 0.42, 0.12)                             # the mat lies on top
    b = smin(b, head(x, y, z), soft)
    return smax(b, -10.4 - z, 1.0)


if wants("whale"):
    b = thin(clay(whale, (-22.5, -18.5, -9.4), (22.5, 24.5, 2.8), 0.27), 7000)
    cheeks = [((s * 7.9, 17.6, -2.7), 1.0) for s in (-1, 1)]

    def look(v, n):
        x, y, z = v.T
        c = ramp(np.clip((z + 7.6) / 8.4, 0, 1), [(0, LOW), (0.45, SIDE), (1, BACK)])
        f = np.clip((np.abs(x) - 14.0) / 6.0, 0, 1)[:, None]
        c = c * (1 - 0.6 * f) + np.array(rgb(PALE)) * 0.6 * f
        k = np.clip(spots(v, cheeks, 1.9) * 2.2, 0, 1)[:, None] * 0.8
        return c * (1 - k) + np.array(rgb("ff93b8")) * k
    tint(b, look)
    m = thin(clay(jaw, (-11.4, 3.4, -9.4), (11.4, 24.4, -3.0), 0.2), 3000)

    def lip(v, n):
        x, y, z = v.T
        g = pleats(x, y, z)[:, None] * 0.75
        return ramp(np.clip((z + 8.0) / 4.0, 0, 1), [(0, "f3d9c2"), (0.7, BELLY), (1, "fffaf0")]) * (1 - g) + np.array(rgb("dca792")) * g
    tint(m, lip)
    p = [b, m]
    for s in (-1, 1):
        p.append(capsule((s * 2.9, 21.9, -4.7), (s * 3.0, 22.1, -3.55), 0.55, 12, r1=0.36, col="fffdf4"))
        # a socket that holds the eye from behind
        e = np.array((s * 3.4, 14.6, 2.3))
        hood = thin(clay(lambda x, y, z: smax(orb(x, y, z, e, 1.90), -(y - e[1] + 0.25 + 0.10 * (z - e[2])), 0.10), e - 2.3, e + 2.3, 0.16), 760)
        tint(hood, lambda v, n: ramp(np.clip((v[:, 2] - 1.0) / 3.0, 0, 1), [(0, SIDE), (1, BACK)]))
        p.append(hood)
        p.append(ring(1.80, 0.17, 34, 8, col="5f95f7").turn("x", math.pi / 2 - 0.10).move(e[0], e[1] - 0.24, e[2]))
        d = np.array((-s * 0.17, -1.0, 0.05))
        d /= np.linalg.norm(d)
        p.append(ball(1.79, 34, 20, col=WHITE).move(*e))
        for r, k, c in ((1.12, 1.44, "1fb6c9"), (0.96, 1.555, "35dcc9"), (0.70, 1.70, INK)):         # iris and pupil lie on the ball
            p.append(ball(1.0, 26, 10, col=c).size(r, r, 0.20 if c != INK else 0.16).aim(d).move(*(e + d * k)))
        p.append(ball(0.24, 10, 6, col=WHITE).move(*(e + d * 1.80 + np.array((0.30, 0, 0.33)))))
        p.append(ball(0.12, 8, 5, col=WHITE).move(*(e + d * 1.82 + np.array((-0.26, 0, -0.28)))))
    done("whale", p, reach=3.0, sharp=50, dark=0.5)

# the mat on its back: a padded rim, two belts with buckles, and coloured rings that lie on the floor of the script
if wants("whale_mat"):
    n = 44
    p = puffs(circle(12.62, n, -0.36), 0.56, cols=("ff5f7e", CREAM), sides=10, steps=5, thin=0.80)
    p.append(ring(12.28, 0.13, 88, 6, col=GOLD).move(0, 0, -0.10))
    flat = lambda r0, r1, z, col, seg=88: lathe([(r1, z - 0.05), (r1 - 0.02, z), (r0 + 0.02, z), (r0, z - 0.05)], seg, col=col)
    p.append(flat(10.95, 11.75, 0.016, lambda i, j: "ff7d95" if (j // 4) % 2 else "fff0dc"))
    p.append(flat(3.55, 3.95, 0.016, lambda i, j: GOLD if (j // 4) % 2 else "fff6df"))                   # this far the spout throws
    for i in range(11):
        a = math.tau * (i + 0.5) / 11
        p.append(slab(star(0.92, 0.5), 0.03, 0.0, 1, col=["ffd95e", "ffffff"][i % 2] if i < 10 else "ffd95e").turn("x", -math.pi / 2).turn("z", a - math.pi / 2).move(7.5 * math.cos(a), 7.5 * math.sin(a), 0.004))
    # the blowhole
    p += puffs(circle(1.52, 12, 0.0), 0.24, cols=("4f86f2", "8dbcff"), sides=8, steps=4, thin=0.8, squash=0.75)
    p.append(lathe([(1.42, 0.03), (1.10, 0.012), (0, 0.010)], 26, col=lambda i, j: "2c4a9c" if i == 0 else "1c2f6e"))
    for a in (0.40, math.pi - 0.40, math.pi + 0.40, -0.40):
        zs = np.linspace(-0.45, -9.0, 13)
        v, f, c = [], [], []
        prof = [(-0.062, 0.0), (-0.062, 0.13), (-0.044, 0.19), (0.044, 0.19), (0.062, 0.13), (0.062, 0.0)]
        for z in zs:
            r = np.interp(z, *flank)
            for w, h in prof:
                v.append(((r + h) * math.cos(a + w), (r + h) * math.sin(a + w), z))
        m = len(prof)
        for i in range(len(zs) - 1):
            for j in range(m - 1):
                f.append((i * m + j, (i + 1) * m + j, (i + 1) * m + j + 1, i * m + j + 1))
                c.append("ff5f7e" if j == 2 else "ffd6b8")
        p.append(Part(v, f, c))
        r = np.interp(-2.6, *flank)
        p += [q.turn("y", math.pi / 2).turn("z", a).move((r + 0.12) * math.cos(a), (r + 0.12) * math.sin(a), -2.6) for q in button(1.02, 0.34)]
    g = np.random.default_rng(11)
    for i in range(30):                                    # freckles on the flanks and the forehead
        if i < 20:
            a, z = math.tau * (i + g.uniform(0.1, 0.9)) / 20, g.uniform(-5.6, -1.7)
            r = np.interp(z, *flank)
            c, o = np.array((r * math.cos(a), r * math.sin(a), z)), np.array((math.cos(a), math.sin(a), 0.0))
        else:
            a, q = math.pi * (i - 19.5) / 10, g.uniform(0.25, 0.85)
            o = np.array((q * math.cos(a), q * math.sin(a), math.sqrt(1 - q * q)))
            c = np.array((0, 15.5, -3.2)) + o * (8.9, 6.6, 5.4)
            o = o / np.array((8.9, 6.6, 5.4))
        if abs(math.sin(a)) > 0.93 and i < 20 or min(abs((a - w + math.pi) % math.tau - math.pi) for w in (0.40, math.pi - 0.40, math.pi + 0.40, -0.40)) < 0.1 and i < 20:
            continue
        if abs(float(whale(*[np.array([w]) for w in c])[0])) > 0.05:
            continue                                       # only where the skin really is
        r = g.uniform(0.26, 0.62)
        p.append(lathe([(r, -0.06), (r * 0.94, 0.035), (r * 0.6, 0.06), (0, 0.065)], 14, col=PALE).aim(o / np.linalg.norm(o)).move(*c))
    # barnacles in little families
    for a, z, big in ((0.42, -3.0, 0.5), (0.47, -3.9, 0.36), (0.36, -4.0, 0.30), (2.62, -4.4, 0.48), (2.55, -3.5, 0.34), (3.75, -2.7, 0.46), (3.84, -3.5, 0.33), (-0.62, -4.4, 0.5), (-0.54, -3.6, 0.32)):
        r = np.interp(z, *flank)
        if float(whale(np.array([r * math.cos(a)]), np.array([r * math.sin(a)]), np.array([z]))[0]) < -0.05:
            continue
        o = np.array((math.cos(a), math.sin(a), 0.12))
        p.append(lathe([(big * 1.15, -0.12), (big * 0.95, big * 0.4), (big * 0.62, big * 0.78), (big * 0.50, big * 0.80), (big * 0.40, big * 0.62), (0, big * 0.45)], 11, col=lambda i, j: "8c7fb8" if i > 3 else ("fff3dc" if j % 2 else "f1dccb")).aim(o / np.linalg.norm(o)).move(r * math.cos(a), r * math.sin(a), z))
    done("whale_mat", p, reach=1.0, sharp=45)

if wants("whale_brow"):
    pts = [(-1.50, 0.10, -0.16), (-0.8, 0.0, 0.10), (0.0, -0.05, 0.18), (0.8, 0.0, 0.10), (1.50, 0.10, -0.16)]
    b = sweep(curve(pts, 15), [0.22 + 0.22 * math.sin(math.pi * u) ** 0.8 for u in np.linspace(0, 1, 15)], 14, col="2f55c2").size(1, 1.25, 0.82)
    done("whale_brow", [b, ball(0.22, 14, 9, col="2f55c2").size(1, 1.25, 0.82).move(-1.50, 0.125, -0.131), ball(0.22, 14, 9, col="2f55c2").size(1, 1.25, 0.82).move(1.50, 0.125, -0.131)], reach=0.6)

# the tail turns around its root, 15.5 m behind the middle
if wants("whale_tail"):
    def fluke(x, y, z):
        ax = np.abs(x)
        h = (z - 1.55 - 0.028 * ax ** 2) / 0.31
        lobe = smin(stick(ax, y, h, (0.7, -7.6, 0), (4.4, -9.6, 0), 1.9, 1.85), stick(ax, y, h, (4.4, -9.6, 0), (7.5, -12.0, 0), 1.85, 0.85), 0.7)
        s = smin(stick(x, y, z, (0, 1.4, -0.3), (0, -4.2, 0.65), 2.35, 1.35), stick(x, y, z, (0, -4.2, 0.65), (0, -7.6, 1.5), 1.35, 0.85), 0.8)
        return smin(s, lobe * 0.40, 0.9)
    b = thin(clay(fluke, (-9.0, -14.2, -3.0), (9.0, 4.2, 4.6), 0.17), 2600)

    def look(v, n):
        x, y, z = v.T
        c = ramp(np.clip(n[:, 2] * 0.5 + 0.5, 0, 1), [(0, SIDE), (0.5, SIDE), (1, "6ca4fb")])
        k = np.clip((np.abs(x) - 3.4) / 4.4, 0, 1)[:, None] ** 1.3
        return c * (1 - k) + np.array(rgb("c4e0ff")) * k
    done("whale_tail", [tint(b, look)], reach=1.6, sharp=70)

# the water it blows, 9 m high, and the wave its tail sends across the floor (it runs towards +y)
if wants("whale_spout"):
    def jet(x, y, z):
        a, q = np.arctan2(y, x), np.hypot(x, y)
        s = q - np.interp(z, [-4.6, -3.7, 0, 2.4, 3.4], [1.65, 1.10, 1.02, 1.35, 1.9]) - 0.13 * np.sin(a * 6 + z * 1.1)
        s = smax(smax(s, z - 3.5, 0.5), -4.6 - z, 0.2)
        # it opens like an umbrella and falls down in tongues
        roof = np.abs(np.hypot((q - 1.75) / 1.05, (z - 1.75) / 1.15) - 1.95) - 0.42 - 0.12 * np.cos(a * 11)
        roof = smax(roof, 1.3 - q, 0.5)
        roof = smax(roof, 0.75 + 1.25 * np.abs(np.sin(a * 5.5)) + 0.35 * np.sin(a * 3) - z, 0.45)
        return smin(s, roof, 0.7)
    b = thin(clay(jet, (-4.7, -4.7, -4.7), (4.7, 4.7, 4.9), 0.16), 4200)
    tint(b, lambda v, n: ramp(np.clip(0.10 + (v[:, 2] + 4.6) / 11 + 0.35 * (np.hypot(v[:, 0], v[:, 1]) > 2.6) + 0.16 * np.sin(np.arctan2(v[:, 1], v[:, 0]) * 6 + v[:, 2] * 1.1), 0, 1), [(0, "43b6f5"), (0.5, "8fe0ff"), (0.85, "f4fdff"), (1, "ffffff")]))
    g = np.random.default_rng(4)
    p = [b] + [ball(g.uniform(0.16, 0.34), 9, 6, col="e6faff").move(math.cos(a) * r, math.sin(a) * r, h) for a, r, h in zip(g.uniform(0, 6.28, 16), g.uniform(2.6, 4.0, 16), g.uniform(-1.6, 4.4, 16))]
    done("whale_spout", p, reach=1.2, sharp=80)

if wants("whale_wave"):
    def wave(x, y, z):
        lump = 0.10 * np.sin(x * 2.3) + 0.07 * np.sin(x * 3.9 + 1.0)
        end = np.clip((np.abs(x) - 10.5) / 2.6, 0, 1) ** 2
        base = np.hypot((y + 0.35) / 1.25, (z - 0.05) / 0.85) - 0.80 + 0.6 * end
        curl = np.hypot(y - 0.12 - 0.5 * lump, z - 0.66) - 0.36 - lump * 0.5 + 0.5 * end
        return smax(smin(base, curl, 0.35), -0.25 - z, 0.05) * 0.8
    b = thin(clay(wave, (-13.4, -1.6, -0.3), (13.4, 1.0, 1.4), 0.12), 3000)

    def look(v, n):
        x, y, z = v.T
        return ramp(np.clip(z + 0.30 * y + 0.05 * np.sin(x * 2.3), 0, 1), [(0, "2fa5ee"), (0.35, "6fd0ff"), (0.62, "dff6ff"), (0.75, "ffffff")])
    tint(b, look)
    g = np.random.default_rng(8)
    p = [b] + [ball(g.uniform(0.12, 0.26), 8, 5, col=WHITE).move(x, 0.30 + g.uniform(-0.18, 0.18), 0.92 + g.uniform(-0.12, 0.10)) for x in np.linspace(-10.6, 10.6, 34)]
    done("whale_wave", p, reach=0.6, sharp=80)

# its cheerful cousin, who lifts up the winner: 12 m wide, the back at z = 3, looks towards -y
if wants("whale_glad"):
    mid, egg = np.array((0, 1.2, -1.4)), np.array((5.8, 6.1, 4.4))

    def on(x, z, out=0.0):
        """The place on its face at x, z."""
        q = np.array((x, 0, z)) - mid
        n = np.array((q[0] / egg[0], -math.sqrt(1 - (q[0] / egg[0]) ** 2 - (q[2] / egg[2]) ** 2), q[2] / egg[2]))
        o = n / egg
        return mid + n * egg + o / np.linalg.norm(o) * out, o / np.linalg.norm(o)

    def glad(x, y, z):
        ax = np.abs(x)
        s = orb(x, y, z, mid, tuple(egg))
        tail = smin(stick(x, y, z, (0, 5.6, -1.8), (0, 8.6, 0.0), 2.5, 1.35), stick(x, y, z, (0, 8.6, 0.0), (0, 9.4, 2.7), 1.35, 0.55), 1.0)
        h = (y - 9.4 - 0.10 * (z - 2.7)) / 0.30                # the flukes stand up and open like a heart
        lobe = smin(stick(ax, h, z, (0.35, 0, 2.7), (2.0, 0, 3.9), 0.95, 1.10), stick(ax, h, z, (2.0, 0, 3.9), (3.9, 0, 4.3), 1.10, 0.45), 0.5)
        k = (z + 0.35 + 0.06 * (ax - 5) ** 2 - 0.35 * np.clip(ax - 7.4, 0, 3)) / 0.30
        fin = smin(stick(ax, y, k, (5.0, 0.2, 0), (7.4, 1.2, 0), 1.35, 1.25), stick(ax, y, k, (7.4, 1.2, 0), (9.2, 2.9, 0), 1.25, 0.6), 0.6)
        return smin(smin(smin(s, tail, 1.8), lobe * 0.42, 0.6), fin * 0.42, 0.6)

    def throat(x, y, z):
        return orb(x, y, z, (0, 0.75, -2.55), (5.45, 5.95, 3.2)) + 0.05 * np.abs(np.cos(x * 2.1)) ** 6 * (y < 0)
    b = thin(clay(glad, (-10.2, -5.4, -6.0), (10.2, 11.0, 5.8), 0.17), 5200)
    cheeks = [(on(s * 4.0, -0.35)[0], 1.0) for s in (-1, 1)]

    def look(v, n):
        x, y, z = v.T
        c = ramp(np.clip((z + 3.0) / 6.0, 0, 1), [(0, LOW), (0.4, SIDE), (1, BACK)])
        f = np.clip(np.maximum((np.abs(x) - 6.6) / 2.4, (z - 3.0) * (y > 8) / 1.6), 0, 1)[:, None]
        c = c * (1 - 0.6 * f) + np.array(rgb(PALE)) * 0.6 * f
        k = np.clip(spots(v, cheeks, 0.95) * 2.4, 0, 1)[:, None] * 0.85
        return c * (1 - k) + np.array(rgb("ff93b8")) * k
    tint(b, look)
    m = thin(clay(throat, (-5.8, -5.6, -5.9), (5.8, 7.0, 0.8), 0.17), 2200)
    tint(m, lambda v, n: pick((np.abs(np.cos(v[:, 0] * 2.1)) ** 6 > 0.35) & (v[:, 1] < 0), paint("e9c3ab", len(v)), ramp(np.clip((v[:, 2] + 4.5) / 4.0, 0, 1), [(0, "f3d9c2"), (1, "fffaf0")])))
    p = [b, m]
    p.append(sweep([on(x, -0.72 + 0.20 * x * x, 0.02)[0] for x in np.linspace(-1.7, 1.7, 17)], [0.10 + 0.035 * math.sin(math.pi * u) for u in np.linspace(0, 1, 17)], 9, col="27407f"))
    for s in (-1, 1):
        p.append(ball(0.17, 10, 6, col="27407f").move(*on(s * 1.7, -0.72 + 0.20 * 1.7 ** 2, 0.02)[0]))
        e = np.array((s * 2.75, -3.62, 0.35))
        p += [ball(0.78, 24, 14, col=WHITE).size(1, 0.70, 1.12).move(*e), ball(0.56, 20, 10, col="1fb6c9").size(1, 0.30, 1.14).move(e[0] - s * 0.04, e[1] - 0.44, e[2] + 0.02), ball(0.44, 18, 10, col=INK).size(1, 0.30, 1.15).move(e[0] - s * 0.05, e[1] - 0.52, e[2] + 0.03), ball(0.15, 9, 6, col=WHITE).move(e[0] - s * 0.05 + 0.16, e[1] - 0.63, e[2] + 0.26), ball(0.07, 7, 4, col=WHITE).move(e[0] - s * 0.05 - 0.14, e[1] - 0.63, e[2] - 0.18)]
    g = np.random.default_rng(6)
    for i in range(15):                                      # freckles over the forehead and the back
        a, q = i * 2.4, 0.30 + 0.042 * i
        n = np.array((q * math.cos(a), q * math.sin(a), math.sqrt(1 - q * q)))
        o = n / egg
        r = g.uniform(0.16, 0.36)
        if math.hypot(*(n * egg)[:2]) > 1.7:
            p.append(lathe([(r, -0.05), (r * 0.94, 0.025), (r * 0.6, 0.045), (0, 0.05)], 13, col=PALE).aim(o / np.linalg.norm(o)).move(*(mid + n * egg)))
    p += [q.move(0, 0, 2.96) for q in puffs(circle(1.05, 12), 0.22, cols=("4f86f2", "a9d0ff"), sides=8, steps=4, thin=0.8, squash=0.85)]
    p.append(lathe([(1.0, 3.02), (0.8, 2.99), (0, 2.99)], 22, col="1c2f6e"))
    done("whale_glad", p, reach=1.4, sharp=60)

# ================================================================== a house for parcels: walls 4 x 3.5 m, a square roof up to 4.8 m

def arch(w, h, n=11):
    return [(-w, 0), (w, 0), (w, h)] + [(w * math.cos(t), h + w * math.sin(t)) for t in np.linspace(0, math.pi, n)][1:-1] + [(-w, h)]


def window(w, h, glass="ffe6a0"):
    """An arched window with a frame and a cross, standing on z = 0 and looking towards -y."""
    q = [slab(arch(w + 0.11, h), 0.16, 0.05, 1, col=CREAM).move(0, 0, -0.10), slab(arch(w, h), 0.20, 0.02, 1, col=glass)]
    return q + [box(0.07, 0.24, h + w - 0.02, 0.02, 1, col=CREAM).move(0, 0, (h + w) / 2), box(2 * w, 0.24, 0.07, 0.02, 1, col=CREAM).move(0, 0, h * 0.72)]


def snowy(c, r, seg=9):
    return ball(1.0, seg, 6, col="f4f8ff").size(*r).move(*c)


def letter(w, h):
    """An envelope with a heart for a seal, looking towards -y."""
    q = [box(w, 0.12, h, 0.05, 1, col="fffdf6")]
    for s in (-1, 1):
        q.append(sweep([(s * w * 0.46, -0.07, h * 0.42), (0, -0.09, -h * 0.02)], 0.022, 6, col="d9c4b4"))
        q.append(ball(0.105, 10, 6, col="ff4d6d").size(1, 0.55, 1).move(s * 0.062, -0.10, 0.03))
    return q + [lathe([(0, -0.17), (0.15, 0.0), (0, 0.02)], 10, col="ff4d6d").size(1, 0.42, 1).move(0, -0.10, 0.02)]


ROW, TILE = 0.44, 0.66


def tiles(x, y, z):
    """Rows of shingles with round ends; each row lies over the one below it."""
    k = 2.45 - (z - 2.70) * 0.945
    ax, ay = np.abs(x), np.abs(y)
    u, s = np.where(ax > ay, y, x), (z - 2.70) / ROW
    end = lambda n: n + 0.42 * np.abs(2 * np.mod(u / TILE + 0.5 * np.mod(n, 2), 1.0) - 1) ** 2.4        # where row n begins
    n = np.floor(s)
    e = end(n)
    down = np.where(s < e, s - end(n - 1), s - e)
    lift = 0.13 * np.clip(1 - down / 1.42, 0, 1)
    return (smax(ax, ay, 0.30) + 0.05 - k) * 0.727 - lift


def roof(x, y, z):
    s = smax(tiles(x, y, z), smax(2.66 - z, z - 4.80, 0.05), 0.10)
    eave = smax(np.abs(smax(np.abs(x), np.abs(y), 0.35) - 2.33) - 0.13, np.abs(z - 2.66) - 0.13, 0.12)
    return np.minimum(s, eave)


def snow_on(x, y, z):
    """The heap of snow on top, running down in tongues."""
    a = np.arctan2(y, x)
    k = 2.45 - (z - 2.70) * 0.945
    low = 3.92 + 0.30 * np.sin(a * 5 + 0.6) + 0.17 * np.sin(a * 9 + 2.0)
    return smax((smax(np.abs(x), np.abs(y), 0.6) - k) * 0.727 - 0.15, smax(low - z, z - 4.98, 0.3), 0.22)


if wants("post_house"):
    def walls(x, y, z):
        w = 1.93 - 0.05 * np.cos((z - 1.5) * 1.3)
        a = np.abs(x) - w, np.abs(y) - w + 0.29
        return smax(smax(a[0], a[1], 0.55), smax(0.1 - z, z - 3.0, 0.1), 0.1)
    b = thin(clay(walls, (-2.3, -2.0, 0.0), (2.3, 2.0, 3.1), 0.12), 900)
    tint(b, lambda v, n: ramp(np.clip(v[:, 2] / 3, 0, 1), [(0, "f2dcc6"), (0.5, "fff3df"), (1, "fffaf0")]))
    p = [b]
    g = np.random.default_rng(3)
    rim = [(x, -1.62) for x in np.linspace(-1.8, 1.8, 9) if abs(x) > 0.95] + [(x, 1.62) for x in np.linspace(-1.8, 1.8, 9)] + [(s * 1.90, y) for s in (-1, 1) for y in np.linspace(-1.35, 1.35, 6)]
    for i, (x, y) in enumerate(rim):                       # a foot of round stones
        p.append(ball(1.0, 9, 6, col=["b9aee0", "cfc6ee", "a398d2"][i % 3]).size(0.27 if abs(y) > 1.6 else 0.16, 0.15 if abs(y) > 1.6 else 0.29, g.uniform(0.21, 0.28)).move(x, y, 0.20))
    for sx in (-1, 1):
        for sy in (-1, 1):                                 # corner posts with a cushion at both ends
            p += [capsule((sx * 1.84, sy * 1.55, 0.35), (sx * 1.84, sy * 1.55, 2.62), 0.17, 10, col=WHITE, dye=1.0), ball(0.23, 10, 6, col=CREAM).size(1, 1, 0.7).move(sx * 1.84, sy * 1.55, 0.42), ball(0.23, 10, 6, col=CREAM).size(1, 1, 0.7).move(sx * 1.84, sy * 1.55, 2.50)]
    # the door, big enough for a parcel, with a flap for letters
    p += [slab(arch(0.80, 1.22), 0.24, 0.08, 2, col=CREAM).move(0, -1.66, 0.20), slab(arch(0.62, 1.20), 0.36, 0.09, 2, col="f2f2f2", dye=1.0).move(0, -1.66, 0.20)]
    p += [ring(0.24, 0.055, 18, 7, col=GOLD).turn("x", math.pi / 2).move(0, -1.86, 1.52), ball(0.23, 14, 7, col="ffe6a0").size(1, 0.25, 1).move(0, -1.85, 1.52)]
    p += [box(0.66, 0.10, 0.25, 0.05, 1, col=GOLD).move(0, -1.86, 0.94), box(0.50, 0.12, 0.09, 0.02, 1, col="5a3a7a").move(0, -1.87, 0.94), ball(0.085, 9, 6, col=GOLD).move(0.45, -1.90, 1.20)]
    p += [box(1.8, 0.72, 0.24, 0.10, 2, col="cfc6ee").move(0, -1.92, 0.12), snowy((-0.72, -2.05, 0.23), (0.20, 0.16, 0.08))]
    for i in range(7):                                     # a striped awning
        x = (i - 3) * 0.27
        p.append(lathe([(0.135, -0.36), (0.135, -0.28), (0.135, 0.40), (0.0, 0.42)], 10, col=WHITE, dye=float(i % 2 == 0)).size(1, 0.30, 1).turn("x", -0.98).move(x, -1.98, 2.34))
    for s in (-1, 1):
        q = window(0.29, 0.62)
        q += [box(0.80, 0.28, 0.22, 0.08, 1, col=WHITE, dye=1.0).move(0, -0.12, -0.20), snowy((0, -0.12, -0.08), (0.36, 0.13, 0.08))]
        q += [ball(0.11, 8, 5, col=["ff7ab8", GOLD, "ffffff"][k]).move((k - 1) * 0.24, -0.14, 0.02) for k in range(3)]
        p += [t.move(s * 1.26, -1.66, 1.36) for t in q]
    # the back: two windows and the sign of the post, because everybody sees it from there at the start
    for s in (-1, 1):
        p += [t.turn("z", math.pi).move(s * 1.32, 1.66, 1.42) for t in window(0.27, 0.55)]
    p += [t.turn("z", math.pi).move(0, 1.72, 1.62) for t in [lathe([(0.70, -0.06), (0.74, 0.02), (0.70, 0.10), (0.60, 0.13), (0.55, 0.09), (0, 0.09)], 28, col=lambda i, j: GOLD if i < 4 else WHITE, dye=lambda i, j: 0.0 if i < 4 else 1.0).turn("x", math.pi / 2), *[t.move(0, -0.13, 0) for t in letter(0.78, 0.52)]]]
    for s in (-1, 1):                                      # a round window on each side, over a pile of logs
        q = [ring(0.42, 0.10, 22, 8, col=WHITE, dye=1.0).turn("x", math.pi / 2), ball(0.42, 18, 8, col="ffe6a0").size(1, 0.2, 1), box(0.07, 0.22, 0.80, 0.02, 1, col=CREAM), box(0.80, 0.22, 0.07, 0.02, 1, col=CREAM)]
        p += [t.turn("z", s * math.pi / 2).move(s * 1.89, 0.1, 1.86) for t in q]
        for i, (y, h) in enumerate(((-0.42, 0.18), (0.0, 0.18), (0.42, 0.18), (-0.21, 0.50), (0.21, 0.50), (0.0, 0.80))):
            p.append(lathe([(0, -0.13), (0.15, -0.13), (0.19, -0.10), (0.19, 0.10), (0.15, 0.13), (0, 0.13)], 11, col=lambda i, j: "ffdca8" if i in (0, 4) else "a9683e").turn("y", math.pi / 2).move(s * 1.98, y + 0.1, h))
    b = thin(clay(roof, (-2.75, -2.75, 2.45), (2.75, 2.75, 4.9), 0.05), 5200)
    tint(b, lambda v, n: (np.repeat((0.84 + 0.16 * np.clip((v[:, 2] - 2.6) / 1.7, 0, 1) - 0.10 * (n[:, 2] < 0.35))[:, None], 3, 1), np.ones(len(v))))
    c = thin(clay(snow_on, (-1.7, -1.7, 3.3), (1.7, 1.7, 5.1), 0.09), 900)
    tint(c, lambda v, n: ramp(np.clip(n[:, 2] * 0.6 + 0.35, 0, 1), [(0, "b9d0ff"), (0.6, "ecf3ff"), (1, "ffffff")]))
    p += [b, c]
    # a chimney at the back right
    p += [box(0.56, 0.56, 1.7, 0.09, 1, col="e0896a").move(1.25, 1.0, 3.75), box(0.70, 0.70, 0.18, 0.06, 1, col="b9654c").move(1.25, 1.0, 4.60), snowy((1.25, 1.0, 4.70), (0.33, 0.33, 0.13), 12)]
    p += [box(0.20, 0.58, 0.11, 0.03, 1, col="f3a988").move(1.25 + dx, 1.0, h) for dx, h in ((-0.12, 3.6), (0.14, 3.9), (-0.10, 4.22))]
    p.append(lathe([(0.17, 4.75), (0.20, 4.90), (0.12, 5.0), (0.10, 5.25)], 12, col=GOLD))
    done("post_house", p, reach=1.2, sharp=50)

# The four signs, about 1.7 m; the parcels carry them too
TONES = {"ball": "ff4d5e", "box": "3f8cff", "cone": "ffc928", "ring": "35c98a"}


def sign(kind):
    c = TONES[kind]
    if kind == "ball":
        # soft wedges in two reds, a cream cap at both ends and a bobble on top
        b = ball(0.85, 32, 16, col=lambda i, j: "fff6ea" if i < 3 or i > 12 else (c if (j // 4) % 2 else "ff7f86"))
        b.warp(lambda v: v * np.array([1 - 0.05 * (1 - min(1.0, abs(math.sin(math.atan2(y, x) * 4)) * 2.2)) ** 2 * min(1.0, math.hypot(x, y) * 1.4) for x, y, _z in v])[:, None])
        return [b, ball(0.16, 12, 8, col=c).move(0, 0, 0.90)]
    if kind == "box":
        q = [box(1.445, 1.445, 1.445, 0.24, 3, col=c)]
        for t in (0, 1, 2):
            w = [slab(star(0.40, 0.55), 0.07, 0.02, 1, col="fff6ea").move(0, s * 0.735, 0) for s in (-1, 1)]
            q += [x if t == 0 else (x.turn("z", math.pi / 2) if t == 1 else x.turn("x", math.pi / 2)) for x in w]
        return q
    if kind == "cone":
        n = 5
        prof, col = [(0, -0.85), (0.80, -0.85), (0.93, -0.80)], [c, "f0a81e"]
        for k in range(n):
            a, b = k / n, (k + 1) / n
            prof += [(0.93 - 0.86 * (a * 0.7 + b * 0.3) + 0.045, -0.80 + 1.62 * (a * 0.7 + b * 0.3)), (0.93 - 0.86 * (a * 0.2 + b * 0.8) + 0.03, -0.80 + 1.62 * (a * 0.2 + b * 0.8)), (0.93 - 0.86 * b, -0.80 + 1.62 * b)]
            col += [("fff6ea" if k % 2 else c)] * 3
        return [lathe(prof + [(0, 0.86)], 26, col=lambda i, j: (col + [c])[min(i, len(col))])]
    return puffs([(math.cos(math.tau * i / 12) * 0.70, 0, math.sin(math.tau * i / 12) * 0.70) for i in range(12)], 0.30, up=(0, 1, 0), cols=(c, c, "fff6ea"), sides=12, steps=5, thin=0.86)


for kind in TONES:
    if wants("sign_" + kind):
        done("sign_" + kind, sign(kind), reach=0.4, sharp=45)
for kind in [*TONES, "gold"]:
    if wants("parcel_" + kind):
        gold = kind == "gold"
        c = "ffb91f" if gold else TONES[kind]
        w, h = 1.05, 0.85
        p = [box(w, w, h, 0.13, 2, col="ffe08a" if gold else "eebd84")]
        p += [box(w + 0.05, 0.27, h + 0.05, 0.10, 2, col="fff3b0" if gold else c), box(0.27, w + 0.05, h + 0.05, 0.10, 2, col="fff3b0" if gold else c)]
        for s in (-1, 1):                                  # a stamp and an address on two sides
            q = [box(0.26, 0.03, 0.22, 0.01, 1, col="fffaf0").move(-0.32, -w / 2 - 0.005, 0.20), box(0.17, 0.04, 0.13, 0.01, 1, col="7fc4ff").move(-0.32, -w / 2 - 0.008, 0.20), box(0.26, 0.03, 0.035, 0.01, 1, col="b98a5a").move(0.32, -w / 2 - 0.003, -0.14), box(0.20, 0.03, 0.035, 0.01, 1, col="b98a5a").move(0.35, -w / 2 - 0.003, -0.23)]
            p += [t if s < 0 else t.turn("z", math.pi) for t in q]
        if gold:
            p.append(pillow_star(0.52, 0.34, 0.55, col=GOLD).move(0, 0, 0.90))
            p += [ball(0.07, 7, 5, col="fff6d0").move(x * 0.46, y * 0.46, 0.45) for x in (-1, 1) for y in (-1, 1)]
        else:
            p += [q.size(0.353).move(0, 0, 0.76) for q in sign(kind)]
        done("parcel_" + kind, p, reach=0.5, sharp=45)

# ================================================================== three snowmen to hide behind; they look towards -y

if wants("snow_hat", "snow_bobble", "snow_bucket"):
    def body(x, y, z):
        s = smin(smax(orb(x, y, z, (0, 0, 0.75), 1.045), -0.35 - z, 0.1), orb(x, y, z, (0, 0, 2.0), 0.715), 0.10)
        ax = np.abs(x)
        arm = stick(ax, y, z, (0.80, -0.12, 1.28), (1.10, -0.52, 0.98), 0.22, 0.19)
        return smin(s, arm, 0.14) - 0.012 * waves(x, y, z, 0.6, 2, 6)

    def snowman(name, wool, wool2, hat, mood):
        b = thin(clay(body, (-1.5, -1.3, -0.5), (1.5, 1.3, 2.9), 0.08), 1500)
        tint(b, lambda v, n: ramp(np.clip(n[:, 2] * 0.5 + 0.5, 0, 1), [(0, "a9c4fb"), (0.55, "e6efff"), (1, "ffffff")]))
        p = [b]
        # a knitted scarf: two twisted rolls, with fringes at its end
        for h, r in ((1.41, 0.65), (1.565, 0.61)):
            k = ring(r, 0.135, 40, 8, col=lambda i, j: wool if (i // 4) % 2 else wool2)
            k.warp(lambda v: v * np.array([1 + 0.018 * math.sin(math.atan2(y, x) * 20) for x, y, _z in v])[:, None])
            p.append(k.turn("y", 0.05).move(0, 0, h))
        for x, long, a, out in ((0.45, 0.78, -0.44, -0.73), (0.70, 0.60, -0.36, -0.56)):
            t = [box(0.27, 0.13, long / 4 + 0.03, 0.05, 1, col=wool if i % 2 else wool2).move(0, 0, -long / 4 * (i + 0.5)) for i in range(4)]
            t += [capsule((d, 0, -long), (d * 1.15, 0, -long - 0.13), 0.035, 6, col=wool) for d in (-0.09, 0, 0.09)]
            p += [q.turn("x", a).move(x, out, 1.46) for q in t]
        p.append(sweep([(0, -0.62, 2.10), (0.01, -0.88, 2.12), (0.03, -1.10, 2.10), (0.04, -1.27, 2.05)], [0.155, 0.125, 0.085, 0.03], 11, col=lambda i, j: "ff8c42"))
        p += [ring(q, 0.012, 14, 5, col="e06a26").aim((0.02, -1, 0.02)).move(0.01, y, 2.11) for q, y in ((0.128, -0.80), (0.105, -0.95))]
        for s in (-1, 1):
            p += [ball(0.115, 12, 8, col=INK).size(0.85, 0.6, 1.35).move(s * 0.25, -0.625, 2.24), ball(0.035, 6, 4, col=WHITE).move(s * 0.25 + 0.035, -0.70, 2.31), ball(0.12, 10, 6, col="ffaac8").size(1.2, 0.4, 0.8).move(s * 0.45, -0.545, 1.97)]
            p += [ball(0.26, 14, 9, col=wool).size(1, 1, 0.95).move(s * 1.13, -0.58, 0.93), ball(0.11, 8, 6, col=wool).move(s * 0.96, -0.74, 1.05), ring(0.185, 0.07, 16, 7, col=wool2).aim((s * 0.55, -0.72, -0.5)).move(s * 1.04, -0.45, 1.05)]
        for i in range(5):                                 # a smile of coal, each a little different
            a = (i - 2) * 0.40 + mood
            h = 2.06 - 0.21 * math.cos(a)
            x = 0.36 * math.sin(a)
            p.append(ball(0.045, 8, 5, col=INK).move(x, -math.sqrt(0.715 ** 2 - x * x - (h - 2.0) ** 2), h))
        p += [t.turn("x", -0.22 + 0.36 * k).move(0, -1.035 * math.cos(0.42 - 0.45 * k), 0.75 + 1.035 * math.sin(0.42 - 0.45 * k)) for k in range(3) for t in [lathe([(0.10, -0.02), (0.11, 0.03), (0.08, 0.06), (0.05, 0.045), (0, 0.045)], 12, col=INK).turn("x", math.pi / 2)]]
        done(name, p + hat, reach=0.45, sharp=55)

    plum = "8b5cf6"
    felt = lathe([(0.40, 2.50), (0.60, 2.50), (0.66, 2.545), (0.665, 2.60), (0.60, 2.645), (0.45, 2.65), (0.415, 2.70), (0.42, 2.88), (0.44, 3.02), (0.455, 3.10), (0.42, 3.16), (0.32, 3.165), (0.20, 3.12), (0, 3.115)], 28, col=lambda i, j: GOLD if 5 <= i <= 6 else plum)
    flower = [ball(0.075, 8, 5, col="ffffff").move(0.44 * math.cos(-1.1) + 0.085 * math.cos(b) * 0.9, 0.44 * math.sin(-1.1) - 0.03 + 0.085 * math.cos(b) * 0.4, 2.80 + 0.095 * math.sin(b)) for b in np.linspace(0, math.tau, 6)[:-1]] + [ball(0.06, 8, 5, col="ff7ab8").move(0.44 * math.cos(-1.1) + 0.01, 0.44 * math.sin(-1.1) - 0.07, 2.80)]
    snowman("snow_hat", "ff3d8b", "ffd0e2", [felt, *flower, snowy((-0.1, 0.05, 3.15), (0.30, 0.28, 0.07), 12)], 0.12)

    teal, cream = "19b5b0", "fff3dc"
    knit = lathe([(0.70, 2.26), (0.77, 2.24), (0.81, 2.32), (0.81, 2.42), (0.75, 2.49)] + [(0.745 * math.cos(t), 2.42 + 0.50 * math.sin(t)) for t in np.linspace(0.14, math.pi / 2, 9)], 40, col=lambda i, j: cream if i < 4 else (teal if i not in (7, 8) else ("ff8c42" if (j // 2) % 2 else cream)))
    rib = 1 + 0.012 * np.cos(np.arctan2(knit.v[:, 1], knit.v[:, 0]) * 20)
    knit.v = np.column_stack([knit.v[:, 0] * rib, knit.v[:, 1] * rib, knit.v[:, 2] - 0.24 * knit.v[:, 1]])          # pushed back from the eyes
    pom = thin(clay(lambda x, y, z: orb(x, y, z, (0, 0.02, 3.09), 0.25) - 0.035 * waves(x, y, z, 0.18, 5, 6), (-0.35, -0.35, 2.75), (0.35, 0.35, 3.45), 0.05), 420)
    tint(pom, lambda v, n: pick(waves(v[:, 0], v[:, 1], v[:, 2], 0.18, 5, 6) > 0, paint("ffffff", len(v)), paint("d9ecff", len(v))))
    snowman("snow_bobble", "ff8c42", "fff3dc", [knit, pom], -0.10)

    tin, dark = "ff5a5f", "d63a49"
    pail = [lathe([(0.66, 2.50), (0.70, 2.52), (0.70, 2.57), (0.645, 2.60), (0.615, 2.72), (0.625, 2.745), (0.605, 2.77), (0.53, 3.05), (0.54, 3.075), (0.52, 3.10), (0.475, 3.24), (0.45, 3.27), (0.40, 3.26), (0, 3.25)], 28, col=lambda i, j: "ffd6d0" if i in (0, 1, 2, 4, 5, 7, 8) else tin)]
    pail.append(sweep([(0.64 * math.cos(t), 0.10 + 0.40 * math.sin(t), 2.68 + 0.55 * math.sin(t)) for t in np.linspace(0.05, math.pi - 0.05, 15)], 0.03, 7, col="cfd3e6"))
    pail += [ball(0.07, 8, 6, col=GOLD).move(s * 0.64, 0.11, 2.70) for s in (-1, 1)]
    pail.append(snowy((0.05, 0, 3.25), (0.36, 0.34, 0.08), 12))
    for q in pail:
        q.move(0, 0, -2.5).turn("y", 0.09).move(0.03, 0, 2.5)
    snowman("snow_bucket", "35c98a", "eafff2", pail, 0.0)

# ================================================================== the big wheels: they turn around x; radius, number of gondolas, tints
SIDE_X = 6.1
WHEELS = {"a": (10.0, 12, 4.0, HOT, GOLD, BLUE), "b": (6.0, 8, 3.0, ORANGE, MINT, GOLD), "c": (15.0, 16, 14.0, PURPLE, HOT, MINT)}

for key, (r, n, y0, one, two, three) in WHEELS.items():
    if wants("wheel_rim_" + key):                           # one side, seen from +x
        at = lambda a, q, x=0.0: (x, math.cos(a) * q, math.sin(a) * q)
        steps = n * 2
        rim = [at(math.tau * i / steps, r + 0.1) for i in range(steps)]
        p = puffs(rim, 0.31, up=(1, 0, 0), cols=(one, CREAM), sides=10, steps=5, thin=0.82, squash=1.0)
        p += [ring(0.265, 0.055, 14, 6, col=GOLD).aim((0, -math.sin(math.tau * i / steps), math.cos(math.tau * i / steps))).move(*rim[i]) for i in range(steps)]
        for i in range(0, n, 2):                            # spokes like sticks of rock
            a = math.tau * i / n
            m = round(r * 2.2)
            s = lathe([(0.17, r * 0.06 + (r - r * 0.06) * k / m) for k in range(m + 1)], 12, col=lambda k, j: one if j % 6 < 2 else "fffaf0")
            t = s.v[:, 2] * 1.5                             # twisted, so that the stripes run round it
            s.v[:, 0], s.v[:, 1] = s.v[:, 0] * np.cos(t) - s.v[:, 1] * np.sin(t), s.v[:, 0] * np.sin(t) + s.v[:, 1] * np.cos(t)
            p.append(s.aim(at(a, 1.0)))
            p.append(ball(0.34, 14, 9, col=two).move(*at(a, r * 0.56)))
            p.append(lathe([(0.32, -0.12), (0.36, 0.0), (0.30, 0.14), (0.18, 0.18)], 12, col=GOLD).aim(at(a, 1.0)).move(*at(a, r - 0.36)))
        h = 1.35 + 0.05 * r
        # the hub: a fat cushion with a ring of lamps
        hub = lathe([(0, -h * 0.40), (h * 0.62, -h * 0.36), (h * 0.90, -h * 0.20), (h, 0), (h * 0.94, h * 0.16), (h * 0.80, h * 0.29), (h * 0.74, h * 0.29), (h * 0.70, h * 0.25), (h * 0.36, h * 0.40), (0, h * 0.43)], 32, col=lambda i, j: two if i < 5 else (GOLD if i < 7 else "fff6e6"))
        p.append(hub.turn("y", math.pi / 2))
        p.append(bulbs([at(math.tau * (i + 0.5) / (n * 3), r + 0.1, 0.31) for i in range(n * 3)], 0.17, phase=lambda i, m: (i % 6) / 6.0, seg=8))
        p.append(bulbs([at(math.tau * i / 10, h * 0.77, h * 0.31) for i in range(10)], 0.075, phase=lambda i, m: (i % 2) / 2.0, seg=5))
        done("wheel_rim_" + key, p, reach=0.9, spill=2.4, sharp=45)
    if wants("wheel_legs_" + key):                          # one side: two legs down to the sea from the end of the axle
        top = np.array((SIDE_X + 1.25, 0, 0))
        p = []
        for d in (-1, 1):
            foot = np.array((SIDE_X + 2.4, d * (3.0 + r * 0.55), -22.0 - y0))
            long = np.linalg.norm(foot - top)
            m = round(long / 1.5)
            prof, k0 = [], []
            for k in range(m):
                a, b = k / m, (k + 1) / m
                ra, rb = 0.62 - 0.20 * a, 0.62 - 0.20 * b
                prof += fat(ra - 0.05, long * a, rb - 0.05, long * b, 0.05, 5)[1 if prof else 0:]
                k0 += [k] * 4
            leg = lathe(prof, 14, col=lambda i, j: three if k0[i] % 2 else "fff6ea")
            p.append(leg.aim((top - foot) / long).move(*foot))
            p += [lathe([(q * 0.98, -0.16), (q * 1.12, -0.10), (q * 1.12, 0.10), (q * 0.98, 0.16)], 16, col=GOLD).aim((top - foot) / long).move(*(top + (foot - top) * t)) for t, q in ((0.055, 0.46), (0.32, 0.50))]
        # a beam between the legs, with little flags
        t = 0.32
        a, b = (top + (np.array((SIDE_X + 2.4, d * (3.0 + r * 0.55), -22.0 - y0)) - top) * t for d in (-1, 1))
        p.append(sweep([a, b], 0.26, 12, col="fff6ea"))
        p.append(lathe([(0, -0.95), (0.55, -0.80), (0.88, -0.42), (0.95, 0), (0.88, 0.42), (0.80, 0.62), (0.70, 0.66), (0.62, 0.60), (0.30, 0.74), (0, 0.76)], 26, col=lambda i, j: "fff6ea" if i < 4 else (GOLD if i < 7 else three)).turn("y", math.pi / 2).move(*top))
        p.append(pillow_star(0.42, 0.2, 0.55, col=WHITE).turn("z", math.pi / 2).move(top[0] + 0.76, 0, 0))
        done("wheel_legs_" + key, p, reach=1.0, sharp=50)

if wants("wheel_axle"):
    prof, w = [], []
    for k in range(9):
        prof += fat(0.44, -SIDE_X + k * SIDE_X * 2 / 9, 0.44, -SIDE_X + (k + 1) * SIDE_X * 2 / 9, 0.065, 6)[1 if prof else 0:]
        w += [k] * 5
    p = [lathe(prof, 18, col=lambda i, j: WHITE if w[i] % 2 == 0 else "fff3dc", dye=lambda i, j: float(w[i] % 2 == 0)).turn("y", math.pi / 2)]
    p += [ring(0.46, 0.07, 18, 6, col=GOLD).turn("y", math.pi / 2).move(-SIDE_X + k * SIDE_X * 2 / 9, 0, 0) for k in range(1, 9)]
    done("wheel_axle", p, reach=0.5)

# what hangs under a gondola (its floor is 11.2 x 3.5 m, 0.9 thick, top at z = 0) and the pins that hold it in the rims
if wants("gondola"):
    p = []
    b = box(10.9, 3.2, 0.7, 0.30, 3, col="fff6ea").move(0, 0, -0.85)
    p.append(b)
    for s in (-1, 1):
        for i in range(10):                                 # a scalloped cloth along both long sides
            o = [(-0.55, 0.0), (0.55, 0.0)] + [(0.55 * math.cos(t), -0.52 * math.sin(t) - 0.04) for t in np.linspace(0, math.pi, 8)]
            p.append(slab(o, 0.12, 0.04, 1, col=WHITE if i % 2 else "fff6ea", dye=float(i % 2 == 0)).move((i - 4.5) * 1.10, s * 1.66, -0.70))
            p.append(ball(0.09, 7, 5, col=GOLD).move((i - 4.5) * 1.10, s * 1.68, -1.25))
        p.append(sweep([(-5.5, s * 1.68, -0.66), (5.5, s * 1.68, -0.66)], 0.10, 8, col=GOLD))
        p.append(lathe([(0.20, 0.0), (0.20, 0.42), (0.30, 0.45), (0.33, 0.55), (0.28, 0.66), (0.12, 0.72), (0, 0.72)], 14, col=lambda i, j: "e7e9f5" if i < 1 else GOLD).turn("y", s * math.pi / 2).move(s * 5.5, 0, -0.45))
    done("gondola", p, reach=0.7, sharp=45)

# the boat that swings past before the last wheel: 7 m long, hangs 1 m under its middle
if wants("swing_boat"):
    xs = np.linspace(-3.35, 3.35, 41)
    b = sweep([(x, 0, 0.9 * (x / 3.0) ** 2 / 0.86) for x in xs], [(1.05 - 0.35 * (x / 3.0) ** 2) * min(1, math.sqrt(max(0.02, 1 - (abs(x) / 3.75) ** 6))) for x in xs], 22, col=lambda i, j: "ffd07a" if 13 <= j <= 19 else ("ff4757" if (i // 4) % 2 else "fffaf0")).size(1, 1.15, 0.86)
    p = [b]
    for s in (-1, 1):
        gun = [(x, s * (1.02 - 0.36 * (x / 3.0) ** 2) * 1.02, 0.9 * (x / 3.0) ** 2 + 0.40) for x in np.linspace(-3.1, 3.1, 19)]
        p.append(sweep(gun, 0.10, 8, col=GOLD))
        p.append(pillow_star(0.52, 0.24, 0.55, col=GOLD).move(0, s * 1.16, -0.05))
        p.append(ball(0.42, 16, 10, col=GOLD).move(s * 3.35, 0, 1.75))
        p.append(sweep([(s * 3.25, 0, 1.0), (s * 3.42, 0, 1.45), (s * 3.35, 0, 1.75)], [0.42, 0.26, 0.2], 10, col="fffaf0"))
    done("swing_boat", p, reach=0.8, sharp=50)

# ================================================================== the seesaw: 5 x 13 m, 0.6 thick, turns around its middle

if wants("seesaw"):
    p = [box(4.86, 12.86, 0.40, 0.14, 2, col="d98a4b").move(0, 0, -0.09)]
    n = 13
    for i in range(n):                                      # padded boards, lying close; arrows show the way
        y = (i - (n - 1) / 2) * 0.985
        end = i in (0, n - 1)
        c = "ff5a5f" if end else ("ffd257" if i % 2 else "fff0c2")
        p.append(box(4.56, 0.965, 0.34, 0.115, 2, col=c).move(0, y, 0.13))
    for y in (-4.92, -2.95, 2.95, 4.92):
        for x in (-1, 1):
            o = [(0, 0.42), (0.95, -0.12), (0.95, -0.42), (0, 0.12)]
            p.append(slab([(a * x, b) for a, b in (o if x > 0 else o[::-1])], 0.02, 0.0, 1, col="ff9a3d").turn("x", -math.pi / 2).move(0, y, 0.302))
    for s in (-1, 1):                                       # soft rails, flush with the boards
        p += puffs([(s * 2.36, y, 0.13) for y in np.linspace(-6.36, 6.36, 14)], 0.165, up=(0, 0, 1), cols=("ff8c33", CREAM), sides=9, steps=4, thin=0.84, closed=False)
        p += [q.turn("y", s * math.pi / 2).move(s * 2.44, 0, -0.02) for q in button(0.27, 0.09)]
        p.append(capsule((-2.2, s * 6.42, -0.02), (2.2, s * 6.42, -0.02), 0.12, 9, col="ff5a5f"))
    done("seesaw", p, reach=0.5, sharp=45)

# what it lies on: a striped roll in a wooden cradle, 1.1 m under the middle of the board
if wants("seesaw_stand"):
    prof, w = [], []
    for k in range(7):
        prof += fat(0.40, -2.1 + k * 0.6, 0.40, -1.5 + k * 0.6, 0.06, 6)[1 if prof else 0:]
        w += [k] * 5
    p = [lathe(prof, 18, col=lambda i, j: "ff8c33" if w[i] % 2 == 0 else CREAM).turn("y", math.pi / 2).move(0, 0, 0.36)]
    for s in (-1, 1):
        o = [(-1.05, -0.62), (1.05, -0.62), (0.98, -0.40), (0.56, 0.36)] + [(0.56 * math.cos(t), 0.36 + 0.50 * math.sin(t)) for t in np.linspace(0, math.pi, 9)][1:-1] + [(-0.56, 0.36), (-0.98, -0.40)]
        p.append(slab(o, 0.34, 0.09, 2, col="b9733f").turn("z", math.pi / 2).move(s * 2.05, 0, 0))
        p += [q.turn("y", s * math.pi / 2).move(s * 2.21, 0, 0.36) for q in button(0.34, 0.14)]
    p.append(box(4.7, 2.3, 0.26, 0.10, 2, col="d98a4b").move(0, 0, -0.62))
    p += [snowy((x, y, -0.48), (0.42, 0.30, 0.10), 10) for x, y in ((-1.2, 0.8), (0.7, -0.85), (1.4, 0.75))]
    done("seesaw_stand", p, reach=0.7, sharp=45)

print("TOTAL", total)
export(os.path.abspath(argv[0]))
