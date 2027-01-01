"""Hair of folded paper: big angular locks, layer over layer, whose folds meet in one point on the crown.

The same hairstyle as art/origami_hair/origami_hair.py, fitted to this head and its ears."""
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


WHORL = MID + [-6, 12, 76]

# Every lock: name, root, tip, width, height of its ridge, where the ridge lies across it, how far it bends sideways.
# Places are measured from MID. Locks without a root start in the whorl.
LOCKS = {
    "Crown": [
        ("Front_Left_Wing", None, (87, -26, 79), 68, 14, -0.02, 6),
        ("Left_Wing", None, (124, 2, 41), 51, 11, -0.19, 5),
        ("Left_Back", None, (107, 64, 13), 68, 17, 0.08, -9),
        ("Back_Left", None, (46, 93, 57), 64, 14, -0.2, 8),
        ("Back", None, (18, 129, 9), 64, 16, 0.2, -14),
        ("Back_Right", None, (-34, 92, 29), 59, 13, -0.13, -10),
        ("Right_Back", None, (-72, 62, 40), 59, 7, 0.05, 3),
        ("Right_Wing", None, (-115, 1, 28), 65, 12, 0.04, -8),
        ("Right_Front", None, (-119, -40, 5), 56, 7, 0.04, 1),
        ("Front_Right", None, (-79, -95, 28), 61, 12, -0.18, -4),
        ("Front", None, (58, -84, 46), 58, 14, 0.05, 24),
        ("Front_Left", None, (115, -69, 34), 76, 16, -0.06, 16),
    ],
    "Fringe": [
        ("Parting_Curl", (-44, -46, 54), (11, -108, 43), 31, 11, 0.13, 7),
        ("Sweep_1", (-46, -58, 61), (9, -90, 10), 42, 12, -0.21, 13),
        ("Sweep_2", (-6, -43, 62), (44, -82, 2), 66, 15, 0.14, 7),
        ("Sweep_3", (8, -50, 76), (88, -46, -25), 65, 13, -0.22, 13),
        ("Sweep_4", (41, -27, 66), (128, -38, -15), 69, 17, -0.05, -6),
        ("Right_1", (-41, -51, 44), (-57, -90, -14), 39, 15, 0.12, -7),
        ("Right_2", (-48, -49, 55), (-92, -62, -9), 59, 16, -0.19, -3),
        ("Right_3", (-57, -35, 58), (-107, -22, -7), 61, 15, 0.06, -10),
    ],
    "Side_Left": [
        ("Sideburn", (72, -26, 16), (68, -30, -42), 28, 7, 0.08, 2),
        ("Over_Ear", (58, 8, 69), (117, 13, -23), 74, 13, -0.22, 7),
        ("Behind_Ear_1", (67, 43, 46), (102, 57, -12), 53, 18, 0.19, -7),
        ("Behind_Ear_2", (54, 40, 20), (78, 68, -54), 56, 12, -0.09, 9),
        ("Low", (48, 47, -16), (52, 72, -83), 34, 11, 0.04, -8),
    ],
    "Side_Right": [
        ("Sideburn", (-72, -26, 16), (-68, -32, -38), 28, 7, -0.08, -2),
        ("Over_Ear", (-49, 13, 48), (-113, 2, -13), 58, 15, 0.14, -1),
        ("Behind_Ear_1", (-72, 47, 50), (-102, 62, -6), 56, 15, -0.14, -1),
        ("Behind_Ear_2", (-65, 43, 6), (-79, 75, -64), 47, 13, 0.25, -8),
        ("Low", (-58, 67, -17), (-50, 79, -63), 35, 15, -0.25, 6),
    ],
    "Back": [
        ("Upper_1", (38, 46, 61), (87, 82, -15), 69, 18, 0.07, -14),
        ("Upper_2", (34, 52, 54), (30, 123, -24), 54, 16, -0.17, -10),
        ("Upper_3", (1, 55, 64), (-23, 107, -18), 62, 17, 0.09, -14),
        ("Upper_4", (-42, 37, 67), (-77, 105, -29), 66, 17, -0.12, -4),
        ("Middle_1", (44, 74, 20), (65, 79, -69), 67, 16, -0.1, 2),
        ("Middle_2", (14, 80, 18), (6, 103, -74), 56, 18, 0.05, -12),
        ("Middle_3", (-14, 78, 17), (-31, 101, -44), 51, 15, -0.05, -12),
        ("Middle_4", (-46, 73, 1), (-64, 91, -63), 49, 16, 0.1, -17),
    ],
    "Nape": [
        ("Nape_1", (49, 75, -36), (60, 53, -101), 45, 10, 0.2, 6),
        ("Nape_2", (23, 67, -7), (17, 87, -84), 50, 14, -0.17, -5),
        ("Nape_3", (-8, 82, -31), (-20, 78, -90), 45, 10, 0.25, 5),
        ("Nape_4", (-18, 52, -36), (-44, 64, -76), 42, 15, -0.24, 4),
    ],
}

# Smaller points that split off a lock: where along it, to which side, and how long.
SPLITS = {
    "Crown_Front": (0.50, 1, 0.52), "Crown_Back_Right": (0.50, 1, 0.50),
    "Fringe_Sweep_2": (0.46, -1, 0.50), 
    "Side_Right_Behind_Ear_1": (0.48, 1, 0.50), "Back_Upper_2": (0.50, -1, 0.50), "Back_Middle_3": (0.48, 1, 0.50),
}

CALM = {"Nape": 0.58, "Side_Left_Sideburn": 0.4, "Side_Right_Sideburn": 0.4}  # these swing less


def lock(root, tip, width, height, lean, bend, rng, crown):
    """Points and triangles of one lock: a folded wedge of three rings (left edge, ridge, right edge, keel) and one sharp point.
    The keel stays on the head while the ridge climbs. Locks of the crown start in the whorl, the others below the surface."""
    def stands(p):
        q, n = on_head(p)
        return (p - q) @ n
    stand = stands(tip)
    layer = (2 if tip[2] - MID[2] > 40 else -2) if crown else 0  # high locks lie over low ones
    along = unit(tip - root)
    rows = []
    first = (0.0, 0.05, 21 / height, 1.0) if crown else (0.0, 0.12, -4 / height, 7.0)
    for r, (t, wide, high, keel) in enumerate((first, (0.34, 1.0, 1.2, 1.5), (0.67, 0.80, 1.15, 1.0))):
        q, n = on_head(root + (tip - root) * t)
        rise = stand * t ** 1.5
        side = unit(np.cross(along, n))
        q = q + side * bend * np.sin(np.pi * t)
        j = rng.uniform(-1, 1, 6)
        w = width * wide
        fold = lean + (0.15 * (-1) ** r + 0.05 * j[0]) * (t > 0)
        edge = 3 + layer * (t > 0) if t or crown else -6
        rows += [q - side * w * (0.5 + 0.06 * j[1]) + n * (rise * 0.42 + edge + 2 * j[2] * t) + along * 5 * j[3] * t,
                 q + side * w * fold + n * (rise + height * high + layer * (t > 0)),
                 q + side * w * (0.5 + 0.06 * j[4]) + n * (rise * 0.42 + edge + 2 * j[5] * t) - along * 5 * j[3] * t,
                 q - n * keel + n * rise * 0.06]
    p = np.array(rows + [tip])
    faces = []
    for r in range(2):
        for k in range(4):
            a, b = r * 4 + k, r * 4 + (k + 1) % 4
            c, d = b + 4, a + 4
            if r == 0 and k > 1:
                continue  # never seen
            out = (p[a] + p[c] - p[b] - p[d]) @ (p[[a, b, c, d]].mean(0) - p[r * 4:r * 4 + 8].mean(0))
            faces += [((a, b, c), k > 1), ((a, c, d), k > 1)] if out > 0 else [((a, b, d), k > 1), ((b, c, d), k > 1)]
    return p, faces + [((8 + k, 8 + (k + 1) % 4, 12), k > 1) for k in range(4)]


def split(at, side, length, root, tip, width, height, rng):
    """A smaller point beside the main one, grown out of the same lock."""
    start = root + (tip - root) * at * 0.55
    across = unit(np.cross(tip - root, on_head(root + (tip - root) * at)[1])) * side
    q, n = on_head(root + (tip - root) * min(at + length, 0.97) + across * width * 0.74)
    off = (tip - on_head(tip)[0]) @ on_head(tip)[1]
    return lock(start + across * width * 0.16, q + n * max(off * 0.72, 8), width * 0.66, height * 0.8, 0.1 * side, 3 * side, rng, False)


def add(m, number, p, faces, width, loose):
    """Puts a lock on the paper. Across it the pattern runs in px, along it from 0 to 100."""
    i = m.points(p, np.repeat([0.08, 0.35, 0.72, 1.0], [4, 4, 4, 1]) * loose)
    q = np.array([[x * width, y] for y in (0, 34, 67) for x in (-0.5, 0, 0.5, 0)] + [[0, 100]]) + [number * 200, 0]
    inside = p[:12].mean(0)
    for f, under in faces:
        a, b, c = p[list(f)]
        face = np.cross(b - a, c - a)
        if np.linalg.norm(face) > 1e-3:
            f = f if face @ (a + b + c - 3 * inside) > 0 else f[::-1]
            m.tri([i[k] for k in f], [q[k] for k in f], int(under))


def hair():
    m = Paper()
    cap(m)
    rng = np.random.default_rng(7)
    number = 1
    for group, locks in LOCKS.items():
        for name, root, tip, width, height, lean, bend in locks:
            full = group + "_" + name
            loose = CALM.get(full, CALM.get(group, 1.0))
            root, tip = WHORL if root is None else MID + root, MID + tip
            add(m, number, *lock(root, tip, width, height, lean, bend, rng, group == "Crown"), width, loose)
            number += 1
            if full in SPLITS:
                add(m, number, *split(*SPLITS[full], root, tip, width, height, rng), width * 0.66, loose)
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
