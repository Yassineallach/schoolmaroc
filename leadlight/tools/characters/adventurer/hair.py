"""Thick tousled hair. All locks spring from one whorl over his left eye and end in flipped tips."""
import numpy as np
from lib import Mesh, smooth, spline, unit
from looks import PART, HAIR_AT as C
from strands import shell, slerp, section, lock, on_side, on_back, short


def wisp(m, pts, width, thick=7.0, n=14, fat=0.45, grooves=1.0, start=0.3, roll=0.0):
    """A lock through given points: narrow at its root, broad at `fat`, pointed at the tip."""
    path = spline(np.asarray(pts, float), n)
    t = np.linspace(0, 1, n)
    w = width * (start + (1 - start) * smooth(0, fat, t)) * (1 - 0.97 * smooth(fat, 1.03, t) ** 1.7)
    th = thick * (0.45 + 0.55 * smooth(0, 0.3, t)) * (1 - 0.9 * smooth(0.5, 1.0, t))
    section(m, path, w, th, unit(path - (C - [0, 0, 8])), grooves, 0, np.full(n, roll))


def flick(m, root, tip, width, thick, out, n=14):
    """A broad leaf over the hair's volume. Its tip leaves the head along `out`."""
    root, tip = np.asarray(root, float), np.asarray(tip, float)
    d = slerp(root - C, tip - C, [0.0, 0.26, 0.52, 0.76])
    lift = np.linalg.norm(tip - C) - np.linalg.norm(shell(tip - C) - C)
    on = shell(d, lift * np.array([0.2, 0.8, 1.05, 1.15]))
    on[0] = root
    wisp(m, [*on, tip + out * 0.45, tip + out * 1.45 + [0, 0, 4]], width, thick, n, fat=0.5, start=0.35)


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
        rows.append(shell(d, -3.0 - 1.0 * smooth(0.1, 0.4, t) - 3.5 * (t == 1.0) - 4 * smooth(0.75, 0.95, t) * side - 5 * smooth(0.4, 0.8, t) * (c > 0)))
    g = m.grid(np.array(rows), closed=True, flip=True)
    m.cap(g[0], dome=0.4)
    return m


def locks():
    """Named groups of locks: each group sways on its own bone."""
    g = {k: Mesh() for k in ("Hair_Top", "Hair_Bangs_L", "Hair_Bangs_R", "Hair_Side_L", "Hair_Side_R", "Hair_Back", "Hair_Ahoge")}
    P = PART
    rng = np.random.default_rng(11)
    top, bk = g["Hair_Top"], g["Hair_Back"]
    leaf = dict(taper=0.40, power=1.0, hold=0.78)

    for s, side in ((1, "L"), (-1, "R")):
        d = g["Hair_Side_" + side]
        j = lambda k=1.0: rng.normal(0, 1.3, 3) * k
        X = lambda *p: np.array([p[0] * s, p[1], p[2]], float)
        # The nape, close to the neck.
        for deg, z, w in ((176, 437, 9), (160, 435, 9.5), (143, 438, 9.5), (127, 442, 9), (112, 446, 8)):
            short(bk, np.radians(deg) * s, 484, z + rng.normal(0, 1), w, 6.0, 5.0, turn=0.06 * s, end=1.5)
        for deg, z, w in ((186, 448, 11), (168, 446, 11.5), (150, 450, 12), (132, 454, 11), (116, 460, 9)):
            short(bk, np.radians(deg) * s, 498, z + rng.normal(0, 1.2), w, 11.0, 6.5, turn=0.08 * s, end=8.5)
        # Shingles over the back of the head, each flipped outward at its tip.
        for x, z, w, f in ((10, 463, 14, (3, 11, -3)), (31, 462, 14, (6, 10, -3)), (49, 470, 12, (9, 7, -2))):
            flick(bk, on_back(s * x * 0.6, 520, 0), on_back(s * x, z, 7), w, 8, X(*f) + j(1.5))
        for x, z, w, f in ((21, 484, 16, (4, 13, 0)), (43, 488, 15, (10, 10, 0))):
            flick(bk, on_back(s * x * 0.5, 545, 1), on_back(s * x, z, 9), w, 8.5, X(*f) + j(1.5))
        # In front of the ear.
        wisp(d, [X(45, -18, 517), X(49.5, -20, 500), X(48.6, -18, 483), X(45.2, -14.5, 465)], 8.5, 4.5, n=10, fat=0.4)
        # The side, in layers that sweep back.
        for y, z, w, f in ((36, 462, 12, (4, 11, -4)), (43, 482, 13, (6, 11, -2)), (20, 497, 11, (4, 12, 0)), (2, 500, 9, (3, 10, 0))):
            flick(d, on_side(s, y * 0.4 - 6, z + 44, -1), on_side(s, y, z, 4), w, 7, X(*f) + j())
        for y, z, w, f in ((40, 507, 16, (8, 14, 2)), (14, 513, 15, (6, 14, 3)), (-8, 514, 10, (4, 11, 0))):
            flick(d, P * [s * 0.6, 0.6, 1] + X(6, 0, 0), on_side(s, y, z, 7), w, 8.5, X(*f) + j())
        # Long sweeps from the whorl to the back.
        for x, z, w, f in ((9, 503, 18, (2, 14, 0)), (32, 512, 17, (8, 14, 2)), (52, 526, 15, (13, 11, 4))):
            flick(bk, P + X(2, 9, 0), on_back(s * x, z, 11), w, 9.5, X(*f) + j(1.5))
        flick(d, P + X(3, 7, 0), on_side(s, 30, 536, 10), 16, 9.5, X(10, 15, 6))

    flick(g["Hair_Side_L"], P + [6, 8, 0], on_side(1, 34, 516, 8), 15, 9, np.array([9, 14, 0.0]))
    for y, z in ((50, 520), (56, 494)):
        flick(g["Hair_Side_R"], P + [-6, 8, 0], on_side(-1, y, z, 7), 16, 9, np.array([-9, 14, 0.0]))

    # The outline seen from the front: tips that turn up on both sides.
    r, l = g["Hair_Side_R"], g["Hair_Side_L"]
    lock(r, P + [-5, 8, 2], (-71, 8, 477), 10, 6, 1.5, (-9, 4, -3), n=12, hold=0.72)
    lock(r, P + [-5, 6, 2], (-76, 2, 489), 12, 7, 3.0, (-11, 5, -1), n=13, hold=0.70)
    lock(r, P + [-6, 4, 2], (-83, -2, 513), 15, 8.5, 5.0, (-15, 5, 4), n=14, hold=0.68, taper=0.56)
    lock(r, P + [-6, 6, 4], (-79, 4, 538), 17, 9, 8.0, (-15, 5, 8), n=14, hold=0.66, taper=0.58)
    lock(l, P + [4, 8, 1], (71, 10, 478), 10, 6, 1.0, (8, 4, -5), n=12, hold=0.70)
    lock(l, P + [5, 5, 1], (81, 2, 500), 15, 8.5, 4.5, (15, 4, 0), n=13, hold=0.62, taper=0.56)
    lock(l, P + [5, 6, 3], (75, 6, 538), 15, 8.5, 7.0, (12, 5, 9), n=13, hold=0.60, taper=0.56)
    lock(l, P + [5, 10, 3], (69, 22, 520), 12, 7, 6.0, (10, 8, 0), n=12, hold=0.66)

    # The fringe falls from the whorl to both sides, with one heavy lock over the nose.
    b = g["Hair_Bangs_R"]
    wisp(b, [P + [-2, 2, 0], (-8, -65, 556), (-29, -66, 541), (-42, -61, 521), (-46, -47, 500)], 13, 8, fat=0.5)
    wisp(b, [P + [-3, 4, 1], (-18, -55, 562), (-44, -51, 544), (-58, -39, 519), (-61, -28, 494)], 14, 8.5, fat=0.5)
    wisp(b, [P + [-2, 0, -1], (-4, -66, 550), (-19, -72, 540), (-27, -70, 527), (-29, -66, 512)], 9, 6.5, fat=0.5)
    wisp(b, [P + [-1, -1, 0], (9, -63, 562), (-4, -77, 557), (-13, -83, 537), (-11, -78, 515), (-1.5, -66, 496)], 9.5, 8, n=17, fat=0.55, start=0.45)
    b = g["Hair_Bangs_L"]
    wisp(b, [P + [1, -1, -1], (23, -62, 551), (33, -68, 536), (37, -66, 521), (36, -61, 506)], 9, 7, fat=0.5)
    wisp(b, [P + [2, 1, 0], (31, -54, 555), (46, -55, 540), (55, -45, 519), (59, -33, 495)], 12.5, 8, fat=0.5)
    wisp(b, [P + [0, -1, -3], (19, -59, 545), (24, -65, 536), (26, -66, 528), (24, -64, 521)], 5.5, 5, n=11)
    # Combed hair at the edge of the forehead.
    for deg, w in ((-28, 7), (-17, 7), (-6, 7), (5, 7), (16, 7), (27, 7)):
        short(b if deg > 0 else g["Hair_Bangs_R"], np.radians(deg), 549, 524 - abs(deg) * 0.12, w, 5.0, 4.0, end=1.0)

    # The crown: broad crescents that lie over each other, turning round the whorl.
    for x, z, w, f in ((-26, 530, 18, (-8, 14, 2)), (22, 536, 18, (8, 14, 3)), (-5, 527, 19, (-2, 16, 2))):
        flick(top, P + [np.sign(x) * 2, 7, 1], on_back(x, z, 14), w, 10, np.array(f, float))
    flick(top, P + [-1, 8, 2], on_back(3, 550, 13), 16, 9.5, np.array([-3, 16, 7.0]))
    wisp(top, [P + [-3, 3, 3], (-2, -34, 573), (-20, -18, 578), (-36, -4, 572), (-47, 3, 571)], 13, 8, fat=0.45)
    wisp(top, [P + [-2, 6, 3], (4, -22, 574), (-12, 2, 579), (-29, 17, 573), (-37, 24, 576), (-34.5, 24, 584)], 13, 8.5, n=16, fat=0.5)
    wisp(top, [P + [3, 6, 3], (30, -28, 569), (43, -14, 567), (52, -6, 563), (57, -4, 567)], 9, 6.5, fat=0.4)
    wisp(top, [P + [2, 9, 3], (30, -12, 573), (36, 14, 572), (38, 34, 562), (42, 46, 560)], 12, 8, fat=0.45)
    # The tuft that stands up at the whorl.
    wisp(g["Hair_Ahoge"], [P + [1, 0, -2], (24, -53, 560), (32, -57, 570), (32, -53, 579), (25, -44, 583.5)], 7.5, 5, n=13, fat=0.35, start=0.55, roll=0.5)
    return g
