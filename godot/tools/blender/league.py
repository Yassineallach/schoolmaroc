"""The cups of the weekly themes, the badge of the league and the podium. All designs are original.

  blender -b --factory-startup --python tools/blender/league.py -- assets/league/league.glb

A cup is about 1.4 m tall. White pieces with dye = 1 take the metal: gold, silver or bronze. Front is -y.
"""
import os
import sys

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from world_kit import *  # noqa: E402,F403

PI = math.pi
M = dict(col=WHITE, dye=1.0)               # metal
LIGHT = dict(col="ffffff", dye=0.75)       # brighter metal


def foot(dark, light):
    """Plinth in the colours of the theme, with a plate, and a turned stem. The stem ends at 0.50."""
    p = [tube(0.36, 0.34, 0.12, 44, 0.035, col=dark), tube(0.31, 0.29, 0.11, 44, 0.03, col=light).move(0, 0, 0.11)]
    p.append(ring(0.315, 0.017, 44, 8, **M).move(0, 0, 0.125))
    p.append(box(0.26, 0.05, 0.085, 0.018, 2, **M).move(0, -0.335, 0.062))
    p.append(pillow_star(0.034, 0.02, 0.55, 5, col=dark).move(0, -0.362, 0.062))
    p.append(lathe([(0, 0.21), (0.20, 0.21), (0.205, 0.235), (0.17, 0.262), (0.09, 0.29), (0.062, 0.33), (0.058, 0.375), (0.085, 0.395), (0.092, 0.415), (0.085, 0.435), (0.060, 0.452), (0.075, 0.485), (0.12, 0.51), (0, 0.515)], 36, **M))
    return p


def done(name, parts, **kw):
    finish(name, parts, **{"reach": 0.22, "dark": 0.55, "shade": "5a3a86", "spill": 0.6, **kw})


def shell():
    p = foot("12748f", "5fd8e8")
    p.append(scallop(0.86, 11, 1.18, 0.26, 12, 5, **M).move(0, 0.06, 0.50))
    for s in (1, -1):                                   # the ears at the hinge
        p.append(slab([(0, 0), (0.25 * s, 0.03), (0.21 * s, 0.17), (0.05 * s, 0.16)][::s], 0.09, 0.025, 2, **M).move(0, 0.05, 0.475))
    p.append(ball(0.155, 28, col="fff7f2").move(0, -0.20, 0.665))
    p.append(ring(0.125, 0.034, 32, 10, col="ff9fb8").move(0, -0.20, 0.562))
    for x, z, r in ((0.27, 0.53, 0.05), (-0.28, 0.54, 0.042), (0.20, 0.49, 0.036)):
        p.append(ball(r, 16, col="ffe1ea").move(x, -0.16, z))
    for s in (1, -1):                                   # a sprig of coral on each side
        for a, l, o in ((1.45, 0.36, 0.0), (0.55, 0.13, 0.17), (0.95, 0.12, 0.27), (2.2, 0.10, 0.22)):
            b = np.array((s * (0.09 + o), -0.05, 0.515 + o * 0.12))
            p.append(capsule(b, b + (s * math.sin(a) * l, -0.02, math.cos(a) * l), 0.032, 10, 0.026, col="ff7d66"))
    done("cup_shell", p)


def flipper():
    p = foot("a83f12", "ff9f5a")
    rot = 0.0
    out = [(-0.15, 0.0), (0.15, 0.0), (0.175, 0.22), (0.26, 0.52), (0.31, 0.74), (0.22, 0.80), (0.10, 0.765), (0.0, 0.80), (-0.10, 0.765), (-0.22, 0.80), (-0.31, 0.74), (-0.26, 0.52), (-0.175, 0.22)]
    line = [(x, z) for x, _y, z in curve([(a, 0, b) for a, b in out], 60)]
    p.append(slab(line, 0.11, 0.035, 3, **M).move(0, 0, 0.60))
    for x0, x1, h in ((-0.10, -0.20, 0.69), (0.0, 0.0, 0.70), (0.10, 0.20, 0.69)):
        p.append(capsule((x0, -0.055, 0.70), (x1, -0.055, 0.58 + h), 0.026, 10, 0.020, **M))
    p.append(ball(0.20, 26, **M).size(0.98, 0.82, 1.05).move(0, -0.03, 0.62))
    belt = lathe([(0.196, -0.045), (0.212, -0.038), (0.216, 0.0), (0.212, 0.038), (0.196, 0.045)], 40, col="ff5d6c").size(0.99, 0.83, 1)
    p += [belt.move(0, -0.03, 0.665), pillow_star(0.075, 0.05, 0.55, 5, col="fffbe8").move(0, -0.215, 0.665)]
    for s in (1, -1):                                   # wings
        for k, (a, l, w) in enumerate(((1.02, 0.50, 0.080), (1.30, 0.44, 0.075), (1.60, 0.36, 0.068), (1.92, 0.27, 0.058))):
            t = np.linspace(0, 1, 9)
            b = lathe([(w * max(0.0, math.sin(PI * x ** 0.8)) ** 0.7, l * x) for x in t], 14, col="fffdf6" if k % 2 == 0 else "ffe9cf").size(1, 0.42, 1)
            p.append(b.turn("y", a * s).turn("z", 0.18 * s).move(s * 0.15, 0.05 + 0.012 * k, 0.80 - 0.045 * k))
        p.append(ball(0.085, 18, **M).size(1, 0.8, 1).move(s * 0.17, 0.035, 0.76))
    done("cup_flipper", p)


def lantern():
    p = foot("4b2a8f", "c79bff")
    prof = []
    n = 7
    for i in range(n * 4 + 1):
        t = i / (n * 4)
        big = 0.115 + 0.215 * math.sin(PI * (0.06 + 0.88 * t)) ** 0.8
        prof.append((big + 0.020 * abs(math.sin(PI * n * t)), 0.60 + 0.50 * t))
    p.append(lathe(prof, 48, col=lambda i, j: "ffe08a" if (j // 6) % 2 else "ffb84d", glow=lambda i, j: (0, STEADY) if i % 4 in (1, 2) else None))
    for i in range(1, n):                               # hoops
        t = i / n
        p.append(ring(0.122 + 0.215 * math.sin(PI * (0.06 + 0.88 * t)) ** 0.8, 0.012, 48, 7, **M).move(0, 0, 0.60 + 0.50 * t))
    p += [lathe([(0, 0.50), (0.13, 0.50), (0.20, 0.55), (0.195, 0.60), (0.12, 0.615), (0, 0.615)], 36, **M), lathe([(0, 1.085), (0.12, 1.085), (0.20, 1.10), (0.205, 1.14), (0.13, 1.17), (0.075, 1.23), (0, 1.235)], 36, **M)]
    p.append(ring(0.075, 0.019, 28, 8, **M).turn("x", PI / 2).move(0, 0, 1.30))
    p.append(pillow_star(0.13, 0.085, 0.55, 5, col="fff6c8", glow=(0, STEADY)).move(0, -0.325, 0.85))
    for a in np.linspace(0, TAU, 8, endpoint=False):    # tassels
        x, y = 0.185 * math.cos(a), 0.185 * math.sin(a)
        p += [ball(0.022, 10, col="ff5d9e").move(x, y, 0.535), capsule((x, y, 0.53), (x * 1.04, y * 1.04, 0.455), 0.012, 8, 0.018, col="ff5d9e")]
    done("cup_lantern", p, dark=0.4)


def anchor():
    p = foot("1c3f86", "7fb0ff")
    c = 0.86
    arm = [(math.sin(a) * 0.36, 0, c - math.cos(a) * 0.36 + 0.06) for a in np.linspace(-1.25, 1.25, 26)]
    p.append(sweep(arm, [0.058 + 0.012 * math.cos((i / 25 - 0.5) * PI) for i in range(26)], 16, **M))
    p.append(capsule((0, 0, 0.54), (0, 0, 1.24), 0.062, 16, 0.052, **M))
    p.append(capsule((-0.22, 0, 1.10), (0.22, 0, 1.10), 0.044, 14, **M))
    p += [ball(0.062, 16, **M).move(s * 0.24, 0, 1.10) for s in (1, -1)]
    p.append(ring(0.092, 0.028, 32, 12, **M).turn("x", PI / 2).move(0, 0, 1.35))
    for s in (1, -1):                                   # flukes
        o = np.array(arm[-1 if s > 0 else 0])
        p.append(slab([(-0.12, -0.07), (0.12, -0.07), (0.055, 0.035), (0.0, 0.16), (-0.055, 0.035)], 0.10, 0.03, 2, **M).turn("y", 0.42 * s).move(*(o + (0, 0, 0.03))))
    # a rope winds its way up
    rope = []
    for t in np.linspace(0, 1, 90):
        a = t * TAU * 2.5 + 0.6
        q = 0.092 + 0.02 * math.sin(PI * t)
        rope.append((math.sin(a) * q, -math.cos(a) * q, 0.62 + 0.40 * t))
    p.append(sweep(rope, 0.026, 9, col=lambda i, j: "fff0cf" if (i + j) % 4 < 2 else "e9cf9a"))
    p.append(sweep(curve([rope[-1], (0.14, -0.09, 1.10), (0.10, -0.07, 1.27), (0.0, -0.05, 1.30), (-0.13, -0.075, 1.22), (-0.24, -0.06, 0.98), (-0.27, -0.03, 0.84)], 40), 0.026, 9, col=lambda i, j: "fff0cf" if (i + j) % 4 < 2 else "e9cf9a"))
    p.append(ball(0.040, 12, col="ff5d6c").move(-0.27, -0.03, 0.81))
    done("cup_anchor", p)


def flake():
    p = foot("3a6fb8", "b9dcff")
    c = np.array((0, 0, 0.99))
    for k in range(6):
        a = TAU * k / 6
        d, e = np.array((math.sin(a), 0, math.cos(a))), np.array((math.cos(a), 0, -math.sin(a)))
        p.append(capsule(c, c + d * 0.40, 0.046, 12, 0.040, **M))
        p.append(ball(0.060, 16, col="e6f6ff").move(*(c + d * 0.42)))
        for at, l in ((0.17, 0.10), (0.285, 0.135)):
            for s in (1, -1):
                q = c + d * at
                p.append(capsule(q, q + (d * 0.62 + e * s * 0.78) * l, 0.032, 10, 0.026, **M))
    p.append(lathe([(0, -0.085), (0.075, -0.072), (0.125, -0.02), (0.125, 0.02), (0.075, 0.072), (0, 0.085)], 6, col=lambda i, j: ("9fdcff", "c9ecff", "eaf8ff")[(i + j) % 3], turn=PI / 6).turn("x", PI / 2).move(*c))
    g = np.random.default_rng(4)
    for k in range(9):                                  # ice at the bottom
        a = TAU * k / 9 + 0.2
        r = 0.135 if k % 2 else 0.10
        h = 0.20 + 0.10 * g.random()
        cr = lathe([(0.0, 0), (0.044, 0.0), (0.052, h * 0.68), (0, h)], 6, col=lambda i, j, k=k: ("a8dcff", "d6f1ff", "8fcbf7")[(j + k) % 3])
        p.append(cr.turn("y", 0.42 * math.cos(a)).turn("x", -0.42 * math.sin(a)).move(math.cos(a) * r, math.sin(a) * r, 0.475))
    p += [ball(0.105, 14, col=WHITE).size(1, 1, 0.55).move(math.cos(a) * 0.10, math.sin(a) * 0.10, 0.51) for a in np.linspace(0, TAU, 5, endpoint=False)]
    done("cup_flake", p, dark=0.26)


def treasure():
    p = foot("8a5a12", "ffd23f")
    w, d = 0.62, 0.40
    p.append(box(w, d, 0.26, 0.03, 2, col="a8622f").move(0, 0, 0.64))
    for z in (0.56, 0.645, 0.73):
        p.append(box(w + 0.006, d + 0.006, 0.010, 0.002, 1, col="7a4420").move(0, 0, z))
    for x in (-0.24, 0.24):
        p.append(box(0.065, d + 0.035, 0.285, 0.012, 2, **M).move(x, 0, 0.64))
    p.append(box(w + 0.03, d + 0.03, 0.045, 0.014, 2, **M).move(0, 0, 0.765))
    p.append(box(w + 0.03, d + 0.03, 0.045, 0.014, 2, **M).move(0, 0, 0.525))
    # the lid leans back
    def lid(r, x0, x1, **kw):
        n = 16
        v = [(x, -math.cos(PI * i / n) * r, math.sin(PI * i / n) * r * 0.86) for x in (x0, x1) for i in range(n + 1)]
        f = [(i, i + n + 1, i + n + 2, i + 1) for i in range(n)] + [tuple(range(n, -1, -1)), tuple(range(n + 1, 2 * n + 2)), (n + 1, 0, n, 2 * n + 1)]
        return Part(v, [q[::-1] for q in f], **kw)
    top = [lid(d / 2, -w / 2, w / 2, col="b86d36")] + [lid(d / 2 + 0.018, x - 0.033, x + 0.033, **M) for x in (-0.24, 0.24)]
    p += [q.move(0, -d / 2, 0).turn("x", -1.15).move(0, d / 2 + 0.01, 0.80) for q in top]
    g = np.random.default_rng(11)
    heap = [ball(1, 24, col="ffc62e").size(0.28, 0.17, 0.17).move(0, -0.01, 0.775)]
    for k in range(46):
        a, q = g.uniform(0, TAU), math.sqrt(g.random())
        x, y = 0.265 * q * math.cos(a), 0.16 * q * math.sin(a) - 0.01
        z = 0.785 + 0.155 * math.sqrt(max(0.0, 1 - q * q))
        heap.append(tube(0.042, 0.042, 0.015, 14, 0.004, col="ffd84a" if k % 3 else "ffeb94").turn("x", g.uniform(-0.8, 0.8)).turn("y", g.uniform(-0.8, 0.8)).move(x, y, z))
    p += heap
    for x, y, z, r, c in ((0.13, -0.12, 0.91, 0.062, "ff4d74"), (-0.15, -0.10, 0.905, 0.056, "3fd9a8"), (0.0, -0.155, 0.865, 0.050, "5cc4ff"), (-0.03, 0.02, 0.975, 0.060, "b98bff")):
        gem = lathe([(0, -1.0), (0.95, -0.05), (1.0, 0.12), (0.62, 0.5), (0, 0.5)], 7, col=lambda i, j, c=c: mixc(c, WHITE, (0.0, 0.18, 0.38)[(i + j) % 3])).size(r)
        p.append(gem.turn("x", 0.55).move(x, y, z))
    pearls = curve([(0.10, -0.14, 0.86), (0.20, -0.20, 0.80), (0.235, -0.232, 0.70), (0.17, -0.238, 0.61), (0.06, -0.238, 0.63), (0.02, -0.232, 0.74)], 17)
    p += [ball(0.021, 10, col="fff7f0").move(*q) for q in pearls]
    p += [box(0.10, 0.035, 0.115, 0.018, 2, **M).move(-0.02, -d / 2 - 0.02, 0.735), ball(0.016, 10, col=INK).move(-0.02, -d / 2 - 0.038, 0.745), box(0.012, 0.01, 0.035, 0.003, 1, col=INK).move(-0.02, -d / 2 - 0.038, 0.722)]
    done("cup_treasure", p, dark=0.48)


def badge(name, pearl):
    """A round medal with a fan shell; the league's colour is the dye. It hangs on two ribbons."""
    p = []
    for s in (1, -1):
        p.append(slab([(-0.13, 0), (0.13, 0), (0.145, -0.60), (0.0, -0.48), (-0.145, -0.60)], 0.05, 0.015, 2, col="7a5cf2" if s > 0 else "5a3fd0").turn("y", -0.42 * s).move(0.10 * s, 0.06, -0.24))
    n = 14
    rim = [((0.60 + 0.045 * abs(math.cos(n * a / 2)) ** 0.8) * math.sin(a), (0.60 + 0.045 * abs(math.cos(n * a / 2)) ** 0.8) * math.cos(a)) for a in np.linspace(0, TAU, n * 8, endpoint=False)]
    p.append(slab(rim, 0.17, 0.05, 3, **M))
    p.append(lathe([(0, 0.0), (0.50, 0.0), (0.51, 0.012), (0.50, 0.03), (0, 0.03)], 56, col="3a2a78").turn("x", PI / 2).move(0, -0.075, 0))
    p.append(ring(0.515, 0.030, 56, 10, **M).turn("x", PI / 2).move(0, -0.10, 0))
    p.append(scallop(0.70, 9, 1.05, 0.24, 11, 5, **M).move(0, -0.115, -0.33))
    p.append(slab([(-0.19, 0.02), (-0.16, 0.14), (0.16, 0.14), (0.19, 0.02), (0.0, -0.03)][::-1], 0.10, 0.025, 2, **M).move(0, -0.135, -0.365))
    if pearl:
        p.append(ball(0.165, 28, col="fffaf4").move(0, -0.36, -0.12))
        for a in np.linspace(0, TAU, 12, endpoint=False):
            p.append(ball(0.036, 12, col="fffaf4").move(0.56 * math.sin(a), -0.10, 0.56 * math.cos(a)))
    else:
        p.append(pillow_star(0.205, 0.13, 0.55, 5, col="fffbe8").move(0, -0.36, -0.06))
    finish(name, p, reach=0.16, dark=0.6, shade="5a3a86", spill=0.6)


def podium():
    """Three drums of the stage in gold, silver and bronze. The steps lie at 1.31, 0.91 and 0.56."""
    p = [lathe([(0, 0.0), (4.50, 0.0), (4.62, 0.02), (4.62, 0.10), (4.52, 0.14), (0, 0.14)], 64, col=lambda i, j: "ff3f86" if i < 4 else ("5247c6" if (j // 4) % 2 else "493fb4")),
         ring(4.30, 0.035, 64, 6, col="eaf6ff", glow=lambda i, j: (4 * i / 64, CHASE)).move(0, 0, 0.14)]
    for x, top, r, c, d in ((0, 1.31, 1.16, "ffc22e", "e08f0a"), (-2.55, 0.91, 1.10, "c3cdf2", "8f9bd0"), (2.55, 0.56, 1.10, "ef8a4a", "b75a22")):
        q = [lathe([(0, 0.10), (r + 0.10, 0.10), (r + 0.12, 0.13), (r + 0.12, 0.20), (r + 0.02, 0.23), (r, 0.25), (r, top - 0.20), (r + 0.04, top - 0.17), (r + 0.10, top - 0.13), (r + 0.10, top - 0.03), (r + 0.06, top), (r - 0.12, top), (r - 0.14, top - 0.012), (0, top - 0.012)], 48,
                   col=lambda i, j: c if i in (1, 2, 3, 7, 8, 9, 10) else ("565fae" if i == 12 else ("2f3570" if i != 5 or (j // 3) % 2 else "3b4390"))),
             ring(r + 0.045, 0.022, 48, 6, col="eaf6ff", glow=(0, STEADY)).move(0, 0, top - 0.205), ring(r * 0.62, 0.018, 40, 5, col=c).move(0, 0, top - 0.010)]
        q += [bolts(r + 0.02, 12, top, 0.035, col=d)]
        # a plate for the number
        z = {0: 0.72, -2.55: 0.46, 2.55: 0.29}[x]
        w = {0: 0.36, -2.55: 0.29, 2.55: 0.215}[x]
        q += [slab([(-w * 1.25, -w * 0.72), (w * 1.05, -w * 0.72), (w * 1.25, w * 0.72), (-w * 1.05, w * 0.72)], 0.10, 0.02, 1, col=c).move(0, -r - 0.045, z)]
        p += [t.move(x, 0, 0) for t in q]
    finish("podium", p, reach=0.9, dark=0.6, shade="5a3a86")


fresh()
for make in (shell, flipper, lantern, anchor, flake, treasure):
    make()
badge("badge", False)
badge("badge_pearl", True)
podium()
out = os.path.abspath(sys.argv[sys.argv.index("--") + 1])
os.makedirs(os.path.dirname(out), exist_ok=True)
export(out)
