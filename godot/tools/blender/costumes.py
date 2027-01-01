"""The costumes of Wobble Rush, all designed for this game's lagoon.

blender -b --factory-startup --python tools/blender/costumes.py -- <out_dir> [name ...]

Shapes and paint are described here, costume_kit.py turns them into models. Coordinates: X = the character's left,
D = forward, Z = up, 470 = 1 m. The bare body is 161 wide on each side and 526 high; the face window is 121 x 85 at 348.
"""
import math
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import dino_skin as ds
from costume_kit import A, Coat, Costume, ball_d, finish, lin, plain, unit

ell, smin, torso = ds.ellipsoid, ds.smin, ds.torso
MAKE = {}


def costume(fn):
    MAKE[fn.__name__] = fn
    return fn


def oval(P, x, z, hx, hz, e=2.0):
    """Signed distance (roughly) to an oval seen from the front."""
    q = (np.abs((P[:, 0] - x) / hx) ** e + np.abs((P[:, 2] - z) / hz) ** e) ** (1 / e)
    return (q - 1) * min(hx, hz)


def belly(c, P, col, hx=112, hz=122, z=150):
    return c.lay(np.where(P[:, 1] > 0, oval(P, 0, z, hx, hz, 2.3), 50), col)


def leaf(l, w, tip=0.62):
    """Outline of a leaf or feather that starts at 0 and points along the first axis."""
    return [(0, 0), (l * 0.18, w * 0.62), (l * 0.45, w), (l * 0.8, w * tip), (l, 0), (l * 0.8, -w * tip), (l * 0.45, -w), (l * 0.18, -w * 0.62)]


def mitts(base, col, suit=True, at=0.62, trim=None):
    """Sleeve with a mitten in another colour."""
    ab = ds.ARM_H - ds.ARM_A

    def go(P, u, v):
        t = (P - ds.ARM_A) @ ab / (ab @ ab)
        c = Coat(len(P), base, suit)
        if trim:
            c.lay((at - 0.10 - t) * 60, trim)
        return c.lay((at - t) * 60, col)
    return go


def tail_w(v):
    a, b = np.clip(v / 0.35, 0, 1), np.clip((v - 0.35) / 0.5, 0, 1)
    return {"torso": 1 - a, "tail.1": a * (1 - b), "tail.2": a * b}


# ------------------------------------------------------------------ shark
@costume
def shark():
    BLUE, PALE, GUM = "3f86cf", "f3f7fb", "ef5f7d"
    c = Costume("shark", lambda p: smin(torso(p), ell(p, (0, 34, 482), (98, 134, 50)), 34))

    def skin(P, u, v):
        k = Coat(len(P), BLUE, True)
        belly(k, P, PALE, 118, 128, 146)
        for i in range(3):                                   # gills
            z = P[:, 2] - 338
            d = np.abs(P[:, 1] + 28 + 25 * i + 9 * (z / 30) ** 2) - 4.2
            k.lay(np.where(np.abs(P[:, 0]) > 60, np.maximum(d, np.abs(z) - 33 + 3 * i), 40), "1f4f8f")
        for s in (-1, 1):                                    # nostrils
            k.lay(np.where(P[:, 1] > 120, oval(P, 27 * s, 497, 7, 4.5), 40), "1f4f8f")
        return k
    c.body(skin)
    c.window(GUM, r=12.5, lip="b5304e")
    R, N = c.rim
    white = plain("ffffff")
    for i, (x, h, up) in enumerate([(-84, 27, 0), (-50, 34, 0), (-16, 29, 0), (16, 29, 0), (50, 34, 0), (84, 27, 0),
                                    (-66, 21, 1), (-33, 23, 1), (0, 24, 1), (33, 23, 1), (66, 21, 1)]):
        z = np.where((R[:, 2] < ds.FACE_Z) == bool(up), np.abs(R[:, 0] - x), 999).argmin()
        p, d = R[z], A(0, 0, 1.0 if up else -1.0)
        c.ball("Tooth%d" % i, p + d * (h * 0.32) - N[z] * 3, (13.5, 8.5, h), "head", white, axis=d, taper=0.52, n=6, up=N[z], gloss=0.6, keep=0.3, like="Tooth0" if up else None)
    c.dot_eye(91, 484, 16)
    c.bone("sw_fin", (0, -110, 372), (0, -190, 395), "chest")
    fin = plain(BLUE, True)

    def fin_paint(P, a, b):
        return Coat(len(P), BLUE, True).lay(np.abs(a - 128 + 0.25 * (b - 380)) - 3.0, "2f6db3", True)
    c.puff("Fin", [(100, 300), (100, 462), (142, 474), (196, 452), (232, 418), (206, 396), (188, 366), (170, 322)], 21, (0, 0, 0),
           (0, -1, 0), (0, 0, 1), "sw_fin", fin_paint, n=48)
    c.tube("Tail", [(0, -92, 112), (0, -140, 112), (0, -182, 118), (0, -226, 130)], [70, 58, 38, 22], tail_w, skin_tail(BLUE, PALE), n=22, m=20, ends=(0, 0.1))
    c.puff("TailFin", [(196, 134), (222, 176), (262, 226), (300, 240), (288, 192), (268, 142), (284, 100), (286, 62), (250, 70), (216, 98)], 15,
           (0, 0, 0), (0, -1, 0), (0, 0, 1), "tail.2", fin, n=56, mid=(238, 136))
    c.arms(mitts(BLUE, PALE, True, 0.98))
    c.puff("ArmFin", [(-22, -10), (8, 22), (52, 20), (104, -8), (92, -26), (52, -36), (6, -34)], 11, (196, -8, 226), (0.62, -0.62, -0.42),
           (0.45, 0.05, 0.8), "forearm.L", fin, both=True, n=36, k=5)
    c.feet(lambda P, u, v: Coat(len(P), BLUE, True).lay(28 - P[:, 1], PALE))
    return c


def skin_tail(top, under):
    return lambda P, u, v: Coat(len(P), top, True).lay(np.abs(np.abs(u - 0.5) - 0.5) * 200 - 46, under)


# ------------------------------------------------------------------ octopus
@costume
def octopus():
    VIO, LILAC, SUCK = "8a55dd", "c9a2ff", "ffc7dc"
    c = Costume("octopus", lambda p: smin(torso(p), ell(p, (0, -30, 498), (152, 150, 122)), 46))
    spots = [(28, 560, 24), (-38, 588, 17), (72, 520, 15), (-88, 545, 21), (120, 556, 19), (165, 520, 25), (-150, 572, 22),
             (-128, 500, 14), (205, 470, 16), (-175, 480, 18), (60, 598, 11), (-10, 536, 9)]
    pts = [(c.out(a, min(z, 596))[0], r) for a, z, r in spots]

    def skin(P, u, v):
        k = Coat(len(P), VIO, True)
        for q, r in pts:
            k.lay(ball_d(P, q, r), LILAC)
            k.lay(np.abs(ball_d(P, q, r - 4.5)) - 1.6, "b48af0")
        belly(k, P, "e3cdff", 104, 112, 150)
        return k
    c.body(skin, n=28)
    c.window(LILAC, r=13.5)
    c.dot_eye(74, 497, 19, 1.15)
    for s in (1, -1):                                        # raised brows
        p, n = c.at(76 * s, 537)
        c.tube("Brow%d" % s, [c.at((52) * s, 531, h=1)[0], c.at(76 * s, 540, h=3)[0], c.at(100 * s, 530, h=1)[0]], [5, 8, 5], "head", plain("6a3cb8"), n=8, m=12, ends=(0.25, 0.25))

    def arm8(P, u, v):
        k = Coat(len(P), VIO, True)
        w = np.abs(np.abs(u - 0.5) - 0.5)                    # 0 = underneath
        k.lay((w - 0.21) * 190, SUCK)
        for i in range(9):
            t = 0.16 + i * 0.092
            q = np.hypot((v - t) * 235, (w - 0.075) * 190 * (1.1 - 0.5 * v)) - 8.5 * (1 - 0.55 * v)
            k.lay(q, "fff0f5").lay(q + 4.2 * (1 - 0.5 * v), "e88fb4")
        return k
    for i, a in enumerate((36, 82, 128)):
        for s in (1, -1):
            tentacle(c, "Tent%d%s" % (i, "ab"[s < 0]), a * s, arm8)
    tentacle(c, "Tent3", 180, arm8)

    def sleeve(P, u, v):
        k = Coat(len(P), VIO, True)
        t = (P - ds.ARM_A) @ (ds.ARM_H - ds.ARM_A) / ((ds.ARM_H - ds.ARM_A) @ (ds.ARM_H - ds.ARM_A))
        for q, r in [((205, 25, 262), 9), ((213, 32, 225), 11), ((200, 66, 196), 9)]:
            k.lay(ball_d(P, ds.project(np.array([q], float), ds.arm_f)[0], r), LILAC)
        return k.lay((1.02 - t) * 60, SUCK)
    c.arms(sleeve)
    c.feet(plain("6f3fc4", True))
    return c


def tentacle(c, name, az, paint):
    a = math.radians(az)
    e = A(math.sin(a), math.cos(a), 0)
    b0 = np.linalg.norm(c.out(az, 158)[0][:2])
    pt = lambda r, z: e * (b0 + r) + A(0, 0, z)
    c.bone("sw_" + name, pt(-6, 160), pt(38, 74), "torso")
    kw = dict(like=c.first) if hasattr(c, "first") else {}
    c.first = getattr(c, "first", name)
    c.tube(name, [pt(-34, 176), pt(2, 152), pt(24, 116), pt(30, 76), pt(44, 42), pt(70, 28), pt(92, 44), pt(88, 68), pt(70, 66)],
           [42, 41, 36, 31, 26, 21, 16, 12, 9], "sw_" + name, paint, n=16, m=34, ends=(0, 0.05), up=tuple(e + A(0, 0, 0.001)), keep=0.2, **kw)


# ------------------------------------------------------------------ axolotl
@costume
def axolotl():
    PINK, PALE, DEEP = "ff94bd", "ffd6e4", "e23f86"
    c = Costume("axolotl", lambda p: smin(torso(p), ell(p, (0, 8, 442), (180, 134, 96)), 40))
    fr = [(18, 484, 5), (-24, 492, 4), (4, 500, 3.6), (-52, 505, 4.4), (48, 508, 3.8), (150, 470, 9), (172, 420, 12), (200, 455, 8), (190, 340, 10), (160, 290, 7), (214, 300, 8)]
    pts = [(c.out(a, z)[0], r) for a, z, r in fr]

    def skin(P, u, v):
        k = Coat(len(P), PINK, True)
        belly(k, P, PALE, 108, 118, 148)
        for q, r in pts:
            k.lay(ball_d(P, q, r), "f06ba0", True)
        for s in (-1, 1):
            k.tint(0.55 * np.exp(-(ball_d(P, c.out(62 * s, 408)[0], 0) / 26) ** 2), "ff4f8a")
        return k
    c.body(skin)
    c.window(PALE, r=13)
    c.dot_eye(112, 473, 14.5)
    p = [c.at(x, 462 + 0.018 * x * x, h=0.5)[0] for x in (-26, -13, 0, 13, 26)]
    c.tube("Smile", p, [2.6, 3.4, 3.4, 3.4, 2.6], "head", plain("a82860"), n=8, m=16, ends=(0.12, 0.12))

    def frill(P, a, b):
        k = Coat(len(P), DEEP)
        k.tint(np.clip((a - 30) / 110, 0, 1) * 0.75, "ff86b8")
        w = 1.4 + 1.3 * np.cos(a * 2 * math.pi / 17.0)
        return k.lay(np.abs(b) - 4.0, "b52565").lay(np.maximum(np.abs((a * 0.9 - np.abs(b) * 0.75) % 17 - 8.5) - 1.5, 9 - np.abs(b)), "c42d70")
    for i, (z, x, up, ln) in enumerate([(498, 118, 58, 128), (452, 158, 24, 134), (402, 166, -8, 108)]):
        a = math.radians(up)
        d = unit(A(math.cos(a), -0.42, math.sin(a)))
        o = A(x, -34, z)
        t = np.linspace(0, 1, 25)
        w = 31 * np.sin(np.clip(0.12 + t * 0.95, 0, 1) * math.pi) ** 0.6 * (0.80 + 0.20 * np.cos(t * 6 * 2 * math.pi)) + 3
        line = [(ln * q, h) for q, h in zip(t, w)] + [(ln * q, -h) for q, h in zip(t[::-1], w[::-1])]
        c.bone("sw_gill%d.L" % i, o, o + d * ln * 0.8, "head", both=True)
        c.puff("Gill%d" % i, line, 12.5, o, d, np.cross(d, unit(A(0.25, 0.95, 0.1))), "sw_gill%d.L" % i, frill, both=True, n=72, k=4, smooth=False, keep=0.42)
    # crest from the head to the end of the tail
    crest = lambda P, a, b: Coat(len(P), DEEP).tint(np.clip((a - 118) / 40, 0, 1) * 0.7, "ff9cc6")
    c.puff("Crest", [(96, 490), (132, 486), (158, 440), (166, 380), (168, 310), (164, 240), (158, 190), (110, 180), (104, 330)], 10, (0, 0, 0),
           (0, -1, 0), (0, 0, 1), ds.column_weights, crest, n=60, mid=(128, 330))
    c.tube("Tail", [(0, -92, 116), (0, -140, 114), (0, -190, 122), (0, -246, 142)], [66, 56, 36, 12], tail_w, skin_tail(PINK, PALE), n=20, m=20, ends=(0, 0.12))
    c.puff("TailFin", [(150, 158), (188, 196), (236, 220), (286, 208), (292, 164), (262, 118), (218, 84), (176, 74), (180, 118)], 8, (0, 0, 0),
           (0, -1, 0), (0, 0, 1), "tail.2", lambda P, a, b: Coat(len(P), DEEP).tint(np.clip((a - 170) / 90, 0, 1) * 0.8, "ff9cc6"), n=56, mid=(222, 140))
    c.arms(plain(PINK, True))
    for i, (q, r) in enumerate(ds.CLAWS):
        c.ball("Finger%d" % i, q, (r * 0.8, r * 0.8, r * 1.25), "hand.L", plain(PALE), axis=ds.HAND_DIR, n=5, both=True, limb=True, keep=0.4)
    c.feet(plain(PINK, True), toes=PALE)
    return c


# ------------------------------------------------------------------ bumblebee
@costume
def bumble():
    YEL, INK, CREAM = "ffc21e", "2b2430", "fff0c8"
    c = Costume("bumble", lambda p: smin(torso(p), ell(p, (0, -26, 150), (166, 156, 100)), 40))

    def skin(P, u, v):
        k = Coat(len(P), YEL, True)
        for lo, hi in ((178, 212), (102, 142), (30, 66)):
            w = 2.0 * np.sin(np.arctan2(P[:, 0], P[:, 1]) * 22)       # furry edge
            k.lay(np.maximum(lo - P[:, 2] + w, P[:, 2] - hi + w), INK)
        a = np.arctan2(P[:, 0], -P[:, 1])
        k.lay(np.where(P[:, 1] < 40, np.maximum(np.abs(P[:, 0]) - 34 * np.clip((P[:, 2] - 300) / 190, 0, 1), 300 - P[:, 2]), 30), INK)
        return k
    c.body(skin)
    c.window(CREAM, r=13.5)
    c.ball("HoodEye", c.at(96, 474)[0] - c.at(96, 474)[1] * 7, (25, 34, 19), "head", plain("17131c"), axis=c.at(96, 474)[1], both=True, gloss=1.0, keep=0.35)
    c.ball("HoodGlint", c.at(90, 488, h=11)[0], (6, 8, 3), "head", plain("ffffff"), axis=c.at(96, 474)[1], both=True, n=5, gloss=1.0, keep=0.6)
    fluff = plain(CREAM)
    for i in range(20):                                      # collar
        a = (i + 0.5) * 18.0
        p, n = c.out(a, 238 + (4 if i % 2 else -4), h=-2)
        c.ball("Fluff%d" % i, p, (29, 21, 25), lambda Q, p=p: ds.column_weights(np.repeat(p[None], len(Q), 0)), fluff, axis=n, n=6, keep=0.4, like="Fluff0")
    c.bone("sw_ant.L", (40, 22, 505), (66, 40, 590), "head", both=True)
    c.tube("Antenna", [(36, 20, 500), (44, 26, 545), (62, 38, 588), (86, 52, 612)], [6.5, 6, 6, 6], "sw_ant.L", plain(INK), both=True, n=10, m=16, ends=(0, 0.05))
    c.ball("AntennaTip", (92, 56, 616), 18, "sw_ant.L", plain(YEL, True), both=True, n=7, keep=0.35)

    def wing(P, a, b):
        k = Coat(len(P), "d3f1ff")
        k.tint(np.clip(a / 170, 0, 1) * 0.6, "8fd6ff")
        for s in (0.0, 0.42, -0.42):
            k.lay(np.maximum(np.abs(b - s * a * (1 - a / 420)) - 2.0, a - 128), "ffffff")
        return k
    c.bone("sw_wing.L", (30, -122, 330), (120, -190, 380), "chest", both=True)
    d = unit(A(0.80, -0.42, 0.46))
    c.puff("WingUp", leaf(176, 54, 0.86), 8, (26, -122, 322), d, np.cross(d, unit(A(-0.40, -0.9, 0.12))), "sw_wing.L", wing, both=True, n=44, k=5, gloss=0.8)
    d = unit(A(0.86, -0.46, -0.10))
    c.puff("WingLow", leaf(118, 38, 0.86), 7, (28, -126, 296), d, np.cross(d, unit(A(-0.46, -0.88, 0.0))), "sw_wing.L", wing, both=True, n=40, k=5, gloss=0.8)
    c.ball("Sting", (0, -186, 128), (22, 22, 40), "torso", plain(INK), axis=(0, -1, -0.10), taper=0.62, n=7, gloss=0.4, keep=0.35)
    c.arms(mitts(YEL, INK, True, 0.55, CREAM))
    c.feet(plain(INK))
    return c


# ------------------------------------------------------------------ toadstool
@costume
def toadstool():
    RED, STEM, GILL = "e5322d", "fff0d6", "f3d3a6"
    c = Costume("toadstool", lambda p: smin(torso(p), ell(p, (0, 0, 98), (172, 148, 64)), 30))
    fl = [(c.out(a, z)[0], r) for a, z, r in [(20, 96, 9), (-35, 70, 7), (48, 132, 6), (-62, 120, 8), (100, 86, 9), (150, 120, 11), (-140, 90, 9), (185, 200, 10), (-120, 190, 7), (165, 260, 8), (210, 330, 9), (150, 360, 7)]]

    def skin(P, u, v):
        k = Coat(len(P), STEM)
        for q, r in fl:
            k.lay(ball_d(P, q, r), "f0d2a4")
        return k
    c.body(skin)
    c.window("ffffff", r=12)
    c.bone("sw_cap", (0, -6, 446), (0, -6, 600), "head")

    def cap(P, u, v):
        k = Coat(len(P), RED, True)
        th = np.arctan2(P[:, 0], P[:, 1] + 8)
        k.lay((v - 0.285) * 500, GILL)
        return k.lay(np.maximum((v - 0.27) * 500, np.abs((th * 34 / (2 * math.pi)) % 1 - 0.5) * 24 - 3.6), "d9a86c")
    prof = [(60, 446), (150, 443), (188, 438), (207, 444), (212, 462), (203, 496), (178, 538), (136, 574), (74, 597), (0, 604)]
    c.lathe("Cap", prof, "sw_cap", cap, c=(0, -8, 4), n=64, m=44, gloss=0.35, keep=0.26)
    f = lambda t: np.array([np.interp(t, np.linspace(0, 1, len(prof) - 4), [q[i] for q in prof[4:]]) for i in (0, 1)])
    for i, (a, t, r) in enumerate([(14, 0.52, 30), (-34, 0.30, 24), (62, 0.24, 27), (-82, 0.55, 28), (112, 0.52, 25), (152, 0.24, 30), (-128, 0.26, 27),
                                   (-168, 0.56, 24), (40, 0.86, 22), (-60, 0.10, 14), (88, 0.02, 12), (-12, 0.08, 15), (-150, 0.03, 11), (180, 0.90, 17)]):
        q, q2 = f(t), f(min(1, t + 0.05))
        an = math.radians(a)
        e = A(math.sin(an), math.cos(an), 0)
        tn = unit(e * (q2[0] - q[0]) + A(0, 0, q2[1] - q[1]))
        n = unit(np.cross(tn, np.cross(e, A(0, 0, 1))))
        n = n if n @ (e + A(0, 0, 0.5)) > 0 else -n
        c.ball("Dot%d" % i, e * q[0] + A(0, -8, q[1] + 4) - n * 2, (r, r, 9), "sw_cap", plain("fffaf0"), axis=n, n=7, gloss=0.35, keep=0.36, hidden=-n, like="Dot0")
    c.lathe("Frill", [(140, 262), (158, 256), (178, 236), (190, 212), (182, 210), (164, 230), (146, 240)], lambda Q: ds.column_weights(Q * [0, 0, 0] + [0, 0, 240]),
            lambda P, u, v: Coat(len(P), "ffffff").tint(np.clip(np.abs(((u * 26) % 1) - 0.5) * 1.6 - 0.35, 0, 1) * 0.6, "f0cf9e"), n=104, m=16, sd=0.87,
            wave=lambda a, t: 1 + 0.035 * np.sin(a * 13) * np.clip(1.6 - abs(t - 0.5) * 3.2, 0, 1), keep=0.3)
    # a small one grows on the side, and a ladybird has landed on the cap
    p, n = c.out(-42, 104)
    q = p + n * 30 + A(0, 0, 26)
    c.tube("BabyStem", [p - n * 6 - A(0, 0, 8), p + n * 20, q], [13, 11, 10], "torso", plain(STEM), n=12, m=12, ends=(0, 0))
    c.lathe("BabyCap", [(0, 0), (20, -2), (31, 2), (28, 16), (15, 28), (0, 32)], "torso", lambda P, u, v: Coat(len(P), RED, True).lay((v - 0.33) * 90, GILL).lay(
        np.hypot((u - 0.42) * 160, (v - 0.62) * 90) - 7, "fffaf0").lay(np.hypot((u - 0.68) * 160, (v - 0.55) * 90) - 6, "fffaf0").lay(np.hypot((u - 0.16) * 160, (v - 0.6) * 90) - 7, "fffaf0"),
        c=q - A(0, 0, 4), axis=unit(n * 0.35 + A(0, 0, 1)), n=28, m=18, gloss=0.35, keep=0.4)
    an, z = math.radians(-38), f(0.62)
    e = A(math.sin(an), math.cos(an), 0)
    n = unit(e * 0.62 + A(0, 0, 0.8))
    b = e * z[0] + A(0, -8, z[1] + 4)

    def bug(P, u, v):
        k = Coat(len(P), "ffb81f")
        d = P - b
        s, h = d @ np.cross(n, unit(np.cross(A(0, 0, 1), e))), d @ unit(np.cross(A(0, 0, 1), e))
        k.lay(np.abs(h) - 1.3, "2b2430")
        for x, y in ((7, 8), (7, -8), (-6, 9), (-6, -9)):
            k.lay(np.hypot(s - x, h - y) - 3.8, "2b2430")
        return k.lay(13 - s, "2b2430")
    c.ball("Ladybird", b, (17, 21, 14), "sw_cap", bug, axis=n, n=7, gloss=0.8, keep=0.45, tex=1.6, up=tuple(unit(np.cross(A(0, 0, 1), e))))
    c.arms(mitts(STEM, RED, False, 0.60, "ffffff"))
    toe = [(np.array(q, float), r) for q, r in [((95, 44, 42), 11), ((52, 30, 52), 9), ((112, 6, 48), 8), ((70, 58, 22), 9)]]

    def shoe(P, u, v):
        k = Coat(len(P), RED, True)
        for q, r in toe:
            k.lay(ball_d(P, q, r), "fffaf0")
        return k
    c.feet(shoe)
    return c


# ------------------------------------------------------------------ toucan
@costume
def toucan():
    INK, SUN, BLUE, OR = "2c3563", "ffd84a", "35b6e6", "ff8a1f"
    c = Costume("toucan", lambda p: smin(torso(p), ell(p, (0, 12, 462), (138, 130, 86)), 34))
    ey = c.at(88, 484)[0]

    def skin(P, u, v):
        k = Coat(len(P), INK, True)
        d = np.where(P[:, 1] > 0, oval(P, 0, 300, 146, 176, 2.4), 60)
        k.lay(d, "fffbe8")
        k.lay(np.where(P[:, 1] > 0, oval(P, 0, 148, 104, 66, 2.2), 60), SUN)
        k.lay(np.where(P[:, 1] > 0, oval(P, 0, 98, 84, 36, 2.2), 60), "ff5b4a")
        for s in (-1, 1):
            k.lay(ball_d(P, ey * [s, 1, 1], 35), BLUE)
        return k.lay(np.where(P[:, 1] < -60, oval(P, 0, 96, 88, 46), 60), "ff5b4a")
    c.body(skin)
    c.window(SUN, r=12.5)
    c.dot_eye(88, 484, 12.5, white=21)

    def beak(P, u, v):
        k = Coat(len(P), OR)
        k.lay((np.abs(u - 0.5) - 0.13) * 250, SUN)
        k.lay((v - 0.17) * 300, "8fd94f")
        k.lay((v - 0.10) * 300, "22264a")
        k.lay((0.80 - v) * 300, "22264a")
        w = np.abs(np.abs(u - 0.5) - 0.335)                 # where it opens
        return k.lay(np.maximum(w * 250 - 1.7, 0.10 - v), "b3480c")
    c.tube("Beak", [(0, 92, 480), (0, 150, 488), (0, 206, 474), (0, 246, 440), (0, 256, 408)], [46, 45, 39, 27, 13], "head", beak, n=24, m=30, ends=(0, 0.12), gloss=0.7, flat=1.06)
    for s in (1, -1):
        c.ball("Nostril%d" % s, (17 * s, 132, 528), (4, 7, 3), "head", plain("22264a"), axis=(0.2 * s, 0, 1), n=4)
    c.bone("sw_crest", (0, -30, 535), (0, -70, 610), "head")
    for i, (x, ln, back) in enumerate([(0, 104, 0.55), (22, 84, 0.72), (-22, 84, 0.72)]):
        d = unit(A(x * 0.016, -back, 0.85))
        c.puff("Crest%d" % i, leaf(ln, 19, 0.75), 9, (x * 0.6, -26, 512), d, (1, 0, 0), "sw_crest",
               lambda P, a, b, ln=ln: Coat(len(P), INK, True).lay((ln * 0.70 - a), BLUE if ln < 100 else OR), n=32, k=4)
    # three feathers on each wing, three in the tail
    for i, (o, d, ln, w) in enumerate([((202, 4, 262), (0.42, -0.62, -0.66), 96, 25), ((206, 16, 236), (0.36, -0.58, -0.73), 88, 24), ((204, 34, 212), (0.30, -0.50, -0.80), 76, 22)]):
        d = unit(A(*d))
        c.puff("Feather%d" % i, leaf(ln, w, 0.8), 8, A(*o) - d * 14, d, np.cross(d, (0.85, 0.3, 0.3)), "forearm.L" if i else "upper_arm.L",
               lambda P, a, b, ln=ln: Coat(len(P), INK, True).lay(ln * 0.62 - a, BLUE).lay(np.maximum(np.abs(b) - 1.5, a - ln * 0.9), "1d2347"), both=True, limb=True, n=32, k=4)
    for i, (x, ln, dz) in enumerate([(0, 176, -0.10), (30, 150, -0.20), (-30, 150, -0.20)]):
        d = unit(A(x * 0.006, -1, dz))
        c.puff("TailFeather%d" % i, leaf(ln, 29, 0.86), 9, (x * 0.8, -112, 128 - abs(x) * 0.3), d, (1, 0, 0.15 * np.sign(x)), "tail.1" if x else "tail.2",
               lambda P, a, b, ln=ln: Coat(len(P), INK, True).lay(ln * 0.72 - a, "ff5b4a" if ln < 160 else SUN).lay(np.maximum(np.abs(b) - 1.7, a - ln * 0.9), "1d2347"), n=36, k=4)
    c.arms(plain(INK, True))
    c.feet(plain(OR), toes="ffb45e")
    return c


# ------------------------------------------------------------------ diver
@costume
def diver():
    BRASS, DARK, TEAL, GLOVE = "e3a53a", "a8661c", "23a79a", "e8473f"
    c = Costume("diver", lambda p: smin(torso(p), ell(p, (0, 0, 392), (176, 152, 150)), 16))

    def skin(P, u, v):
        k = Coat(len(P), TEAL, True)
        k.lay(np.where(P[:, 1] > 0, np.abs(P[:, 0]) - 2.0, 9) + (P[:, 2] > 236) * 9, "17776e", True)          # seam in front
        k.lay(np.abs(P[:, 2] - 84) - 2.0, "17776e", True)
        k.lay(np.abs(P[:, 2] - 134) - 19, "4b3328").lay(np.abs(np.abs(P[:, 2] - 134) - 13.5) - 1.2, "c79a62")   # belt with stitches
        k.lay(250 - P[:, 2], BRASS)
        k.lay(np.where(P[:, 2] > 250, np.abs(P[:, 0]) - 2.2, 9) + (P[:, 1] > 0) * 9, DARK)                       # welded joint
        return k
    gl = lambda P: 0.75 * (P[:, 2] > 246)
    c.body(skin, gloss=gl)
    c.window(DARK, r=17, gloss=0.75, proud=4, paint=lambda P, u, v: Coat(len(P), "c98527"))
    R, N = c.rim
    for i in range(12):
        j = int((i + 0.5) * len(R) / 12) % len(R)
        o = unit(R[j] * [1, 0, 1] - A(0, 0, ds.FACE_Z))
        c.ball("Bolt%d" % i, R[j] + N[j] * 13 + o * 3, (7.5, 7.5, 6), "head", plain("ffd98a"), axis=N[j], n=4, gloss=0.8, keep=0.7, like="Bolt0")
    for s in (1, -1):                                       # portholes at the sides
        p, n = c.out(88 * s, 402)
        c.lathe("Port%d" % s, [(22, 2), (30, 10), (41, 10), (47, 1), (46, -8)], "head", plain("c98527"), c=p, axis=n, n=28, m=14, gloss=0.75, keep=0.35, like="Port1")
        c.ball("Glass%d" % s, p - n * 4, (31, 31, 13), "head", lambda P, u, v, p=p: Coat(len(P), "1d4a78").lay(np.abs((P - p) @ unit(A(0, 1, 1)) - 9) - 4, "9fd8ff"), axis=n, n=6, gloss=1.0, keep=0.4)
    c.lathe("Valve", [(0, -14), (24, -12), (24, 12), (15, 16), (13, 30), (0, 32)], "head", plain("c98527"), c=(0, -8, 540), n=24, m=16, gloss=0.75, keep=0.35)
    c.lathe("Wheel", [(30, 0), (38, 7), (45, 0), (38, -7), (30, 0)], "head", plain(GLOVE), c=(0, -8, 572), n=32, m=12, gloss=0.5, keep=0.3)
    for i in range(2):
        a = math.radians(45 + 90 * i)
        d = A(math.cos(a), math.sin(a), 0) * 34
        c.tube("Spoke%d" % i, [A(0, -8, 572) - d, A(0, -8, 572) + d], [5, 5], "head", plain(GLOVE), n=8, m=4, ends=(0, 0), gloss=0.5)
    low = lambda Q: ds.column_weights(Q * [0, 0, 0] + [0, 0, 240])
    c.lathe("Collar", [(146, 262), (166, 260), (186, 247), (190, 234), (182, 226), (160, 224)], low, plain("c98527"), n=56, m=18, sd=0.875, gloss=0.75, keep=0.28)
    for i in range(10):
        a = math.radians(18 + i * 36)
        c.ball("Stud%d" % i, (math.sin(a) * 181, math.cos(a) * 181 * 0.875, 248), (8, 8, 7), low, plain("ffd98a"), axis=(math.sin(a) * 0.6, math.cos(a) * 0.6, 1), n=4, gloss=0.8, keep=0.7, like="Bolt0")
    # belt: buckle in front, lead weights round the sides
    p, n = c.at(0, 134)
    c.puff("Buckle", [(-27, -23), (27, -23), (27, 23), (-27, 23)], 8, p + n * 2, (1, 0, 0), (0, 0, 1), "torso", lambda P, a, b: Coat(len(P), "e3a53a").lay(
        np.maximum(np.abs(a) - 15, np.abs(b) - 11), "4b3328").lay(np.maximum(np.abs(a) - 3, np.abs(b) - 14), "e3a53a"), smooth=False, sharp=5, n=48, k=4, gloss=0.75)
    for i, a in enumerate((34, 62, -34, -62, 118, -118)):
        p, n = c.out(a, 134)
        t = unit(np.cross(n, (0, 0, 1)))
        c.puff("Lead%d" % i, [(-19, -24), (19, -24), (19, 24), (-19, 24)], 14, p + n * 2, t, (0, 0, 1), "torso", lambda P, a, b: Coat(len(P), "7d8796").lay(np.abs(np.abs(b) - 15) - 1.5, "5f6877"),
               smooth=False, sharp=5, n=40, k=4, gloss=0.3, like="Lead0")
    # tank on the back with a hose to the helmet, and a gauge that dangles
    c.tube("Tank", [(0, -178, 116), (0, -180, 230), (0, -178, 344)], [47, 47, 47], "chest", lambda P, u, v: Coat(len(P), "ffc526").lay(np.abs(P[:, 2] - 172) - 9, "4b3328").lay(
        np.abs(P[:, 2] - 292) - 9, "4b3328").lay(np.abs(P[:, 2] - 232) - 13, "ffffff"), n=24, m=26, ends=(0.17, 0.17), gloss=0.55)
    c.ball("TankValve", (0, -178, 350), (15, 15, 18), "chest", plain("c98527"), n=6, gloss=0.75, keep=0.4)
    c.tube("Hose", [(10, -180, 354), (52, -196, 392), (74, -168, 440), (58, -112, 474)], [10, 10, 10, 10], "chest", lambda P, u, v: Coat(len(P), "3a3f4d").lay(np.abs((v * 16) % 1 - 0.5) * 9 - 1.6, "6d7486"), n=12, m=24, ends=(0, 0))
    c.bone("sw_gauge", (-64, -164, 330), (-104, -168, 214), "chest")
    c.tube("GaugeHose", [(-14, -180, 352), (-50, -186, 352), (-84, -182, 316), (-102, -176, 262), (-106, -172, 224)], [6, 6, 6, 6, 6], lambda v: {"chest": 1 - np.clip(v * 2.2 - 0.4, 0, 1), "sw_gauge": np.clip(v * 2.2 - 0.4, 0, 1)}, plain("3a3f4d"), n=8, m=22, ends=(0, 0))
    g = A(-107, -172, 200)

    def dial(P, u, v):
        k = Coat(len(P), "c98527")
        d = P - g
        r = np.hypot(d[:, 0], d[:, 2])
        k.lay(np.where(d[:, 1] < -4, r - 19, 20), "ffffff")
        k.lay(np.where((d[:, 1] < -4) & (d[:, 0] < 0), np.abs(r - 14) - 2.4, 20), GLOVE)
        return k.lay(np.where(d[:, 1] < -4, np.maximum(np.abs(d[:, 0] * 0.8 - d[:, 2] * 0.6) - 1.5, r - 13), 20), "22262f")
    c.ball("Gauge", g, (27, 27, 13), "sw_gauge", dial, axis=(0, -1, 0), n=8, gloss=0.75, hidden=A(0, 1, 0), tex=1.5, keep=0.4)
    # a starfish came along
    p, n = c.at(101, 499)
    t = unit(np.cross(n, (0, 0, 1)))
    star = [(math.sin(i * math.pi / 5) * (35 if i % 2 == 0 else 15), math.cos(i * math.pi / 5) * (35 if i % 2 == 0 else 15)) for i in range(10)]

    def sea(P, a, b):
        k = Coat(len(P), "ff7fae")
        for i in range(5):
            w = math.radians(72 * i)
            for r in (10, 19, 27):
                k.lay(np.hypot(a - math.sin(w) * r, b - math.cos(w) * r) - 2.6, "ffd3e4")
        return k
    c.puff("Starfish", star, 11, p + n * 1, t, np.cross(t, n), "head", sea, n=50, k=5, tex=1.5, keep=0.4)
    c.arms(mitts(TEAL, GLOVE, True, 0.62, "c98527"))
    c.feet(lambda P, u, v: Coat(len(P), "5a3d2e").lay(20 - P[:, 1] + 0.004 * (P[:, 0] - 77) ** 2, "e3a53a").lay(P[:, 2] - 11, "2f2a33"), k=1.06, gloss=lambda P: 0.7 * (P[:, 1] > 26))
    return c


# ------------------------------------------------------------------ cactus
@costume
def cactus():
    GREEN, DEEP, POT = "43b45c", "2a8a49", "d9703f"
    N = 18

    def shape(p):
        a = np.arctan2(p[:, 0], p[:, 1])
        k = np.clip((525 - p[:, 2]) / 70, 0, 1)
        s = (np.abs(p[:, 0]) / 121) ** 2.6 + (np.abs(p[:, 2] - 348) / 85) ** 2.6
        k = k * np.where(p[:, 1] > 0, np.clip((s - 1.2) / 1.0, 0, 1), 1)
        return torso(p) - 5.0 * k * np.cos(a * N) + 1.0
    c = Costume("cactus", shape)

    def ribs(P, k):
        a = np.arctan2(P[:, 0], P[:, 1])
        return 0.75 * np.clip(-np.cos(a * N) * 0.9 - 0.05, 0, 1) * k

    def skin(P, u, v):
        k = Coat(len(P), GREEN, True)
        s = (np.abs(P[:, 0]) / 121) ** 2.6 + (np.abs(P[:, 2] - 348) / 85) ** 2.6
        w = ribs(P, np.where(P[:, 1] > 0, np.clip((s - 1.2) / 0.8, 0, 1), 1) * np.clip((528 - P[:, 2]) / 60, 0, 1))
        k.rgb = k.rgb * (1 - w[:, None]) + lin(DEEP) * w[:, None]
        return k
    c.body(skin, n=34, keep=0.3)
    c.window("8fe08a", r=13)
    star = [(math.cos(i * math.pi / 4) * (17 if i % 2 == 0 else 3.8), math.sin(i * math.pi / 4) * (17 if i % 2 == 0 else 3.8)) for i in range(8)]
    k = 0
    for row, z in enumerate((478, 430, 380, 330, 280, 232, 188)):
        for j in range(N // 2):
            a = (j * 2 + row % 2) * 360 / N
            a = (a + 180) % 360 - 180
            if (abs(a) < 72 and 240 < z < 450) or (abs(a) < 30 and z > 460) or (60 < abs(a) < 120 and z < 300):
                continue
            p, n = c.out(a, z)
            t = unit(np.cross(n, (0, 0, 1)))
            c.puff("Spine%d" % k, star, 4.5, p + n * 0.5, t, np.cross(t, n), lambda Q, p=p: ds.column_weights(np.repeat(p[None], len(Q), 0)), plain("fff6d8"),
                   n=16, k=1, smooth=False, flat=True, keep=1.0, bend=-6, like="Spine0")
            k += 1
    # pot
    def clay(P, u, v):
        q = Coat(len(P), POT)
        th = np.arctan2(P[:, 0], P[:, 1])
        zz = 92 + 13 * (np.abs((th * 16 / (2 * math.pi)) % 1 - 0.5) * 4 - 1)
        q.lay(np.abs(P[:, 2] - zz) - 6.5, "fff0d6")
        q.lay(np.abs(P[:, 2] - 62) - 3.0, "2fa9b8").lay(np.abs(P[:, 2] - 122) - 3.0, "2fa9b8")
        return q.lay(np.maximum(np.abs(v - 0.93) * 300 - 25, np.hypot(P[:, 0], P[:, 1] / 0.87) - 169), "5b3a29")
    c.lathe("Pot", [(70, 40), (120, 38), (138, 46), (156, 84), (167, 128), (171, 138), (184, 139), (189, 147), (188, 164), (182, 171), (173, 170), (169, 160), (150, 158)],
            "torso", clay, n=60, m=46, sd=0.90, keep=0.28)
    # flower on the head
    c.bone("sw_flower", (22, 8, 520), (34, 14, 590), "head")
    ax = unit(A(0.25, 0.30, 0.92))
    o = A(28, 14, 540)
    c.tube("Stem", [o - ax * 28, o], [15, 12], "sw_flower", plain(DEEP), n=10, m=6, ends=(0, 0))
    B = ds.basis(ax)
    pet = lambda P, a, b: Coat(len(P), "ff4f97").tint(np.clip(1 - a / 52, 0, 1), "ffd0e4").lay(np.maximum(np.abs(b) - 1.3, a - 48), "e23a80")
    for i in range(7):
        w = 2 * math.pi * i / 7
        d = unit(B[:, 0] * math.cos(w) + B[:, 1] * math.sin(w) + ax * 0.34)
        c.puff("Petal%d" % i, leaf(74, 24, 0.95), 8, o + ax * (3 + 2 * (i % 2)), d, np.cross(ax, d), "sw_flower", pet, n=28, k=4, keep=0.4, like="Petal0")
    c.ball("Heart", o + ax * 11, (21, 21, 14), "sw_flower", lambda P, u, v: Coat(len(P), "ffd23e").lay(np.hypot((u * 9) % 1 - 0.5, (v * 9) % 1 - 0.5) * 12 - 2.6, "ff9d1f"), axis=ax, n=7, hidden=-ax, keep=0.5)

    ab = ds.ARM_H - ds.ARM_A
    ab = ab / np.linalg.norm(ab)
    X, Y = np.cross(ab, (0, 0, 1)), None
    X = unit(X)
    Y = np.cross(ab, X)

    def sleeve(P, u, v):
        k = Coat(len(P), GREEN, True)
        d = P - ds.ARM_C
        w = 0.75 * np.clip(-np.cos(np.arctan2(d @ X, d @ Y) * 9) * 0.9 - 0.05, 0, 1) * np.clip((np.hypot(d @ X, d @ Y) - 14) / 16, 0, 1)
        k.rgb = k.rgb * (1 - w[:, None]) + lin(DEEP) * w[:, None]
        return k
    c.arms(sleeve)
    for i, q in enumerate([(206, 10, 262), (214, 40, 228), (196, -34, 240), (205, 66, 196), (186, 60, 246)]):
        p = ds.project(np.array([q], float), ds.arm_f)[0]
        n = ds.normals(p[None], ds.arm_f)[0]
        t = unit(np.cross(n, (0, 0, 1)))
        c.puff("ArmSpine%d" % i, [(x * 0.85, y * 0.85) for x, y in star], 4.5, p + n * 0.5, t, np.cross(t, n), "upper_arm.L" if i in (0, 2) else "forearm.L", plain("fff6d8"), n=16, k=1,
               smooth=False, flat=True, both=True, limb=True, keep=1.0, bend=-6, like="ArmSpine0.L")
    p = ds.project(np.array([[176, -8, 306]], float), ds.arm_f)[0]        # a bud on the shoulder
    c.ball("Bud", p + A(4, 0, 8), (12, 12, 19), "upper_arm.L", lambda P, u, v: Coat(len(P), "ff4f97").lay(P[:, 2] - p[2] - 5, DEEP), axis=(0.35, 0, 1), taper=0.3, n=6, limb=True, keep=0.5)
    c.feet(lambda P, u, v: Coat(len(P), POT).lay(np.abs(P[:, 1] - 24) - 4, "fff0d6"))
    return c


# ------------------------------------------------------------------ popcorn box

@costume
def popcorn():
    RED, CREAM, GOLD, CORN, BUTTER = "e8394a", "fff4dc", "ffc534", "fff3cf", "ffcf57"
    c = Costume("popcorn", lambda p: torso(p) + 1.0)

    def box(P, u, v):
        k = Coat(len(P), CREAM)
        a = np.arctan2(P[:, 0], P[:, 1])
        # stripes run from the feet to the rim; one of them stands in front, behind the badge
        w = np.abs(((a * 14 / (2 * math.pi)) + 0.5) % 1 - 0.5) * 2 * math.pi / 14 * np.hypot(P[:, 0], P[:, 1])
        k.lay(w - 19 * np.clip(np.hypot(P[:, 0], P[:, 1]) / 150, 0, 1), RED, True)
        k.lay(np.abs(P[:, 2] - 66) - 8, GOLD)
        return k.lay(456 - P[:, 2], "e0a95a")
    c.body(box, n=28)
    c.window(GOLD, r=13)
    # wavy edge of the box
    def edge(P, u, v):
        a = np.arctan2(P[:, 0], P[:, 1])
        w = np.abs(((a * 14 / (2 * math.pi)) + 0.5) % 1 - 0.5)
        return Coat(len(P), CREAM).lay((w - 0.25) * 80, RED, True).lay((0.84 - v) * 300, "e7c58f")
    c.lathe("BoxEdge", [(122, 432), (134, 438), (147, 452), (157, 474), (160, 480), (153, 481), (141, 462), (120, 448)], "head", edge, n=84, m=18, sd=0.90,
            wave=lambda a, t: 1 + 0.045 * np.cos(a * 14) * np.clip(1.5 - abs(t - 0.55) * 3.4, 0, 1), keep=0.3)
    # a heap of popped corn: every flake is three or four puffs with a buttery heart
    g = np.random.default_rng(12)
    c.bone("sw_flower", (0, 0, 500), (0, 0, 580), "head")

    def flake(i, o, r, ax, bone):
        B = ds.basis(unit(ax))
        def paint(P, u, v, o=A(*o), ax=unit(ax), r=r):
            d = P - o
            return Coat(len(P), CORN).tint(np.clip(1.1 - np.linalg.norm(d - ax * r * 0.35, axis=1) / (r * 0.95), 0, 1) * 0.95, BUTTER)
        for j in range(4):
            w = 2 * math.pi * j / 4 + g.uniform(-0.3, 0.3)
            d = (B[:, 0] * math.cos(w) + B[:, 1] * math.sin(w)) * r * 0.55
            q = r * g.uniform(0.58, 0.72)
            c.ball("Corn%d_%d" % (i, j), A(*o) + d, (q, q, q * 0.9), bone, paint, axis=ax, n=5, keep=0.34)
    i = 0
    for z, rad, n, r, a0 in ((484, 101, 8, 34, 0.0), (522, 80, 7, 34, 0.4), (556, 44, 5, 34, 0.1), (578, 0, 1, 36, 0.0)):
        for j in range(n):
            a = 2 * math.pi * (j + a0) / n
            e = A(math.sin(a), math.cos(a) * 0.9, 0)
            flake(i, tuple(e * rad + A(0, 0, z + g.uniform(-6, 6))), r * g.uniform(0.92, 1.1), tuple(e * 0.8 + A(0, 0, 0.75)), "head")
            i += 1
    flake(i, (34, 26, 622), 27, (0.5, 0.4, 0.8), "sw_flower")            # one is still jumping
    # badge with a star
    p, n = c.at(0, 176)
    star = [(math.sin(k * math.pi / 5) * (26 if k % 2 == 0 else 12.5), math.cos(k * math.pi / 5) * (26 if k % 2 == 0 else 12.5)) for k in range(10)]
    up = unit(A(0, 0, 1) - n * n[2])
    c.ball("Badge", p, (47, 47, 9), "torso", lambda P, u, v: Coat(len(P), GOLD).lay(np.linalg.norm(P - p, axis=1) - 38, CREAM), axis=n, n=9, gloss=0.4, hidden=-n, keep=0.4)
    c.puff("Star", star, 7, p + n * 9, np.cross(up, n), up, "torso", plain(RED, True), n=30, k=2, smooth=False, gloss=0.4, keep=0.5)
    c.arms(mitts(RED, CREAM, True, 0.60, GOLD))
    c.feet(lambda P, u, v: Coat(len(P), RED, True).lay(P[:, 2] - 10, CREAM))
    return c


# ------------------------------------------------------------------ yeti

@costume
def yeti():
    FUR, SHADE, SKIN, HORN = "f2f8ff", "b9d3f5", "7fb2ee", "4d6fd0"
    c = Costume("yeti", lambda p: smin(torso(p), ell(p, (0, -4, 200), (176, 152, 118)), 40) - 2.0)

    def coat(P, u, v):
        k = Coat(len(P), FUR, True)
        a = np.arctan2(P[:, 0], P[:, 1])
        k.tint(np.clip(0.5 + 0.5 * np.sin(a * 23 + 2.1 * np.sin(P[:, 2] / 13)) - 0.35, 0, 1) * 0.45, SHADE)
        return k
    c.body(coat, n=28)
    c.window(SKIN, r=14)
    # layers of shaggy tufts, longest at the bottom
    g = np.random.default_rng(7)
    n = 0

    def tuft(P, a, b):
        return Coat(len(P), FUR, True).tint(np.clip(a / 70 - 0.45, 0, 1) * 0.55, SHADE)

    def lock(l, w):
        """A lock of hair: broad where it grows, three points at the end."""
        return [(-8, -w), (-8, w), (l * 0.45, w * 0.98), (l * 0.82, w * 0.80), (l * 0.70, w * 0.36), (l, 0), (l * 0.70, -w * 0.36), (l * 0.82, -w * 0.80), (l * 0.45, -w * 0.98)]
    for row, (z, num, l, w) in enumerate(((520, 8, 56, 30), (482, 11, 58, 32), (440, 13, 60, 33), (396, 14, 60, 34), (350, 14, 60, 35), (306, 14, 60, 36), (262, 14, 62, 37), (216, 14, 62, 38), (170, 13, 60, 38), (130, 12, 54, 36))):
        for j in range(num):
            a = 360 * (j + 0.5 * (row % 2)) / num
            a = (a + 180) % 360 - 180
            if (250 < z < 490 and abs(a) < 58) or (z < 240 and abs(a) < 30) or (240 < z < 420 and 74 < abs(a) < 106):       # face, tummy, arms
                continue
            zz = z + g.uniform(-7, 7)
            p, m = c.out(a, zz)
            down = unit(A(0, 0, -1) + m * m[2] + m * 0.24)
            s = np.cross(m, down)
            c.puff("Tuft%d" % n, lock(l * g.uniform(0.9, 1.15), w), 9, p - m * 5, unit(down + s * g.uniform(-0.16, 0.16)), s,
                   (lambda Q, p=p: ds.column_weights(np.repeat(p[None], len(Q), 0))) if row > 2 else "head", tuft, n=27, k=2, keep=0.4, bend=-6, sharp=1.5, like="Tuft0")
            n += 1
    # fringe over the face, brushed to one side
    for j, (x, z, t, l) in enumerate(((-66, 454, 0.75, 52), (-30, 462, 0.45, 60), (8, 464, 0.15, 62), (44, 460, -0.25, 56), (78, 448, -0.7, 46))):
        p, m = c.at(x, z)
        down = unit(A(-math.sin(t) * 0.8, 0, -1) - m * (m @ A(-math.sin(t) * 0.8, 0, -1)) + m * 0.10)
        c.puff("Fringe%d" % j, lock(l, 27), 12, p + m * 5, down, np.cross(m, down), "head", tuft, n=27, k=2, keep=0.45, bend=-5, sharp=1.5, like="Tuft0")
    # a wild crest that swings
    c.bone("sw_crest", (0, -4, 520), (0, -12, 610), "head")
    for j, (x, d, l, t) in enumerate(((0, 0, 92, 0.0), (-20, 4, 76, -0.45), (22, 2, 74, 0.45), (-8, -22, 70, -0.15), (12, -24, 66, 0.25))):
        up = unit(A(math.sin(t), -0.35 if d < 0 else 0.05, 1))
        c.puff("Crest%d" % j, leaf(l, 21, 0.8), 13, A(x, d, 512), up, np.cross(A(0, 1, 0), up), "sw_crest", tuft, n=20, k=3, keep=0.45, bend=8, like="Crest0" if j else None)
    # horns with rings
    horn = lambda P, u, v: Coat(len(P), HORN).tint(np.clip(v * 1.2 - 0.35, 0, 1), "a9d9ff").lay(np.abs(((v * 6) % 1) - 0.5) * 9 - 1.1, "3a54a8")
    for s in (1, -1):
        c.tube("Horn%d" % s, [A(92 * s, -4, 482), A(128 * s, -2, 508), A(150 * s, 4, 548), A(142 * s, 12, 588)], [25, 22, 15, 4], "head", horn, n=16, m=26, ends=(0.1, 0.3), gloss=0.35, keep=0.45)
    # two small teeth below the face
    for s in (1, -1):
        p, m = c.at(34 * s, 262)
        c.ball("Tooth%d" % s, p + m * 9 + A(0, 0, 5), (9.5, 7, 17), "torso", plain("ffffff"), axis=A(0, 0, 1), taper=0.35, n=6, gloss=0.5, keep=0.5)
    belly_p, belly_n = c.at(0, 172)
    c.ball("Tummy", belly_p - belly_n * 8, (70, 62, 15), "torso", lambda P, u, v: Coat(len(P), SKIN).lay(np.linalg.norm((P - belly_p)[:, [0, 2]] * (1, 1.12), axis=1) - 46, "9cc8f7"), axis=belly_n, n=10, hidden=-belly_n, keep=0.4)
    ab = ds.ARM_H - ds.ARM_A
    c.arms(mitts(FUR, SKIN, True, 0.66))
    for i, q in enumerate([(206, 10, 262), (214, 40, 232), (196, -34, 246), (204, 62, 214), (188, 52, 252), (200, -14, 214)]):
        p = ds.project(np.array([q], float), ds.arm_f)[0]
        m = ds.normals(p[None], ds.arm_f)[0]
        d = unit(ab)
        d = unit(d - m * (d @ m) + m * 0.2)
        c.puff("Shag%d" % i, lock(46, 25), 8, p - m * 4, d, np.cross(m, d), "upper_arm.L" if i in (0, 2) else "forearm.L", tuft, n=27, k=2, both=True, limb=True, keep=0.45, bend=-5, sharp=1.5, like="Shag0.L")
    c.feet(plain(SKIN), k=1.08, toes=HORN)
    return c


# ------------------------------------------------------------------ peacock
@costume
def peacock():
    BLUE, SEA, SUN, LEAF, DEEP = "1c86d8", "35d0c4", "ffd24a", "2fb57c", "1f2f8f"
    c = Costume("peacock", lambda p: smin(torso(p), ell(p, (0, 10, 462), (136, 126, 88)), 34))

    def coat(P, u, v):
        k = Coat(len(P), BLUE, True)
        front = np.where(P[:, 1] > 0, oval(P, 0, 150, 122, 118, 2.3), 60)
        k.lay(front, SEA)
        # little feathers like roof tiles, lighter towards the tummy
        row = np.floor(P[:, 2] / 21.0)
        for dz in (0, 1):
            r = row + dz
            x = P[:, 0] / 30.0 + 0.5 * (r % 2)
            cx = (np.round(x) - 0.5 * (r % 2)) * 30.0
            d = np.hypot(P[:, 0] - cx, (P[:, 2] - (r * 21.0 + 12.0)) * 1.05)
            k.lay(np.maximum(np.abs(d - 15.5) - 1.5, np.maximum(front + 7, P[:, 2] - (r * 21.0 + 12.0))), "1aa79f")
        k.lay(np.abs(front) - 3.4, SUN)
        for s in (-1, 1):
            k.lay(np.where(P[:, 1] > 0, oval(P, 82 * s, 483, 28, 22), 60), "ffffff")
        return k
    c.body(coat)
    c.window(SUN, r=12.5)
    c.dot_eye(82, 484, 12.0, tall=1.15)
    beak = lambda P, u, v: Coat(len(P), "ff9d2e").lay((np.abs(u - 0.5) - 0.14) * 200, SUN).lay(np.abs(np.abs(u - 0.5) - 0.33) * 200 - 1.6, "b8620c")
    c.tube("Beak", [(0, 104, 470), (0, 146, 470), (0, 176, 452), (0, 184, 434)], [30, 27, 17, 7], "head", beak, n=20, m=18, ends=(0, 0.2), gloss=0.6)
    # the crown: five stalks with a drop at the end
    c.bone("sw_crest", (0, -10, 530), (0, -26, 612), "head")
    for i, (x, h, back) in enumerate([(0, 96, 0.0), (22, 88, 4.0), (-22, 88, 4.0), (43, 72, 10.0), (-43, 72, 10.0)]):
        top = A(x * 1.55, -14 - back, 520 + h)
        c.tube("Stalk%d" % i, [A(x * 0.35, -4, 520), A(x * 0.8, -8 - back * 0.5, 520 + h * 0.5), top], [5.0, 4.2, 3.6], "sw_crest", plain(DEEP), n=7, m=8, keep=0.4)
        drop = lambda P, u, v, o=top: Coat(len(P), SEA).lay(ball_d(P, o + A(0, 9, 6), 11.5), SUN).lay(ball_d(P, o + A(0, 13, 6), 6.0), DEEP)
        c.ball("Drop%d" % i, top + A(0, 0, 8), (15, 9, 18), "sw_crest", drop, n=6, keep=0.45)

    # the fan: every feather ends in an eye
    def quill(l, w):
        return [(0, 5), (l * 0.42, 9), (l * 0.60, w * 0.62), (l * 0.76, w), (l * 0.91, w * 0.86), (l, 0), (l * 0.91, -w * 0.86), (l * 0.76, -w), (l * 0.60, -w * 0.62), (l * 0.42, -9), (0, -5)]

    def eye(l, w, base, suit):
        def go(P, a, b):
            k = Coat(len(P), base, suit)
            k.tint(np.clip(np.sin((a - np.abs(b) * 1.1) / 4.6) - 0.25, 0, 1) * 0.55, "17795f" if not suit else DEEP)
            k.lay(np.maximum(np.abs(b) - 2.2, a - l * 0.70), "ffe9a0")
            o = np.hypot((a - l * 0.775) / 1.16, b)
            k.lay(o - w * 0.70, SUN).lay(o - w * 0.56, "ff9a3d").lay(o - w * 0.47, SEA)
            return k.lay(np.maximum(np.hypot(a - l * 0.80, b) - w * 0.30, -np.hypot(a - l * 0.885, b) + w * 0.19), DEEP)
        return go
    c.bone("sw_fan", (0, -112, 150), (0, -150, 330), "torso")
    n = 0
    for num, l, w, spread, lean, dy, base, suit in ((9, 425, 50, 61, 0.24, 0, LEAF, False), (8, 318, 44, 55, 0.13, 13, BLUE, True)):
        for i in range(num):
            a = math.radians(spread * (2 * i / (num - 1) - 1))
            up = unit(A(math.sin(a), -lean, math.cos(a)))
            side = unit(A(math.cos(a), 0, -math.sin(a)))
            s = l * (1.0 - 0.10 * abs(2 * i / (num - 1) - 1))
            c.puff("Fan%d" % n, quill(s, w), 8, A(math.sin(a) * 22, -118 + dy + (4.5 if i % 2 else -4.5), 138 + math.cos(a) * 14), up, side, "sw_fan", eye(s, w, base, suit), n=36, k=3, keep=0.45, bend=-2.0, mid=(s * 0.62, 0))
            n += 1
    c.ball("FanRoot", (0, -112, 142), (52, 26, 40), "torso", plain(BLUE, True), n=7, hidden=A(0, 1, 0), keep=0.4)
    for i, (o, d, ln, w) in enumerate([((202, 4, 262), (0.42, -0.62, -0.66), 92, 25), ((206, 16, 236), (0.36, -0.58, -0.73), 84, 24), ((204, 34, 212), (0.30, -0.50, -0.80), 72, 22)]):
        d = unit(A(*d))
        c.puff("Feather%d" % i, leaf(ln, w, 0.8), 8, A(*o) - d * 14, d, np.cross(d, (0.85, 0.3, 0.3)), "forearm.L" if i else "upper_arm.L",
               lambda P, a, b, ln=ln: Coat(len(P), BLUE, True).lay(ln * 0.60 - a, SEA).lay(np.maximum(np.abs(b) - 1.5, a - ln * 0.9), DEEP), both=True, limb=True, n=32, k=4)
    c.arms(plain(BLUE, True))
    c.feet(plain("ff9d2e"), toes="ffc46b")
    return c


if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:]
    os.makedirs(argv[0], exist_ok=True)
    for name in argv[1:] or MAKE:
        finish(MAKE[name](), os.path.abspath(argv[0]))
