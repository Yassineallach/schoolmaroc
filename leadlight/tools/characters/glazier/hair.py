"""Hair of folded paper, as on the reference sheet: a few layers of big locks.

Each layer is one surface. Its ridges run from the crown to the points and neighbours share the valley between them,
so that no lock cuts through another."""
import bpy  # noqa: F401  brings mathutils
import numpy as np
from lib import unit
from paper import Paper

MID = np.array([0.0, 12.0, 474.0])
SIDE, FRONT, BACK, UP = 80.0, 82.0, 82.0, 78.0
LOW = 78.0  # how far the hair reaches down from the middle


def on_head(p, out=0.0):
    """The point of the volume of the hair beside p. Above the middle it is a dome, below it narrows to the nape."""
    d = np.asarray(p, float) - MID
    r = np.array([SIDE, FRONT if d[1] < 0 else BACK, UP])
    if d[2] >= 0:
        q = unit(d / r) * r
        n = unit(q / r ** 2)
    else:
        a = unit(d[:2] / r[:2])
        k = 1 - 0.34 * min(-d[2] / LOW, 1.2) ** 1.6
        q = np.array([*(a * r[:2] * k), d[2]])
        n = unit(np.array([*(a / r[:2]), -0.0012]))
    return MID + q + n * out, n


def at(turn, z):
    """A place by its turn from the front, in degrees to his left, and its height."""
    a = np.radians(turn)
    k = np.sqrt(max(1 - ((z - MID[2]) / UP) ** 2, 0.0)) if z > MID[2] else 1.0
    return np.array([np.sin(a) * SIDE * k, MID[1] - np.cos(a) * 80 * k, z])


SWEEP = 42
WHORL = (-24, 2)  # degrees to the left and to the front


def spot(turn, down, out):
    """A place by its turn from the front, in degrees to the left, and by how far it is down from the top: 90 is the
    middle of the head. Below it a degree is 1.4 px."""
    a = np.radians(turn)
    if down < 90:
        # The whole surface is turned and pushed to the hero's right at the top, so that the hair sweeps over to the left.
        k = 1 - down / 90
        a -= np.radians(SWEEP) * k
        u = np.array([np.sin(a), np.cos(a)]) * down + np.array(WHORL) * k ** 1.5
        a, down = np.arctan2(*u), np.hypot(*u)
    if down <= 90:
        d = np.radians(down)
        p = MID + [np.sin(a) * np.sin(d) * SIDE, -np.cos(a) * np.sin(d) * (FRONT if np.cos(a) > 0 else BACK), np.cos(d) * UP]
    else:
        p = MID + [np.sin(a) * SIDE, -np.cos(a) * FRONT, -(down - 90) * 1.4]
    return on_head(p, out)[0]


# Each lock: turn of its root and of its point, how far down the point is, how far it stands off the head.
# Each layer: where its roots lie, the height of its ridges, whether it runs all the way round, its locks.
CROWN = (4, 15, True, [
    (-8, 16, 70, 24), (30, 50, 80, 27), (64, 74, 57, 48), (98, 106, 84, 32), (131, 140, 64, 34), (164, 172, 85, 28),
    (199, 207, 62, 36), (233, 240, 85, 29), (266, 268, 70, 40), (300, 296, 86, 32), (335, 328, 70, 24)])
MIDDLE = (44, 11, True, [
    (-20, 12, 95, 13), (4, 42, 101, 16), (34, 70, 107, 24), (76, 92, 98, 36), (106, 115, 103, 33), (136, 143, 97, 34),
    (165, 171, 109, 28), (195, 200, 97, 34), (224, 226, 107, 29), (252, 248, 98, 36), (280, 274, 103, 33), (304, 292, 106, 26), (325, 311, 103, 17)])
LOWER = (80, 9, False, [(122, 127, 122, 24), (148, 153, 133, 23), (176, 180, 125, 28), (204, 208, 134, 23), (233, 233, 122, 24)])
NAPE = (104, 7, False, [(134, 137, 143, 12), (157, 160, 152, 11), (180, 181, 147, 13), (203, 203, 153, 11), (226, 224, 143, 12)])
LAYERS = (CROWN, 1.0), (MIDDLE, 1.0), (LOWER, 0.9), (NAPE, 0.58)  # with how much they swing
PARTING = 12  # the lock of the middle layer that lies before the parting


def layer(m, number, start, high, round_, locks, loose, rng):
    """Ridges and valleys of one layer. A lock is a roof of two halves that ends in a point, folded once more in each half."""
    n = len(locks)
    L = np.array(locks, float)
    L[L[:, 0] > 300, :2] -= 0 if round_ else 360
    turn = lambda k, t: L[k, 0] + (L[k, 1] - L[k, 0]) * t
    down = lambda k, t: start + (L[k, 2] - start) * t
    near = lambda a, b: a + ((b - a + 180) % 360) - 180  # the same turn, next to a

    def valley(k, t, out):
        """Between lock k and the next. At the ends of an open layer it lies beside the last lock."""
        if round_ or 0 <= k < n - 1:
            i, j = k % n, (k + 1) % n
            a = turn(i, t)
            return spot((a + near(a, turn(j, t))) / 2, (down(i, t) + down(j, t)) / 2, out + 0.10 * (L[i, 3] + L[j, 3]) * t ** 2)
        i, s = (0, -1) if k < 0 else (n - 1, 1)
        return spot(turn(i, t) + 12 * s, down(i, t), out)

    whole = start < 10  # the crown: all ridges meet in one point
    top = m.points([spot(200, start, high + 1)], 0.05 * loose) if whole else None
    V = {}
    for k in range(-1, n):
        if round_ and k < 0:
            continue
        notch = 0.66 if (not whole and round_ and k == PARTING) else 0.74 + rng.uniform(-0.04, 0.04)
        p = ([] if whole else [valley(k, 0, -3)]) + [valley(k, 0.42, 3), valley(k, notch, 2)]
        i = m.points(np.array(p), np.array(([] if whole else [0.05]) + [0.3, 0.55]) * loose)
        V[k] = [top[0], *i] if whole else list(i)
    for k in range(n):
        off = L[k, 3]
        ridge = [spot(turn(k, 0.42), down(k, 0.42), high + 0.14 * off), spot(turn(k, 0.76), down(k, 0.76), 0.85 * high + 0.58 * off), spot(turn(k, 1), down(k, 1), off)]
        keel = spot(turn(k, 0.9), down(k, 0.9), -2)
        r1, r2, tip, low = m.points(np.array(ridge + [keel]), np.array([0.35, 0.72, 1.0, 0.4]) * loose)
        up = top[0] if whole else m.points([spot(turn(k, 0), start, 0)], 0.05 * loose)[0]
        P = m.all()
        wide = 30.0
        for s, v in ((-1, V[(k - 1) % n if round_ else k - 1]), (1, V[k])):
            # One more fold in each half, where its four corners would not lie flat.
            g = 0.5 + rng.uniform(-0.08, 0.08)
            a = (P[r1] * 0.45 + P[r2] * 0.55) * (1 - g) + (P[v[1]] * 0.4 + P[v[2]] * 0.6) * g
            a += on_head(a)[1] * (2.5 + rng.uniform(-1, 1))
            mid = m.points([a], 0.5 * loose)[0]
            at_ = {up: (0, 0), r1: (0, 42), r2: (0, 76), tip: (0, 100), v[0]: (wide * s, 0), v[1]: (wide * s, 42), v[2]: (wide * s, 74), mid: (wide * 0.5 * s, 58), low: (0, 90)}
            if whole:
                at_[up] = (0, 0)
            tris = [(up, r1, v[1]), (r1, mid, v[1]), (r1, r2, mid), (r2, tip, mid), (tip, v[2], mid), (v[2], v[1], mid)]
            if not whole:
                tris.append((up, v[1], v[0]))
            for t in tris:
                t = t if s > 0 else t[::-1]
                m.tri(t, [np.add(at_[i], (number * 200, 0)) for i in t], 0)
            t = (tip, low, v[2]) if s > 0 else (v[2], low, tip)
            m.tri(t, [np.add(at_[i], (number * 200, 0)) for i in t], 1)
        number += 1
    return number


def sideburn(m, number, s):
    """A small folded lock before the ear, cut off at its end."""
    p = np.array([(76, -22, 478), (76, 12, 480), (79.5, -4, 458), (71, -13, 439), (71, -1, 434), (62, -20, 474), (62, 12, 476)]) * [s, 1, 1]
    i = m.points(p, [0.1, 0.1, 0.25, 0.4, 0.4, 0.1, 0.1])
    q = np.array([(-16, 0), (16, 0), (0, 50), (-7, 94), (7, 100), (-16, 0), (16, 0)]) + [number * 200, 0]
    for t, mat in (((0, 2, 1), 0), ((0, 3, 2), 0), ((3, 4, 2), 0), ((1, 2, 4), 0), ((0, 5, 3), 0), ((1, 4, 6), 0)):
        t = t[::-1] if s < 0 else t
        m.tri([i[k] for k in t], [q[k] for k in t], mat)


def hair():
    m = Paper()
    cap(m)
    rng = np.random.default_rng(5)
    number = 1
    for (start, high, round_, locks), loose in LAYERS:
        number = layer(m, number, start, high, round_, locks, loose, rng)
    for s in (-1, 1):
        sideburn(m, number, s)
        number += 1
    return m


def cap(m):
    """What shows between the spikes: a darker dome down to the nape, open over the face."""
    n = 14
    turn = np.arange(n) * 360.0 / n
    rows = []
    for z in (546, 532, 512, 484, 456, 428, 404):
        row = []
        for k, a in enumerate(turn):
            b = min(a, 360 - a)
            low = np.interp(b, [0, 48, 66, 84, 112, 126], [504, 499, 470, 464, 440, 408])
            teeth = 20 * (k % 2) * (z == 404 and b > 120)  # the nape ends in points
            row.append(on_head(at(a, max(z, low) - teeth), -3.0)[0])
        rows.append(row)
    m.rings(np.array(rows), 1, high=False, low=6.0, seed=3, st=np.stack([np.tile(np.arange(n + 1) * 10.0, (7, 1)), np.tile(np.linspace(0, 12, 7)[:, None], (1, n + 1))], -1))
