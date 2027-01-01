"""Hair as in a cartoon: a few big triangles of folded paper, with the fringe swept to his left."""
import bpy  # noqa: F401  brings mathutils
import numpy as np
from scipy.interpolate import PchipInterpolator
from lib import unit
from paper import Paper

MID = np.array([0.0, 12.0, 478.0])
SIDE, FRONT, BACK, UP = 80.0, 80.0, 84.0, 74.0
WIDTH = ([0, 0.5, 1], [1.0, 0.62, 0])  # of a spike from root to tip
LOW = 82.0  # how far the hair reaches down from the middle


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


def along(path, out, t):
    """Places and ways off the head for t from 0 to 1 on a smooth line through the places of path."""
    k = np.linspace(0, 1, len(path))
    q = [on_head(v) for v in PchipInterpolator(k, np.array(path))(t)]
    c = np.array([v + n * o for (v, n), o in zip(q, PchipInterpolator(k, out)(t))])
    nor = np.array([n for _, n in q])
    way = unit(np.gradient(c, t, axis=0))
    side = unit(np.cross(way, nor))
    return c, side, np.cross(side, way)


def spike(m, number, path, out, wide, lean=0.0, loose=1.0, high=0.3):
    """One triangle, folded along its middle and bent once. out: how far it stands off the head at each place of its path.
    lean: where its fold runs, from edge to edge."""
    t = np.linspace(0, 1, RINGS + 1)
    c, side, nor = along(path, out, t)
    half, x = wide / 2 * np.interp(t, *WIDTH), np.array([-1, lean, 1])
    ridge = high * wide * np.interp(t, [0, 0.35, 1], [0.45, 1.0, 0])
    rows = [m.points(c[k] + side[k] * (x * half[k])[:, None] + nor[k] * ridge[k] * np.array([[0], [1], [0]]), loose * (0.1 + 0.9 * t[k])) for k in range(RINGS)]
    tip = m.points(c[-1:], loose)[0]
    u = lambda k, i: (number * 200 + (x[i] - lean) * half[k], 100 * t[k])  # across from the fold in pixels, along from 0 to 100
    last = (number * 200, 100.0)
    for k in range(RINGS - 1):
        a, b = rows[k], rows[k + 1]
        for i in (0, 1):
            f = [(a[i], u(k, i)), (a[i + 1], u(k, i + 1)), (b[i + 1], u(k + 1, i + 1)), (b[i], u(k + 1, i))]
            for tri in ((0, 1, 2), (0, 2, 3)) if i else ((0, 1, 3), (1, 2, 3)):
                m.tri([f[j][0] for j in tri], [f[j][1] for j in tri], 0)
        m.tri([a[2], a[0], b[0]], [u(k, 2), u(k, 0), u(k + 1, 0)], 1)
        m.tri([a[2], b[0], b[2]], [u(k, 2), u(k + 1, 0), u(k + 1, 2)], 1)
    a, k = rows[-1], RINGS - 1
    m.tri([a[0], a[1], tip], [u(k, 0), u(k, 1), last], 0)
    m.tri([a[1], a[2], tip], [u(k, 1), u(k, 2), last], 0)
    m.tri([a[2], a[0], tip], [u(k, 2), u(k, 0), last], 1)


RINGS = 3
SHORT = 4  # so many of them, at the nape, lie close to the head and swing less
# Each spike: its places from root to tip, how far it stands off at each of them, its width and where its fold runs.
SPIKES = [
    # nape
    ([at(132, 500), at(138, 446), at(146, 394)], (0, 7, 18), 74, 0), ([at(165, 500), at(168, 440), at(172, 376)], (0, 6, 14), 76, 0),
    ([at(198, 500), at(196, 440), at(198, 380)], (0, 6, 15), 76, 0), ([at(230, 500), at(224, 446), at(218, 396)], (0, 7, 18), 74, 0),
    # before the ears and over them
    ([at(74, 536), at(77, 488), at(74, 424)], (-2, 9, 7), 62, 0.15), ([at(-74, 536), at(-77, 488), at(-74, 434)], (-2, 9, 7), 62, -0.15),
    ([at(104, 540), at(110, 498), at(120, 444)], (-2, 14, 38), 84, 0.1), ([at(-104, 540), at(-110, 498), at(-120, 446)], (-2, 14, 38), 84, -0.1),
    # round the back
    ([at(146, 540), at(150, 488), at(158, 420)], (-2, 15, 40), 98, 0), ([at(186, 540), at(186, 486), at(190, 408)], (-2, 15, 36), 100, 0), ([at(226, 540), at(221, 488), at(216, 424)], (-2, 15, 40), 96, 0),
    # fringe, swept to his left and close to the forehead
    ([at(-50, 541), at(-56, 506), at(-66, 456)], (-2, 8, 7), 62, -0.2), ([at(-4, 542), at(-3, 510), at(1, 466)], (-2, 6, 4), 54, 0), ([at(-26, 542), at(-31, 506), at(-38, 460)], (-2, 8, 5), 58, -0.2),
    ([at(48, 542), at(56, 504), at(68, 444)], (-2, 9, 10), 68, 0.25), ([at(14, 543), at(23, 506), at(39, 446)], (-1, 12, 7), 78, 0.3),
    # crown: short ones that stand off
    ([at(64, 551), at(76, 530), at(92, 486)], (0, 22, 54), 90, 0.1), ([at(-68, 551), at(-80, 530), at(-94, 490)], (0, 22, 54), 88, -0.1),
    ([at(120, 551), at(126, 524), at(134, 472)], (0, 26, 66), 94, 0), ([at(-122, 551), at(-127, 524), at(-134, 474)], (0, 26, 66), 94, 0), ([at(180, 551), at(180, 524), at(178, 464)], (0, 26, 64), 98, 0),
    ([(-6, 20, 552), (-2, -34, 540), (8, -66, 510)], (6, 13, 17), 88, 0.1),
    # the tuft
    ([(10, 6, 552), (26, 30, 552), (48, 50, 552)], (4, 30, 66), 60, 0), ([(-8, 14, 552), (-22, 40, 552), (-38, 64, 552)], (4, 32, 74), 62, 0),
]


def hair():
    m = Paper()
    cap(m)
    crown(m)
    for n, (path, out, wide, lean) in enumerate(SPIKES):
        front = wide < 80 and path[0][1] < -10
        spike(m, n + 1, path, out, wide, lean, 0.58 if n < SHORT else 1.0, 0.2 if front else 0.3)
    return m


def crown(m):
    """The round of the head that the spikes grow from, in the same few big triangles."""
    n = 10
    rows = [np.array([on_head(at(k * 36 + s, z), o)[0] for k in range(n)]) for z, o, s in ((551.5, 8, 0), (543, 8, 18), (528, 5, 0), (506, 2, 18))]
    low = np.array([526 if min(k * 36 + 18, 342 - k * 36) < 60 else 506 for k in range(n)], float)
    rows[3] = np.array([on_head(at(k * 36 + 18, z), 3)[0] for k, z in enumerate(low)])
    m.rings(np.array(rows), 0, high=False, low=4.0, seed=3, st=np.stack([np.tile(np.linspace(-10, 10, n + 1), (4, 1)), np.tile(np.array([40, 30, 15, 0.0])[:, None], (1, n + 1))], -1))


def cap(m):
    """What shows between the spikes: a darker dome down to the nape, open over the face."""
    n = 14
    turn = np.arange(n) * 360.0 / n
    rows = []
    for z in (546, 532, 512, 484, 456, 428, 404):
        row = []
        for k, a in enumerate(turn):
            b = min(a, 360 - a)
            low = np.interp(b, [0, 48, 66, 84, 112, 126], [522, 516, 470, 464, 440, 408])
            teeth = 20 * (k % 2) * (z == 404 and b > 120)  # the nape ends in points
            row.append(on_head(at(a, max(z, low) - teeth), -6.0)[0])
        rows.append(row)
    m.rings(np.array(rows), 1, high=False, low=6.0, seed=3, st=np.stack([np.tile(np.arange(n + 1) * 10.0, (7, 1)), np.tile(np.linspace(0, 12, 7)[:, None], (1, n + 1))], -1))
