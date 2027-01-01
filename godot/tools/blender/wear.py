"""Hats and extras of the wardrobe. All designs are original.

  blender -b --factory-startup --python tools/blender/wear.py -- assets/wear/wear.glb

One metre is the height of the character; everything stands where it is worn. Front is -y, the character's left is +x.
Pieces with dye = 1 take the accent colour of the player.
"""
import os
import sys

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from world_kit import *  # noqa: E402,F403
from world_kit import _hemi  # noqa: F401
from costume_kit import DIGITS  # noqa: E402

RED, PINK, ORG, GOLD, YEL, LIME, GREEN, TEAL, SKY, BLUE, NAVY, VIO = "ff4d5e", "ff5fae", "ff8f45", "ffc22e", "ffd84a", "a6e22e", "3ccf7a", "22c3b5", "5cc4ff", "4f6bff", "343a8c", "8b5cf6"
CREAM, WHITE, INK, STEEL, WOOD, SAND = "fff3df", "ffffff", "2a2740", "c3cad8", "b9773f", "f4cf8e"
PI = math.pi

# the character: height, reach to the side, to the front and to the back
BODY = np.array([(0.075, .223, .152, .169), (0.125, .308, .220, .239), (0.175, .340, .256, .276), (0.225, .356, .291, .313), (0.275, .353, .304, .327), (0.325, .350, .310, .333), (0.375, .343, .313, .334),
                 (0.425, .334, .309, .327), (0.475, .334, .301, .316), (0.525, .332, .295, .307), (0.575, .336, .285, .294), (0.625, .336, .278, .285), (0.675, .321, .266, .271), (0.725, .304, .257, .262),
                 (0.775, .289, .247, .251), (0.825, .270, .233, .236), (0.875, .245, .213, .216), (0.900, .222, .193, .195), (0.925, .202, .177, .178), (0.950, .169, .149, .150), (0.975, .133, .118, .119), (1.0, 0, 0, 0)])
# Hats are drawn on a head that ends at 1.119 and then set down onto the real one.
LOFT = 0.119
HEAD = np.array([(0.851, .299, .237, .273), (0.894, .287, .231, .263), (0.936, .269, .221, .251), (0.979, .243, .205, .234), (1.021, .210, .181, .211), (1.064, .161, .140, .174), (1.090, .115, .105, .128),
                 (1.106, .076, .066, .088), (1.119, 0, 0, 0)])
shape = [HEAD]


def reach(z, k):
    return np.interp(z, shape[0][:, 0], shape[0][:, k])


def side(z):
    return reach(z, 1)


def on(a, z, h=0.0):
    """A point on the skin (h above it): a = 0 in front, positive to the character's left."""
    d = reach(z, 2) if math.cos(a) > 0 else reach(z, 3)
    s = side(z)
    r = 1 / math.sqrt((math.sin(a) / s) ** 2 + (math.cos(a) / d) ** 2)
    return np.array((math.sin(a) * (r + h), -math.cos(a) * (r + h), z))


def fit(p):
    """Something turned around the middle becomes as oval as the head."""
    return p.size(1, 0.885, 1).move(0, 0.013, 0)


def cap(z0, gap, seg=48, rows=12, **kw):
    top = 1.119 + gap
    prof = []
    for i in range(rows + 1):
        z = z0 + (top - z0) * math.sin(PI / 2 * i / rows)
        u = (z - z0) / (top - z0)
        prof.append((max(0.0, side(z - gap) + gap * (1 - u ** 5)), z))
    prof[-1] = (0, top)
    return fit(lathe(prof, seg, **kw))


def band(z0, z1, h, seg=48, bulge=0.25, **kw):
    """A soft band around the head from z0 to z1, h thick."""
    m = (z0 + z1) / 2
    k = (z1 - z0) / 2
    prof = [(side(z0) - 0.004, z0 + k * 0.1)] + [(side(m + k * math.sin(t)) + h * (0.55 + bulge * 1.8 * math.cos(t)), m + k * math.sin(t)) for t in np.linspace(-PI / 2, PI / 2, 9)] + [(side(z1) - 0.004, z1 - k * 0.1)]
    return fit(lathe(prof, seg, **kw))


def blade(l, w, flat=0.4, seg=12, rows=9, fat=0.42, **kw):
    """Leaf, petal, feather or flame: starts at the origin and points up."""
    t = np.linspace(0, 1, rows)
    e = math.log(0.5) / math.log(fat)
    return lathe([(w * max(0.0, math.sin(PI * x ** e)) ** 0.75, l * x) for x in t], seg, **kw).size(1, flat, 1)


def flower(r, col, heart=GOLD, n=5):
    p = [blade(r, r * 0.42, 0.32, 8, 7, 0.62, col=lambda i, j: mixc(col, WHITE, 0.45) if i < 2 else col).turn("y", TAU * k / n).turn("x", 0.25) for k in range(n)]
    return join(p + [ball(r * 0.3, 10, col=heart).size(1, 0.7, 1).move(0, -r * 0.06, 0)])


def tilt(parts, a, axis="y", z=0.95):
    return [q.move(0, 0, -z).turn(axis, a).move(0, 0, z) for q in parts]


def pom(p, r, col=WHITE, dye=0.0, n=26):
    g = np.random.default_rng(3)
    d = g.normal(size=(n, 3))
    d /= np.linalg.norm(d, axis=1, keepdims=True)
    return lumps([np.array(p)] + [np.array(p) + v * r * 0.62 for v in d], [r * 0.8] + [r * 0.42] * n, 8, col=col, dye=dye)


def around(z, h, n=48, a0=0.0, a1=TAU, lift=lambda a: 0.0):
    full = abs(a1 - a0 - TAU) < 1e-6
    return [on(a, z + lift(a), h) for a in np.linspace(a0, a1, n, endpoint=not full)]


def strap(z0, z1, col, r=0.016, h=0.009, dye=0.0):
    """A belt worn slantwise: over the right shoulder (z1) and under the left arm (z0)."""
    p = around((z0 + z1) / 2, h, 56, lift=lambda a: -math.sin(a) * (z1 - z0) / 2)
    return sweep(p, r, 8, closed=True, col=col, dye=dye)


def done(name, parts, **kw):
    if shape[0] is HEAD and name not in ("propeller_spin", "halo", "ufo"):
        parts = [q.move(0, -0.013, -LOFT).size(1.045, 1.045, 1) for q in parts]
    finish(name, parts, **{"reach": 0.11, "spill": 0.55, "dark": 0.6, "shade": "5a3a86", **kw})


# ------------------------------------------------------------------ hats

def beanie():
    knit = cap(0.945, 0.034, 72, 14, col=lambda i, j: ("2fd3c4" if (j // 3) % 2 else "23bcae") if i not in (4, 5, 8) else CREAM)
    a = np.arctan2(knit.v[:, 1], knit.v[:, 0])
    k = 1 + 0.016 * np.cos(a * 24) * np.clip((1.12 - knit.v[:, 2]) / 0.1, 0, 1)
    knit.v[:, :2] *= k[:, None]
    fold = band(0.905, 0.985, 0.052, 72, col=WHITE, dye=1.0)
    a = np.arctan2(fold.v[:, 1], fold.v[:, 0])
    fold.v[:, :2] *= (1 + 0.013 * np.cos(a * 24))[:, None]
    done("beanie", [knit, fold, pom((0, 0.01, 1.205), 0.075, WHITE, 1.0)])


def propeller():
    c = [YEL, RED, YEL, BLUE, YEL, GREEN]
    p = [cap(0.955, 0.022, 48, 12, col=lambda i, j: c[j // 8]), band(0.945, 0.975, 0.03, 48, col=RED)]
    p.append(ball(1, 28, 10, col=RED).size(0.205, 0.15, 0.017).turn("x", 0.16).move(0, -0.255, 0.945))
    p += [tube(0.034, 0.026, 0.02, 14, 0.006, col=RED).move(0, 0.004, 1.132), tube(0.011, 0.011, 0.085, 10, col=STEEL).move(0, 0.004, 1.14)]
    done("propeller", p)
    s = [ball(0.026, 12, col=YEL)]
    for k, col in ((0, RED), (1, BLUE)):
        b = blade(0.2, 0.052, 0.16, 12, 9, 0.62, col=lambda i, j, col=col: WHITE if i == 6 else col)
        s.append(b.turn("z", 0.5).turn("y", PI / 2).turn("z", k * PI))
    done("propeller_spin", s)


def cone():
    prof = [(0.235, 1.005), (0.205, 1.03), (0.183, 1.10), (0.161, 1.16), (0.137, 1.225), (0.116, 1.285), (0.092, 1.35), (0.066, 1.42), (0.05, 1.452), (0.03, 1.465), (0, 1.468)]
    p = [lathe(prof, 32, col=lambda i, j: CREAM if i in (2, 4) else "ff7a1f"), box(0.52, 0.52, 0.05, 0.024, 3, col="ff7a1f").move(0, 0, 1.0)]
    for x in (-1, 1):
        for y in (-1, 1):
            p.append(ball(0.035, 12, col=INK).size(1, 1, 0.45).move(x * 0.2, y * 0.2, 0.977))
    done("cone", tilt(p, 0.07))


def party():
    rows = 15
    c = [VIO, YEL, TEAL, CREAM]
    p = [lathe([(0.165 * (1 - i / rows) + 0.004, 1.055 + 0.36 * i / rows) for i in range(rows + 1)], 32, col=lambda i, j: c[((j + i * 2) // 4) % 4])]
    ruff = lathe([(0.13, 1.05), (0.2, 1.035), (0.205, 1.045), (0.13, 1.075)], 48, col=PINK)
    a = np.arctan2(ruff.v[:, 1], ruff.v[:, 0])
    ruff.v[:, 2] += 0.014 * np.sin(a * 12) * (np.hypot(ruff.v[:, 0], ruff.v[:, 1]) > 0.17)
    p += [ruff, pom((0, 0, 1.43), 0.055, WHITE, 1.0, 20)]
    done("party", tilt(p, 0.12))


def ears():
    p = []
    for s in (-1, 1):
        o = curve([(-0.095, 0), (-0.05, 0.12), (0.0, 0.205), (0.05, 0.12), (0.095, 0)], 22)
        i = curve([(-0.058, 0.02), (-0.03, 0.10), (0.0, 0.158), (0.03, 0.10), (0.058, 0.02)], 18)
        e = join([slab([(q[0], q[1]) for q in o], 0.07, 0.03, 3, col=WHITE, dye=1.0), slab([(q[0], q[1]) for q in i], 0.03, 0.012, 2, col="ff9fc4").move(0, -0.031, 0)])
        p.append(e.turn("z", -s * 0.25).turn("y", s * 0.42).move(s * 0.155, 0.0, 1.0))
    done("cat", p)
    p = []
    for s, pts in ((-1, [(0, 0, 0), (0.0, 0, 0.1), (0.012, 0, 0.21), (0.03, 0, 0.32), (0.05, 0, 0.40)]), (1, [(0, 0, 0), (0.0, 0, 0.1), (0.012, 0, 0.21), (0.065, -0.02, 0.285), (0.135, -0.05, 0.235), (0.158, -0.06, 0.165)])):
        c = np.array(curve(pts, 20))
        t = np.linspace(0, 1, 20)
        r = 0.034 + 0.03 * np.sin(PI * t ** 0.8)
        r[-3:] *= (0.88, 0.62, 0.12)
        c[:, 0] *= 1.0
        e = join([sweep(c, r, 14, col=WHITE, dye=1.0).size(1, 0.62, 1), sweep(c[2:-2], r[2:-2] * 0.6, 10, col="ff9fc4").size(1, 0.62, 1).move(0, -0.021, 0)])
        if s < 0:
            e = e.size(-1, 1, 1)
        p.append(e.turn("y", s * 0.14).move(s * 0.085, 0.0, 1.055))
    done("bunny", p)


def tophat():
    p = [lathe([(0.15, 1.02), (0.30, 1.012), (0.335, 1.026), (0.343, 1.05), (0.33, 1.052), (0.30, 1.038), (0.205, 1.045)], 48, col="3a3560"),
         lathe([(0.205, 1.03), (0.198, 1.10), (0.196, 1.2), (0.208, 1.33), (0.222, 1.375), (0.215, 1.388), (0.0, 1.392)], 40, col="3a3560"),
         lathe([(0.203, 1.045), (0.216, 1.05), (0.214, 1.112), (0.2, 1.118)], 40, col=RED)]
    p += [blade(0.12, 0.05, 0.4, col=WHITE, dye=1.0).turn("y", a).move(0.16, -0.155, 1.09) for a in (0.55, 0.95)]
    p.append(ball(0.028, 12, col=GOLD).move(0.158, -0.16, 1.085))
    done("tophat", tilt(p, -0.13))


def chef():
    b = lathe([(0.20, 1.0), (0.238, 1.0), (0.236, 1.10), (0.225, 1.118)], 60, col=WHITE)
    a = np.arctan2(b.v[:, 1], b.v[:, 0])
    b.v[:, :2] *= (1 + 0.012 * np.cos(a * 20))[:, None]
    g = np.random.default_rng(1)
    at = [(math.cos(TAU * i / 7) * 0.165, math.sin(TAU * i / 7) * 0.155, 1.185 + 0.016 * (i % 2)) for i in range(7)] + [(0.02, 0.01, 1.255), (-0.07, 0.03, 1.27), (0.09, -0.04, 1.262)]
    p = [b, lumps(at, [0.115 + 0.012 * g.random() for _ in range(7)] + [0.135, 0.1, 0.095], 16, col="fffdf8"), band(1.004, 1.03, 0.02, 48, col=WHITE, dye=1.0)]
    done("chef", tilt(p, 0.08), shade="6a5aa8")


def sprout():
    st = curve([(0, 0, 1.09), (0.008, 0, 1.16), (0.0, 0, 1.225), (-0.012, 0, 1.262)], 12)
    p = [sweep(st, np.linspace(0.021, 0.013, 12), 10, col="4aa93f")]
    for s, l, a in ((1, 0.19, 1.12), (-1, 0.165, -1.0)):
        lf = blade(l, 0.066, 0.26, 14, 12, 0.5, col=lambda i, j: "9be04a" if j % 7 else "6fc23c")
        lf = lf.warp(lambda v: np.stack([v[:, 0], v[:, 1] - 1.6 * v[:, 2] ** 2 * 0.6, v[:, 2]], 1))
        p.append(lf.turn("z", PI / 2).turn("y", a).move(-0.01, 0, 1.25))
    p.append(ball(0.05, 14, col="7a5236").size(1.1, 1.0, 0.42).move(0, 0, 1.112))
    done("sprout", p)


def antenna():
    p = [sweep([on(a, 0.0, 0) * 0 + np.array((math.sin(a) * (side(1.0) + 0.012), 0.012, 0.92 + math.cos(a) * 0.215)) for a in np.linspace(-1.35, 1.35, 30)], 0.017, 10, col=INK)]
    for s in (-1, 1):
        t = np.linspace(0, 1, 74)
        up = np.stack([s * (0.085 + 0.075 * t), 0.012 + 0 * t, 1.115 + 0.2 * t], 1)
        coil = up + np.stack([np.cos(t * TAU * 7) * 0.02, np.sin(t * TAU * 7) * 0.02, 0 * t], 1)
        p.append(sweep(coil, 0.006, 6, col=STEEL))
        p.append(pillow_star(0.075, 0.06, 0.6, 5, col=[LIME, YEL][s > 0]).move(s * 0.167, 0.012, 1.365))
        p.append(ball(0.017, 8, 6, col="f4ffc8", glow=(0.5 * (s > 0), TWINKLE)).move(s * 0.167, -0.022, 1.365))
    done("antenna", p)


def viking():
    p = [cap(0.965, 0.026, 48, 12, col=lambda i, j: "b0b8ca" if j % 12 == 0 else STEEL), band(0.94, 0.995, 0.042, 48, 0.12, col=WOOD)]
    p += [ball(0.014, 8, 6, col=GOLD).move(*on(TAU * k / 14, 0.967, 0.045)) for k in range(14)]
    for s in (-1, 1):
        c = np.array(curve([(0.22, 0.01, 1.03), (0.31, 0.01, 1.045), (0.375, 0.01, 1.12), (0.385, 0.0, 1.215)], 16)) * (s, 1, 1)
        p.append(sweep(c, np.linspace(0.055, 0.007, 16), 14, col=lambda i, j: CREAM if i < 10 else mixc(CREAM, "c98a4a", (i - 9) / 7)))
        p.append(ring(0.055, 0.016, 20, 8, col=GOLD).aim((s, 0, 0.12)).move(s * 0.225, 0.01, 1.03))
    p.append(pillow_star(0.05, 0.035, 0.55, 5, col=WHITE, dye=1.0).turn("x", 0.35).move(0, -0.213, 1.035))
    done("viking", p)


def halo():
    done("halo", [ring(0.17, 0.026, 40, 10, col="ffe27a", glow=(0, STEADY)), ring(0.17, 0.034, 40, 8, col=GOLD).size(1, 1, 0.5).move(0, 0, -0.016)])


def crown():
    b = lathe([(0.212, 1.0), (0.24, 0.996), (0.248, 1.012), (0.243, 1.03), (0.252, 1.10), (0.247, 1.108), (0.236, 1.10), (0.225, 1.02)], 80, col=lambda i, j: "ffb01f" if i in (1, 2) else GOLD)
    a = np.arctan2(b.v[:, 1], b.v[:, 0])
    hi = b.v[:, 2] > 1.06
    peak = (0.5 + 0.5 * np.cos(a * 8 + PI / 2 * 8)) ** 1.4
    b.v[hi, 2] += 0.095 * peak[hi]
    b.v[hi, :2] *= (1 + 0.07 * peak[hi])[:, None]
    p = [b, ball(0.215, 24, col="d92f4f").size(1, 1, 0.52).move(0, 0, 1.06)]
    for k in range(8):
        w = TAU * k / 8 + PI / 2
        p.append(ball(0.022, 12, 8, col=GOLD).move(math.cos(w) * 0.27, math.sin(w) * 0.27, 1.212))
        p.append(ball(0.024, 10, 6, col=[RED, SKY, GREEN, VIO][k % 4]).size(1, 1, 1.25).move(math.cos(w) * 0.245, math.sin(w) * 0.245, 1.062))
    done("crown", tilt(p, 0.08))


def bucket():
    st = lambda i, j: "4f86dc" if i not in (1, 3) else "8fb6f2"
    b = lathe([(0.262, 0.955), (0.30, 0.925), (0.345, 0.893), (0.352, 0.897), (0.35, 0.907), (0.305, 0.94), (0.262, 0.972)], 56, col=st)
    a = np.arctan2(b.v[:, 1], b.v[:, 0])
    far = np.clip((np.hypot(b.v[:, 0], b.v[:, 1]) - 0.27) / 0.08, 0, 1)
    b.v[:, 2] += far * 0.018 * np.sin(a * 3 + 0.6)
    p = [b, lathe([(0.268, 0.955), (0.262, 1.02), (0.238, 1.115), (0.222, 1.14), (0.12, 1.155), (0, 1.158)], 48, col="4f86dc"), lathe([(0.262, 0.965), (0.276, 0.968), (0.268, 1.022), (0.254, 1.026)], 48, col=WHITE, dye=1.0)]
    p += [ball(0.009, 8, 5, col=STEEL).move(s * 0.246, y, 1.08) for s in (-1, 1) for y in (-0.03, 0.03)]
    p.append(flower(0.055, PINK).turn("x", -0.1).move(0.12, -0.262, 0.995))
    done("bucket", [fit(q) for q in p])


def ufo():
    s = lathe([(0.0, -0.075), (0.09, -0.072), (0.135, -0.05), (0.235, -0.012), (0.255, 0.004), (0.235, 0.022), (0.14, 0.05), (0.115, 0.056)], 48, col=lambda i, j: ["8a7ae0", "8a7ae0", "a796f2", "d8d2ff", "d8d2ff", "a796f2", GOLD][i])
    p = [s, lathe([(0.112, 0.05), (0.112, 0.085), (0.092, 0.13), (0.052, 0.158), (0, 0.166)], 28, col=lambda i, j: "e4fbff" if 4 < j < 9 and i > 0 else "8fe6ff"), ball(0.02, 10, col=RED).move(0, 0, 0.178)]
    p.append(bulbs(circle(0.236, 12, -0.008), 0.02, ["fff2a0", "8ff5c8", "ff9ad2"], phase=lambda i, n: i / 6.0, seg=8))
    p.append(lathe([(0.0, -0.1), (0.07, -0.1), (0.055, -0.07)], 20, col="c8ffe8", glow=(0, STEADY)))
    done("ufo", p)


def flowers():
    c = [np.array(q) + (0, 0, 0.007 * math.sin(k)) for k, q in enumerate(around(0.985, 0.014, 56))]
    p = [sweep(c, 0.017, 8, closed=True, col="58b04a")]
    cols = [PINK, YEL, "b48cff", ORG, SKY, "ff8fb8", WHITE]
    for k in range(11):
        a = TAU * k / 11
        n = np.array((math.sin(a), -math.cos(a), 0.45))
        f = flower(0.082 if k % 2 else 0.066, cols[k % 7], ORG if cols[k % 7] == YEL else GOLD).turn("x", -0.42).turn("z", a)
        p.append(f.move(*(on(a, 0.99, 0.034) + n * 0.004)))
        for s in (-1, 1):
            p.append(blade(0.075, 0.024, 0.3, 8, 7, col="7ccf52").turn("y", s * 1.15).turn("x", -0.3).turn("z", a + 0.285).move(*on(a + 0.285, 0.988, 0.022)))
    done("flowers", p)


def cake():
    p = [tube(0.24, 0.25, 0.018, 40, 0.007, col=WHITE).move(0, 0, 1.075), tube(0.19, 0.186, 0.105, 40, 0.02, col="ffd9a0").move(0, 0, 1.09), tube(0.125, 0.122, 0.09, 36, 0.016, col="ffd9a0").move(0, 0, 1.193)]
    for r, z, n, col in ((0.196, 1.197, 12, PINK), (0.13, 1.284, 9, CREAM)):
        ice = lathe([(r + 0.001, z - 0.045), (r + 0.01, z - 0.02), (r + 0.004, z + 0.004), (r - 0.03, z + 0.013), (0, z + 0.014)], 72, col=col)
        a = np.arctan2(ice.v[:, 1], ice.v[:, 0])
        low = ice.v[:, 2] < z - 0.03
        ice.v[low, 2] += 0.026 * np.cos(a[low] * n)
        p.append(ice)
    p += [ball(0.024, 10, 8, col="e8263f").move(math.cos(TAU * k / 7) * 0.162, math.sin(TAU * k / 7) * 0.162, 1.228) for k in range(7)]
    p += [ball(0.019, 10, 6, col=WHITE).move(math.cos(TAU * k / 16) * 0.2, math.sin(TAU * k / 16) * 0.2, 1.1) for k in range(16)]
    p += [tube(0.015, 0.015, 0.1, 12, col=lambda i, j: WHITE, dye=1.0).move(0, 0, 1.295), sweep([(0.0165 * math.cos(t), 0.0165 * math.sin(t), 1.3 + 0.085 * t / 15) for t in np.linspace(0, 15, 60)], 0.0045, 5, col=RED)]
    p.append(blade(0.075, 0.021, 1.0, 10, 8, 0.36, col=lambda i, j: "fff6b0" if i < 3 else "ffb13d", glow=(0.2, STEADY)).move(0, 0, 1.4))
    done("cake", tilt(p, 0.05))


def snail():
    b = np.array(curve([(0.0, 0.21, 1.06), (0.0, 0.1, 1.122), (0, -0.02, 1.142), (0, -0.12, 1.135), (0, -0.165, 1.175), (0, -0.178, 1.235)], 26))
    r = np.interp(np.linspace(0, 1, 26), [0, 0.15, 0.4, 0.7, 0.9, 1], [0.012, 0.04, 0.058, 0.055, 0.052, 0.045])
    p = [sweep(b, r, 16, col=lambda i, j: "ffe08a"), ball(0.058, 16, col="ffe08a").move(0, -0.18, 1.24)]
    for s in (-1, 1):
        p.append(sweep(curve([(s * 0.022, -0.185, 1.27), (s * 0.036, -0.196, 1.32), (s * 0.052, -0.203, 1.355)], 8), 0.01, 8, col="ffe08a"))
        p += [ball(0.025, 12, col=WHITE).move(s * 0.053, -0.205, 1.367), ball(0.013, 8, col=INK).move(s * 0.055, -0.224, 1.369), ball(0.012, 8, col="ff9fb0").size(1, 0.5, 0.7).move(s * 0.036, -0.23, 1.228)]
    t = np.linspace(0, 1, 90)
    w = t * TAU * 2.6 + 2.1
    q = 0.118 * (1 - t) ** 0.85
    c = np.stack([0.0 + 0.03 * t, 0.045 + np.cos(w) * q, 1.255 + np.sin(w) * q], 1)
    for s in (-1, 1):
        p.append(sweep(c * (s, 1, 1), 0.062 * (1 - t) ** 0.7 + 0.014, 14, col=lambda i, j: [PINK, "ff8fc4", "ffb27a"][(i // 6) % 3]))
    done("snail", [q.turn("z", 0.35) for q in p])


def sandcastle():
    m = lathe([(0.275, 0.985), (0.255, 1.03), (0.2, 1.085), (0.12, 1.12), (0, 1.13)], 40, col=SAND)
    m.v += wobble(m.v, 0.008, 0.1, 2)[:, None] * (1, 1, 0.4)

    def tower(x, y, z, r, h, roof=None):
        q = [tube(r * 1.06, r, h, 20, 0.006, col=lambda i, j: SAND).move(x, y, z)]
        n = 7
        q += [box(r * 0.52, r * 0.42, r * 0.5, 0.004, 1, col="ffdfa6").move(0, -r * 0.86, h + r * 0.2).turn("z", TAU * k / n).move(x, y, z) for k in range(n)] if not roof else \
             [lathe([(r * 1.25, 0), (r * 1.28, 0.008), (r * 0.55, r * 1.35), (0, r * 2.3)], 20, col=roof).move(x, y, z + h)]
        q.append(box(r * 0.42, 0.012, r * 0.62, 0.005, 1, col="a86a3c").move(x, y - r * 1.02, z + h * 0.62))
        return q
    p = [m] + tower(0, 0.02, 1.1, 0.105, 0.15) + tower(-0.145, -0.05, 1.05, 0.058, 0.13, RED) + tower(0.15, -0.03, 1.045, 0.055, 0.11, TEAL) + tower(0.02, 0.17, 1.045, 0.05, 0.1)
    p += [tube(0.007, 0.006, 0.17, 8, col=WOOD).move(0, 0.02, 1.25), slab([(0, 0), (0, -0.075), (0.125, -0.037)], 0.012, 0.003, 1, col=WHITE, dye=1.0).move(0.005, 0.02, 1.415), ball(0.013, 8, col=GOLD).move(0, 0.02, 1.424)]
    p.append(pillow_star(0.042, 0.024, 0.5, 5, col=ORG).turn("x", 0.75).move(0.045, -0.165, 1.075))
    done("sandcastle", p, dark=0.5)


def volcano():
    seg = 40
    rock = lathe([(0.275, 0.985), (0.262, 1.02), (0.215, 1.09), (0.165, 1.17), (0.125, 1.25), (0.105, 1.30), (0.09, 1.318), (0.07, 1.30), (0.066, 1.27), (0, 1.268)], seg, col=lambda i, j: ["6b4a7c", "775288", "845a92", "96659c", "a872a6", "b87fac", "c88bb0", "8a3d4a", "8a3d4a"][i])
    a = np.arctan2(rock.v[:, 1], rock.v[:, 0])
    rock.v[:, :2] *= (1 + 0.05 * np.cos(a * 7 + 0.5) * np.clip((1.3 - rock.v[:, 2]) / 0.2, 0, 1))[:, None]
    p = [rock, lathe([(0.076, 1.288), (0.05, 1.3), (0, 1.306)], 20, col="ffb02e", glow=(0, STEADY))]
    for k, (w, l, r) in enumerate(((-PI / 2, 0.2, 0.024), (-0.7, 0.13, 0.019), (0.9, 0.18, 0.022), (2.4, 0.15, 0.02), (-2.6, 0.12, 0.018))):
        c = []
        for t in np.linspace(0, 1, 14):
            z = 1.322 - l * t
            q = np.interp(z, [1.09, 1.17, 1.25, 1.30, 1.33], [0.215, 0.165, 0.125, 0.105, 0.088]) + 0.004
            q *= 1 + 0.05 * math.cos(w * 7 + 0.5) * min(1, max(0, (1.3 - z) / 0.2))
            c.append((math.cos(w + 0.12 * math.sin(t * 5)) * q, math.sin(w + 0.12 * math.sin(t * 5)) * q, z))
        rad = r * np.concatenate([np.linspace(0.8, 0.75, 11), [1.05, 1.0, 0.3]])
        p.append(sweep(c, rad, 8, col=lambda i, j: mixc("ffd23e", "ff5a2a", i / 13), glow=(k * 0.21, STEADY)))
    p += [lumps([(0.0, 0.0, 1.40), (0.055, 0.01, 1.445), (-0.045, 0.02, 1.47), (0.02, -0.02, 1.52)], [0.055, 0.055, 0.06, 0.045], 14, col="f3eefc")]
    done("volcano", p, spill=0.8)


def wizard():
    rows = 18
    prof = [(0.255 * (1 - t) ** 0.85 + 0.008, 1.0 + 0.62 * t) for t in np.linspace(0, 1, rows)] + [(0, 1.625)]

    def bend(v):
        t = np.clip((v[:, 2] - 1.0) / 0.62, 0, 1)
        fold = 1 + 0.045 * np.sin(t * 26) * np.clip(1 - abs(t - 0.45) * 2.2, 0, 1)
        return np.stack([v[:, 0] * fold + 0.27 * t ** 2.3, v[:, 1] * fold + 0.06 * t ** 2, v[:, 2] - 0.2 * t ** 2.6], 1)
    p = [lathe(prof, 36, col=lambda i, j: mixc("3f45b8", "6a4fd8", i / rows)).warp(bend)]
    b = lathe([(0.23, 0.995), (0.33, 0.985), (0.395, 0.992), (0.402, 1.0), (0.392, 1.004), (0.33, 0.998), (0.235, 1.012)], 56, col="3f45b8")
    a = np.arctan2(b.v[:, 1], b.v[:, 0])
    b.v[:, 2] += 0.03 * np.sin(a * 2 + 0.4) * np.clip((np.hypot(b.v[:, 0], b.v[:, 1]) - 0.25) / 0.14, 0, 1)
    p += [b, lathe([(0.25, 1.004), (0.275, 1.01), (0.268, 1.035), (0.254, 1.064), (0.235, 1.068)], 40, col=WHITE, dye=1.0)]
    for w, z, r in ((-PI / 2 + 0.05, 1.16, 0.05), (-PI / 2 + 1.0, 1.105, 0.036), (-PI / 2 - 0.95, 1.13, 0.04), (PI / 2 + 0.3, 1.15, 0.05), (PI / 2 - 0.9, 1.11, 0.034), (-PI / 2 - 0.35, 1.3, 0.03)):
        q = 0.255 * (1 - (z - 1) / 0.62) ** 0.85 + 0.01
        s = pillow_star(r, r * 0.55, 0.5, 5, col=GOLD).turn("x", -0.3).turn("z", w + PI / 2)
        s.v = bend(s.v + (math.cos(w) * q, math.sin(w) * q, z))
        p.append(s)
    p.append(pillow_star(0.05, 0.05, 0.55, 5, col="ffe98a", glow=(0, STEADY)).move(0.285, 0.06, 1.42))
    done("wizard", tilt([fit(q) for q in p], -0.06))


def pancakes():
    p = [tube(0.25, 0.262, 0.016, 40, 0.006, col=SKY).move(0, 0, 1.078)]
    g = np.random.default_rng(4)
    for k in range(4):
        r = 0.205 - 0.006 * k
        c = lathe([(0, 0), (r * 0.9, 0.001), (r, 0.014), (r, 0.026), (r * 0.93, 0.038), (0, 0.04)], 40, col=lambda i, j: "ffe3ad" if i in (1, 2, 3) else "e29a4a")
        p.append(c.move(*(g.uniform(-0.013, 0.013, 2)), 1.092 + k * 0.041))
    top = 1.092 + 4 * 0.041
    s = lathe([(0, top + 0.006), (0.13, top + 0.006), (0.16, top + 0.001), (0.165, top - 0.004)], 64, col="b5611f")
    a = np.arctan2(s.v[:, 1], s.v[:, 0])
    s.v[:, :2] *= (1 + 0.14 * np.cos(a * 5 + 1) * (np.hypot(s.v[:, 0], s.v[:, 1]) > 0.1))[:, None]
    p.append(s)
    for w, l in ((-1.75, 0.12), (-0.6, 0.075), (0.65, 0.11), (1.9, 0.09), (3.1, 0.12)):
        c = [(math.cos(w) * q, math.sin(w) * q, z) for q, z in ((0.15, top + 0.003), (0.19, top - 0.002), (0.203, top - 0.02), (0.208, top - l * 0.6), (0.208, top - l))]
        p.append(sweep(curve(c, 14), [0.02] * 10 + [0.022, 0.025, 0.022, 0.008], 8, col="b5611f"))
    p.append(box(0.085, 0.085, 0.035, 0.012, 2, col="ffe75e").turn("z", 0.4).turn("x", 0.08).move(0.0, -0.01, top + 0.024))
    p += [ball(0.036, 14, col="ff3f55").size(1, 1, 1.15).move(-0.1, -0.06, top + 0.035), ball(0.022, 10, col="5a52c8").move(0.1, -0.075, top + 0.022), ball(0.022, 10, col="5a52c8").move(0.118, -0.03, top + 0.022)]
    p += [blade(0.03, 0.01, 0.4, 6, 5, col=GREEN).turn("y", TAU * k / 5 + 0.2).turn("x", -PI / 2 + 0.3).move(-0.1, -0.06, top + 0.072) for k in range(5)]
    done("pancakes", tilt(p, 0.06))


def trophy():
    p = [tube(0.125, 0.115, 0.06, 32, 0.014, col=NAVY).move(0, 0, 1.075), box(0.1, 0.012, 0.034, 0.004, 1, col=GOLD).move(0, -0.122, 1.105)]
    p.append(lathe([(0.085, 1.13), (0.088, 1.142), (0.03, 1.165), (0.026, 1.2), (0.045, 1.222), (0.1, 1.255), (0.142, 1.32), (0.158, 1.41), (0.168, 1.418), (0.166, 1.43), (0.15, 1.43), (0.13, 1.33), (0, 1.29)], 40, col=lambda i, j: "ffdc6a" if i in (7, 8, 9) else GOLD))
    for s in (-1, 1):
        c = np.array(curve([(0.152, 0, 1.395), (0.215, 0, 1.4), (0.238, 0, 1.345), (0.2, 0, 1.285), (0.125, 0, 1.275)], 18)) * (s, 1, 1)
        p.append(sweep(c, 0.017, 10, col=GOLD))
    p.append(pillow_star(0.062, 0.04, 0.52, 5, col=WHITE, dye=1.0).turn("x", 0.12).move(0, -0.15, 1.35))
    done("trophy", tilt(p, 0.05))


# ------------------------------------------------------------------ extras

def scarf():
    c = around(0.575, 0.03, 64, lift=lambda a: -0.02 * math.cos(a))
    p = [sweep(c, 0.058, 14, closed=True, col=lambda i, j: RED if (i // 4) % 2 else CREAM, dye=lambda i, j: 0.0 if (i // 4) % 2 else 1.0)]
    p.append(ball(0.06, 16, col=RED).size(1.05, 0.8, 1).move(*on(0.42, 0.55, 0.055)))
    for k, (a, l) in enumerate(((0.36, 0.25), (0.6, 0.19))):
        rows = 9
        for i in range(rows):
            z = 0.51 - l * i / rows
            q = box(0.085, 0.032, l / rows * 1.12, 0.011, 2, col=RED if i % 2 else CREAM, dye=0.0 if i % 2 else 1.0)
            p.append(q.turn("z", a).move(*on(a + 0.02 * i * (1 if k else -1), z, 0.026 - 0.004 * k)))
        for j in range(4):
            q = on(a + 0.02 * rows * (1 if k else -1) + (j - 1.5) * 0.075, 0.51 - l, 0.026)
            p.append(capsule(q, q - (0, 0, 0.028), 0.009, 6, col=RED))
    done("scarf", p)


def bowtie():
    p = []
    for s in (-1, 1):
        w = lathe([(0.024, 0), (0.035, 0.02), (0.06, 0.07), (0.072, 0.115), (0.06, 0.137), (0, 0.14)], 20, col=lambda i, j: WHITE, dye=1.0).size(1, 0.48, 1).turn("y", s * PI / 2)
        w.v[:, 2] += 0.007 * np.sin(np.abs(w.v[:, 0]) * 40)
        p.append(w)
        p += [ball(0.0115, 8, 5, col=VIO).size(1, 0.5, 1).move(s * x, -0.031 - 0.02 * (x > 0.07), z) for x, z in ((0.05, 0.012), (0.085, 0.032), (0.09, -0.024), (0.118, 0.006))]
    p.append(box(0.05, 0.055, 0.062, 0.018, 3, col=VIO))
    done("bowtie", [q.turn("x", -0.06).move(0, -reach(0.535, 2) - 0.034, 0.535) for q in p])


def specs():
    for name in ("glasses", "shades"):
        cool = name == "shades"
        col = "24222e" if cool else "a4562e"
        p = []
        y = -(reach(0.717, 2) + 0.034)
        for s in (-1, 1):
            o = [(math.copysign(abs(math.cos(t)) ** (0.75 if cool else 1), math.cos(t)) * 0.088, math.copysign(abs(math.sin(t)) ** (0.75 if cool else 1), math.sin(t)) * (0.066 if cool else 0.086)) for t in np.linspace(0, TAU, 36, endpoint=False)]
            r = sweep([(x, 0, z) for x, z in o], 0.0135, 10, closed=True, col=col)
            q = [r]
            if cool:
                q.append(slab(o[::-1], 0.012, 0.003, 1, col="34324e"))
                for x0 in (-0.03, 0.012):
                    q.append(slab([(x0, -0.035), (x0 + 0.022 - 0.008 * (x0 > 0), -0.035), (x0 + 0.056 - 0.008 * (x0 > 0), 0.038), (x0 + 0.034, 0.038)], 0.014, 0.0, col="8f96e8"))
            p += [k.turn("z", s * 0.17).move(s * 0.098, y + 0.004, 0.717) for k in q]
            c = [np.array((s * 0.186, y + 0.022, 0.735))] + [on(s * a, 0.735, 0.016) for a in np.linspace(0.92, 1.75, 8)]
            p.append(sweep(curve(c, 20), 0.011, 8, col=col))
        p.append(sweep(curve([(-0.018, y - 0.004, 0.728), (0, y - 0.012, 0.74), (0.018, y - 0.004, 0.728)], 8), 0.011, 8, col=col))
        done(name, p)


def mustache():
    p = []
    for s in (-1, 1):
        c = np.array(curve([(0.0, 0, 0.0), (0.05, 0, 0.012), (0.105, 0, -0.016), (0.155, 0, -0.012), (0.178, 0, 0.026), (0.16, 0, 0.05)], 26))
        r = np.interp(np.linspace(0, 1, 26), [0, 0.25, 0.6, 0.85, 1], [0.017, 0.034, 0.021, 0.011, 0.004])
        c[:, 1] = [on(x / 0.27, 0.6, 0.012)[1] for x in c[:, 0]]
        c[:, 2] += 0.605
        p.append(sweep(c * (s, 1, 1), r, 12, col=lambda i, j: "5b3423" if (j // 2) % 2 else "6b3f2a"))
    done("mustache", p)


def backpack():
    y = reach(0.42, 3) + 0.1
    p = [box(0.38, 0.2, 0.4, 0.085, 4, col=BLUE).move(0, y - 0.005, 0.43), box(0.392, 0.215, 0.15, 0.07, 4, col="6a83ff").move(0, y + 0.004, 0.57), box(0.27, 0.09, 0.17, 0.04, 3, col=WHITE, dye=1.0).move(0, y + 0.1, 0.36),
         box(0.275, 0.1, 0.05, 0.02, 2, col=YEL).move(0, y + 0.102, 0.425), box(0.05, 0.03, 0.07, 0.012, 2, col=YEL).move(0, y + 0.115, 0.52)]
    p.append(sweep(curve([(-0.05, y, 0.64), (-0.035, y, 0.685), (0.035, y, 0.685), (0.05, y, 0.64)], 14), 0.013, 8, col=YEL))
    for s in (-1, 1):
        p.append(tube(0.058, 0.055, 0.19, 18, 0.02, col="ff8f45").move(s * 0.225, y + 0.0, 0.29))
        c = [on(s * a, z, 0.014) for a, z in ((2.75, 0.6), (2.0, 0.64), (1.25, 0.625), (0.78, 0.56), (0.7, 0.45), (0.95, 0.33), (1.6, 0.28), (2.5, 0.29))]
        p.append(sweep(curve(c, 44), 0.022, 8, col=YEL))
    p += [pillow_star(0.045, 0.03, 0.55, 5, col=PINK).move(0.1, y + 0.16, 0.3), sweep([(0.1, y + 0.15, 0.4), (0.1, y + 0.158, 0.34)], 0.004, 5, col=INK)]
    done("backpack", p)


def headphones():
    c = [(math.sin(a) * (side(0.76) + 0.052), 0.01, 0.76 + math.cos(a) * 0.285) for a in np.linspace(-1.5, 1.5, 34)]
    p = [sweep(c, 0.026, 12, col=INK), sweep([(x * 0.965, y, 0.76 + (z - 0.76) * 0.945) for x, y, z in c[7:-7]], 0.03, 12, col=PINK)]
    for s in (-1, 1):
        x = side(0.73)
        p += [tube(0.102, 0.108, 0.05, 28, 0.018, col=INK).turn("y", s * PI / 2).move(s * (x - 0.012), 0.01, 0.735), tube(0.092, 0.082, 0.042, 28, 0.014, col=PINK).turn("y", s * PI / 2).move(s * (x + 0.032), 0.01, 0.735),
              tube(0.052, 0.048, 0.014, 24, 0.005, col=WHITE, dye=1.0).turn("y", s * PI / 2).move(s * (x + 0.07), 0.01, 0.735)]
    done("headphones", p)


def cape():
    n, m = 25, 12
    v, f, c = [], [], []
    for face in (0, 1):
        for i in range(m):
            t = i / (m - 1)
            for j in range(n):
                u = j / (n - 1) * 2 - 1
                w = 0.2 + 0.13 * t ** 0.8
                v.append((u * w, 0.02 + 0.055 * t + (0.02 + 0.02 * t) * math.cos(u * PI * 3.5) * (0.35 + 0.65 * t) - 0.06 * u * u * (1 - 0.5 * t) + (0.006 - 0.012 * face), -0.53 * t - 0.022 * math.cos(u * PI * 3.5 + 0.4) * t))
        for i in range(m - 1):
            for j in range(n - 1):
                a = face * n * m + i * n + j
                q = (a, a + 1, a + n + 1, a + n)
                f.append(q if face == 0 else q[::-1])
                c.append(("ffcf45" if i == m - 2 else RED) if face == 0 else "ffb03a")
    edge = [(i * n, (i + 1) * n) for i in range(m - 1)] + [((i + 1) * n - 1 + n, (i + 1) * n - 1) for i in range(m - 1)] + [((m - 1) * n + j, (m - 1) * n + j + 1) for j in range(n - 1)]
    for a, b in edge:
        f.append((a, b, b + n * m, a + n * m))
        c.append(YEL)
    done("cape", [Part(v, f, c), sweep(curve([(-0.2, -0.02, 0.005), (-0.1, 0.035, 0.012), (0.1, 0.035, 0.012), (0.2, -0.02, 0.005)], 20), 0.028, 10, col=RED)], reach=0.08)
    p = [sweep([on(a, 0.61 - 0.05 * math.cos(a), 0.012) for a in np.linspace(-2.45, 2.45, 50)], 0.017, 8, col=YEL), pillow_star(0.062, 0.045, 0.55, 5, col=WHITE, dye=1.0).move(*on(0, 0.55, 0.035))]
    done("cape_clasp", p)


def medal():
    p = []
    for s in (-1, 1):
        c = curve([on(s * PI, 0.62, 0.006), on(s * 2.4, 0.62, 0.006), on(s * 1.5, 0.63, 0.006), on(s * 0.75, 0.58, 0.008), on(s * 0.28, 0.49, 0.01), on(0.0, 0.42, 0.012)], 34)
        p.append(sweep(c, 0.021, 8, col=lambda i, j: BLUE if j % 8 not in (2, 3) else WHITE))
    o = on(0, 0.35, 0.03)
    p += [ring(0.022, 0.008, 16, 6, col=GOLD).turn("x", PI / 2).move(0, o[1], 0.435), tube(0.088, 0.088, 0.03, 40, 0.01, col=GOLD).turn("x", PI / 2).move(0, o[1] + 0.005, 0.35), ring(0.076, 0.008, 36, 6, col="ffdf7a").turn("x", PI / 2).move(0, o[1] - 0.025, 0.35),
          pillow_star(0.054, 0.028, 0.52, 5, col="fff0a8").move(0, o[1] - 0.026, 0.35)]
    done("medal", p)


def swimring():
    c = around(0.265, 0.048, 72)
    p = [sweep(c, 0.078, 16, closed=True, col=lambda i, j: TEAL if (i // 6) % 2 else WHITE, dye=lambda i, j: 0.0 if (i // 6) % 2 else 1.0)]
    # a small whale looks out in front
    o = on(0, 0.3, 0.12)
    h = [ball(1, 20, col=lambda i, j: CREAM if i < 4 else "4aa8f0").size(0.098, 0.1, 0.085).move(*o)]
    for s in (-1, 1):
        h += [ball(0.016, 10, col=INK).move(o[0] + s * 0.055, o[1] - 0.083, o[2] + 0.016), blade(0.075, 0.03, 0.4, 8, 7, col="4aa8f0").turn("y", s * 2.0).move(o[0] + s * 0.085, o[1], o[2] - 0.02)]
    h.append(sweep([(0, o[1], o[2] + 0.08), (0, o[1], o[2] + 0.115)], 0.008, 8, col="bfeaff"))
    h += [ball(0.02, 10, col="bfeaff").size(1.2, 1, 0.8).move(x, o[1], o[2] + z) for x, z in ((-0.022, 0.128), (0.022, 0.128), (0, 0.142))]
    b = on(PI, 0.3, 0.12)
    h += [blade(0.12, 0.05, 0.35, 10, 8, 0.6, col="4aa8f0").turn("y", s * 0.75).turn("x", -0.35).move(0, b[1] - 0.02, b[2] + 0.02) for s in (-1, 1)]
    done("swimring", p + h)


def wings():
    for s, name in ((1, "wing_l"), (-1, "wing_r")):
        p = []
        for cx, cz, a, r, sq in ((0.18, 0.13, 0.62, 0.205, 0.72), (0.135, -0.125, 2.2, 0.15, 0.78)):
            def lobe(k, n=30):
                o = []
                for t in np.linspace(0, TAU, n, endpoint=False):
                    q = r * k * (1 + 0.07 * math.cos(3 * t))
                    x, z = math.cos(t) * q * sq, math.sin(t) * q
                    o.append((cx + math.cos(a) * x + math.sin(a) * z, cz - math.sin(a) * x + math.cos(a) * z))
                return o[::-1]
            p += [slab(lobe(1.0), 0.024, 0.009, 2, col="4a2f9c"), slab(lobe(0.83), 0.034, 0.008, 2, col=WHITE, dye=1.0), slab(lobe(0.46), 0.042, 0.008, 2, col=PINK if cz > 0 else TEAL)]
            p += [ball(0.017, 8, 5, col=YEL).size(1, 0.9, 1).move(cx + math.sin(a + w) * r * 0.9, 0, cz + math.cos(a + w) * r * 0.9) for w in np.linspace(-0.9, 0.9, 5)]
        p.append(sweep(curve([(0, 0, -0.1), (0.012, 0, 0.0), (0, 0, 0.1)], 8), 0.018, 8, col="4a2f9c"))
        done(name, [q.size(s, 1, 1) for q in p])


def ukulele():
    r = lambda t: 0.118 + 0.030 * math.cos(2 * t) - 0.012 * math.cos(t)
    o = [(r(t) * math.sin(t) * 0.94, r(t) * math.cos(t) * -1.12) for t in np.linspace(0, TAU, 48, endpoint=False)]
    p = [slab(o[::-1], 0.082, 0.016, 3, col="e08a3c"), slab([(x * 0.86, z * 0.86) for x, z in o][::-1], 0.09, 0.004, 1, col="ffbe6e")]
    p += [tube(0.043, 0.043, 0.004, 28, col="5a2f1e").turn("x", -PI / 2).move(0, 0.045, 0.03), ring(0.047, 0.006, 32, 6, col=WHITE, dye=1.0).turn("x", PI / 2).move(0, 0.046, 0.03)]
    p += [box(0.05, 0.032, 0.32, 0.01, 2, col="8a4a2a").move(0, 0.036, 0.265), box(0.075, 0.034, 0.09, 0.014, 2, col="8a4a2a").move(0, 0.034, 0.455), box(0.085, 0.022, 0.02, 0.006, 1, col="8a4a2a").move(0, 0.05, -0.075)]
    p += [box(0.05, 0.006, 0.005, 0.0015, 1, col=STEEL).move(0, 0.054, z) for z in (0.14, 0.185, 0.23, 0.275, 0.32, 0.365)]
    for x in (-0.0165, -0.0055, 0.0055, 0.0165):
        p.append(sweep([(x, 0.062, -0.07), (x, 0.058, 0.41)], 0.0018, 4, col=CREAM))
    p += [ball(0.013, 8, col=CREAM).move(s * 0.048, 0.034, z) for s in (-1, 1) for z in (0.435, 0.475)]
    y = reach(0.45, 3) + 0.062
    p = [q.turn("y", -0.62).move(0.05, y, 0.42) for q in p]
    done("ukulele", p + [strap(0.32, 0.64, PINK, 0.017)])


def balloon():
    t = np.linspace(0, 1, 20)
    s = np.stack([0.02 * np.sin(t * 7), 0.10 * t + 0.02 * np.sin(t * 5), 0.72 * t], 1)
    p = [sweep(s, 0.005, 5, col=CREAM)]
    o = s[-1]
    b = lathe([(0.0, 0.0), (0.02, 0.008), (0.045, 0.045), (0.1, 0.115), (0.148, 0.2), (0.163, 0.275), (0.148, 0.35), (0.1, 0.41), (0.045, 0.436), (0, 0.44)], 28, col=lambda i, j: WHITE, dye=1.0)
    p += [b.move(*o), lathe([(0.004, -0.004), (0.024, -0.022), (0.02, -0.024), (0, -0.01)], 12, col=WHITE, dye=1.0).move(*o)]
    # a painted face
    p += [ball(0.015, 10, col=INK).size(1, 0.5, 1.5).move(o[0] + x, o[1] + 0.155, o[2] + 0.29) for x in (-0.045, 0.045)]
    p += [ball(0.019, 10, col="ff9fc4").size(1, 0.4, 0.7).move(o[0] + x, o[1] + 0.146, o[2] + 0.25) for x in (-0.077, 0.077)]
    done("balloon", p, shade="8a5aa8")
    y = reach(0.5, 3)
    done("balloon_knot", [strap(0.36, 0.62, "6a4fd8", 0.015), ring(0.026, 0.009, 18, 6, col=GOLD).turn("x", PI / 2).move(0, y + 0.024, 0.5)])


def jetpack():
    y = reach(0.42, 3) + 0.085
    p = [box(0.2, 0.09, 0.27, 0.035, 3, col=CREAM).move(0, y - 0.015, 0.45), box(0.13, 0.03, 0.12, 0.012, 2, col=NAVY).move(0, y + 0.032, 0.48)]
    p += [ball(0.014, 8, 6, col=c, glow=(k / 3, TWINKLE)).move(-0.035 + 0.035 * k, y + 0.05, 0.505) for k, c in enumerate(("ff7a7a", "ffe27a", "8ff5a8"))] + [box(0.085, 0.014, 0.018, 0.005, 1, col=GOLD).move(0, y + 0.047, 0.455)]
    for s in (-1, 1):
        x = s * 0.145
        p.append(lathe([(0.03, 0.235), (0.062, 0.225), (0.05, 0.27), (0.045, 0.285), (0.082, 0.31), (0.088, 0.34), (0.088, 0.53), (0.083, 0.56), (0.066, 0.605), (0.036, 0.645), (0, 0.66)], 28,
                       col=lambda i, j: STEEL if i < 3 else (WHITE if i == 6 else (RED if i > 6 or i < 5 else CREAM)), dye=lambda i, j: 1.0 if i == 6 else 0.0).move(x, y + 0.02, 0))
        p.append(ball(0.016, 10, col=GOLD).move(x, y + 0.02, 0.665))
        p.append(slab([(0, 0.0), (0.075, -0.045), (0.08, 0.02), (0, 0.13)], 0.018, 0.005, 1, col=ORG).size(s, 1, 1).move(x + s * 0.08, y + 0.02, 0.33))
        c = [on(s * a, z, 0.013) for a, z in ((2.75, 0.6), (2.0, 0.64), (1.25, 0.625), (0.78, 0.56), (0.7, 0.45), (0.95, 0.33), (1.6, 0.28), (2.5, 0.29))]
        p.append(sweep(curve(c, 44), 0.02, 8, col="4a4668"))
    p.append(tube(0.04, 0.04, 0.02, 20, 0.007, col=GOLD).turn("x", PI / 2).move(*on(0, 0.45, 0.02)))
    p.append(sweep([on(a, 0.45, 0.012) for a in np.linspace(-0.72, 0.72, 16)], 0.018, 8, col="4a4668"))
    done("jetpack", p)
    f = []
    for s in (-1, 1):
        f += [blade(0.2, 0.048, 1.0, 12, 8, 0.3, col=lambda i, j: mixc("ffe27a", "ff6a2a", i / 7), glow=(0.0, TWINKLE)).turn("x", PI).move(s * 0.145, 0, 0)]
    done("jet_flame", f)


def snowboard():
    n = 40
    o = []
    for t in np.linspace(0, TAU, n, endpoint=False):
        o.append((0.098 * math.copysign(abs(math.cos(t)) ** 0.6, math.cos(t)), 0.44 * math.copysign(abs(math.sin(t)) ** 0.85, math.sin(t))))
    k = lambda q: (np.clip(np.abs(q[:, 2]) - 0.3, 0, 1) ** 2) * 2.6
    b = slab(o[::-1], 0.026, 0.008, 2, col=INK)
    p = [b, slab([(x * 0.9, z * 0.965) for x, z in o][::-1], 0.032, 0.003, 1, col="38b6ff")]
    for z, w, c in ((0.14, 0.05, YEL), (0.06, 0.05, ORG), (-0.02, 0.05, PINK), (-0.10, 0.05, WHITE)):
        p.append(slab([(-0.087, z - w), (0.087, z), (0.087, z + w), (-0.087, z)][::1], 0.036, 0.0, col=c, dye=1.0 if c == WHITE else 0.0))
    p.append(pillow_star(0.05, 0.05, 0.55, 5, col=WHITE).move(0, 0.0, 0.305))
    y = reach(0.5, 3) + 0.075
    p = [q.warp(lambda v: v + np.stack([0 * v[:, 0], np.clip(np.abs(v[:, 2]) - 0.3, 0, 1) ** 2 * 2.2, 0 * v[:, 0]], 1)).turn("y", 0.42).move(0, y, 0.5) for q in p]
    p += [box(0.1, 0.05, 0.05, 0.016, 2, col="4a4668").turn("y", 0.42).move(x, y - 0.03, z) for x, z in ((0.075, 0.67), (-0.075, 0.33))]
    done("snowboard", p + [strap(0.34, 0.64, "4a4668", 0.017), box(0.05, 0.022, 0.04, 0.008, 2, col=GOLD).turn("y", 0.4).move(*on(0, 0.49, 0.022))])


# ------------------------------------------------------------------ for the league and the cups

def laurel():
    p = []
    for s in (1, -1):
        for i, a in enumerate(np.linspace(PI * 0.97, 0.36, 12)):
            z = 0.955 + 0.045 * math.sin(a * 0.5) + 0.012 * (i % 2)
            for row, (up, lean, l) in enumerate(((-0.85, -0.42, 0.125), (-1.55, -0.16, 0.115))):
                l *= 1.0 - 0.25 * max(0, i - 8) / 3
                leaf = blade(l, l * 0.29, 0.30, 10, 8, 0.46, col=lambda i_, j, r=row: "ffd658" if (i_ + r) % 7 else "fff0a8")
                p.append(leaf.turn("y", up * s).turn("x", lean).turn("z", a * s).move(*on(a * s, z + (0.018 if row == 0 else -0.012), 0.022)))
            if i % 3 == 1:
                p.append(ball(0.017, 10, col="ff5d6c").move(*on(a * s, z, 0.045)))
        p.append(sweep([on(a * s, 0.955 + 0.045 * math.sin(a * 0.5), 0.012) for a in np.linspace(PI, 0.42, 26)], 0.011, 7, col="d99a1c"))
    k = on(PI, 0.955 + 0.045, 0.045)
    for s in (1, -1):                                   # a bow at the back, where the player looks at it
        p.append(blade(0.115, 0.042, 0.55, 12, 8, 0.6, col=WHITE, dye=1.0).turn("y", 1.15 * s).move(*k))
        p.append(slab([(-0.024, 0), (0.024, 0), (0.030, -0.15), (0.0, -0.125), (-0.030, -0.15)], 0.012, 0.004, 1, col=WHITE, dye=1.0).turn("y", -0.32 * s).move(*k))
    p.append(ball(0.026, 12, col=GOLD).move(*k))
    done("laurel", p)


def tiara():
    p = [band(0.935, 0.975, 0.026, 64, col=GOLD)]
    p.append(sweep(around(0.984, 0.026, 60), 0.0075, 6, closed=True, col="fff4c2"))
    for i, a in enumerate((0.0, 0.52, -0.52, 1.0, -1.0, 1.45, -1.45)):
        k = 1.0 - 0.30 * abs(a) / 1.45
        r = 0.205 * k if i == 0 else 0.15 * k
        o = on(a, 0.965, 0.022)
        shell = scallop(r, 7, 1.12, 0.22, 7, 4)
        shell.c = [rgb("ffd9ea") if i % 2 == 0 else rgb("bff3ea")] * len(shell.f)
        p.append(shell.turn("x", 0.22).turn("z", a).move(*o))
        rim = [(r * 1.02 * (1 - 0.13 * (u / 1.12) ** 2) * math.sin(u), -0.012, r * 1.02 * (1 - 0.13 * (u / 1.12) ** 2) * math.cos(u)) for u in np.linspace(-1.12, 1.12, 24)]
        p.append(sweep(rim, 0.0085, 6, col=GOLD).turn("x", 0.22).turn("z", a).move(*o))
        p.append(ball(0.040 * k if i else 0.056, 18, col="fffaf2").move(0, -0.045 * k if i else -0.066, 0.052 * k if i else 0.072).turn("x", 0.22).turn("z", a).move(*o))
    for a in np.linspace(1.9, TAU - 1.9, 9):
        p.append(ball(0.021, 12, col="fffaf2").move(*on(a, 0.995, 0.028)))
    done("tiara", p)


def beacon():
    z = 1.075
    g = np.random.default_rng(8)
    rock = [ball(q, 12, col=c).size(1, 0.95, 0.72).move(x, y, zz) for x, y, zz, q, c in
            ((0, 0.01, z, 0.15, "9aa6b8"), (0.11, -0.03, z - 0.02, 0.085, "8592a6"), (-0.12, -0.01, z - 0.025, 0.09, "a9b4c4"), (0.02, -0.12, z - 0.03, 0.08, "8c98ac"), (-0.03, 0.13, z - 0.03, 0.09, "97a3b6"), (0.09, 0.09, z - 0.03, 0.075, "a9b4c4"))]
    grass = [ball(0.128, 16, col="6fd06a").size(1, 0.95, 0.42).move(0, 0.01, z + 0.075)]
    prof = [(0.085, 0.0), (0.083, 0.02), (0.079, 0.066), (0.0755, 0.066), (0.072, 0.132), (0.0705, 0.132), (0.066, 0.198), (0.064, 0.198), (0.060, 0.264), (0.062, 0.272)]
    tower = lathe(prof, 28, col=lambda i, j: WHITE if i in (3, 4, 7, 8) else "ffffff", dye=lambda i, j: 0.0 if i in (3, 4, 7, 8) else 1.0).move(0, 0.01, z + 0.105)
    t = z + 0.105 + 0.27
    p = rock + grass + [tower, tube(0.095, 0.095, 0.022, 28, 0.008, col=WHITE).move(0, 0.01, t), ring(0.088, 0.006, 28, 6, col="4a4668").move(0, 0.01, t + 0.058)]
    p += [tube(0.005, 0.005, 0.06, 6, col="4a4668").move(0.088 * math.cos(a), 0.01 + 0.088 * math.sin(a), t) for a in np.linspace(0, TAU, 10, endpoint=False)]
    p += [tube(0.044, 0.044, 0.085, 18, col="ffef9a", glow=(0, STEADY)).move(0, 0.01, t + 0.02)]
    p += [tube(0.0055, 0.0055, 0.09, 6, col="4a4668").move(0.047 * math.cos(a), 0.01 + 0.047 * math.sin(a), t + 0.018) for a in np.linspace(0, TAU, 6, endpoint=False)]
    p += [lathe([(0.074, 0), (0.070, 0.012), (0.046, 0.05), (0.018, 0.078), (0, 0.082)], 24, col=WHITE, dye=1.0).move(0, 0.01, t + 0.10), ball(0.017, 12, col=GOLD).move(0, 0.01, t + 0.195)]
    p += [box(0.034, 0.02, 0.055, 0.008, 2, col="6b4a35").move(0, -0.072, z + 0.135), ball(0.010, 8, col="ffef9a", glow=(0, STEADY)).size(1, 0.5, 1.3).move(0, -0.062, z + 0.275)]
    for a in (0.6, 2.4, 4.1):                           # gulls
        c = np.array((math.sin(a) * 0.17, -math.cos(a) * 0.17, t + 0.05 + 0.03 * math.sin(a * 3)))
        for s in (1, -1):
            p.append(blade(0.055, 0.016, 0.4, 8, 6, 0.4, col=WHITE).turn("y", 1.05 * s).turn("z", a).move(*c))
        p.append(ball(0.013, 8, col=WHITE).size(1, 1.7, 1).turn("z", a).move(*c))
    done("beacon", p)


def pleats(r, thick, folds, col, dye):
    """A round of pleated ribbon that faces the front."""
    v, f = [(0, -thick, 0), (0, 0, 0)], []
    n = folds * 4
    for u, h in ((0.45, 1.0), (0.97, 0.8), (1.0, 0.45)):
        for i in range(n):
            a = TAU * i / n
            w = math.cos(TAU * i / 4)
            q = r * u * (1 + 0.05 * w)
            v.append((q * math.sin(a), -thick * h - 0.10 * r * w * u, q * math.cos(a)))
    for i in range(n):
        j = (i + 1) % n
        f.append((0, 2 + i, 2 + j))
        for k in (0, 1):
            f.append((2 + k * n + i, 2 + (k + 1) * n + i, 2 + (k + 1) * n + j, 2 + k * n + j))
        f.append((2 + 2 * n + i, 1, 2 + 2 * n + j))
    return Part(v, [q[::-1] for q in f], col, dye)


def rosette_parts(k=1.0, tails=True):
    p = [pleats(0.105 * k, 0.020 * k, 16, WHITE, 1.0), pleats(0.082 * k, 0.034 * k, 14, "fff3df", 0.0),
         tube(0.052 * k, 0.050 * k, 0.018 * k, 28, 0.006 * k, col=GOLD).turn("x", PI / 2).move(0, -0.032 * k, 0), pillow_star(0.036 * k, 0.022 * k, 0.55, 5, col="fffbe8").move(0, -0.052 * k, 0)]
    if tails:
        for s, c, d in ((1, WHITE, 1.0), (-1, WHITE, 1.0), (0, "fff3df", 0.0)):
            w = 0.030 * k
            p.append(slab([(-w, 0), (w, 0), (w * 1.12, -0.22 * k), (0, -0.185 * k), (-w * 1.12, -0.22 * k)], 0.010 * k, 0.003 * k, 1, col=c, dye=d).turn("y", -0.30 * s).turn("x", -0.13).move(0, -0.006 - 0.005 * (s == 0), -0.03 * k))
    return p


def rosette():
    a, z = 0.42, 0.50
    done("rosette", [q.turn("z", a).move(*on(a, z, 0.012)) for q in rosette_parts()])


def sash():
    rows = [(-1.0, 0.001), (-0.93, 0.013), (-0.80, 0.017), (-0.76, 0.017), (-0.4, 0.018), (0.0, 0.018), (0.4, 0.018), (0.76, 0.017), (0.80, 0.017), (0.93, 0.013), (1.0, 0.001)]
    n, w = 84, 0.062
    v, f, c, d = [], [], [], []
    for i in range(n):
        a = TAU * i / n
        mid = 0.50 - math.sin(a) * 0.155
        lean = 1.0 + 0.5 * abs(math.cos(a))            # as wide on the chest as on the hips
        for u, h in rows:
            v.append(on(a, mid + u * w * lean, h))
    m = len(rows)
    for i in range(n):
        for j in range(m - 1):
            f.append((i * m + j, ((i + 1) % n) * m + j, ((i + 1) % n) * m + j + 1, i * m + j + 1))
            gold = j in (1, 2, 7, 8)
            c.append(GOLD if gold else WHITE)
            d.append(0.0 if gold else 1.0)
    p = [Part(v, f, c, d)]
    a = PI / 2 * 0.80                                    # the knot sits on the left hip
    z = 0.50 - math.sin(a) * 0.155
    for s in (0.35, -0.12):
        tail = slab([(-0.045, 0.02), (0.045, 0.02), (0.052, -0.20), (0.0, -0.17), (-0.052, -0.20)], 0.014, 0.004, 1, col=WHITE, dye=1.0)
        p.append(tail.turn("y", s).turn("x", 0.10).turn("z", a).move(*on(a, z, 0.022)))
    p += [q.turn("z", a).move(*on(a, z, 0.02)) for q in rosette_parts(0.80, False)]
    for q, col in ((0.0, GOLD), (0.42, "fffbe8"), (-0.42, "fffbe8")):
        zz = 0.50 - math.sin(q) * 0.155
        p.append(pillow_star(0.036 if q == 0 else 0.026, 0.018, 0.55, 5, col=col).turn("y", 0.35).turn("z", q).move(*on(q, zz, 0.024)))
    done("sash", p, dark=0.5)


def banner():
    y = reach(0.5, 3) + 0.055
    p = [tube(0.013, 0.013, 1.10, 12, col="b9773f").move(0, 0, -0.12), ball(0.030, 14, col=GOLD).move(0, 0, 1.0), sweep([(-0.20, 0, 0.93), (0.20, 0, 0.93)], 0.011, 10, col="b9773f"),
         ball(0.018, 10, col=GOLD).move(0.205, 0, 0.93), ball(0.018, 10, col=GOLD).move(-0.205, 0, 0.93)]
    wave = lambda v: v + np.stack([0 * v[:, 0], 0.018 * np.sin(v[:, 0] * 16 + v[:, 2] * 9) * np.clip((0.93 - v[:, 2]) * 4, 0, 1), 0 * v[:, 0]], 1)
    grid = lambda x0, x1, z0, z1, dy, col, dye, tip=0.0: _cloth(x0, x1, z0, z1, dy, col, dye, tip)
    cloth = [grid(-0.18, 0.18, 0.44, 0.935, 0.009, WHITE, 1.0, 0.10), grid(-0.18, -0.158, 0.44, 0.935, 0.012, GOLD, 0.0, 0.0), grid(0.158, 0.18, 0.44, 0.935, 0.012, GOLD, 0.0, 0.0), grid(-0.18, 0.18, 0.90, 0.935, 0.013, GOLD, 0.0, 0.0)]
    cloth += [pillow_star(0.105, 0.045, 0.55, 5, col="fffbe8").move(0, 0, 0.71)]
    cloth += [ball(0.016, 10, col=GOLD).move(x, 0, 0.44 - (0.10 if x else 0.0) - 0.012) for x in (-0.18, 0.18)]
    p[2:5] = [q.move(0, 0.022, 0) for q in p[2:5]]
    p += [q.warp(wave).move(0, 0.034, 0) for q in cloth]
    done("banner", p)
    done("banner_strap", [strap(0.36, 0.62, "6a4fd8", 0.015), tube(0.030, 0.030, 0.15, 14, 0.008, col="4a4668").move(0, y - 0.004, 0.37)])


def _cloth(x0, x1, z0, z1, dy, col, dye, tip):
    """Hanging cloth, a little thicker than nothing; tip = how much longer the corners are than the middle."""
    nx, nz = max(2, int((x1 - x0) / 0.03)), max(2, int((z1 - z0) / 0.035))
    v, f = [], []
    for s in (-1, 1):
        for i in range(nz + 1):
            for j in range(nx + 1):
                x = x0 + (x1 - x0) * j / nx
                low = z0 - tip * abs(x) / max(abs(x0), abs(x1))
                v.append((x, s * dy, low + (z1 - low) * i / nz))
    k = (nx + 1) * (nz + 1)
    at = lambda s, i, j: s * k + i * (nx + 1) + j
    for i in range(nz):
        for j in range(nx):
            q = (at(0, i, j), at(0, i, j + 1), at(0, i + 1, j + 1), at(0, i + 1, j))
            f += [q, tuple(x + k for x in q[::-1])]
    edge = [(0, j) for j in range(nx + 1)] + [(i, nx) for i in range(1, nz + 1)] + [(nz, j) for j in range(nx - 1, -1, -1)] + [(i, 0) for i in range(nz - 1, 0, -1)]
    for a, b in zip(edge, edge[1:] + edge[:1]):
        f.append((at(0, *b), at(0, *a), at(1, *a), at(1, *b)))
    return Part(v, f, col, dye)


# ------------------------------------------------------------------ sports gear

def solid(grid, thick, col=WHITE, dye=0.0, loop=False):
    """A sheet of points [row][column] with a normal each -> a body `thick` deep. col and dye may be functions of (row, column)."""
    P = np.array([[q[0] for q in r] for r in grid], float)
    N = np.array([[q[1] for q in r] for r in grid], float)
    m, n = P.shape[:2]
    v = np.concatenate([P.reshape(-1, 3), (P - N * thick).reshape(-1, 3)])
    f, c, d = [], [], []
    pick = lambda x, i, j: x(i, j) if callable(x) else x
    for i in range(m - 1):
        for j in range(n if loop else n - 1):
            a, b, e, g = i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j
            f += [(a, b, e, g), tuple(x + m * n for x in (g, e, b, a))]
            c += [pick(col, i, j)] * 2
            d += [pick(dye, i, j)] * 2
    edge = [(0, j) for j in range(n)] + [(i, n - 1) for i in range(1, m)] + [(m - 1, j) for j in range(n - 2, -1, -1)] + [(i, 0) for i in range(m - 2, 0, -1)]
    if loop:
        rims = [[(0, j) for j in range(n)], [(m - 1, j) for j in range(n - 1, -1, -1)]]
    else:
        rims = [edge]
    for rim in rims:
        for (a, b), (e, g) in zip(rim, rim[1:] + rim[:1]):
            q0, q1 = a * n + b, e * n + g
            f.append((q1, q0, q0 + m * n, q1 + m * n))
            c.append(pick(col, min(a, e, m - 2), min(b, g, n - (1 if loop else 2))))
            d.append(pick(dye, min(a, e, m - 2), min(b, g, n - (1 if loop else 2))))
    # outside is where the normals point
    w = np.cross(P[0, 1] - P[0, 0], P[1, 0] - P[0, 0]).dot(N[0, 0])
    if w < 0:
        f = [q[::-1] for q in f]
    return Part(v, f, c, d)


def skin_normal(a, z):
    e = 0.01
    t = on(a + e, z) - on(a - e, z)
    u = on(a, min(z + e, shape[0][-1, 0] - 1e-3)) - on(a, z - e)
    k = np.cross(t, u)
    return k / np.linalg.norm(k)


def patch(a, half, z0, z1, h, thick=0.02, n=20, m=9, soft=0.10, col=WHITE, dye=0.0, dome=0.0):
    """A piece of cloth or a plate on the body: `half` = half its width as an angle, h above the skin. Its corners are round."""
    g = []
    for i in range(m):
        v = -math.cos(PI * i / (m - 1)) if m > 4 else 2 * i / (m - 1) - 1
        r = []
        for j in range(n):
            u = -math.cos(PI * j / (n - 1)) * 0.35 + 0.65 * (2 * j / (n - 1) - 1)
            x, y = u * (1 - soft * v ** 4), v * (1 - soft * u ** 4)
            aa, z = a + half * x, (z0 + z1) / 2 + (z1 - z0) / 2 * y
            N = skin_normal(aa, z)
            r.append((on(aa, z) + N * (h + dome * (1 - max(abs(u), abs(v)) ** 2.5)), N))
        g.append(r)
    return solid(g, thick, col, dye)


def ribbon(pts, normals, w, thick, col=WHITE, dye=0.0, loop=False):
    """A flat band along the points, facing the normals; col and dye may be functions of (step, row across)."""
    P, N = np.array(pts, float), np.array(normals, float)
    T = np.roll(P, -1, 0) - np.roll(P, 1, 0) if loop else np.gradient(P, axis=0)
    B = np.cross(N, T)
    B /= np.linalg.norm(B, axis=1, keepdims=True)
    N = np.cross(T, B)
    N /= np.linalg.norm(N, axis=1, keepdims=True)
    w = np.broadcast_to(np.asarray(w, float), (len(P),))
    row = [(-1.0, -0.35), (-0.82, 0.0), (0.0, 0.05), (0.82, 0.0), (1.0, -0.35)]
    grid = [[(P[k] + B[k] * w[k] * x + N[k] * thick * y, N[k]) for k in range(len(P))] for x, y in row]
    swap = lambda q: (lambda i, j: q(j, i)) if callable(q) else q
    return solid(grid, thick, swap(col), swap(dye), loop)


def lie(way, h, n=48, loop=False):
    """Points and normals along a way [(angle, height)] on the body."""
    q = curve([(a, z, 0) for a, z in way], n)
    return [on(a, z, 0) + skin_normal(a, z) * h for a, z, _ in q], [skin_normal(a, z) for a, z, _ in q]


def belt_way(z, h, n=72, lift=lambda a: 0.0):
    t = np.linspace(0, TAU, n, endpoint=False)
    return [on(a, z + lift(a), 0) + skin_normal(a, z + lift(a)) * h for a in t], [skin_normal(a, z + lift(a)) for a in t]


def bill(a0, spread, out, z, drop, col, dye=0.0, n=22, m=7, rise=0.0):
    """The brim of a cap: it bends down to both sides."""
    g = []
    for i in range(m):
        s = i / (m - 1)
        r = []
        for j in range(n):
            t = 2 * j / (n - 1) - 1
            q = on(a0 + spread * t, z, -0.004 + out * s * math.sqrt(max(0.0, 1 - 0.93 * t * t)))
            r.append((q + np.array((0, 0, -drop * t * t * (0.45 + 0.55 * s) - rise * s)), np.array((0, 0, 1.0))))
        g.append(r)
    return solid(g, 0.014, col, dye)


def digits(text, a0, z, size, h, col, r=0.0135):
    """A number printed on the body."""
    p, k = [], size / 4.0
    turn = 1 if math.cos(a0) > 0 else -1
    wide = side(z) * 0.93
    for i, ch in enumerate(str(text)):
        x0 = (i - (len(str(text)) - 1) / 2) * 3.35 * k
        for line in DIGITS[int(ch)]:
            q = []
            for (x1, y1), (x2, y2) in zip(line, line[1:]):
                c = max(2, int(math.hypot(x2 - x1, y2 - y1) * 2))
                q += [(x1 + (x2 - x1) * t / c, y1 + (y2 - y1) * t / c) for t in range(c)]
            q.append(line[-1])
            pts = [(a0 + (x0 + (x + 0.14 * y) * k) / wide, z + y * k) for x, y in q]
            N = [skin_normal(a, zz) for a, zz in pts]
            p.append(sweep([on(a, zz) + nn * (h - r * 0.45) for (a, zz), nn in zip(pts, N)], r, 6, col=col))
    return p


def dome(gap, low, seg=56, rows=13, col=WHITE, dye=0.0):
    """A shell over the head whose edge may be deeper at the sides and behind; low = function of the angle."""
    top = 1.119 + gap
    v, f, c, d = [], [], [], []
    for j in range(seg):
        a = TAU * j / seg
        z0 = low(min(a, TAU - a))
        for i in range(rows + 1):
            z = z0 + (top - z0) * math.sin(PI / 2 * i / rows)
            u = max(0.0, (z - 0.95) / (top - 0.95))
            r = side(z - gap) + gap * (1 - u ** 5) if i < rows else 0.0
            v.append((math.sin(a) * r, 0.013 - math.cos(a) * r * 0.885, z))
    pick = lambda x, i, j: x(i, j) if callable(x) else x
    for j in range(seg):
        for i in range(rows):
            a, b = j * (rows + 1) + i, ((j + 1) % seg) * (rows + 1) + i
            f.append((a, b, b + 1, a + 1) if i < rows - 1 else (a, b, a + 1))
            c.append(pick(col, i, j))
            d.append(pick(dye, i, j))
    return Part(v, f, c, d), [v[j * (rows + 1)] for j in range(seg)]


def over(x0, gap, h, a0=-1.12, a1=1.25, n=30):
    """A way over the head from the forehead to the neck, x0 to the side; for stripes and ribs."""
    P, N = [], []
    for t in np.linspace(a0, a1, n):
        x, y, z = x0, math.sin(t), math.cos(t)
        lo, hi = 0.02, 0.6                               # out from the middle until the shell is reached
        for _ in range(26):
            m = (lo + hi) / 2
            zz = 0.93 + z * m
            yy = y * m
            u = max(0.0, (zz - 0.95) / (1.119 + gap - 0.95))
            r = side(zz - gap) + gap * (1 - min(u, 1.0) ** 5) if u < 1 else 0.0
            if math.hypot(x, yy / 0.885) < r:
                lo = m
            else:
                hi = m
        P.append(np.array((x, 0.013 + y * lo, 0.93 + z * lo)))
    P = np.array(P)
    T = np.gradient(P, axis=0)
    N = np.cross(T, np.tile((-1.0, 0, 0), (len(P), 1)))
    N /= np.linalg.norm(N, axis=1, keepdims=True)
    if N[len(N) // 2][2] < 0:
        N = -N
    return P + N * h, N


def backcap():
    p = [cap(0.935, 0.024, 60, 13, col=WHITE, dye=1.0)]
    for k in range(6):                                  # seams from the button to the edge
        a = TAU * k / 6 + PI / 6
        p.append(sweep([(math.sin(a) * r, 0.013 - math.cos(a) * r * 0.885, z + 0.001) for r, z in [(side(z - 0.024) + 0.024 * (1 - ((z - 0.935) / 0.208) ** 5), z) for z in np.linspace(0.94, 1.135, 16)]], 0.0035, 5, col="1d1b2e"))
    p.append(tube(0.024, 0.018, 0.014, 16, 0.006, col=WHITE).move(0, 0.013, 1.138))
    # the opening with its strap is in front
    arch = [(math.sin(t) * 0.33, 0.945 + math.cos(t) * 0.095) for t in np.linspace(-PI / 2, PI / 2, 22)]
    hole = [(0.0, 0.945)] + arch
    P = [on(a, z, 0) + skin_normal(a, z) * (0.034 + 0.004 * (z > 1.0)) for a, z in hole]
    p.append(Part(P, [(0, i + 1, i) for i in range(1, len(P) - 1)], "1d1b2e", 0.0))
    p.append(sweep([on(a, z) + skin_normal(a, z) * 0.034 for a, z in arch], 0.0085, 8, col=WHITE))
    p.append(ribbon(*lie([(-0.36, 0.955), (0, 0.955), (0.36, 0.955)], 0.044, 16), 0.017, 0.010, col=WHITE))
    p += [ball(0.0075, 8, col=GOLD).move(*(on(a, 0.955) + skin_normal(a, 0.955) * 0.046)) for a in (-0.18, -0.06, 0.06, 0.18)]
    p.append(bill(PI, 0.80, 0.20, 0.946, 0.050, WHITE, 1.0, 24, rise=0.045))
    p.append(sweep([on(PI + 0.80 * t, 0.946, -0.004 + 0.20 * math.sqrt(max(0.0, 1 - 0.93 * t * t))) + np.array((0, 0, -0.050 * t * t - 0.052)) for t in np.linspace(-1, 1, 36)], 0.0085, 8, col=WHITE))
    P, N = belt_way(0.945, 0.030)
    p.append(ribbon(P, N, 0.012, 0.010, col=WHITE, dye=1.0, loop=True))
    done("backcap", p)


def sweatband():
    t = band(0.915, 1.005, 0.036, 96, 0.22, col=lambda i, j: WHITE, dye=lambda i, j: 0.0 if i in (3, 6) else 1.0)
    a = np.arctan2(t.v[:, 1], t.v[:, 0])
    t.v[:, :2] *= (1 + 0.006 * np.cos(a * 48))[:, None]
    badge = patch(0.0, 0.15, 0.932, 0.988, 0.052, 0.018, 12, 7, 0.16, col=WHITE)
    c = on(0, 0.96) + skin_normal(0, 0.96) * 0.056
    done("sweatband", [t, badge, pillow_star(0.024, 0.014, 0.5, 5, col=GOLD).turn("x", -0.35).move(*c)])


def cyclist():
    p = [cap(0.93, 0.022, 48, 11, col="1d1b2e")]
    for x, w, c, d in ((0.0, 0.034, WHITE, 1.0), (0.082, 0.026, WHITE, 0.0), (-0.082, 0.026, WHITE, 0.0), (0.158, 0.027, WHITE, 1.0), (-0.158, 0.027, WHITE, 1.0)):
        k = 1.0 - 0.9 * (abs(x) / 0.3) ** 2
        P, N = over(x, 0.030, 0.032, -1.22 * k, 1.28 * k, 30)
        t = np.linspace(-1, 1, 30)
        p.append(ribbon(P, N, w * (1 - 0.30 * np.abs(t) ** 3), 0.034, col=c, dye=d))
    P, N = belt_way(0.945, 0.044, 72, lambda a: 0.010 * math.cos(a) + 0.006)
    p.append(ribbon(P, N, 0.026, 0.032, col=WHITE, dye=1.0, loop=True))
    P, N = belt_way(0.915, 0.036, 72, lambda a: 0.010 * math.cos(a) + 0.006)
    p.append(ribbon(P, N, 0.009, 0.020, col="1d1b2e", loop=True))
    for s in (1, -1):                                   # bridges between the ribs
        p.append(ribbon(*lie([(0.30 * s, 1.035), (0.62 * s, 1.018), (0.95 * s, 0.99)], 0.050, 12), 0.014, 0.022, col=WHITE))
        p.append(ribbon(*lie([(PI - 0.25 * s, 1.04), (PI - 0.60 * s, 1.02), (PI - 0.95 * s, 0.99)], 0.050, 12), 0.014, 0.022, col=WHITE))
    p.append(ball(1, 14, 8, col=RED).size(0.036, 0.018, 0.018).move(*on(PI, 0.955, 0.058)))
    done("cyclist", p)


def skigoggles():
    P, N = belt_way(0.965, 0.012)
    p = [ribbon(P, N, 0.030, 0.012, col=lambda k, i: WHITE if i in (1, 2) else "1d1b2e", dye=lambda k, i: 1.0 if i in (1, 2) else 0.0, loop=True)]
    p.append(patch(0, 0.70, 0.912, 1.030, 0.040, 0.045, 30, 11, 0.13, col=WHITE))
    glass = lambda i, j: mixc("ff9a2e", "7a2bff", min(1.0, max(0.0, i / 9)))
    p.append(patch(0, 0.61, 0.926, 1.016, 0.044, 0.02, 26, 11, 0.13, col=glass, dome=0.014))
    for a, w in ((-0.06, 0.013), (0.05, 0.006)):
        p.append(ribbon(*lie([(a - 0.05, 0.934), (a + 0.05, 1.008)], 0.0605, 8), w, 0.004, col="ffe9cc"))
    for s in (1, -1):
        p.append(patch(0.76 * s, 0.09, 0.930, 1.000, 0.034, 0.03, 8, 7, 0.08, col="1d1b2e"))
    done("skigoggles", p)


def visor():
    P, N = belt_way(0.965, 0.020)
    p = [ribbon(P, N, 0.036, 0.018, col=WHITE, dye=1.0, loop=True)]
    P, N = belt_way(0.965, 0.024)
    p.append(ribbon(P, N, 0.007, 0.012, col=WHITE, loop=True))
    p.append(bill(0.0, 0.86, 0.20, 0.948, 0.050, WHITE, 1.0, 26, rise=0.020))
    edge = [on(0.86 * t, 0.948, -0.004 + 0.20 * math.sqrt(max(0.0, 1 - 0.93 * t * t))) + np.array((0, 0, -0.050 * t * t - 0.027)) for t in np.linspace(-1, 1, 40)]
    p.append(sweep(edge, 0.0085, 8, col=WHITE))
    c = on(0, 0.968) + skin_normal(0, 0.968) * 0.030
    p.append(pillow_star(0.030, 0.018, 0.5, 5, col=GOLD).turn("x", -0.3).move(*c))
    done("visor", p)


def rally():
    low = lambda a: 0.935 - 0.135 * (lambda t: t * t * (3 - 2 * t))(min(1.0, max(0.0, (a - 0.62) / 0.55)))
    shell, rim = dome(0.040, low, 72, 14, WHITE, 1.0)
    p = [shell, sweep(rim, 0.0125, 8, closed=True, col="1d1b2e")]
    for x in (-0.045, 0.045):
        P, N = over(x, 0.040, 0.004, -1.10, 1.50, 34)
        p.append(ribbon(P, N, 0.024, 0.008, col=WHITE))
    P, N = over(0.0, 0.040, 0.004, -1.10, 1.50, 34)
    p.append(ribbon(P, N, 0.007, 0.008, col="1d1b2e"))
    p.append(bill(0.0, 0.70, 0.125, 0.985, 0.030, "1d1b2e", 0.0, 24, rise=-0.012))
    for s in (1, -1):
        a = 1.48 * s
        c = on(a, 0.885, 0.036)
        p.append(tube(0.052, 0.050, 0.016, 26, 0.006, col=WHITE).turn("y", PI / 2 * s).move(*c))
        p.append(tube(0.030, 0.026, 0.012, 20, 0.005, col=GOLD).turn("y", PI / 2 * s).move(c[0] + 0.014 * s, c[1], c[2]))
        p.append(ball(0.013, 10, col="1d1b2e").move(*on(0.72 * s, 0.990, 0.044)))
    done("rally", p)


def bib():
    p = []
    for a0 in (0.0, PI):
        p.append(patch(a0, 0.66, 0.265, 0.560, 0.012, 0.016, 24, 13, 0.06, col=WHITE, dye=lambda i, j: 1.0 if i in (0, 9, 10, 11) else 0.0))
        p += digits("12", a0, 0.385, 0.150, 0.016, "1d1b2e")
        for s in (1, -1):
            p.append(ball(0.012, 8, col=GOLD).move(*on(a0 + 0.56 * s, 0.525, 0.014)))
    for s in (1, -1):
        for z in (0.33, 0.50):
            p.append(ribbon(*lie([(0.62 * s, z), (1.57 * s, z - 0.02 * (z < 0.4)), ((PI - 0.62) * s, z)], 0.012, 20), 0.014, 0.010, col=WHITE, dye=1.0))
    done("bib", p)


def sportshades():
    glass = lambda i, j: mixc("ff7a1f", "7a1fff", i / 9)
    p = [patch(0, 0.86, 0.618, 0.784, 0.030, 0.018, 30, 11, 0.16, col=glass, dome=0.018)]
    for a, w in ((-0.42, 0.017), (-0.31, 0.007)):
        p.append(ribbon(*lie([(a - 0.06, 0.640), (a + 0.06, 0.762)], 0.0475, 8), w, 0.004, col="ffe9cc"))
    top = [(a, 0.790 - 0.020 * (abs(a) / 0.86) ** 2 - 0.012 * math.exp(-(a / 0.12) ** 2)) for a in np.linspace(-0.86, 0.86, 15)]
    P, N = lie(top, 0.036, 44)
    p.append(sweep(P, 0.0135, 10, col=WHITE, dye=1.0))
    for s in (1, -1):
        P, N = lie([(0.80 * s, 0.752), (1.05 * s, 0.750), (1.45 * s, 0.745), (1.85 * s, 0.725)], 0.020, 20)
        p.append(ribbon(P, N, np.linspace(0.026, 0.013, 20), 0.018, col=WHITE, dye=1.0))
    done("sportshades", p, dark=0.4)


def whistle():
    p = []
    for s in (-1, 1):
        P, N = lie([(s * PI, 0.62), (s * 2.4, 0.62), (s * 1.5, 0.63), (s * 0.75, 0.58), (s * 0.26, 0.49), (0.0, 0.425)], 0.010, 40)
        p.append(ribbon(P, N, 0.015, 0.010, col=WHITE, dye=lambda k, i: 0.0 if k % 6 == 0 else 1.0))
    o = on(0, 0.35, 0.055)
    q = [ring(0.018, 0.006, 16, 6, col=GOLD).turn("x", PI / 2).move(0, 0, 0.075), tube(0.064, 0.064, 0.074, 30, 0.014, col="f2b51d").turn("y", PI / 2).move(-0.037, 0, 0),
         box(0.066, 0.052, 0.044, 0.010, 2, col="f2b51d").move(0, -0.012, 0.040).turn("x", 0.0), box(0.070, 0.115, 0.036, 0.010, 2, col="f2b51d").move(0, -0.070, 0.042), box(0.050, 0.020, 0.012, 0.003, 1, col="1d1b2e").move(0, -0.030, 0.064),
         box(0.058, 0.010, 0.020, 0.004, 1, col="1d1b2e").move(0, -0.125, 0.042), tube(0.034, 0.034, 0.080, 22, 0.006, col=WHITE).turn("y", PI / 2).move(-0.040, 0, 0), ball(0.018, 12, col="ff6a2a").move(0, -0.040, -0.038)]
    done("whistle", p + [k.turn("z", 0.95).move(0.0, o[1], 0.355) for k in q])


def towel():
    way = [(-0.42, 0.285), (-0.56, 0.40), (-0.78, 0.53), (-1.25, 0.615), (-2.0, 0.635), (-PI, 0.635), (-TAU + 2.0, 0.635), (-TAU + 1.25, 0.615), (-TAU + 0.78, 0.53), (-TAU + 0.58, 0.42), (-TAU + 0.46, 0.345)]
    P, N = lie(way, 0.030, 90)
    k = np.arange(90)
    band_ = lambda i: 1.0 if (4 <= i <= 6 or i == 8 or 83 <= i <= 85 or i == 81) else 0.0
    t = ribbon(P, N, 0.064 + 0.004 * np.cos(k * 1.7), 0.030, col=lambda i, j: WHITE if i % 2 or band_(i) else "e9ecf6", dye=lambda i, j: band_(i))
    done("towel", [t])


def skis():
    p = []
    half = [(-0.036, -0.50), (0.036, -0.50), (0.034, -0.2), (0.030, 0.0), (0.036, 0.28), (0.042, 0.42), (0.030, 0.50), (0.0, 0.535), (-0.030, 0.50), (-0.042, 0.42), (-0.036, 0.28), (-0.030, 0.0), (-0.034, -0.2)]
    y = reach(0.5, 3) + 0.075
    bend = lambda v: v + np.stack([0 * v[:, 0], np.clip(v[:, 2] - 0.34, 0, 1) ** 2 * 2.6, 0 * v[:, 0]], 1)
    for s in (1, -1):
        q = [slab(half, 0.020, 0.006, 2, col=WHITE, dye=1.0)]
        for z, w, c in ((0.30, 0.045, WHITE), (0.20, 0.022, "1d1b2e"), (-0.40, 0.05, "1d1b2e")):
            q.append(slab([(-0.0345, z - w - 0.02), (0.0, z - w + 0.02), (0.0345, z - w - 0.02), (0.0345, z + w - 0.02), (0.0, z + w + 0.02), (-0.0345, z + w - 0.02)], 0.024, 0.0, col=c))
        q += [box(0.052, 0.046, 0.075, 0.012, 2, col="1d1b2e").move(0, 0.022, z) for z in (0.075, -0.085)] + [box(0.030, 0.026, 0.05, 0.008, 2, col=STEEL).move(0, 0.046, 0.075)]
        p += [k.warp(bend).size(1, 1, 0.85).turn("y", 0.36 * s).move(0, y + 0.034 * (s > 0), 0.47) for k in q]
    p += [box(0.11, 0.07, 0.06, 0.016, 2, col="1d1b2e").move(0, y + 0.004, 0.47)]
    done("skis", p + [strap(0.32, 0.62, "1d1b2e", 0.017), box(0.05, 0.022, 0.04, 0.008, 2, col=GOLD).turn("y", 0.4).move(*on(0, 0.47, 0.022))])


def titlebelt():
    lift = lambda a: -0.012 * math.cos(a)
    P, N = belt_way(0.300, 0.016, 60, lift)
    p = [ribbon(P, N, 0.050, 0.020, col=WHITE, dye=1.0, loop=True)]
    for z in (-0.036, 0.036):
        P, N = belt_way(0.300 + z, 0.0165, 60, lift)
        p.append(sweep(P, 0.0045, 5, closed=True, col=GOLD))
    p.append(patch(0, 0.40, 0.185, 0.392, 0.026, 0.026, 24, 13, 0.26, col=lambda i, j: GOLD if 1 < i < 10 and 2 < j < 20 else "ffe08a", dome=0.012))
    c = on(0, 0.289) + skin_normal(0, 0.289) * 0.040
    lean = math.atan2(skin_normal(0, 0.289)[2], -skin_normal(0, 0.289)[1])
    p += [tube(0.070, 0.066, 0.014, 34, 0.005, col="1d1b2e").turn("x", PI / 2 - lean).move(*c), pillow_star(0.058, 0.034, 0.5, 5, col="fff0b0").turn("x", -lean).move(*(c + skin_normal(0, 0.289) * 0.014))]
    for s in (1, -1):
        for a, r in ((0.62, 0.115), (0.98, 0.105)):
            p.append(patch(a * s, r, 0.238, 0.352, 0.024, 0.020, 9, 7, 0.20, col=GOLD, dome=0.008))
            q = on(a * s, 0.296) + skin_normal(a * s, 0.296) * 0.034
            p.append(ball(0.021, 12, col="ff4d5e" if a < 0.8 else "4f8bff").move(*q))
        q = on(0.27 * s, 0.289) + skin_normal(0.27 * s, 0.289) * 0.036
        p.append(ball(0.016, 12, col="ff4d5e").move(*q))
    done("titlebelt", p, dark=0.5)


fresh()
for make in (beanie, propeller, cone, party, ears, tophat, chef, sprout, antenna, viking, halo, crown, bucket, ufo, flowers, cake, snail, sandcastle, volcano, wizard, pancakes, trophy, laurel, tiara, beacon, backcap, sweatband, cyclist, skigoggles, visor, rally):
    make()
shape[0] = BODY
for make in (scarf, bowtie, specs, mustache, backpack, headphones, cape, medal, swimring, wings, ukulele, balloon, jetpack, snowboard, sash, banner, rosette, bib, sportshades, whistle, towel, skis, titlebelt):
    make()
out = os.path.abspath(sys.argv[sys.argv.index("--") + 1])
os.makedirs(os.path.dirname(out), exist_ok=True)
export(out)
