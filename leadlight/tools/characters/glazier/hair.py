"""Hair of folded paper, as on the reference sheet: thick tufts packed row over row, and a star of folds on the crown."""
import bpy  # noqa: F401  brings mathutils
import numpy as np
from lib import unit
from paper import Paper

MID = np.array([0.0, 12.0, 478.0])
SIDE, FRONT, BACK, UP = 80.0, 80.0, 84.0, 74.0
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


def clump(m, number, root, tip, wide, high, off, lean=0.0, blunt=0.0, loose=1.0):
    """A thick tuft of folded paper, closed below. It is highest in its middle, by `high`, and its tip stands off the head by
    `off`. lean moves its highest fold to one side, blunt gives the tip two corners."""
    root, tip = np.asarray(root, float), np.asarray(tip, float)
    mid = on_head((root + tip) / 2)
    side = unit(np.cross(tip - root, mid[1]))
    at_ = lambda s, x, out: on_head(root + (tip - root) * s + side * x * wide, out)[0]
    p = [at_(0, 0, 3), at_(0.42, -0.5, 2), at_(0.78, -0.40, 0.45 * off), at_(1, -blunt / 2, off), at_(1, blunt / 2, off), at_(0.74, 0.42, 0.45 * off), at_(0.38, 0.5, 2),
         at_(0.62, lean, high + 0.55 * off), at_(1.02, 0, -4)]
    free = np.array([0.1, 0.25, 0.65, 1, 1, 0.65, 0.25, 0.5, 0.4]) * loose
    i = m.points(np.array(p), free)
    q = np.array([[0, 0], [-0.5, 0.42], [-0.40, 0.78], [-blunt / 2, 1], [blunt / 2, 1], [0.42, 0.74], [0.5, 0.38], [lean, 0.62], [0, 0.7]]) * [wide, 100] + [number * 200, 0]
    faces = [((0, 1, 7), 0), ((1, 2, 7), 0), ((2, 3, 7), 0), ((4, 5, 7), 0), ((5, 6, 7), 0), ((6, 0, 7), 0), ((2, 1, 8), 1), ((3, 2, 8), 1), ((5, 4, 8), 1), ((6, 5, 8), 1)]
    if blunt:
        faces += [((3, 4, 7), 0), ((4, 3, 8), 1)]
    for f, mat in faces:
        f = [3 if k == 4 and not blunt else k for k in f]
        a, b, c = (p[k] for k in f)
        face = np.cross(b - a, c - a)
        if np.linalg.norm(face) > 1e-3:
            if face @ (a + b + c - 1.5 * (p[7] + p[8])) < 0:
                f = f[::-1]
            m.tri([i[k] for k in f], [q[k] for k in f], mat)


def rows():
    """The tufts round the head, row over row, each a little different: (root, tip, width, height, off, lean, blunt)."""
    rng = np.random.default_rng(23)
    out = []
    # Turns from and to, how many, height of the roots and of the tips, width, height, how far the tips stand off.
    for a, b, n, z0, z1, wide, high, off in ((140, 218, 4, 446, 386, 54, 12, 15), (127, 228, 5, 490, 412, 66, 16, 25), (112, 244, 6, 524, 446, 72, 18, 35), (116, 236, 5, 543, 484, 80, 18, 43)):
        for k in range(n):
            t = a + (b - a) * k / (n - 1)
            j = rng.uniform(-1, 1, 7)
            out.append((at(t + 4 * j[0] - 5, z0), at(t + 7 * j[1] + 6, z1 + 9 * j[2]), wide * (1 + 0.14 * j[3]), high * (1 + 0.2 * j[4]), off * (1 + 0.22 * j[5]), 0.2 * j[6], 0.3 if k % 3 == 1 else 0.0))
    return out


TOP = np.array([0.0, 24.0, 552.0])  # where the folds of the crown meet
# Fringe and sides by hand: root, tip, width, height, off, lean, blunt.
FRONT_ROW = [
    # before the ears
    (at(68, 500), at(66, 430), 30, 6, 4, 0, 0.0), (at(-68, 500), at(-66, 434), 30, 6, 4, 0, 0.0),
    # his right of the parting
    (at(-88, 532), at(-104, 474), 72, 15, 36, 0.15, 0.0), (at(-50, 538), at(-70, 460), 66, 12, 18, -0.2, 0.26), (at(-26, 541), at(-44, 474), 46, 9, 9, 0.15, 0.0),
    # his left of it: the fringe sweeps over the forehead
    (at(88, 532), at(104, 472), 72, 15, 36, 0.1, 0.0), (at(30, 540), at(76, 462), 70, 15, 25, -0.15, 0.0), (at(-8, 542), at(46, 468), 66, 12, 14, 0.2, 0.24), (at(-20, 543), at(13, 480), 52, 9, 8, -0.15, 0.0),
]


def star():
    """The crown: big tufts whose folds all meet in one point, and which reach down unevenly."""
    out = []
    # Turn, height of the tip, width, height, how far the tip stands off, blunt.
    for a, z, wide, high, off, blunt in ((-62, 515, 70, 12, 40, 0), (-24, 508, 66, 12, 24, 0.26), (14, 512, 60, 11, 21, 0), (48, 506, 72, 13, 32, 0.24), (86, 520, 62, 12, 48, 0),
                                         (122, 512, 68, 12, 38, 0), (160, 520, 62, 11, 40, 0.24), (196, 511, 70, 13, 35, 0), (232, 522, 62, 11, 46, 0), (264, 513, 66, 12, 41, 0.24)):
        out.append((TOP, at(a, z), wide, high, off, 0.2 if blunt else -0.15, blunt))
    return out


SHORT = 4  # so many tufts, at the nape, swing less


def hair():
    m = Paper()
    cap(m)
    for n, (root, tip, wide, high, off, lean, blunt) in enumerate(rows() + FRONT_ROW + star()):
        clump(m, n + 1, root, tip, wide, high, off, lean, blunt, 0.58 if n < SHORT else 1.0)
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
            low = np.interp(b, [0, 48, 66, 84, 112, 126], [522, 516, 470, 464, 440, 408])
            teeth = 20 * (k % 2) * (z == 404 and b > 120)  # the nape ends in points
            row.append(on_head(at(a, max(z, low) - teeth), -6.0)[0])
        rows.append(row)
    m.rings(np.array(rows), 1, high=False, low=6.0, seed=3, st=np.stack([np.tile(np.arange(n + 1) * 10.0, (7, 1)), np.tile(np.linspace(0, 12, 7)[:, None], (1, n + 1))], -1))
