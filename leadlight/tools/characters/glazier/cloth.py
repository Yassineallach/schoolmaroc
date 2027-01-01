"""His clothes: tunic, hood, shoulder cloth, the two wings of the cape, sleeves and trousers."""
import numpy as np
from scipy.interpolate import RectBivariateSpline
from scipy.optimize import least_squares
from lib import smooth, unit
from looks import tunic, ring, SHOULDER, ELBOW, WRIST, HIP, KNEE
from paper import Paper, grain, outline

PI = np.pi
WIDE = 60.0  # pixels of pattern for one radian round the body


def ripple(p, seed, by):
    """Pushes the corners of a sheet in and out, so that its triangles catch the light."""
    return np.random.default_rng(seed).uniform(-by, by, len(p))


def shirt():
    """The body of the tunic, from the neck to below the belt."""
    m = Paper()
    n = 14
    t = (np.arange(n) + 0.5) * 2 * PI / n
    zs = [350, 338, 322, 298, 274, 250, 222, 205]
    rng = np.random.default_rng(4)
    rows = []
    for k, z in enumerate(zs):
        shift = (0.5 if k % 2 else 0) * 2 * PI / n * 0.9
        a = t + shift + (rng.uniform(-.06, .06, n) if 0 < k < len(zs) - 1 else 0)
        zz = z + (rng.uniform(-3, 3, n) if 1 < k < len(zs) - 1 else 0)
        rows.append(tunic(a, np.broadcast_to(zz, n)))
    st = np.stack([np.stack([np.r_[t, t[0] + 2 * PI] * WIDE, np.full(n + 1, 352.0 - z)], -1) for z in zs])
    m.rings(np.array(rows), 0, seed=9, st=st, low=2.0)
    return m


def front_strip():
    """The pale woven strip down his chest."""
    m = Paper()
    f = lambda q: tunic(q[:, 0] / 55, 352 - q[:, 1], 1.4 + 1.0 * (np.abs(q[:, 0] - 3) < 3))
    m.sheet(outline([(-6, 22), (12, 22), (12, 128), (-6, 128)], 26), [(3, y) for y in range(34, 126, 13)], f, 1.6, 0)
    return m


def collar():
    m = Paper()
    n = 10
    t = 0.16 + np.arange(n + 1) * (2 * PI - 0.32) / n
    f = lambda k, z, o: np.stack([(30 + o) * np.sin(k), 1 - (26 + o) * np.cos(k), z], -1)
    low = 0.04 + np.arange(n + 1) * (2 * PI - 0.08) / n  # its two ends meet below the throat
    up = 383 - 3 * np.cos(t) * (np.cos(t) > 0)
    outer = np.stack([f(t, up, 0.5), f(low, np.full(n + 1, 368.0), 2), f(low, np.full(n + 1, 350.0), 4)])
    inner = np.stack([f(low, np.full(n + 1, 350.0), 0), f(t, up - 1, -3.5)])
    m.rings(np.concatenate([outer, inner, outer[:1]]), 0, closed=False, seed=2)
    return m


def cowl():
    """The hood lies in one broad fold round his neck, pointed at front and back."""
    m = Paper()
    n = 16
    t = np.arange(n) * 2 * PI / n
    c = np.cos(t)
    b = np.maximum(-c, 0)
    rng = np.random.default_rng(12)
    j = lambda k: rng.uniform(-k, k, n)

    def row(rx, front, back, z):
        return np.concatenate([ring(t, rx, front, back), z[:, None]], -1)
    v = (c > 0) * (1 - np.abs(np.sin(t)))  # straight edges that meet in a point on his chest
    rows = [row(30, 24, 28, 356 - 9 * v + 2 * b), row(37, 31, 37, 373 - 13 * v + 2 * b), row(56, 39, 54, 365 - 20 * v - 7 * b ** 2 + j(1.5) * (c < 0.9)), row(70 + j(1.5), 48, 68, 348 - 27 * v - 42 * b ** 3),
            row(64, 42, 60, 345 - 25 * v - 38 * b ** 3), row(48, 34, 42, 352 - 11 * v - 10 * b)]
    m.rings(np.array(rows), 0, seed=5)
    return m


# The shoulder cloth in cylinder terms: height, half width, front, back.
MANTLE = np.array([[352, 44, 34, 42], [336, 68, 42, 52], [318, 83, 47, 60], [296, 96, 50, 68], [268, 107, 54, 77], [236, 111, 58, 84], [170, 113, 62, 100]], float)


def mantle_at(turn, z, out=0.0):
    k = MANTLE[::-1]
    return np.concatenate([ring(np.asarray(turn, float), *[np.interp(z, k[:, 0], k[:, i]) + out for i in (1, 2, 3)]), np.broadcast_to(z, np.shape(turn))[..., None]], -1)


DEG = PI / 180
# Its edge by turn and height: short over the arms, with a long point behind him on the right.
HEM_L = [(178, 316), (161, 306), (146, 274), (130, 240), (112, 268), (92, 284), (66, 302), (44, 322)]
HEM_R = [(44, 322), (66, 302), (90, 284), (108, 266), (121, 226), (133, 170), (146, 212), (157, 252), (174, 304)]


# The left wing as a net: rows from the shoulder down, columns from the spine outward.
NET = np.array([[(24, 43, 324), (48, 46, 326), (72, 38, 320), (92, 20, 297)],
                [(34, 60, 252), (66, 72, 254), (100, 74, 248), (128, 64, 240)],
                [(36, 70, 180), (74, 92, 184), (120, 108, 180), (173, 126, 188)],
                [(38, 76, 106), (76, 96, 88), (124, 110, 50), (196, 142, 118)]], float)
_net = [RectBivariateSpline(np.linspace(0, 1, 4), np.linspace(0, 1, 4), NET[..., i], kx=3, ky=3) for i in range(3)]
STAR = [(30, 318), (35, 210), (36, 112), (54, 144), (116, 56), (130, 107), (194, 169), (152, 206), (124, 252), (96, 296), (62, 326)]
# Pleats: place in the back view and how far it stands out behind.
FOLDS = [(50, 286, -6), (72, 282, 7), (47, 236, -7), (70, 228, 9), (94, 240, -7), (50, 182, -7), (78, 170, 10), (106, 186, -8), (136, 186, 7), (68, 126, 8), (96, 134, -8), (126, 142, 9), (106, 92, 7), (164, 170, -2), (88, 200, 2), (90, 100, -4)]


def wing_at(u, v):
    return np.stack([f(v, u, grid=False) for f in _net], -1)


def wing_uv(x, z):
    """Where a point of the back view lies on the net."""
    r = least_squares(lambda q: (wing_at(np.array(q[0]), np.array(q[1]))[[0, 2]] - [x, z]) / 100, [np.clip(x / 150, 0, 1), np.clip((325 - z) / 220, 0, 1)], bounds=([-0.05, -0.05], [1.08, 1.08]))
    return r.x


def code(u, v):
    return np.round(np.clip(u, 0, 0.999) * 1000) + np.clip(v, 0, 0.999)


def decode(t):
    return np.floor(t) / 1000, t - np.floor(t)


def wing():
    m = Paper()
    q = outline(STAR, 200)
    where = {}

    def shape(p):
        uv = np.array([where.setdefault((round(x, 3), round(z, 3)), wing_uv(x, z)) for x, z in p])
        at = wing_at(uv[:, 0], uv[:, 1])
        # Folds run down from the shoulder like the pleats of a fan.
        at[:, 1] += np.r_[np.zeros(len(p) - len(FOLDS)), [f[2] for f in FOLDS]]
        return at
    tag = lambda p: code(*np.array([where[round(x, 3), round(z, 3)] for x, z in p]).T)

    m.sheet(q, [f[:2] for f in FOLDS], shape, 2.6, 0, lining=1, flip=True, tag=tag)
    return m


def over_wing(p, room=10.0):
    """Lays the shoulder cloth on the wing behind him."""
    p = p.copy()
    for q in p:
        if q[1] > 0 and q[2] < 322:
            u, v = wing_uv(abs(q[0]), q[2])
            at = wing_at(np.array(u), np.array(v))
            if abs(at[0] - abs(q[0])) < 6:
                q[1] = max(q[1], at[1] + room)
    return p


def shoulder_cloth():
    out = []
    for k, (hem, s, seed) in enumerate(((HEM_L, 1, 21), (HEM_R, -1, 22))):
        m = Paper()
        low = np.array([(a * DEG * s * 85, z) for a, z in hem])
        a, b = low[0, 0], low[-1, 0]
        line = np.vstack([low, [(b, 350)], [(a, 350)]])
        q = outline(line, 26)
        inner = grain(min(a, b), max(a, b), 170, 350, 22, seed)
        # Not too near the edge, or thin splinters appear.
        d = np.min(np.linalg.norm(inner[:, None] - q[None], axis=2), 1)
        inner = inner[d > 9]
        lay = lambda p, seed=seed: over_wing(mantle_at(p[:, 0] / 85, p[:, 1], 1.5 + ripple(p, seed, 2.2) * smooth(350, 330, p[:, 1])))
        m.sheet(q, inner, lay, 2.4, 0, lining=1)
        out.append(m)
    return out


def tube_rows(points, radii, n, turn=0.0, front=(0, -1, 0)):
    p = np.asarray(points, float)
    d = unit(np.gradient(p, axis=0))
    a = np.arange(n) * 2 * PI / n + turn
    rows = []
    for c, t, r in zip(p, d, radii):
        x = unit(np.cross(t, front))
        y = np.cross(x, t)
        rows.append(c + r * (np.cos(a)[:, None] * x + np.sin(a)[:, None] * y))
    return np.array(rows)


def sleeve():
    """The short linen sleeve that comes out from under the shoulder cloth."""
    m = Paper()
    low = SHOULDER + (ELBOW - SHOULDER) * 1.12
    pts = [SHOULDER + [-8, 0, 8], SHOULDER + [2, 0, -4], SHOULDER + (ELBOW - SHOULDER) * 0.5, low]
    m.rings(tube_rows(pts, [15, 18, 18.5, 19], 7, 0.3), 0, seed=3, low=3.0)
    return m


def cuff():
    """The wide woven cuff from the elbow to the hand."""
    m = Paper()
    d = unit(WRIST - ELBOW)
    a, b = ELBOW + d * 1, WRIST + d * 6
    outer = tube_rows([a, a + (b - a) * 0.36, a + (b - a) * 0.72, b], [21.5, 22.5, 23.5, 25], 8, 0.35)
    inner = tube_rows([b - d * 0.5, b - d * 16], [21.5, 15], 8, 0.35)
    st = np.stack([np.stack([np.arange(9) * 18.5, np.full(9, v)], -1) for v in (0, 27, 54, 75, 79, 95)])
    m.rings(np.concatenate([outer, inner]), [0, 0, 0, 1, 1], seed=11, st=st, low=2.0, high=3.0)
    return m


def sleeve_round():
    """The outside of the arm in its clothes, dense enough to measure."""
    path = np.array([SHOULDER + (ELBOW - SHOULDER) * t for t in np.linspace(0, 1, 14)] + [ELBOW + (WRIST - ELBOW) * t for t in np.linspace(0.05, 1, 14)])
    r = np.r_[np.full(14, 18.5), np.linspace(22, 25, 14)]
    p = tube_rows(path, r, 20)
    m = Paper()
    m.points(p)
    return m


def puff(turn, z):
    """Trousers: a lantern round each leg, wide at the knee and tied at the boot."""
    # Under the tunic they are slim, so that no step pushes them through it.
    k = np.array([[62, 27, 25], [68, 35, 33], [82, 44, 41.5], [98, 45, 42], [116, 38, 35], [140, 32, 30], [176, 31, 33]])
    rx, ry = np.interp(z, k[:, 0], k[:, 1]), np.interp(z, k[:, 0], k[:, 2])
    x = np.interp(z, [62, 104, 150, 176], [44, 45.5, 40, 34])
    return np.stack([x + rx * np.sin(turn), 1 - ry * np.cos(turn), np.broadcast_to(z, np.shape(turn))], -1)


def trousers():
    m = Paper()
    n = 11
    rng = np.random.default_rng(6)
    rows = []
    zs = [176, 148, 120, 98, 80, 67, 62]
    for k, z in enumerate(zs):
        a = (np.arange(n) + (0.5 if k % 2 else 0)) * 2 * PI / n + (rng.uniform(-.08, .08, n) if k < 5 else 0)
        zz = z + (rng.uniform(-4, 4, n) if 0 < k < 5 else 0)
        rows.append(puff(a, np.broadcast_to(zz, n)))
    m.rings(np.array(rows), 0, seed=7, low=4.0, high=-6.0)
    return m


def hem_part(corners, inner, out, seed, by=1.6, thick=2.6, step=30, wide=WIDE):
    """A hanging panel of the tunic. Corners are turn (degrees, positive to his left) and height."""
    m = Paper()
    c = np.array([(a * DEG * wide, z) for a, z in corners], float)
    q = outline(c, step)
    p = grain(c[:, 0].min(), c[:, 0].max(), c[:, 1].min(), c[:, 1].max(), inner, seed)
    d = np.min(np.linalg.norm(p[:, None] - q[None], axis=2), 1)
    p = p[d > inner * 0.42]
    f = lambda s: tunic(s[:, 0] / (wide * 1.0), s[:, 1], out + ripple(s, seed, by) * smooth(214, 190, s[:, 1]))
    m.sheet(q, p, f, thick, 0, lining=1)
    return m


TOP = 218
RIGHT = [(-3, TOP), (-5, 160), (-10, 95), (-32, 109), (-62, 122), (-94, 118), (-104, 116), (-104, TOP)]
LEFT = [(104, TOP), (104, 116), (94, 118), (62, 121), (46, 112), (31, 80), (20, 112), (9, 185), (4, TOP)]
BACK = [(97, TOP), (97, 116), (150, 102), (180, 84), (210, 102), (263, 116), (263, TOP)]
INNER = [(-26, TOP), (-26, 114), (30, 114), (30, TOP)]


def panels():
    """The tunic below the belt: right and left front, back, and the piece that shows in the slit."""
    return hem_part(RIGHT, 25, 1.0, 31), hem_part(LEFT, 25, 2.2, 32), hem_part(BACK, 27, 0.0, 33), hem_part(INNER, 24, -8.0, 34, 1.0)
