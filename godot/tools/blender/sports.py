"""The sports line of the wardrobe: whole-body outfits for the arena show, all designed for this game.

blender -b --factory-startup --python tools/blender/sports.py -- <out_dir> [name ...]

Same workshop and same coordinates as costumes.py: X = the character's left, D = forward, Z = up, 470 = 1 m. What lies on the
body is given by its way round it (0 = front, 251 = the left side, 502 = the back) and its height, see Costume._spots().
"""
import math
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import dino_skin as ds
from costume_kit import A, Coat, Costume, finish, number, plain, star, unit
from costumes import ell, oval, smin, torso

NAVY, INK, WHITE, STEEL, GOLD = "1d2250", "23232f", "ffffff", "aeb8cc", "ffc22e"
MAKE = {}


def costume(fn):
    MAKE[fn.__name__] = fn
    return fn


def turn(P):
    """Way round the body in px: 0 = front, positive to its left, +-502 = behind."""
    return np.arctan2(P[:, 0], P[:, 1]) * 160.0


def front(P, d):
    return np.where(P[:, 1] > 0, d, 60.0)


def behind(P, d):
    return np.where(P[:, 1] < 0, d, 60.0)


def along(P):
    ab = ds.ARM_H - ds.ARM_A
    return (P - ds.ARM_A) @ ab / (ab @ ab)


def sup(P, c, r, e):
    """Distance (roughly) to a box with round corners."""
    q = np.abs(P - A(*c)) / A(*r)
    g = (q ** e).sum(1) ** (1 / e)
    return (g - 1) * min(r)


def rect(hw, hh, c=8.0):
    return [(-hw + c, -hh), (hw - c, -hh), (hw, -hh + c), (hw, hh - c), (hw - c, hh), (-hw + c, hh), (-hw, hh - c), (-hw, -hh + c)]


def round_line(hw, hh, e=2.6, n=20):
    q = ds.superellipse(n, hw, hh, 0, e)
    return [tuple(p) for p in q]


def sole(P, base, under, suit=False, line=None):
    k = Coat(len(P), base, suit)
    if line:
        k.lay(P[:, 2] - 15, line)
    return k.lay(P[:, 2] - 10, under)


# ------------------------------------------------------------------ racing driver
@costume
def racer():
    RED = "e4262f"
    shell = lambda p: smin(ell(p, (0, -6, 396), (173, 158, 146)), ell(p, (0, 44, 292), (128, 122, 52)), 40)
    c = Costume("racer", lambda p: smin(torso(p), shell(p), 7))

    def suit(P, u, v):
        k = Coat(len(P), RED, True)
        s, z = turn(P), P[:, 2]
        side = np.abs(np.abs(s) - 251) - 62 - 0.10 * (z - 60)
        k.lay(side, NAVY).lay(np.abs(side) - 4, WHITE)
        k.lay(np.abs(z - 86) - 13, NAVY)                                              # belt
        k.lay(front(P, np.maximum(np.abs(s) - 17, np.abs(z - 86) - 9)), STEEL)
        k.lay(front(P, np.maximum(np.abs(s) - 2.0, 100 - z)), "9c1620", True)          # zip
        for g, w in ((0, 1), (1, -1)):
            d = np.hypot(P[:, 0], z - 158) - 47 if g == 0 else np.hypot(P[:, 0], z - 168) - 60
            on = front if g == 0 else behind
            k.lay(on(P, d), NAVY).lay(on(P, d + 5), WHITE)
            k.lay(on(P, number(P[:, 0] * w, z - (158 if g == 0 else 168), 7, 56 if g == 0 else 74)), NAVY)
        # helmet
        h = 246 - z
        k.lay(h, RED, True)
        k.lay(np.maximum(h, z - 266), INK)
        k.lay(np.maximum(290 - z, np.abs(np.abs(P[:, 0]) - 25) - 12), WHITE)
        k.lay(np.maximum(290 - z, np.abs(P[:, 0]) - 5.5), NAVY)
        # a flash that runs back from the window
        f = np.abs(z - (336 + 0.32 * (np.abs(s) - 200))) - (34 - 0.105 * np.abs(np.abs(s) - 150))
        f = np.maximum(f, np.maximum(150 - np.abs(s), np.abs(s) - 440))
        k.lay(f, WHITE).lay(f + 7, NAVY)
        return k
    c.body(suit, gloss=lambda P: 0.85 * (P[:, 2] > 247), n=28)
    c.window(INK, r=11.5, gloss=0.5, proud=1.5)
    # the visor is folded up; it turns on two bolts at the sides
    glass = lambda P, a, b: Coat(len(P), "20264f").tint(np.clip((b - 452) / 60, 0, 1) * 0.75, "4f7cff").lay(np.abs(b - 0.05 * np.abs(a) - 470) - 4.5, "bcd4ff").lay(441 - b, INK)
    c.plate("Visor", [(-196, 420), (-150, 436), (-70, 444), (0, 446), (70, 444), (150, 436), (196, 420), (200, 446), (160, 474), (80, 492), (0, 497), (-80, 492), (-160, 474), (-200, 446)], 7,
            "head", glass, lift=9, n=64, k=6, sharp=9, gloss=1.0, mid=(0, 462), keep=0.36)
    for s in (1, -1):
        c.plate("Hinge%d" % s, [(222 * s + x, 408 + y) for x, y in round_line(27, 27, 2.0)], 15, "head", lambda P, a, b, s=s: Coat(len(P), INK).lay(np.hypot(a - 222 * s, b - 408) - 14, STEEL).lay(
            np.maximum(np.abs((a - 222 * s) + (b - 408)) - 3, np.hypot(a - 222 * s, b - 408) - 11), INK), n=28, k=4, gloss=0.6, keep=0.4)
    # air intakes: chin and top; a small spoiler behind
    for i, (x, w) in enumerate(((0, 26), (56, 17), (-56, 17))):
        c.plate("Vent%d" % i, [(x + a, 248 + b) for a, b in rect(w, 7.5, 5)], 7, "head", lambda P, a, b, x=x, w=w: Coat(len(P), STEEL).lay(np.maximum(np.abs(a - x) - w + 5, np.abs(b - 248) - 3.4), "0c0d16"), smooth=False, n=24, k=3, gloss=0.6, keep=0.5)
    c.plate("Scoop", [(-26, 26), (26, 26), (34, -10), (24, -34), (-24, -34), (-34, -10)], 17, "head", lambda P, a, b: Coat(len(P), WHITE).lay(np.maximum(np.abs(a) - 17, np.abs(b - 17) - 7), "0c0d16"),
            c=(0, 0, 380), d=(0, 0.35, 0.94), up=(0, 1, 0), r=165, n=30, k=5, sharp=2.6, gloss=0.8, keep=0.45)
    c.plate("Spoiler", [(502 + a, 452 + b) for a, b in [(-120, -10), (-70, 16), (0, 24), (70, 16), (120, -10), (92, -20), (0, -12), (-92, -20)]], 20, "head",
            lambda P, a, b: Coat(len(P), NAVY).lay(446 - b + 0.0011 * (a - 502) ** 2 * -1 + 8, WHITE), n=44, k=5, sharp=1.8, gloss=0.85, keep=0.4, mid=(502, 456))
    # collar that holds the helmet, with its two straps
    c.lathe("Collar", [(140, 254), (164, 253), (176, 244), (179, 231), (172, 220), (156, 218)], lambda Q: ds.column_weights(Q * [0, 0, 0] + [0, 0, 236]),
            lambda P, u, v: Coat(len(P), INK).lay(np.abs(v - 0.62) * 90 - 3, GOLD), n=56, m=14, sd=0.86, keep=0.28)
    for s in (1, -1):
        c.strap("Tether%d" % s, [(205 * s, 226), (222 * s, 256), (236 * s, 292), (240 * s, 322)], 8, 5, "head", lambda P, u, v: Coat(len(P), GOLD).lay(np.abs(u - 0.5) * 24 - 2, "d18f13"), lift=5, m=14, keep=0.5)
        c.ball("Anchor%d" % s, c._spots([240 * s], [326], None, None, 0, None, c.f)[0][0] + A(6 * s, 0, 0), (9, 14, 14), "head", plain(STEEL), n=5, gloss=0.7, keep=0.5)

    def sleeve(P, u, v):
        t = along(P)
        k = Coat(len(P), RED, True)
        o = np.abs(P[:, 1] - (2 + 40 * t)) - 15 + (P[:, 0] < 165) * 90
        k.lay(o, NAVY).lay(np.abs(o) - 3, WHITE)
        return k.lay((0.66 - t) * 60, NAVY).lay(np.maximum((0.72 - t) * 60, np.abs(P[:, 1] - 46) - 9 + (P[:, 0] < 170) * 60), RED, True)
    c.arms(sleeve)
    c.cuff("Cuff", 0.62, 9, 5, lambda P, u, v: Coat(len(P), WHITE).lay(np.abs(v - 0.5) * 30 - 4, NAVY), keep=0.4)
    c.feet(lambda P, u, v: sole(P, NAVY, INK, line=WHITE).lay(np.maximum(np.abs(P[:, 0] - 77) - 9, 15 - P[:, 2]), RED, True).lay(28 - P[:, 1] + 90 * (P[:, 2] < 14), WHITE), k=1.05)
    return c


# ------------------------------------------------------------------ boxer
@costume
def boxer():
    RED, HIDE = "d8232f", "7e1018"
    c = Costume("boxer", lambda p: smin(torso(p), ell(p, (0, -4, 414), (163, 146, 122)), 22))
    neck = 262

    def skin(P, u, v):
        s, z = turn(P), P[:, 2]
        k = Coat(len(P), "ff7a0a")
        k.tint(0.30 * np.exp(-(front(P, np.hypot(np.abs(P[:, 0]) - 52, (z - 196) * 1.15) - 52) / 4.5) ** 2) * (z < 200), "7a2c00")          # chest
        k.tint(0.32 * np.exp(-(P[:, 0] / 5.0) ** 2) * (z < 226) * (P[:, 1] > 0), "7a2c00")
        k.tint(0.30 * np.exp(-(P[:, 0] / 7.0) ** 2) * (z < 236) * (P[:, 1] < 0), "7a2c00")
        k.lay(neck - z, RED, True)                                                     # headguard
        k.lay(np.maximum(neck - z, z - neck - 13), HIDE, True)
        k.lay(486 - z, "1b1b26")                      # open on top, with a crossed strap
        k.lay(np.maximum(484 - z, np.minimum(np.abs(P[:, 0]), np.abs(P[:, 1] + 10)) - 15), RED, True)
        k.lay(np.abs(z - 486) - 3.5, HIDE, True)
        k.lay(behind(P, np.maximum(np.abs(P[:, 0]) - 34, np.maximum(neck + 12 - z, z - 470))), "1b1b26")
        lace = np.abs(np.abs(P[:, 0]) * 0.62 - np.abs((z - 290) % 44 - 22) * 1.0 + 0.0) - 3.4
        return k.lay(behind(P, np.maximum(lace, np.maximum(np.abs(P[:, 0]) - 34, np.maximum(neck + 14 - z, z - 468)))), WHITE)
    c.body(skin, n=30, skin=lambda P: 1.0 * (P[:, 2] < neck - 4), gloss=lambda P: 0.45 * ((P[:, 2] > neck) & (P[:, 2] < 486)))
    c.window(HIDE, r=12.5, gloss=0.35)
    pad = lambda P, a, b: Coat(len(P), RED, True)

    def brow(P, a, b):
        k = Coat(len(P), RED, True).lay(np.abs(np.abs(a) - 58) - 2.0, HIDE, True)
        k.lay(np.maximum(np.abs(a) - 37, np.abs(b - 467) - 13), WHITE)
        for i in range(-1, 2):                                                         # three stars, no name
            k.lay(star(a - i * 23, b - 466, 11), RED, True)
        return k
    c.plate("Brow", [(-140, 446), (-70, 452), (0, 454), (70, 452), (140, 446), (150, 462), (128, 480), (60, 490), (0, 492), (-60, 490), (-128, 480), (-150, 462)], 21, "head", brow, n=56, sharp=3.2, gloss=0.5, mid=(0, 470), keep=0.4)
    for s in (1, -1):
        c.plate("Cheek%d" % s, [(s * a, b) for a, b in [(158, 412), (206, 428), (262, 412), (286, 372), (270, 326), (222, 290), (170, 276), (148, 300), (160, 350)]], 24, "head",
                lambda P, a, b, s=s: Coat(len(P), RED, True).lay(np.abs(np.hypot(s * a - 224, b - 362) - 26) - 2.2, HIDE, True).lay(np.hypot(s * a - 224, b - 362) - 12, HIDE), n=44, sharp=3.0, gloss=0.5, keep=0.42)
    c.strap("ChinStrap", [(-206, 274), (-130, 256), (-60, 248), (0, 246), (60, 248), (130, 256), (206, 274)], 10, 9, "head", plain(HIDE, True), gloss=0.4, keep=0.4)
    # towel round the neck
    tw = lambda P, u, v: Coat(len(P), WHITE).tint(0.10 + 0.10 * np.sin(v * 400), "b9c6e6").lay(np.maximum(np.abs(np.minimum(v, 1 - v) - 0.055) * 1000 - 9, -1), RED, True).lay(np.abs(np.minimum(v, 1 - v) - 0.085) * 1000 - 4, RED, True)
    c.strap("Towel", [(74, 146), (86, 186), (112, 222), (170, 240), (251, 242), (370, 246), (502, 250), (634, 246), (753, 242), (834, 240), (892, 222), (918, 186), (930, 146)], 25, 11, None, tw, m=72, keep=0.42, rnd=0.35)

    # shorts with a wide waistband
    def silk(P, u, v):
        s, z = turn(P), P[:, 2]
        k = Coat(len(P), RED, True)
        k.tint(np.clip(np.sin(s / 11.5), 0, 1) * 0.16 * np.clip((130 - z) / 40, 0, 1), "5c0a10")
        k.lay(np.abs(np.abs(s) - 251) - 25, WHITE).lay(np.abs(np.abs(s) - 251) - 12, NAVY)
        return k.lay(z - 61, WHITE)
    c.lathe("Shorts", [(150, 132), (164, 128), (171, 104), (176, 76), (178, 54), (174, 50), (160, 60), (120, 66)], "torso", silk, n=72, m=26, sd=0.885, gloss=0.35, keep=0.3,
            wave=lambda a, t: 1 + 0.014 * np.sin(a * 14) * np.clip(t * 2 - 0.4, 0, 1))
    c.strap("Waistband", [(i * 1005.3 / 12, 134) for i in range(12)], 19, 10, "torso", lambda P, u, v: Coat(len(P), WHITE).lay(np.abs(np.abs(u - 0.5) - 0.27) * 58 - 2.6, NAVY).lay(
        np.maximum(np.abs(u - 0.5) * 58 - 9, np.abs(((v * 24) % 1) - 0.5) * 42 - 13), NAVY), m=72, loop=True, lift=9, keep=0.3)

    # gloves
    H = A(190, 66, 190)
    leather = lambda P, u, v: Coat(len(P), RED, True).lay(np.abs((P - H) @ unit(A(0.5, 0.45, 0.9)) - 12) - 1.8, HIDE, True).lay(np.maximum(oval(P[:, [1, 0, 2]] * [1, 1, 1], 78, 186, 24, 17), 212 - P[:, 0]), WHITE)
    c.ball("Glove", H, (62, 58, 68), "hand.L", leather, axis=ds.HAND_DIR, taper=0.10, n=11, both=True, limb=True, gloss=0.6, keep=0.36)
    c.ball("Thumb", H + A(-44, 44, 20), (24, 26, 38), "hand.L", plain(RED, True), axis=(0.25, 0.4, -0.75), n=7, both=True, limb=True, gloss=0.6, keep=0.4)
    c.arms(lambda P, u, v: Coat(len(P), "ff7a0a").tint(0.3 * np.exp(-((along(P) - 0.30) / 0.05) ** 2), "7a2c00"), skin=1.0)
    c.cuff("Wrist", 0.60, 15, 9, lambda P, u, v: Coat(len(P), WHITE).lay(np.abs(v - 0.5) * 46 - 3, RED, True).lay(np.maximum(np.abs(u - 0.25) * 300 - 14, -1), NAVY), keep=0.42)
    c.feet(lambda P, u, v: sole(P, WHITE, RED, line=NAVY).lay(np.maximum(np.abs(P[:, 0] - 77) - 14, np.maximum(16 - P[:, 1], 18 - P[:, 2])), NAVY).lay(
        np.maximum(np.abs((P[:, 1] - 16) % 13 - 6.5) - 2.2, np.maximum(np.abs(P[:, 0] - 77) - 17, np.maximum(16 - P[:, 1], 24 - P[:, 2]))), WHITE), k=1.03)
    return c


# ------------------------------------------------------------------ dojo fighter
@costume
def dojo():
    BLUE, HAIR, BELT = "2757cf", "2a2030", "17171f"
    c = Costume("dojo", lambda p: smin(torso(p), ell(p, (0, -14, 432), (152, 138, 112)), 26))

    def coat(P, u, v):
        s, z = turn(P), P[:, 2]
        k = Coat(len(P), BLUE, True)
        # shirt in the open collar, seams, a mountain in a ring on the back
        k.lay(front(P, np.maximum(np.abs(P[:, 0]) - 0.66 * (z - 142), -20)), WHITE)
        k.lay(front(P, np.maximum(np.abs(P[:, 0]) - 0.66 * (z - 190), -20)), BELT)
        k.lay(np.maximum(np.abs(np.abs(s) - 251) - 1.8, z - 236), "173a96", True)
        q = np.hypot(P[:, 0], z - 178)
        k.lay(behind(P, q - 47), WHITE).lay(behind(P, q - 42), BELT)
        m = np.maximum(z - (150 + np.maximum(52 - 1.25 * np.abs(P[:, 0] + 8), 38 - 1.2 * np.abs(P[:, 0] - 17))), q - 37)
        k.lay(behind(P, np.maximum(m, 146 - z)), WHITE)
        # hair, combed back into a knot
        k.lay(258 - z, HAIR)
        a = np.arctan2(P[:, 0], P[:, 2] - 470 + 0.55 * (P[:, 1] + 60))
        k.tint(np.clip(np.sin(a * 24 + 0.02 * P[:, 1]) - 0.55, 0, 1) * 0.8 * (z > 262), "5d4a6b")
        return k
    c.body(coat, n=28, gloss=lambda P: 0.22 * (P[:, 2] > 262), skin=0.0)
    c.window(HAIR, r=10, lip="1a1420")
    comb = lambda P, a, b: Coat(len(P), HAIR).tint(np.clip(np.sin((b + 0.12 * np.abs(a)) * 0.42) - 0.45, 0, 1) * 0.8, "5d4a6b")
    c.plate("LockR", [(24, 456), (-40, 458), (-112, 452), (-152, 428), (-168, 392), (-132, 412), (-92, 418), (-46, 420), (-4, 434)], 12, "head", comb, n=44, k=5, sharp=2.4, gloss=0.22, keep=0.42, mid=(-66, 436))
    c.plate("LockL", [(8, 456), (60, 458), (118, 452), (150, 430), (164, 398), (128, 416), (92, 422), (52, 430)], 9, "head", comb, n=40, k=5, sharp=2.4, gloss=0.22, keep=0.42, mid=(86, 438))
    c.bone("sw_crest", (0, -52, 512), (0, -78, 580), "head")
    ax = unit(A(0, -0.42, 0.9))
    o = A(0, -58, 520)
    c.lathe("KnotTie", [(20, -8), (27, -4), (28, 5), (21, 9)], "sw_crest", plain(WHITE), c=o + ax * 6, axis=ax, n=24, m=8, keep=0.45)
    c.ball("Knot", o + ax * 32, (34, 34, 27), "sw_crest", lambda P, u, v: Coat(len(P), HAIR).tint(np.clip(np.sin(u * 60) - 0.4, 0, 1) * 0.7, "5d4a6b"), axis=ax, n=8, gloss=0.22, hidden=-ax, keep=0.45)
    # headband: its ends fly behind
    c.strap("Headband", [(i * 1005.3 / 12, 462 + 5 * math.cos(i * math.pi / 6)) for i in range(12)], 15, 6, "head", lambda P, u, v: Coat(len(P), WHITE).lay(np.abs(np.abs(u - 0.5) - 0.40) * 42 - 1.8, BLUE, True).lay(
        front(P, np.hypot(P[:, 0], P[:, 2] - 467) - 12), BLUE, True), m=64, loop=True, keep=0.34)
    p, m = c.at(0, 457, back=True)
    c.ball("BandKnot", p + m * 7, (17, 14, 13), "head", plain(WHITE), axis=m, n=6, keep=0.45)
    for s in (1, -1):
        c.bone("sw_tie.%s" % "LR"[s < 0], p + m * 9, p + m * 20 + A(26 * s, 0, -108), "head")
        d = unit(A(0.24 * s, -0.12, -1))
        c.puff("BandEnd%d" % s, [(0, -10), (0, 10), (62, 13), (116, 17), (104, 0), (116, -17), (62, -13)], 4, p + m * 10, d, np.cross(m, d), "sw_tie.%s" % "LR"[s < 0],
               lambda P, a, b: Coat(len(P), WHITE).lay(np.abs(np.abs(b) - 8.5) - 1.6, BLUE, True), smooth=False, n=32, k=3, keep=0.45, bend=5)
    # the jacket closes left over right
    edge = lambda P, u, v: Coat(len(P), WHITE).lay(np.abs(u - 0.5) * 42 - 3, "cfd8ee")
    c.strap("LapelIn", [(-502, 252), (-370, 250), (-251, 246), (-150, 238), (-92, 214), (-40, 176), (4, 140)], 15, 7, None, edge, m=40, keep=0.42)
    c.strap("LapelOut", [(502, 252), (370, 250), (251, 246), (150, 238), (92, 214), (30, 168), (-22, 130), (-40, 106)], 15, 9, None, edge, m=44, lift=3, keep=0.42)
    c.lathe("Skirt", [(140, 122), (164, 116), (170, 96), (176, 70), (177, 58), (172, 54), (158, 64), (120, 70)], "torso", lambda P, u, v: Coat(len(P), BLUE, True).lay(P[:, 2] - 62, "173a96", True).lay(
        np.maximum(np.abs(turn(P) + 46) - 8, P[:, 2] - 108), WHITE), n=64, m=22, sd=0.885, keep=0.3, wave=lambda a, t: 1 + 0.012 * np.sin(a * 9 + 1) * np.clip(t * 2 - 0.3, 0, 1))
    c.strap("Belt", [(i * 1005.3 / 12, 116) for i in range(12)], 14, 10, "torso", lambda P, u, v: Coat(len(P), BELT).lay(np.abs(np.abs(u - 0.5) - 0.24) * 50 - 0.9, "45455a"), m=72, loop=True, lift=11, keep=0.3)
    p, m = c.at(-8, 116)
    c.ball("BeltKnot", p + m * 24, (25, 15, 20), "torso", plain(BELT), axis=m, n=7, keep=0.45)
    for s in (1, -1):
        c.bone("sw_tie%d" % (2 + s), p + m * 24, p + m * 34 + A(24 * s, 0, -72), "torso")
        d = unit(A(0.42 * s, 0.12, -1))
        c.puff("BeltEnd%d" % s, [(0, -13), (0, 13), (76, 15), (76, -15)], 7, p + m * 27, d, np.cross(m, d), "sw_tie%d" % (2 + s),
               lambda P, a, b: Coat(len(P), BELT).lay(np.abs(a - 63) - 4, GOLD).lay(np.abs(a - 49) - 4, GOLD), smooth=False, sharp=4, n=30, k=3, keep=0.45)

    def sleeve(P, u, v):
        t = along(P)
        k = Coat(len(P), BLUE, True).lay((0.50 - t) * 60, BELT)
        return k.lay((0.62 - t) * 60, WHITE).tint(np.clip(np.sin(t * 60) - 0.5, 0, 1) * 0.6 * (t > 0.63), "9fb0d4")            # taped hands
    c.arms(sleeve)
    c.cuff("Sleeve", 0.42, 22, 12, lambda P, u, v: Coat(len(P), BLUE, True).lay((0.86 - v) * 60, "173a96", True), keep=0.42)
    c.feet(lambda P, u, v: Coat(len(P), INK).lay(np.maximum(np.abs(P[:, 0] - 77 - 0.5 * (P[:, 1] - 10)) - 6, 14 - P[:, 2]), WHITE).lay(np.maximum(np.abs(P[:, 0] - 77 + 0.5 * (P[:, 1] - 10)) - 6, 14 - P[:, 2]), WHITE).lay(
        P[:, 2] - 11, "d8b27a"), k=1.0)
    return c


# ------------------------------------------------------------------ downhill skier
@costume
def downhill():
    LIME, DEEP, ICE = "ff5a1f", "2a1a5e", "e9f1ff"
    c = Costume("downhill", lambda p: smin(torso(p), ell(p, (0, -10, 402), (168, 154, 134)), 9))

    def shard(P, s, z, x0, z0, w, lean):
        """A long splinter across the body."""
        a = (s - x0) + lean * (z - z0)
        return np.abs(a) - w * np.clip(1 - np.abs(z - z0) / 150.0, 0, 1)

    def suit(P, u, v):
        s, z = turn(P), P[:, 2]
        k = Coat(len(P), LIME, True)
        for x0, w, col in ((-170, 60, DEEP), (-118, 13, WHITE), (165, 52, DEEP), (118, 11, WHITE), (330, 40, DEEP), (-330, 40, DEEP), (375, 9, WHITE), (-375, 9, WHITE)):
            k.lay(np.maximum(shard(P, s, z, x0, 140, w, 0.85 if x0 < 0 else -0.85), z - 246), col)
        k.lay(np.abs(z - 70) - 6, WHITE)
        # start number
        b = np.maximum(np.abs(P[:, 0]) - 58, np.abs(z - 176) - 44)
        k.lay(front(P, b), WHITE).lay(front(P, np.maximum(b, 206 - z)), DEEP)
        k.lay(front(P, number(P[:, 0], z - 170, 23, 52)), DEEP)
        for i in range(3):
            k.lay(front(P, np.maximum(np.abs(P[:, 0] - (i - 1) * 24) - 8, np.abs(z - 213) - 2.4)), WHITE)
        # helmet
        k.lay(252 - z, LIME, True).lay(np.maximum(252 - z, z - 262), INK)
        h = 270 - z
        k.lay(np.maximum(h, np.abs(np.abs(s) - 330 - 0.55 * (z - 380)) - 30), DEEP).lay(np.maximum(h, np.abs(np.abs(s) - 284 - 0.55 * (z - 380)) - 7), WHITE)
        k.lay(np.maximum(500 - z, np.abs(P[:, 0]) - 90), DEEP)
        return k
    c.body(suit, gloss=lambda P: np.where(P[:, 2] > 254, 0.8, 0.28), n=28)
    c.window(INK, r=11.5, gloss=0.4)
    # goggles on the forehead with their strap
    c.strap("GoggleStrap", [(i * 1005.3 / 12, 462 + 12 * math.cos(i * math.pi / 6)) for i in range(12)], 15, 6, "head", lambda P, u, v: Coat(len(P), DEEP).lay(np.abs(np.abs(u - 0.5) - 0.2) * 42 - 2.4, LIME, True), m=64, loop=True, keep=0.32)
    line = [(-128, 470), (-112, 446), (-60, 440), (-18, 447), (0, 454), (18, 447), (60, 440), (112, 446), (128, 470), (112, 496), (60, 505), (0, 506), (-60, 505), (-112, 496)]
    c.plate("Frame", line, 24, "head", lambda P, a, b: Coat(len(P), ICE), n=60, k=6, sharp=7, gloss=0.6, keep=0.4, mid=(0, 474))
    lens = lambda P, a, b: Coat(len(P), "ff8a1c").tint(np.clip((b - 452) / 42, 0, 1), "7a2bff").tint(np.clip(1 - np.abs(b - 0.25 * a - 486) / 9, 0, 1) * 0.8, "ffe9b8")
    c.plate("Lens", [(x * 0.88, 474 + (z - 474) * 0.72) for x, z in line], 12, "head", lens, n=56, k=6, sharp=3, lift=19, gloss=1.0, keep=0.4, mid=(0, 474))
    # chin guard
    for s in (1, -1):
        q = c._spots([190 * s], [312], None, None, 0, None, c.f)[0][0]
        c.ball("Guard%d" % s, q, (13, 16, 18), "head", plain(INK), axis=(s, 0.3, 0), n=6, gloss=0.5, keep=0.5)
    a, m = c._spots([190], [312], None, None, 0, None, c.f)
    a = a[0]
    c.tube("ChinBar", [a, A(138, 112, 276), A(82, 156, 258), A(0, 172, 253), A(-82, 156, 258), A(-138, 112, 276), a * [-1, 1, 1]], [8, 8.5, 9, 9, 9, 8.5, 8], "head", plain(ICE), n=12, m=40, ends=(0, 0), gloss=0.6, keep=0.42)
    # back protector
    for i, (z, w, h) in enumerate(((226, 74, 19), (186, 66, 18), (147, 58, 18), (109, 46, 17))):
        c.plate("Back%d" % i, [(502 + x, z + y + 0.0025 * x * x) for x, y in rect(w, h, 9)], 13, None, lambda P, a, b, z=z: Coat(len(P), DEEP).lay(np.abs(b - 0.0025 * (a - 502) ** 2 - z) - 3, LIME, True), smooth=False, n=36, k=4, gloss=0.4, keep=0.45)
    # short skis crossed on the back
    for i, s in enumerate((1, -1)):
        up = unit(A(0.50 * s, -0.02, 1))
        o = A(0, -178 - 17 * i, 232)
        half = [(-206, 17), (-140, 16), (0, 14), (140, 18), (188, 21), (216, 13), (226, 0)]
        c.puff("Ski%d" % i, half + [(x, -y) for x, y in half[-2::-1]], 6.5, o, up, np.cross(A(0, 1, 0), up), "chest", lambda P, a, b: Coat(len(P), LIME, True).lay(np.abs(a - 1.4 * np.abs(b) - 120) - 15, WHITE).lay(np.abs(a - 1.4 * np.abs(b) - 84) - 9, DEEP).lay(a + 150, DEEP),
               n=52, k=3, sharp=6, gloss=0.7, keep=0.42, mid=(0, 0))
        c.puff("Binding%d" % i, rect(34, 15, 6), 13, o + A(0, -7, 0), up, np.cross(A(0, 1, 0), up), "chest", plain(INK), smooth=False, sharp=5, n=28, k=3, keep=0.45)
    c.ball("SkiClip", (0, -180, 232), (26, 22, 26), "chest", plain(INK), n=6, keep=0.45)
    c.strap("HipBelt", [(i * 1005.3 / 12, 106) for i in range(12)], 9, 6, "torso", lambda P, u, v: Coat(len(P), INK).lay(np.abs(((v + 0.02) % 1) - 0.02) * 1000 - 20, ICE), m=64, loop=True, gloss=0.3, keep=0.3)

    def sleeve(P, u, v):
        t = along(P)
        k = Coat(len(P), LIME, True).lay(np.abs(P[:, 1] - 20 + 60 * (t - 0.3)) - 14, DEEP)
        return k.lay((0.60 - t) * 60, INK)
    c.arms(sleeve)
    c.cuff("Cuff", 0.60, 12, 7, lambda P, u, v: Coat(len(P), ICE).lay(np.abs(v - 0.5) * 38 - 4, LIME, True), keep=0.42)
    for i, (q, r) in enumerate(((A(203, 62, 206), 17), (A(214, 44, 190), 16), (A(190, 84, 214), 16))):                 # knuckle guard
        p = ds.project(q[None], ds.arm_f)[0]
        c.ball("Knuckle%d" % i, p, (r, r, 9), "hand.L", plain(ICE), axis=ds.normals(p[None], ds.arm_f)[0], n=5, both=True, limb=True, gloss=0.5, keep=0.5, like="Knuckle0.L" if i else None)
    c.feet(lambda P, u, v: Coat(len(P), ICE).lay(P[:, 2] - 17, INK).lay(np.maximum(np.abs(P[:, 1] - 12) - 5, 20 - P[:, 2]), LIME, True).lay(np.maximum(np.abs(P[:, 1] - 34) - 5, 20 - P[:, 2]), LIME, True), k=1.08, gloss=0.6)
    return c


# ------------------------------------------------------------------ fencer
@costume
def fencer():
    WINE, SILK, SHADE = "b3163f", "f6f4ff", "b9b6d8"
    c = Costume("fencer", lambda p: smin(torso(p), ell(p, (0, -8, 420), (156, 140, 116)), 20))

    def jacket(P, u, v):
        s, z = turn(P), P[:, 2]
        k = Coat(len(P), SILK)
        q = np.abs((s + 1.15 * z) % 46 - 23) - 1.0
        q2 = np.abs((s - 1.15 * z) % 46 - 23) - 1.0
        k.lay(np.maximum(np.minimum(q, q2), z - 250), SHADE)                            # quilted
        # vest with a high collar, piped in gold, and a slanted fastening
        vest = np.maximum(np.maximum(np.abs(np.abs(s) - 0) - 190, 112 - z + 0.16 * np.abs(s)), z - 250)
        vest = np.minimum(vest, np.maximum(np.maximum(np.abs(np.abs(s) - 502) - 190, 112 - z + 0.16 * np.abs(np.abs(s) - 502)), z - 250))
        k.lay(vest, WINE, True).lay(np.abs(vest) - 3.2, GOLD)
        k.lay(front(P, np.maximum(np.abs(P[:, 0] + 34 - 0.34 * (z - 180)) - 1.8, np.maximum(vest + 6, -99))), "6e0a24", True)
        k.lay(np.maximum(247 - z, z - 268), WINE, True).lay(np.maximum(247 - z, z - 251), GOLD)
        k.lay(front(P, oval(P, 62, 196, 21, 24, 2.0)), GOLD).lay(front(P, oval(P, 62, 196, 16, 19, 2.0)), SILK)
        k.lay(front(P, np.minimum(np.abs((P[:, 0] - 62) - (z - 196)) * 0.7, np.abs((P[:, 0] - 62) + (z - 196)) * 0.7) - 2.2 + 99 * (np.hypot(P[:, 0] - 62, z - 196) > 14)), WINE, True)
        k.lay(behind(P, number(-P[:, 0], z - 180, 10, 62)), SILK)
        k.lay(z - 78, WINE, True).lay(np.abs(z - 78) - 3, GOLD)        # stockings
        # hood
        return k.lay(268 - z, "33304a")
    c.body(jacket, n=28)
    c.window("4a4666", r=11, lip="25223a")
    # the mask is pushed up on the head: a fine grid in a steel frame, padding inside
    ax = unit(A(0, 0.30, 0.95))

    def mesh(P, a, b):
        k = Coat(len(P), "3a3d55")
        return k.lay(np.minimum(np.abs(a % 9 - 4.5), np.abs(b % 9 - 4.5)) - 0.9, "1c1e2c")
    ring = round_line(124, 136, 2.5, 28)
    kw = dict(c=(0, -22, 396), d=ax, up=(0, 1, 0), r=150)
    c.plate("MaskPad", [(x * 1.07, y * 1.07) for x, y in ring], 16, "head", plain(WINE, True), n=60, k=5, sharp=5, keep=0.34, **kw)
    c.plate("Mask", ring, 40, "head", mesh, n=60, k=9, sharp=2.5, lift=4, gloss=0.45, keep=0.36, **kw)
    c.strap("MaskRim", ring, 5.5, 11, "head", plain(STEEL), m=64, loop=True, gloss=0.8, keep=0.36, lift=13, **kw)

    def bib(P, a, b):
        k = Coat(len(P), SILK).lay(np.minimum(np.abs((a + b) % 22 - 11), np.abs((a - b) % 22 - 11)) - 0.9, SHADE)
        return k.lay(431 + 0.0011 * a * a * -1 - b, WINE, True).lay(np.abs(b - 432 + 0.0011 * a * a) - 2, GOLD)
    c.plate("Bib", [(-150, 452), (-80, 474), (0, 480), (80, 474), (150, 452), (166, 414), (120, 412), (60, 420), (0, 424), (-60, 420), (-120, 412), (-166, 414)], 20, "head", bib, n=60, k=6, sharp=4, keep=0.4, mid=(0, 448))
    for s in (1, -1):
        c.plate("Hinge%d" % s, [(226 * s + x, 420 + y) for x, y in round_line(19, 19, 2.0)], 20, "head", lambda P, a, b, s=s: Coat(len(P), STEEL).lay(np.hypot(a - 226 * s, b - 420) - 8, "33304a"), n=24, k=4, gloss=0.8, keep=0.45)
        c.strap("Strap%d" % s, [(228 * s, 430), (240 * s, 380), (250 * s, 320), (254 * s, 262)], 11, 5, "head", lambda P, u, v: Coat(len(P), WINE, True).lay(np.abs(np.abs(u - 0.5) - 0.36) * 30 - 1.4, GOLD), m=22, keep=0.42)
    c.strap("Collar", [(i * 1005.3 / 12, 254) for i in range(12)], 13, 8, None, lambda P, u, v: Coat(len(P), WINE, True).lay(np.abs(np.abs(u - 0.5) - 0.42) * 42 - 2, GOLD), m=60, loop=True, keep=0.32)
    # the foil hangs at the left hip
    c.strap("Belt", [(i * 1005.3 / 12, 104 - 9 * math.sin(i * math.pi / 6)) for i in range(12)], 10, 7, "torso", lambda P, u, v: Coat(len(P), "33304a").lay(np.abs(np.abs(u - 0.5) - 0.3) * 34 - 1.1, GOLD), m=64, loop=True, lift=3, keep=0.32)
    p, m = c.at(-18, 107)
    c.puff("Buckle", rect(17, 14, 5), 7, p + m * 9, (1, 0, 0), (0, 0, 1), "torso", lambda P, a, b: Coat(len(P), GOLD).lay(np.maximum(np.abs(a) - 9, np.abs(b) - 7), "33304a"), smooth=False, sharp=5, n=24, k=3, gloss=0.75, keep=0.5)
    d = unit(A(0.16, -0.80, -0.42))
    o = A(176, 18, 100)
    c.bone("sw_fin", o - d * 30, o + d * 120, "torso")
    c.tube("Blade", [o, o + d * 130, o + d * 262], [5.0, 4.2, 3.0], "sw_fin", plain("d9e0f0"), n=8, m=6, ends=(0, 0.02), gloss=0.9, keep=0.7)
    c.ball("Tip", o + d * 266, 7.5, "sw_fin", plain(WINE, True), n=4, keep=0.6)
    c.lathe("Guard", [(0, 15), (18, 13), (33, 4), (39, -8), (35, -6), (16, 7), (0, 9)], "sw_fin", lambda P, u, v: Coat(len(P), GOLD).lay(np.abs(v - 0.38) * 90 - 5, "ffe49a"), c=o, axis=d, n=28, m=14, gloss=0.8, keep=0.4)
    c.tube("Grip", [o, o - d * 30, o - d * 62], [9, 10, 8.5], "sw_fin", lambda P, u, v: Coat(len(P), WINE, True).lay(np.abs((v * 7) % 1 - 0.5) * 9 - 1.2, "6e0a24", True), n=10, m=14, ends=(0, 0.05), keep=0.45)
    c.ball("Pommel", o - d * 68, 12, "sw_fin", plain(GOLD), n=5, gloss=0.8, keep=0.5)

    def sleeve(P, u, v):
        t = along(P)
        k = Coat(len(P), SILK)
        return k.lay(np.maximum(np.abs((t * 60 + P[:, 1] * 0.5) % 24 - 12) - 0.9, (t - 0.45) * 60), SHADE).lay((0.62 - t) * 60, WINE, True).lay(np.maximum((0.68 - t) * 60, np.abs(P[:, 1] - 60) - 9 + 80 * (P[:, 0] < 176)), GOLD)
    c.arms(sleeve)
    c.cuff("Gauntlet", 0.46, 22, 11, lambda P, u, v: Coat(len(P), WINE, True).lay(np.abs(np.minimum(v, 1 - v) - 0.17) * 70 - 2.4, GOLD), keep=0.42)
    c.feet(lambda P, u, v: sole(P, SILK, WINE, line=GOLD).lay(np.abs(P[:, 1] - 20 + 0.35 * (P[:, 0] - 77)) - 6 + 90 * (P[:, 2] < 14), WINE, True).lay(34 - P[:, 1] + 90 * (P[:, 2] < 14), SHADE), k=1.0)
    return c


# ------------------------------------------------------------------ ice keeper
@costume
def keeper():
    TEAL, NAVYB, PALE = "0e8f9c", "14264d", "eef4ff"
    c = Costume("keeper", lambda p: smin(smin(torso(p), ell(p, (0, 0, 176), (178, 158, 92)), 34), ell(p, (0, -6, 402), (166, 152, 138)), 8))

    def shirt(P, u, v):
        s, z = turn(P), P[:, 2]
        k = Coat(len(P), TEAL, True)
        k.lay(np.abs(z - 96) - 21, NAVYB).lay(np.abs(z - 96) - 12, PALE)
        k.lay(z - 66, NAVYB)
        yoke = 222 - z - 0.08 * np.abs(np.abs(s) - 251)
        k.lay(yoke, PALE).lay(np.abs(yoke) - 4, NAVYB)
        for on, w in ((front, 1), (behind, -1)):
            n = number(P[:, 0] * w, z - (178 if w > 0 else 170), 31, 50 if w > 0 else 74, fat=0.46)
            k.lay(on(P, n - 5), NAVYB).lay(on(P, n), PALE)
        # mask with ice splinters
        k.lay(250 - z, PALE).lay(np.maximum(250 - z, z - 260), INK)
        h = 262 - z
        for a0, w, l in ((150, 40, 150), (232, 46, 210), (318, 42, 180), (400, 46, 220), (482, 40, 170)):
            k.lay(np.maximum(h, np.abs(np.abs(s) - a0 - 0.30 * (z - 262)) - w * (1 - (z - 262) / l)), TEAL, True)
        for a0, w, l in ((191, 15, 120), (276, 16, 150), (360, 15, 130), (442, 16, 150)):
            k.lay(np.maximum(h, np.abs(np.abs(s) - a0 - 0.30 * (z - 262)) - w * (1 - (z - 262) / l)), NAVYB)
        top = np.maximum(470 - z, np.abs(P[:, 0]) - 40 * np.clip((P[:, 1] + 150) / 260, 0.25, 1))
        return k.lay(top, TEAL, True).lay(np.maximum(top + 9, 474 - z), NAVYB)
    c.body(shirt, gloss=lambda P: 0.7 * (P[:, 2] > 252), n=28)
    c.window(INK, r=12, gloss=0.5)
    # the cage leaves the eyes free
    bar = plain("c9d2e4")
    for i, z in enumerate((290, 402)):
        q = [c.at(x, z, h=h)[0] for x, h in ((-108, 6), (-78, 24), (-40, 33), (0, 36), (40, 33), (78, 24), (108, 6))]
        c.tube("Bar%d" % i, q, [5.5] * 7, "head", bar, n=9, m=26, ends=(0, 0), gloss=0.85, keep=0.5)
    for i, x in enumerate((-84, 0, 84)):
        top, low = 430, 264
        q = [c.at(x, z, h=h)[0] for z, h in ((top, 7), (402, 26 if x else 36), (346, 34 if x else 42), (290, 26 if x else 36), (low, 7))]
        c.tube("Post%d" % i, q, [5.5] * 5, "head", bar, n=9, m=22, ends=(0, 0), gloss=0.85, keep=0.5)
    c.strap("CageBand", [(-206, 448), (-120, 452), (0, 455), (120, 452), (206, 448)], 9, 6, "head", plain(INK), m=30, gloss=0.4, keep=0.4)
    c.lathe("Throat", [(140, 256), (164, 253), (176, 243), (178, 232), (168, 224), (150, 224)], lambda Q: ds.column_weights(Q * [0, 0, 0] + [0, 0, 240]), plain(NAVYB), n=52, m=12, sd=0.87, keep=0.28)

    # leg pads: a roll at the edge, cushions, a splinter of ice across
    def pads(P, a, b):
        k = Coat(len(P), PALE)
        k.lay(np.maximum(np.abs(b - 26 + 0.5 * a) - 7, np.abs(a) - 29), TEAL, True).lay(np.maximum(np.abs(b + 12 + 0.5 * a) - 7, np.abs(a) - 29), NAVYB)
        for z in (44, 6, -30):
            k.lay(np.maximum(np.abs(b - z) - 1.6, np.abs(a) - 29), "9fb0d0")
        return k.lay(29 - np.abs(a), TEAL, True).lay(np.abs(np.abs(a) - 29) - 1.8, NAVYB)
    for s in (1, -1):
        e = unit(A(0, 0.36, 1))
        c.puff("Pad%d" % s, [(x, y) for x, y in rect(44, 56, 15)], 21, A(79 * s, 113, 88), (1, 0, 0), e, "torso", pads, smooth=False, n=48, k=6, sharp=4.5, bend=-7, keep=0.42)
        c.strap("PadStrap%d" % s, [(150 * s, 98), (200 * s, 97), (251 * s, 97), (360 * s, 98), (470 * s, 98)], 7, 4, "torso", plain(INK), m=22, keep=0.45)

    def sleeve(P, u, v):
        t = along(P)
        return Coat(len(P), TEAL, True).lay(np.abs(t - 0.30) * 60 - 8, NAVYB).lay(np.abs(t - 0.30) * 60 - 4.5, PALE).lay((0.52 - t) * 60, NAVYB)
    c.arms(sleeve)
    # blocker on the right, catcher on the left
    m = unit(A(-0.80, 0.52, 0.12))
    o = A(-214, 62, 204)
    e = unit(A(0, 0, 1) - m * m[2])
    c.puff("Blocker", rect(44, 66, 10), 14, o + m * 10, np.cross(e, m), e, "hand.R", lambda P, a, b: Coat(len(P), PALE).lay(np.maximum(np.abs(a) - 33, np.abs(b) - 55) * -1, TEAL, True).lay(np.abs(b - 0.6 * a) - 10 + 99 * (np.maximum(np.abs(a) - 33, np.abs(b) - 55) > 0), NAVYB),
           smooth=False, sharp=6, n=44, k=4, limb=True, keep=0.45)
    m = unit(A(0.42, 0.88, 0.10))
    o = A(198, 74, 196)
    e = unit(A(0, 0, 1) - m * m[2])

    def web(P, a, b):
        r = np.hypot(a, b - 4)
        k = Coat(len(P), TEAL, True).lay(r - 44, NAVYB)
        k.lay(np.maximum(np.minimum(np.abs(a % 15 - 7.5), np.abs(b % 15 - 7.5)) - 1.4, r - 40), PALE)
        return k.lay(np.maximum(np.abs(b + 48) - 11, -99), PALE)
    c.puff("Catcher", [(-46, -58), (46, -58), (56, -20), (62, 24), (44, 60), (0, 72), (-40, 62), (-60, 28), (-56, -18)], 27, o + m * 4, np.cross(e, m), e, "hand.L", web, n=44, k=6, sharp=2.6, bend=9, limb=True, keep=0.42)
    c.feet(lambda P, u, v: Coat(len(P), INK).lay(np.maximum(np.abs(P[:, 0] - 77) - 9, np.maximum(12 - P[:, 1], 18 - P[:, 2])), PALE).lay(P[:, 2] - 15, PALE).lay(P[:, 2] - 7, STEEL), k=1.02)
    return c


# ------------------------------------------------------------------ masked wrestler
@costume
def mask():
    VIO, DARK = "7a1fd0", "2b0b52"
    c = Costume("mask", lambda p: smin(torso(p), ell(p, (0, -4, 404), (154, 138, 126)), 30))
    neck = 252

    def flame(P, w, h, off):
        """A window with points like a flame."""
        x, z = np.abs(P[:, 0]), P[:, 2] - 350
        r = np.hypot(x / w, z / h)
        a = np.arctan2(x, z)
        tip = 0.0
        for a0, k, wide in ((0.62, 0.50, 0.24), (1.18, 0.42, 0.20), (1.75, 0.46, 0.22), (2.35, 0.34, 0.24)):
            tip = tip + k * np.clip(1 - np.abs(a - a0 - 0.35 * (r - 1)) / wide, 0, 1) ** 1.25
        return front(P, (r - 1 - tip) * min(w, h) - off)

    def skin(P, u, v):
        s, z = turn(P), P[:, 2]
        k = Coat(len(P), "ff7a0a")
        k.tint(0.32 * np.exp(-(front(P, np.hypot(np.abs(P[:, 0]) - 54, (z - 200) * 1.1) - 54) / 4.5) ** 2) * (z < 204), "7a2c00")
        k.tint(0.32 * np.exp(-(P[:, 0] / 5.0) ** 2) * (z < 232), "7a2c00")
        k.lay(neck - z, VIO, True)
        on = lambda d: np.maximum(d, neck + 2 - z)
        k.lay(on(flame(P, 128, 98, 13)), DARK).lay(on(flame(P, 128, 98, 3)), GOLD)
        k.lay(behind(P, on(np.abs(P[:, 0]) - 15)), DARK)                                 # laced up behind
        k.lay(behind(P, on(np.maximum(np.abs(np.abs(P[:, 0]) - np.abs((z - 262) % 40 - 20) * 1.1) - 2.6, np.abs(P[:, 0]) - 26))), WHITE)
        side = np.abs(s) - 251
        k.lay(on(np.abs(np.abs(side - 0.35 * (z - 400)) - 10) - 5.5 + 0.10 * np.abs(z - 380)), WHITE)
        # tights with a bolt on each side
        k.lay(z - 122, VIO, True)
        y = z - 88
        bolt = np.abs(np.abs(s) - 200 - np.where(y > 0, 0.9 * (y - 14), 0.9 * (y + 14))) - np.clip(15 - 0.42 * np.abs(y), 0, 20)
        return k.lay(np.maximum(bolt, z - 120), GOLD)
    c.body(skin, n=32, skin=lambda P: 1.0 * ((P[:, 2] < neck - 5) & (P[:, 2] > 118)))
    c.window(GOLD, r=9.5, gloss=0.4, lip=DARK)
    c.strap("Hem", [(i * 1005.3 / 12, neck) for i in range(12)], 8, 6, None, plain(GOLD), m=60, loop=True, gloss=0.3, keep=0.32)
    # a crest from the forehead to the neck, three blades high
    crest = [(66, 474), (104, 530), (72, 541), (52, 572), (8, 566), (-22, 590), (-62, 560), (-92, 566), (-120, 520), (-150, 508), (-152, 452), (-116, 462), (-60, 486), (10, 494)]
    c.puff("Crest", crest, 13, (0, 0, 0), (0, 1, 0), (0, 0, 1), "head", lambda P, a, b: Coat(len(P), GOLD).lay(b - 506 + 0.0016 * (a + 20) ** 2, VIO, True).tint(np.clip((b - 520) / 60, 0, 1) * 0.6, "ff8a1c"), n=70, k=5, smooth=False, sharp=1.8, gloss=0.3, keep=0.42, mid=(-24, 500))
    # champion's belt
    c.strap("Belt", [(i * 1005.3 / 12, 124) for i in range(12)], 21, 9, "torso", lambda P, u, v: Coat(len(P), "17131f").lay(np.abs(np.abs(u - 0.5) - 0.36) * 60 - 1.0, "6d5a86"), m=72, loop=True, gloss=0.3, keep=0.3)

    def gold(P, a, b):
        r = np.hypot(a / 1.28, b - 126)
        k = Coat(len(P), GOLD).lay(np.abs(r - 32) - 1.8, "c9860c").lay(r - 24, VIO, True)
        w = np.arctan2(a, b - 126)
        k.lay(star(a, b - 125, 22), "fff3c4")
        return k.lay(np.abs(r - 28) - 1.4 + 9 * (np.abs(np.sin(w * 9)) < 0.45), "fff3c4")
    c.plate("BeltPlate", [(x, 126 + y) for x, y in [(-62, 0), (-50, 24), (-24, 36), (0, 46), (24, 36), (50, 24), (62, 0), (50, -24), (24, -36), (0, -42), (-24, -36), (-50, -24)]], 13, "torso", gold, n=56, k=6, sharp=5, lift=8, gloss=0.85, keep=0.42)
    for i, s0 in enumerate((104, -104, 176, -176)):
        c.plate("SidePlate%d" % i, [(s0 + x, 125 + y) for x, y in rect(23, 25, 9)], 9, "torso", lambda P, a, b, s0=s0: Coat(len(P), GOLD).lay(np.abs(np.hypot(a - s0, b - 125) - 14) - 1.6, "c9860c").lay(np.hypot(a - s0, b - 125) - 7, VIO, True), smooth=False, n=28, k=4, lift=7, gloss=0.85, keep=0.45)
    # cape
    c.bone("sw_mantle", (0, -128, 240), (0, -176, 70), "chest")
    out = [(-112, 246), (0, 250), (112, 246), (146, 170), (166, 66), (110, 74), (56, 60), (0, 72), (-56, 60), (-110, 74), (-166, 66), (-146, 170)]

    def cloth(P, a, b):
        k = Coat(len(P), VIO, True).tint(np.clip(np.sin(a / 13.0), 0, 1) * 0.22 * np.clip((236 - b) / 90, 0, 1), DARK)
        q = np.maximum(np.abs(a) - (112 + 0.32 * (246 - b)), 74 - b)
        k.lay(-10 - q, GOLD)
        r = np.hypot(a, b - 162)
        return k.lay(r - 50, GOLD).lay(r - 44, DARK).lay(star(a, b - 161, 40), GOLD)
    c.puff("Mantle", out, 6, (0, -158, 0), (1, 0, 0), (0, 0, 1), "sw_mantle", cloth, n=60, k=7, bend=-30, sharp=9, keep=0.42, mid=(0, 158))
    for s in (1, -1):
        p, m = c._spots([146 * s], [237], None, None, 0, None, c.f)
        c.ball("Clasp%d" % s, p[0] + m[0] * 7, (18, 18, 9), "chest", lambda P, u, v, q=p[0]: Coat(len(P), GOLD).lay(np.linalg.norm(P - q, axis=1) - 13, VIO, True), axis=m[0], n=6, gloss=0.8, keep=0.45)
        c.strap("Cord%d" % s, [(146 * s, 238), (200 * s, 244), (270 * s, 246), (350 * s, 246), (420 * s, 246)], 9, 7, "chest", plain(GOLD), m=22, gloss=0.3, keep=0.42)
    c.arms(lambda P, u, v: Coat(len(P), "ff7a0a").tint(0.3 * np.exp(-((along(P) - 0.28) / 0.05) ** 2), "7a2c00"), skin=1.0)
    c.cuff("ArmBand", 0.10, 7, 5, plain(GOLD), gloss=0.4, keep=0.42)
    c.cuff("Wrist", 0.72, 17, 8, lambda P, u, v: Coat(len(P), VIO, True).lay(np.abs(np.minimum(v, 1 - v) - 0.15) * 50 - 2.4, GOLD), keep=0.42)
    c.feet(lambda P, u, v: sole(P, VIO, GOLD, True, line=WHITE).lay(np.maximum(np.abs(P[:, 0] - 77) - 13, np.maximum(14 - P[:, 1], 18 - P[:, 2])), DARK).lay(
        np.maximum(np.abs((P[:, 1] - 14) % 12 - 6) - 2, np.maximum(np.abs(P[:, 0] - 77) - 16, np.maximum(14 - P[:, 1], 22 - P[:, 2]))), WHITE), k=1.05)
    return c


# ------------------------------------------------------------------ Titan
@costume
def titan():
    ARM, DARK, STL, GLOW = "3f6df2", "1c2036", "c4cde0", "7ff3ff"
    head = lambda p: smin(sup(p, (0, -6, 398), (160, 146, 138), 2.9), ell(p, (0, 34, 300), (118, 118, 52)), 30)
    c = Costume("titan", lambda p: smin(torso(p), head(p), 6))

    def under(P, u, v):
        s, z = turn(P), P[:, 2]
        k = Coat(len(P), DARK)
        k.lay(np.maximum(np.abs(z % 13 - 6.5) - 1.0, z - 236), "39406a")                 # ribbed suit under the plates
        k.lay(246 - z, ARM, True)
        k.lay(np.maximum(246 - z, z - 262), DARK)
        h = 262 - z
        k.lay(np.maximum(h, np.abs(P[:, 0]) - 32 - 0.10 * (z - 420)) + 90 * (z < 440) * (P[:, 1] > 0), STL)
        k.lay(np.maximum(h, np.abs(np.abs(P[:, 0]) - 34) - 1.8) + 90 * (z < 440) * (P[:, 1] > 0), DARK)
        k.lay(np.maximum(h, np.abs(np.abs(s) - 251 - 0.7 * (z - 360)) - 2.0), DARK)
        k.lay(np.maximum(h, np.maximum(np.abs(z - 330) - 34, np.abs(np.abs(s) - 392) - 46)), STL)
        for i in range(4):
            k.lay(np.maximum(np.abs(z - 308 - 15 * i) - 3.6, np.abs(np.abs(s) - 392) - 34), DARK)
        return k
    c.body(under, gloss=lambda P: np.where(P[:, 2] > 248, 0.75, 0.15), n=30)
    c.window(STL, r=12, gloss=0.8, paint=lambda P, u, v: Coat(len(P), STL).lay(np.abs(v - 0.02) * 75 - 3, GLOW))
    # brow, crest, ear discs with short aerials
    c.plate("Brow", [(-150, 440), (-96, 446), (-34, 440), (0, 432), (34, 440), (96, 446), (150, 440), (176, 466), (120, 478), (48, 470), (0, 462), (-48, 470), (-120, 478), (-176, 466)], 17, "head",
            lambda P, a, b: Coat(len(P), STL).lay(np.abs(b - 0.06 * np.abs(a) - 455) - 2.2, DARK), smooth=False, n=60, k=5, sharp=5, gloss=0.8, keep=0.42, mid=(0, 455))
    c.puff("Fin", [(96, 486), (128, 534), (60, 560), (-60, 566), (-150, 530), (-164, 470), (-110, 486), (-40, 512), (40, 508)], 15, (0, 0, 0), (0, 1, 0), (0, 0, 1), "head",
           lambda P, a, b: Coat(len(P), GOLD).lay(b - 540 + 0.0021 * (a + 10) ** 2, ARM, True), smooth=False, n=56, k=4, sharp=4, gloss=0.7, keep=0.42, mid=(-20, 526))
    for s in (1, -1):
        a = np.array([[251 * s + x, 356 + y] for x, y in round_line(38, 38, 2.0)])
        c.plate("Ear%d" % s, a, 24, "head", lambda P, a, b, s=s: Coat(len(P), STL).lay(np.hypot(a - 251 * s, b - 356) - 26, DARK).lay(np.hypot(a - 251 * s, b - 356) - 20, ARM, True).lay(np.hypot(a - 251 * s, b - 356) - 8, GLOW), n=36, k=5, sharp=6, gloss=0.75, keep=0.42)
        q = c._spots([266 * s], [388], None, None, 0, None, c.f)[0][0] + A(14 * s, 0, 0)
        c.puff("Aerial%d" % s, [(-12, -4), (12, -4), (7, 84), (-4, 104)], 6, q, (0, 1, 0), unit(A(0.24 * s, -0.10, 1)), "head", lambda P, a, b: Coat(len(P), STL).lay(80 - b, ARM, True), smooth=False, sharp=4, n=24, k=3, gloss=0.7, keep=0.5)
    # chest: two plates, a reactor between them
    for s in (1, -1):
        c.plate("Chest%d" % s, [(s * x, z) for x, z in [(12, 228), (96, 236), (142, 214), (146, 176), (112, 150), (40, 142), (12, 156)]], 20, None,
                lambda P, a, b: Coat(len(P), ARM, True).lay(np.abs(np.abs(a) - 0.55 * (b - 190) - 104) - 2, "22409a", True).lay(np.maximum(np.abs(np.abs(a) - 70) - 24, np.abs(b - 216) - 4), WHITE), smooth=False, n=44, k=5, sharp=5, gloss=0.75, keep=0.42)
    c.plate("Reactor", [(x, 188 + y) for x, y in round_line(38, 38, 2.0)], 29, "chest", lambda P, a, b: Coat(len(P), STL).lay(np.hypot(a, b - 188) - 28, DARK).lay(np.hypot(a, b - 188) - 22, "2fd8f5").tint(
        np.clip(1.2 - np.hypot(a, b - 188) / 20, 0, 1) * (np.hypot(a, b - 188) < 22), WHITE), n=36, k=6, sharp=6, hollow=7, gloss=0.9, keep=0.45)
    for i, (z, w) in enumerate(((126, 62), (99, 56), (73, 46))):
        c.plate("Core%d" % i, [(x, z + y) for x, y in rect(w, 11.5, 6)], 12, "torso", lambda P, a, b: Coat(len(P), STL).lay(np.abs(a) - 2, DARK), smooth=False, n=32, k=4, gloss=0.75, keep=0.45)
    for s in (1, -1):
        c.plate("Hip%d" % s, [(s * x, z) for x, z in [(92, 132), (196, 138), (290, 128), (300, 84), (230, 60), (110, 62)]], 18, "torso", lambda P, a, b: Coat(len(P), ARM, True).lay(np.abs(np.abs(a) - 196) - 2, "22409a", True).lay(
            np.maximum(np.abs(np.abs(a) - 244) - 16, np.abs(b - 98) - 4), GOLD), smooth=False, n=40, k=5, sharp=5, gloss=0.75, keep=0.42)
    # back pack with two nozzles
    c.plate("Pack", [(502 + x, 184 + y) for x, y in rect(84, 52, 20)], 40, "chest", lambda P, a, b: Coat(len(P), ARM, True).lay(np.abs(a - 502) - 17, STL).lay(np.maximum(np.abs(a - 502) - 6, np.abs(b - 190) - 26), GLOW).lay(
        np.maximum(np.abs(np.abs(a - 502) - 50) - 18, np.abs((b - 178) % 14 - 7) - 2 + 90 * (np.abs(b - 185) > 27)), DARK), smooth=False, n=48, k=6, sharp=4, gloss=0.7, keep=0.42)
    for s in (1, -1):
        c.lathe("Nozzle%d" % s, [(0, 6), (20, 6), (24, -4), (30, -30), (26, -31), (17, -8), (0, -6)], "chest", lambda P, u, v: Coat(len(P), STL).lay((0.62 - v) * 90, DARK), c=(46 * s, -162, 128), axis=(0, 0.25, 1), n=24, m=16, gloss=0.75, keep=0.42)
    # shoulders, gauntlets, boots
    c.ball("Shoulder", (166, -14, 262), (56, 60, 46), "upper_arm.L", lambda P, u, v: Coat(len(P), ARM, True).lay(np.abs(P[:, 2] - 250 - 0.3 * (P[:, 0] - 166)) - 7, STL).lay(np.maximum(np.hypot(P[:, 0] - 186, P[:, 1] + 14) - 15, 270 - P[:, 2]), WHITE),
           axis=(0.45, 0, 1), n=9, both=True, limb=True, gloss=0.75, keep=0.4)

    def sleeve(P, u, v):
        t = along(P)
        return Coat(len(P), DARK).lay(np.abs((t * 60) % 9 - 4.5) - 0.9, "39406a").lay((0.58 - t) * 60, ARM, True).lay((0.98 - t) * 60, STL)
    c.arms(sleeve, gloss=lambda P: np.where(along(P) > 0.55, 0.75, 0.15))
    c.cuff("Gauntlet", 0.60, 17, 13, lambda P, u, v: Coat(len(P), STL).lay(np.abs(v - 0.5) * 56 - 4, GLOW), gloss=0.8, keep=0.42)
    c.feet(lambda P, u, v: Coat(len(P), ARM, True).lay(P[:, 2] - 13, DARK).lay(np.maximum(26 - P[:, 1], 13 - P[:, 2]), STL).lay(np.maximum(np.abs(P[:, 1] - 26) - 2, 13 - P[:, 2]), DARK), k=1.10, gloss=0.7)
    return c


if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:]
    os.makedirs(argv[0], exist_ok=True)
    for name in argv[1:] or MAKE:
        finish(MAKE[name](), os.path.abspath(argv[0]))
