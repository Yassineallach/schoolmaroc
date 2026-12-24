"""The hair: a cap on the skull and big sculpted locks over it, from the parting to their tips."""
import numpy as np
from lib import Mesh, smooth, spline, unit
from looks import PART
from strands import shell, section, lock, on_side, on_back, short


def cap():
    """Closes the head under the locks."""
    m = Mesh()
    a = np.linspace(0, 2 * np.pi, 28, endpoint=False)
    rows = []
    for k, t in enumerate(np.linspace(0.12, 1.0, 9)):
        # The edge runs over the forehead, above the ears and down to the nape.
        c = np.cos(a)
        low = np.where(c > 0, 0.40 * c ** 1.0 - 0.16 * (1 - c) ** 4, 0.80 * -np.abs(c) ** 0.8 - 0.16)
        el = np.pi / 2 * (1 - t) + low * t
        d = np.stack([np.cos(el) * np.sin(a), -np.cos(el) * np.cos(a), np.sin(el)], -1)
        rows.append(shell(d, np.full(28, -2.5 - 3.0 * smooth(0.1, 0.4, t) - 3.5 * (t == 1.0) - 11 * smooth(0.55, 0.9, t) * smooth(0.55, 0.15, np.abs(c)))))
    g = m.grid(np.array(rows), closed=True, flip=True)
    m.cap(g[0], dome=0.4)
    return m


def locks():
    """Named groups of locks: each group sways on its own bone."""
    g = {k: Mesh() for k in ("Hair_Top", "Hair_Bangs_L", "Hair_Bangs_R", "Hair_Side_L", "Hair_Side_R", "Hair_Back", "Hair_Ahoge")}
    P = PART
    rng = np.random.default_rng(4)

    for s, side in ((1, "L"), (-1, "R")):
        j = lambda k=1.0: rng.normal(0, 1.1, 3) * k
        b, d, bk = g["Hair_Bangs_" + side], g["Hair_Side_" + side], g["Hair_Back"]
        X = lambda *p: np.array([p[0] * s, p[1], p[2]], float)

        leaf = dict(taper=0.36, power=1.0, hold=0.8)
        # The nape: short and close to the neck, in two rows.
        for deg, z, w in ((174, 433, 8), (157, 429, 8.5), (139, 435, 8.5), (122, 440, 8), (108, 446, 6.5)):
            short(bk, np.radians(deg) * s, 476, z + rng.normal(0, 1), w, 5.0, 4.0, turn=0.06 * s)
        for deg, z, w in ((180, 443, 9), (165, 440, 10), (147, 444, 10), (130, 448, 9), (114, 453, 7)):
            short(bk, np.radians(deg) * s, 486, z + rng.normal(0, 1), w, 8.0, 5.0, turn=0.05 * s, end=3.5)
        # The middle of the back: leaves that point down.
        for x, z, w in ((6, 446, 13), (23, 441, 13), (38, 450, 12)):
            lock(bk, on_back(s * x * 0.6, 532, 0), on_back(s * x, z - 3, 5.0) + j(0.7), w, 5.5, 3.5, X(0, 0, -5), n=10, **leaf)
        for y, z, w in ((26, 451, 9), (16, 446, 8), (8, 449, 6)):
            lock(bk, on_side(s, y + 6, 505, -2), on_side(s, y + 2, z, -1.0) + j(0.5), w, 4.5, 0.0, X(-2, 2, -7), n=9, taper=0.4)
        # Long sweeps from the crown over the back.
        for x, z, w, f in ((13, 460, 16, (2, 3, -8)), (30, 469, 15, (4, 4, -7)), (44, 461, 13, (6, 4, -7)), (52, 482, 12, (9, 6, -3))):
            lock(bk, P + X(2, 15, 1), on_back(s * x, z, 4.5) + j(0.8), w, 6.5, 4.0, X(*f), n=12, **leaf)
        # Those that turn up at the back, seen from the side.
        lock(bk, P + X(2, 17, 2), X(17 + 3 * s, 70, 486 + 2 * s), 13, 7, 5.0, X(4, 7, -7), n=13, taper=0.45, hold=0.74)
        lock(bk, P + X(2, 12, 2), X(34 + 2 * s, 53, 462), 12, 6, 4.0, X(5, 7, -6), n=12, taper=0.45, hold=0.78)

        # Sides: over the ear, sweeping back in layers.
        for y, z, w, l, f in ((22, 466, 10, 0.5, (0, 6, -7)), (22, 486, 12, 2.5, (1, 8, -6)), (6, 497, 12, 2.5, (1, 8, -5)), (30, 478, 12, 1.5, (2, 8, -5)), (0, 493, 10, 2.0, (1, 7, -5)), (-13, 474, 9, 1.0, (0, 2, -9))):
            lock(d, P + X(4, 8, 0), on_side(s, y, z, l + 1) + j(0.5), w, 5, l, X(*f), n=11, taper=0.4, hold=0.76)
        for y, z, w, l, f in ((34, 500, 15, 5.0, (3, 11, -4)), (18, 496, 15, 5.0, (3, 9, -5)), (-7, 494, 13, 4.5, (2, 6, -8))):
            lock(d, P + X(3, 6, 1), on_side(s, y, z, l + 2) + j(0.8), w, 6.5, l, X(*f), n=12, taper=0.42, hold=0.76)
        for y, z, w, f in ((-21, 466, 7.5, (-1, 3, -10)), (-31, 473, 7, (-2, 0, -9))):
            lock(d, P + X(4, 4, 0), on_side(s, y, z, 1.0) + j(0.4), w, 5, 1.2, X(*f), n=10, hold=0.66)
        # The great flicks that make the outline from the front.
        lock(d, P + X(2, 9, 2), X(81, 8, 505), 19, 9, 5.0, X(19, 6, 9), n=14, hold=0.66, bow=X(0, 0, 2), taper=0.60)
        lock(d, P + X(2, 6, 1), X(72, 0, 484), 16, 8, 3.5, X(14, 5, 3), n=13, hold=0.66, taper=0.58)
        lock(d, P + X(2, 16, 3), X(70, 20, 538), 17, 8.5, 6.0, X(15, 6, 9), n=13, hold=0.62, bow=X(0, 0, 4), taper=0.60)
        # Bangs: up from the parting and down like a curtain.
        lock(b, P + X(3, -1, 0), X(53, -25, 482), 13, 6.5, 4.0, X(3, 3, -12), n=12, hold=0.68, bow=X(2, -2, 2))
        lock(b, P + X(3, -3, -1), X(44, -36, 466), 11.5, 6.5, 5.0, X(0, 2, -13), n=13, hold=0.66, bow=X(3, -3, 3))
        lock(b, P + X(2.5, -5, -2), X(32 + s, -56, 487 + 2 * s), 10.5, 6, 6.5, X(2, 3, -12), n=12, hold=0.62, bow=X(5, -4, 4))
        lock(b, P + X(1.5, -7, -4), X(15 + 0.8 * s, -69, 496), 9, 5.5, 7.5, X(-5, 2, -13), n=13, hold=0.60, bow=X(11, -5, 6))
        # Under the bangs the hairline shows, combed upward.
        for deg, z, w in ((3, 523, 5), (9, 518, 5.5), (16, 519, 5.5), (24, 516, 6)):
            short(b, np.radians(deg) * s, 543, z, w, 3.4, 3.2, turn=0.05 * s, end=0.8)

    top, back = g["Hair_Top"], g["Hair_Back"]
    # The crown: broad locks that sweep over the top to the back.
    for x, z, w, l, f in ((-5, 484, 17, 6, (2, 5, -8)), (21, 499, 17, 7, (6, 6, -7)), (-26, 493, 16, 6.5, (-6, 6, -7)),
                          (41, 512, 14, 6, (9, 8, -4)), (-47, 507, 13, 6, (-10, 8, -4))):
        lock(top, P + [np.sign(x) * 1.5, 7, 2.5], on_back(x, z, l + 1), w, 7.5, l, f, n=12, taper=0.42, hold=0.78)
    lock(top, P + [-1, 9, 3], np.array([-6, 68, 525]), 14, 7, 6.5, (-3, 11, -5), n=13, taper=0.45, hold=0.68)
    lock(top, P + [1, 9, 3], np.array([25, 61, 521]), 12, 7, 6.0, (6, 9, -5), n=13, taper=0.45, hold=0.68)
    lock(top, P + [0, -3, 0.5], np.array([1, 14, 557]), 9, 4, 2.0, n=7, hold=0.7)

    # The one hair that will not lie down.
    a = g["Hair_Ahoge"]
    path = spline([[0.5, -31, 547], [-3.5, -36, 556], [-5.5, -39, 566], [-1, -38, 575], [9, -34, 579], [17, -30, 576], [22.5, -27, 570.5]], 13)
    t = np.linspace(0, 1, 13)
    section(a, path, 5.6 * smooth(-0.35, 0.3, t) * (1 - 0.96 * smooth(0.35, 1.0, t)), 3.2 * smooth(-0.4, 0.2, t) * (1 - 0.9 * smooth(0.35, 1, t)), (0.2, -1, 0.25), 0.7, 0)
    return g
