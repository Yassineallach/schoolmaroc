"""Hair of folded paper: big locks that grow from a whorl at the back of the crown, with a fringe swept to one side."""
import bpy  # noqa: F401  brings mathutils
import numpy as np
from lib import unit
from paper import Paper

MID = np.array([0.0, 12.0, 478.0])
SIDE, FRONT, BACK, UP = 80.0, 80.0, 84.0, 74.0
WIDTH = ([0, 0.18, 0.5, 0.78, 1], [0.55, 0.86, 1.0, 0.66, 0])  # of a lock from root to tip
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


def lock(m, number, root, mid, tip, wide, out=(0, 7, 12), high=8.0, rings=4, lean=0.0, loose=1.0):
    """One lock: a fold that runs from root to tip, widest in its first half. out: how far it stands off the head on its way."""
    t = np.linspace(0, 1, rings + 1) ** 0.9
    q = [on_head((1 - s) ** 2 * root + 2 * s * (1 - s) * mid + s * s * tip) for s in t]
    lift = np.interp(t, [0, 0.5, 1], out)
    c = np.array([p + n * o for (p, n), o in zip(q, lift)])
    nor = np.array([n for _, n in q])
    way = unit(np.gradient(c, axis=0))
    across = unit(np.cross(way, nor))
    nor = np.cross(across, way)
    half = wide / 2 * np.interp(t, *WIDTH)
    ridge = high * np.interp(t, [0, 0.35, 0.7, 1], [0.45, 1.0, 0.85, 0])
    rows = []
    for k in range(rings):
        x = across[k] * half[k]
        rows.append(m.points([c[k] - x, c[k] + across[k] * half[k] * lean + nor[k] * ridge[k], c[k] + x], loose * (0.15 + 0.85 * t[k])))
    end = m.points(c[-1:], loose)[0]
    # The pattern: across from the ridge in pixels, and along from 0 to 100.
    u = lambda k, i: ((number * 200 + (i - 1) * half[k]), 100 * t[k])
    last = (number * 200, 100.0)
    for k in range(rings - 1):
        a, b = rows[k], rows[k + 1]
        for i in (0, 1):
            f = [(a[i], u(k, i)), (a[i + 1], u(k, i + 1)), (b[i + 1], u(k + 1, i + 1)), (b[i], u(k + 1, i))]
            cut = ((0, 1, 2), (0, 2, 3)) if i else ((0, 1, 3), (1, 2, 3))
            for tri in cut:
                m.tri([f[j][0] for j in tri], [f[j][1] for j in tri], 0)
        m.tri([a[2], a[0], b[0]], [u(k, 2), u(k, 0), u(k + 1, 0)], 1)
        m.tri([a[2], b[0], b[2]], [u(k, 2), u(k + 1, 0), u(k + 1, 2)], 1)
    a, k = rows[-1], rings - 1
    m.tri([a[0], a[1], end], [u(k, 0), u(k, 1), last], 0)
    m.tri([a[1], a[2], end], [u(k, 1), u(k, 2), last], 0)
    m.tri([a[2], a[0], end], [u(k, 2), u(k, 0), last], 1)


SHORT = 9  # so many of them lie close to the head and swing less
# Root, middle and tip, width, how far the lock stands off on its way, and the side its ridge leans to. A place is a turn and
# a height, or, over the crown, a place seen from above. Inner layers come first.
TOP = (4, 46)  # the whorl
LOCKS = [
    # nape, and before and above the ears
    (at(124, 454), at(130, 424), at(128, 393), 44, (0, 3, 8), 0), (at(150, 456), at(150, 418), at(146, 385), 46, (0, 3, 10), 0), (at(174, 456), at(175, 416), at(178, 379), 48, (0, 3, 11), .2),
    (at(200, 456), at(202, 418), at(208, 384), 48, (0, 3, 10), 0), (at(228, 454), at(227, 424), at(231, 392), 46, (0, 3, 8), 0),
    (at(60, 520), at(72, 484), at(74, 426), 36, (0, 5, 3), .2), (at(-60, 520), at(-72, 484), at(-74, 422), 36, (0, 5, 3), -.2),
    (at(78, 524), at(92, 486), at(108, 444), 54, (0, 7, 13), 0), (at(-78, 524), at(-92, 486), at(-108, 444), 54, (0, 7, 13), 0),
    # lower back
    (at(110, 510), at(122, 468), at(132, 420), 52, (0, 7, 15), .2), (at(140, 512), at(148, 464), at(160, 408), 56, (0, 7, 17), .2), (at(178, 512), at(182, 466), at(194, 413), 58, (0, 7, 16), .2),
    (at(216, 512), at(213, 466), at(220, 417), 54, (0, 7, 16), -.1), (at(248, 508), at(238, 470), at(230, 424), 50, (0, 7, 14), -.2),
    # upper back, each over the gap between two below
    (at(90, 538), at(104, 508), at(122, 452), 58, (0, 13, 34), .2), (at(128, 546), at(136, 508), at(150, 446), 62, (0, 14, 35), .2), (at(168, 547), at(168, 510), at(183, 440), 64, (0, 14, 36), .2),
    (at(208, 546), at(203, 512), at(216, 449), 60, (0, 14, 35), -.1), (at(256, 540), at(247, 510), at(241, 449), 66, (0, 13, 34), -.2),
    # fringe: short to his right, one broad lock swept to his left over the others
    ((-28, -2), at(-58, 526), at(-86, 446), 60, (1, 10, 12), -.3), ((-26, -12), at(-42, 516), at(-56, 459), 50, (1, 9, 8), -.2), ((-24, -18), at(-28, 514), at(-32, 474), 38, (1, 7, 5), -.2),
    ((-8, -2), at(52, 530), at(82, 440), 62, (1, 10, 12), .3), ((-10, -8), at(36, 526), at(61, 450), 54, (1, 10, 8), .3), ((-22, -16), at(-4, 524), at(33, 458), 64, (1, 13, 8), .35),
    ((-23, -18), at(-14, 516), at(-5, 471), 42, (1, 9, 6), .2),
    # over the crown, from the whorl forward and out
    (TOP, (58, 28), (96, 0), 62, (2, 12, 31), .2), (TOP, (-50, 30), (-96, 6), 62, (2, 12, 31), -.2), (TOP, (40, 2), (72, -38), 60, (3, 14, 30), .2), (TOP, (-38, 6), (-68, -34), 56, (3, 14, 30), -.2),
    (TOP, (14, -8), (30, -62), 60, (4, 17, 29), .2), (TOP, (-16, 2), (-30, -44), 50, (4, 15, 28), -.2),
]
TUFT = [(TOP, (16, 58), (38, 72), 28, (4, 18, 40), 0), (TOP, (-6, 60), (-22, 82), 26, (4, 16, 36), 0), (TOP, (-12, 44), (-40, 46), 24, (4, 16, 32), 0)]


def hair():
    m = Paper()
    cap(m)
    over = lambda q: q if len(q) == 3 else np.array([*q, MID[2] + UP * np.sqrt(max(1 - (q[0] / 94) ** 2 - ((q[1] - MID[1]) / 94) ** 2, 0.05))])
    for n, (root, mid, tip, wide, out, lean) in enumerate(LOCKS + TUFT):
        small = n >= len(LOCKS)
        lock(m, n + 1, over(root), over(mid), over(tip), wide, out, 7 if small else 0.32 * wide, 3 if small else 4, lean, 0.58 if n < SHORT else 1.0)
    return m


def cap(m):
    """What shows between the locks: a dark dome down to the nape, open over the face."""
    n = 14
    turn = np.arange(n) * 360.0 / n
    rows = []
    for z in (546, 532, 512, 484, 456, 428, 404):
        row = []
        for a in turn:
            b = min(a, 360 - a)
            low = np.interp(b, [0, 48, 66, 84, 112, 126], [522, 516, 470, 464, 440, 408])
            row.append(on_head(at(a, max(z, low)), -6.0)[0])
        rows.append(row)
    m.rings(np.array(rows), 1, high=False, low=6.0, seed=3, st=np.stack([np.tile(np.arange(n + 1) * 10.0, (7, 1)), np.tile(np.linspace(0, 12, 7)[:, None], (1, n + 1))], -1))
