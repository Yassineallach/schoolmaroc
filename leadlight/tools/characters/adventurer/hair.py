"""Thick tousled hair. All locks spring from one whorl over his left eye and end in flipped tips."""
import numpy as np
from lib import Mesh, smooth, spline, unit
from looks import PART, HAIR_AT as C
from strands import shell, slerp, section, on_side, short


# Locks as drawn on the sheet's side view: points from root to tip, half width, thickness, height over the head,
# height of the tip.
SIDE = [
    (((-2, 508), (5, 499), (13, 492), (24, 497)), 11, 8, 4, 7),
    (((25, 527), (40, 520), (53, 505), (68, 501)), 14, 8, 5, 9),
    (((-4, 521), (11, 520), (31, 510), (45, 497), (60, 496)), 15, 9, 7, 11),
    (((-49, 546), (-37, 523), (-20, 506), (-2, 500), (15, 511)), 17, 10, 9, 13),
    (((-20, 551), (5, 552), (27, 539), (38, 525), (50, 527)), 17, 10, 10, 14),
    (((-48, 555), (-28, 554), (-8, 536), (7, 528), (27, 539)), 16, 11, 14, 18),
]
# Seen from the front, the locks that make the outline.
RIM = [
    ([(3, -38, 556), (-32, -22, 553), (-55, -9, 538), (-68, -4, 531), (-82, -2, 537)], 14, 10),
    ([(-14, -36, 550), (-43, -20, 536), (-62, -6, 515), (-73, -2, 508), (-87, 0, 514)], 14, 10),
    ([(-30, -28, 540), (-52, -12, 521), (-62, -2, 503), (-70, 2, 496), (-81, 4, 501)], 12, 9),
    ([(25, -38, 554), (46, -23, 550), (62, -9, 536), (72, -4, 530), (84, -2, 538)], 13, 10),
    ([(30, -34, 547), (53, -18, 531), (67, -5, 509), (76, -2, 502), (90, 0, 509)], 14, 10),
    ([(40, -26, 537), (56, -10, 518), (65, 0, 501), (72, 3, 493), (82, 5, 498)], 12, 9),
]
# The locks of the back, lowest row first: angles of the tips, heights of tip and root, half width, thickness,
# height over the head and how far the tips stand off.
REAR = [
    ((136, 160, 187, 214), 450, 488, 13, 8, 1.5, 17),
    ((122, 149, 174, 203, 233), 465, 510, 15, 9, 3, 17),
    ((112, 137, 165, 192, 218, 246), 483, 532, 16.5, 9.5, 5, 17),
    ((121, 152, 181, 209, 240), 505, 552, 18.5, 10, 7, 15),
    ((138, 168, 197, 226), 530, 563, 18, 10, 9, 13),
]


def carried(path, face=(0, 0, 0)):
    """The outer side along a path, carried from point to point, so a hooked tip does not twist. face leans it."""
    along, k = unit(np.gradient(path, axis=0)), len(path) // 3
    up = np.empty_like(path)
    up[k] = unit(path[k] - (C - [0, 0, 8])) + face
    for step, stop in ((1, len(path)), (-1, -1)):
        u = up[k]
        for i in range(k, stop, step):
            u = unit(u - along[i] * (u @ along[i]))
            up[i] = u
    return up


def wisp(m, pts, width, thick=7.0, n=14, fat=0.45, grooves=1.0, start=0.3, roll=0.0, face=None):
    """A lock through given points: narrow at its root, broad at `fat`, pointed at the tip."""
    path = spline(np.asarray(pts, float), n)
    t = np.linspace(0, 1, n)
    w = width * (start + (1 - start) * smooth(0, fat, t)) * (1 - 0.97 * smooth(fat, 1.03, t) ** 1.35)
    th = thick * (0.45 + 0.55 * smooth(0, 0.3, t)) * (1 - 0.9 * smooth(0.5, 1.0, t))
    if face is not None:  # a full lock that narrows evenly, like a horn
        x = np.clip((t - fat) / (1.004 - fat), 0, 1)
        w = width * (start + (1 - start) * smooth(0, fat, t)) * np.maximum(1 - x ** 1.45, 0.02)
        th = thick * (0.45 + 0.55 * smooth(0, 0.3, t)) * (1 - 0.88 * x ** 1.3)
    section(m, path, w, th, unit(path - (C - [0, 0, 8])) if face is None else carried(path, np.asarray(face, float)), grooves, 0, np.full(n, roll))


def d_of(a, z):
    """The direction from the middle of the hair to its surface at angle a from the front and height z."""
    el = np.linspace(-1.2, 1.4, 131)
    d = np.stack([np.cos(el) * np.sin(a), -np.cos(el) * np.cos(a), np.sin(el)], -1)
    return d[np.argmin(np.abs(shell(d)[:, 2] - z))]


def sweep(m, deg, low, high, turn, width, thick, lift, out):
    """A long lock down the back. It falls beside the last one, then its end levels off, turns aside and stands off."""
    t = np.linspace(0, 1, 10)
    a = np.radians(deg + turn * (0.4 * t + 0.6 * t ** 2.4 - 1))
    z = high + (low - high) * np.sin(np.pi / 2 * np.clip(t / 0.82, 0, 1)) ** 1.15 + 0.3 * out * np.clip((t - 0.72) / 0.28, 0, 1) ** 1.4
    d = np.array([d_of(*q) for q in zip(a, z)])
    on = shell(d, lift * np.interp(t, [0, 0.25, 0.7, 1], [0, 1, 1.1, 1.0]))
    on += unit(d * [1, 1, 0.15]) * (out * np.clip((t - 0.38) / 0.62, 0, 1) ** 1.7)[:, None]
    wisp(m, on, width, thick, n=20, fat=0.42, start=0.45, face=(0, 0, 0))


def drawn(m, pts, s, width, thick, lift, tip):
    """A lock drawn over the side view, s is 1 or -1. lift is its height over the head and tip that of its point."""
    k = np.interp(np.linspace(0, 1, len(pts)), [0, .3, .7, 1], [lift * .6, lift, lift, tip])
    wisp(m, [on_side(s, *p, q) for p, q in zip(pts, k)], width, thick, n=20, fat=0.42, start=0.45, face=(0, 0, 0))


def cap():
    """Closes the head under the locks."""
    m = Mesh()
    a = np.linspace(0, 2 * np.pi, 32, endpoint=False)
    rows = []
    for t in np.linspace(0.12, 1.0, 10):
        c = np.cos(a)
        # The edge runs over the forehead, above the ears and down to the nape.
        low = np.where(c > 0, 0.36 * c - 0.10 * (1 - c) ** 4, -0.78 * np.abs(c) ** 0.8 - 0.10)
        el = np.pi / 2 * (1 - t) + low * t
        d = np.stack([np.cos(el) * np.sin(a), -np.cos(el) * np.cos(a), np.sin(el)], -1)
        side = smooth(0.55, 0.15, np.abs(c))
        rows.append(shell(d, 1.0 - 1.5 * smooth(0.1, 0.4, t) * (c > 0) - 3.5 * (t == 1.0) - 4 * smooth(0.75, 0.95, t) * side - 5 * smooth(0.4, 0.8, t) * (c > 0)))
    g = m.grid(np.array(rows), closed=True, flip=True)
    m.cap(g[0], dome=0.4)
    return m


def locks():
    """Named groups of locks: each group sways on its own bone."""
    g = {k: Mesh() for k in ("Hair_Top", "Hair_Bangs_L", "Hair_Bangs_R", "Hair_Side_L", "Hair_Side_R", "Hair_Back", "Hair_Ahoge")}
    P = PART
    rng = np.random.default_rng(11)
    top, bk, r, l = g["Hair_Top"], g["Hair_Back"], g["Hair_Side_R"], g["Hair_Side_L"]

    for s, d in ((1, l), (-1, r)):
        X = lambda *p: np.array([p[0] * s, p[1], p[2]], float)
        # The nape: small locks that lie close and turn out a little at the collar.
        for deg, z, w in ((180, 443, 13), (160, 442, 13), (141, 444, 12.5), (124, 447, 11)):
            short(bk, np.radians(deg) * s, 486, z + rng.normal(0, 1), w, 9.0, 7.0, turn=0.10 * s, end=8.0)
        # The sideburn, a flat pointed lock in front of the ear.
        wisp(d, [X(46, -15, 520), X(51, -17, 503), X(50.5, -16.5, 485), X(46.4, -14, 463)], 11.5, 5, n=11, fat=0.35, start=0.7)
    for tips, low, high, w, th, lift, out in REAR:
        for deg in tips:
            s = 1 if deg < 180 else -1
            # In the middle of the back the tips point back, further round they turn aside.
            near = np.interp(abs(deg - 180), [5, 40], [0.35, 1])
            m = bk if 126 < deg < 234 else l if s > 0 else r
            sweep(m, deg, low + rng.normal(0, 2.5), high, -s * rng.uniform(20, 30) * near, w * rng.uniform(0.95, 1.1), th, lift, out * rng.uniform(0.9, 1.2) * (1.5 - 0.5 * near))
    for s, d in ((1, l), (-1, r)):
        # Flat hair under the big locks of the side.
        for z, long, w, first in ((484, 44, 16, 98), (506, 44, 17, 88)):
            for deg in (first, first + 20, first + 40):
                sweep(d, deg * s, z, z + long, 14 * s, w, 6, 0.5, 1)
        for pts, w, th, lift, tip in SIDE:
            drawn(d, pts, s, w, th, lift, tip)

    # The outline seen from the front.
    for pts, w, th in RIM:
        wisp(r if pts[-1][0] < 0 else l, pts, w, th, n=20, fat=0.4, start=0.5, face=(0, -0.9, 0))

    # The fringe falls from the whorl to both sides, with one heavy lock over the nose.
    b = g["Hair_Bangs_R"]
    wisp(b, [P + [-3, 4, 1], (-18, -55, 563), (-44, -51, 545), (-59, -39, 520), (-63, -27, 493)], 16, 9.5, fat=0.5)
    wisp(b, [P + [-2, 2, 0], (-8, -65, 557), (-30, -67, 541), (-43, -61, 521), (-46, -48, 503)], 15, 9, fat=0.5)
    wisp(b, [P + [-2, 0, -1], (-5, -66, 552), (-19, -73, 540), (-26, -71, 526), (-28, -66, 510)], 11, 8, fat=0.5)
    wisp(b, [P + [-1, -1, 0], (10, -60, 565), (-3, -74, 561), (-14, -81, 540), (-12, -77, 517), (-1.5, -65, 497)], 11.5, 9.5, n=19, fat=0.55, start=0.5)
    b = g["Hair_Bangs_L"]
    wisp(b, [P + [2, 1, 0], (31, -54, 556), (47, -55, 541), (57, -45, 519), (60, -33, 494)], 15, 9, fat=0.5)
    wisp(b, [P + [1, -1, -1], (24, -62, 554), (36, -69, 539), (42, -67, 523), (41, -61, 506)], 11.5, 8.5, fat=0.5)
    wisp(b, [P + [2, 0, -1], (28, -57, 555), (40, -62, 545), (49, -58, 527), (51, -50, 506)], 13, 8.5, fat=0.5)
    # Combed hair at the edge of the forehead, in the shadow of the fringe.
    for deg, w in ((-26, 12), (-9, 12), (8, 12), (25, 12)):
        short(b if deg > 0 else g["Hair_Bangs_R"], np.radians(deg), 552, 535 - abs(deg) * 0.2, w, 4.0, 4.0, end=0.0)

    # The tufts that break the outline on top.
    wisp(top, [P + [-3, 4, 2], (0, -30, 569), (-8, -10, 573), (-15, 10, 571), (-20, 24, 567), (-23, 32, 571), (-22, 27, 582)], 13, 9.5, n=22, fat=0.5, face=(0, 0, 0))
    wisp(top, [P + [-3, 3, 1], (-2, -36, 572), (-15, -26, 577), (-26, -18, 575), (-32, -14, 577), (-32, -12, 585)], 11, 9, n=20, fat=0.5, face=(0, 0, 0))
    wisp(top, [P + [-3, 2, 2], (-4, -38, 573), (-22, -24, 577), (-38, -12, 571), (-49, -6, 571)], 13, 9, fat=0.45)
    wisp(top, [P + [3, 5, 2], (31, -28, 569), (43, -15, 566), (54, -7, 561), (66, -1, 568)], 11, 8, fat=0.42)
    # Broad flat locks that close the roof behind the whorl.
    for x, y in ((-40, 34), (-22, 52), (0, 58), (22, 52), (40, 34)):
        d = unit(np.array([x, y, 34.0]))
        wisp(top, [P + [x * 0.05, 5, 0], shell(unit(np.array([x * 0.35 + 6, y * 0.05 - 14, 50.0])), 3), shell(unit(np.array([x * 0.7, y * 0.5, 48.0])), 5), shell(d, 5), shell(unit(np.array([x * 1.1, y * 1.15, 18.0])), 4)], 17, 8, n=16, fat=0.5, start=0.4)
    # The curl that stands up at the whorl.
    wisp(g["Hair_Ahoge"], [P + [0, 1, -3], (22, -59, 559), (32, -65, 568), (35, -58, 579), (26, -42, 587)], 11, 8.5, n=15, fat=0.35, start=0.6, roll=0.5)
    return g
