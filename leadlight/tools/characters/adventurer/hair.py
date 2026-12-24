"""Thick tousled hair. All locks spring from one whorl over his left eye and end in flipped tips."""
import numpy as np
from lib import Mesh, smooth, spline, unit
from looks import PART, HAIR_AT as C
from strands import shell, slerp, section, on_side, on_back, short


def wisp(m, pts, width, thick=7.0, n=14, fat=0.45, grooves=1.0, start=0.3, roll=0.0):
    """A lock through given points: narrow at its root, broad at `fat`, pointed at the tip."""
    path = spline(np.asarray(pts, float), n)
    t = np.linspace(0, 1, n)
    w = width * (start + (1 - start) * smooth(0, fat, t)) * (1 - 0.97 * smooth(fat, 1.03, t) ** 1.35)
    th = thick * (0.45 + 0.55 * smooth(0, 0.3, t)) * (1 - 0.9 * smooth(0.5, 1.0, t))
    section(m, path, w, th, unit(path - (C - [0, 0, 8])), grooves, 0, np.full(n, roll))


def leaf(m, root, tip, flip, width, thick=9.0, lift=5.0, bow=0.0, n=22, start=0.35):
    """A big lock shaped like a leaf. It runs down along the head, dips, and its pointed end turns away from
    it. The length of flip is how far the tip stands off, bow bends the lock like a comma."""
    root, tip = np.asarray(root, float), np.asarray(tip, float)
    t = np.linspace(0, 1, 9)
    low = tip - [0, 0, 15.0]
    d = slerp(root - C, low - C, t)
    stands = np.linalg.norm(low - C) - np.linalg.norm(shell(low - C) - C)
    out = max(stands, 0.9 * np.linalg.norm(flip))
    h = lift * np.interp(t, [0, 0.3, 0.55, 0.8, 1], [0, 1, 1.1, 0.75, 0.3]) + out * np.clip((t - 0.35) / 0.65, 0, 1) ** 1.8
    on = shell(d, h)
    on[0] = root
    along = unit(np.gradient(on, axis=0))
    side = np.cross(along, unit(on - C))
    on += side * (bow * (1.3 * np.sin(np.pi * t) - 1.6 * smooth(0.55, 1.0, t) ** 1.5))[:, None]
    on[:, 2] += 15.0 * np.clip((t - 0.62) / 0.38, 0, 1) ** 2
    path = spline(on, n)
    t = np.linspace(0, 1, n)
    w = width * (start + (1 - start) * smooth(0, 0.42, t)) * np.maximum(1 - np.clip((t - 0.40) / 0.605, 0, 1) ** 1.5, 0.02)
    th = thick * (0.45 + 0.55 * smooth(0, 0.3, t)) * (1 - 0.85 * smooth(0.45, 1.0, t))
    section(m, path, w, th, unit(path - (C - [0, 0, 8])), 1.0, 0)


def d_of(a, z):
    """The direction from the middle of the hair to its surface at angle a from the front and height z."""
    el = np.linspace(-1.2, 1.4, 131)
    d = np.stack([np.cos(el) * np.sin(a), -np.cos(el) * np.cos(a), np.sin(el)], -1)
    return d[np.argmin(np.abs(shell(d)[:, 2] - z))]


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
    # Rows of leaves round the sides and the back, from the collar up. Each row covers the gaps of the last.
    # Height of the tips, length, half width, how far the tips stand off, how many, and where the row begins.
    for k, (z, long, w, out, many, first) in enumerate(((452, 32, 14.5, 12, 9, 134), (470, 44, 17.5, 16, 9, 132), (492, 50, 19.5, 18, 9, 122), (516, 50, 21, 18, 9, 98))):
        for deg in np.linspace(first, 360 - first, many) + (0 if k % 2 else 7):
            s = 1 if deg < 197 else -1
            # The sweep turns over gradually at the middle, or a gap would open there.
            a, b = np.radians(deg + rng.normal(0, 2.0)), np.radians(deg - (180 - deg) / 90 * 14 - 5)
            low, high = z + rng.normal(0, 4.5), z + long + rng.normal(0, 2)
            d = d_of(a, low)
            m = bk if 128 < deg < 232 else l if s > 0 else r
            leaf(m, shell(d_of(b, high), -1.5), shell(d, out * 0.8), d * out * rng.uniform(0.8, 1.15), w * rng.uniform(0.92, 1.1), 7.5 + k * 0.6, 2.5 + k * 0.9, s * rng.choice([6, 5, 4, -4]))
    # The side rows, front to back: where the tip is over the side, how it flips, and its width.
    for s, d in ((1, l), (-1, r)):
        X = lambda *p: np.array([p[0] * s, p[1], p[2]], float)
        for y, z, up, f, w, b, k in ((24, 492, 536, (6, 12, 1), 14, 5, 9), (3, 496, 532, (5, 12, -1), 13, 4, 7)):
            leaf(d, on_side(s, y * 0.45 - 8, up, 0), on_side(s, y, z, k), X(*f), w, 9, 6, b * s)
        for y, z, f, w, b, k in ((57, 517, (7, 13, 3), 17, 5, 13), (31, 521, (7, 14, 3), 18, 7, 11), (9, 511, (6, 13, 1), 15, 6, 9)):
            leaf(d, P * [0.75, 0.6, 1] + X(5, 2, 0) * 1.0, on_side(s, y, z, k), X(*f), w, 10, 7, b * s)

    # The outline seen from the front: three or four tips on each side that turn up.
    leaf(r, P + [-6, 6, 0], (-72, 5, 476), (-8, 3, -3), 12, 8, 5, -3)
    leaf(r, P + [-6, 5, 1], (-78, 2, 489), (-10, 3, 0), 14, 9, 6, -4)
    leaf(r, P + [-6, 5, 2], (-82, 0, 512), (-13, 4, 5), 17, 10, 7, -5)
    leaf(r, P + [-6, 7, 3], (-79, 4, 536), (-13, 4, 9), 18, 10.5, 9, -6)
    leaf(l, P + [5, 6, 0], (74, 5, 480), (8, 3, -3), 12, 8, 5, 3)
    leaf(l, P + [6, 5, 1], (81, 2, 498), (12, 3, 1), 16, 9.5, 6, 4)
    leaf(l, P + [6, 7, 3], (76, 4, 535), (12, 4, 9), 17, 10, 8, 6)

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

    # The crown: broad crescents that turn round the whorl and lie over each other.
    for x, y, z, f, w, b_, k in ((-46, 40, 545, (-11, 9, 5), 19, -8, 12), (43, 42, 543, (10, 10, 5), 19, 8, 12), (-20, 66, 541, (-4, 12, 7), 20, -9, 0), (18, 67, 535, (4, 13, 4), 19, 9, 0)):
        leaf(top, P + [np.sign(x) * 2, 7, 1], (x, y, z) if not k else on_side(np.sign(x), y, z, k), f, w, 11, 8, b_)
    leaf(top, P + [0, 8, 2], (-2, 52, 562), (3, 11, 1), 16, 10, 9, 7)
    # The tufts that break the outline on top.
    wisp(top, [P + [-3, 3, 2], (0, -30, 574), (-15, -8, 581), (-33, 8, 577), (-44, 18, 574), (-46, 24, 583)], 14, 9.5, n=18, fat=0.5)
    wisp(top, [P + [-3, 2, 2], (-4, -38, 573), (-22, -24, 577), (-38, -12, 571), (-49, -6, 571)], 13, 9, fat=0.45)
    wisp(top, [P + [3, 5, 2], (31, -28, 569), (43, -15, 566), (54, -7, 561), (66, -1, 568)], 11, 8, fat=0.42)
    wisp(top, [P + [0, 6, 2], (3, -16, 574), (4, 8, 577), (2, 26, 575), (-1, 41, 577), (-3, 45, 590)], 15, 9.5, n=20, fat=0.55)
    # The curl that stands up at the whorl.
    wisp(g["Hair_Ahoge"], [P + [0, 1, -3], (21, -58, 560), (32, -65, 568), (36, -61, 579), (26, -42, 587)], 11, 8.5, n=15, fat=0.35, start=0.6, roll=0.5)
    return g
