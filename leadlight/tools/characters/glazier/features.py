"""Face, ears and hands in flat planes."""
import numpy as np
from lib import unit
from paper import Paper
from looks import WRIST, HAND

EYE = np.array([31.8, 434.0])
EYE_R = 7.4, 15.0
SLOPE = 0.58  # how far each half of the face turns to its side


def face_y(x, z):
    """The two halves of the face. It leans back from the brow to the mouth."""
    return np.interp(z, [396, 440, 476], [-50, -60, -66]) + SLOPE * np.abs(x)


def head():
    """Each half of the face is one broad plane down to the mouth. A darker plane runs under it to a small chin."""
    m = Paper()
    f = lambda x, z: (x, float(face_y(x, z)), z)
    p = [(0, -51, 520), f(0, 476), f(0, 440), f(0, 396), (0, -36, 381.5), (0, -8, 382),  # 0-5 the middle
         (38, -35, 518), f(60, 476), f(61.5, 440), f(57, 421), f(46, 405), f(26, 396), (24, -27, 387), (24, 0, 386),  # 6-13
         (58, 0, 520), (66, 2, 476), (67, 4, 440), (62, 6, 420), (50, 4, 404), (38, 2, 393),  # 14-19
         (54, 44, 510), (62, 44, 460), (54, 40, 415), (30, 30, 392), (0, 34, 390), (0, 62, 430), (0, 64, 480), (0, 50, 520), (0, 0, 536)]  # 20-28
    face = [(0, 6, 7), (0, 7, 1), (1, 7, 8), (1, 8, 2), (2, 8, 9), (2, 9, 10), (2, 10, 11), (2, 11, 3), (6, 14, 15), (6, 15, 7), (7, 15, 16), (7, 16, 8), (8, 16, 17), (8, 17, 9), (9, 17, 18), (9, 18, 10)]
    jaw = [(3, 11, 12), (3, 12, 4), (4, 12, 13), (4, 13, 5), (11, 10, 12), (10, 18, 19), (10, 19, 12), (12, 19, 13)]
    back = [(14, 20, 21), (14, 21, 15), (15, 21, 16), (16, 21, 22), (16, 22, 17), (17, 22, 18), (18, 22, 23), (18, 23, 19), (19, 23, 13), (13, 23, 24), (13, 24, 5), (22, 25, 24), (22, 24, 23), (21, 26, 25), (21, 25, 22),
            (20, 27, 26), (20, 26, 21), (0, 28, 6), (6, 28, 14), (14, 28, 20), (20, 28, 27)]
    p = np.array(p, float)
    n = len(p)
    q = np.vstack([p, p * [-1, 1, 1]])
    same = {i: i for i in range(n) if p[i, 0] == 0}
    i = m.points(q)
    for t, mat in ((face, 0), (jaw, 1), (back, 3)):
        for a, b, c in [(a, c, b) for a, b, c in t] + [tuple(same.get(k, k + n) for k in tri) for tri in t]:
            # The pattern of the face is the front view, so that its shade runs across the folds.
            u = np.stack([q[[a, b, c], 0] + 0.6 * np.sign(q[[a, b, c], 0]) * (q[[a, b, c], 1] + 60), q[[a, b, c], 2]], -1)
            m.tri([i[a], i[b], i[c]], u, mat)
    nose(m)
    neck(m)
    return m


def nose(m):
    m.solid([(0, -53, 412), (-5.6, -49.5, 405), (5.6, -49.5, 405), (0, -60, 408.5), (0, -50.5, 402)], [(0, 1, 3), (0, 3, 2), (1, 4, 3), (3, 4, 2)], 1)


def neck(m):
    t = np.arange(8) * np.pi / 4
    rows = [np.stack([r * np.sin(t), -r * np.cos(t) + 4, np.full(8, float(z))], -1) for z, r in ((394, 20), (374, 19), (350, 21))]
    m.rings(np.array(rows), 2, seed=1, tag=1.0)


def ears():
    """A leaf that is widest high up and runs down to the cheek, with a folded wedge that opens to the front."""
    m = Paper()
    foot, out, front = np.array([66.0, 12.0]), np.array([24.5, 21.0]), unit(np.array([21.0, -24.5]))
    at = lambda u, down, off: [*(foot + out * u + front * off), 453 - 41 * down]
    rim = [(-0.10, 0.02, 0), (0.48, 0.0, 0), (0.80, 0.13, 1), (1.04, 0.36, 5), (0.84, 0.61, 2), (0.50, 0.81, 1), (0.14, 0.95, 0), (-0.30, 0.91, 0)]
    wedge = [(0.76, 0.36, 1), (0.66, 0.64, -1), (0.08, 0.66, -1), (-0.06, 0.24, -1)]
    p = [at(*q) for q in rim + wedge + [(0.22, 0.45, -6), (0.45, 0.48, -12)]]
    skin = [(0, 1, 11), (1, 8, 11), (1, 2, 8), (2, 3, 8), (3, 4, 8), (4, 9, 8), (4, 5, 9), (5, 10, 9), (5, 6, 10), (6, 7, 10), (7, 11, 10), (7, 0, 11)]
    deep = [(8, 9, 10), (8, 10, 12), (10, 11, 12), (11, 8, 12)]
    behind = [(k, (k + 1) % 8, 13) for k in range(8)]
    m.solid(p, [t[::-1] for t in skin + deep] + behind, [0] * 12 + [1] * 4 + [0] * 8)
    return m.both()


def on_face(q, out):
    """A drawing on the front view laid on the face."""
    q = np.asarray(q, float)
    n = unit(np.array([SLOPE, -1.0, -0.2]))
    p = np.stack([q[:, 0], face_y(q[:, 0], q[:, 1]), q[:, 1]], -1)
    return p + n * out


def disc(q, out, thick, mat=0):
    """A flat piece on the left half of the face with a small edge."""
    m = Paper()
    a, b = m.points(on_face(q, out)), m.points(on_face(q, out - thick))
    for i in range(1, len(q) - 1):
        m.tri([a[0], a[i], a[i + 1]], np.array(q)[[0, i, i + 1]], mat)
    for i in range(len(q)):
        j = (i + 1) % len(q)
        m.tri([a[i], b[i], b[j]], np.array(q)[[i, i, j]], mat)
        m.tri([a[i], b[j], a[j]], np.array(q)[[i, j, j]], mat)
    return m


def eye(shut=0.0, wide=0.0, squint=0.0):
    t = np.linspace(0, 2 * np.pi, 16, endpoint=False)
    w, h = EYE_R
    w, h = w * (1 + 0.06 * wide + 0.10 * shut), h * (1 + 0.10 * wide - 0.42 * squint - 0.90 * shut)
    drop = -3.0 * shut
    # A closed eye hangs in a soft arc.
    x, z = w * np.cos(t), h * np.sin(t) + drop - shut * 2.6 * (1 - np.cos(t) ** 2)
    return disc(np.stack([EYE[0] + x, EYE[1] + z], -1), 1.1, 1.6)


def brow(lift=0.0, tilt=0.0):
    q = np.array([[21, 460.0], [28, 465.0], [36, 467.0], [44, 463.5], [50.5, 457.0], [36, 460.5]], float)[::-1]
    q[:, 1] += 5 * lift + tilt * 0.28 * (q[:, 0] - 36)
    return disc(q, 2.6, 3.4)


def mouth(smile=0.0, jaw=0.0, pout=0.0):
    """A short straight fold. It bends for a smile and opens to a small dark shape."""
    x = np.array([-8.2, -4, 0, 4, 8.2]) * (1 + 0.45 * smile - 0.35 * pout)
    k = (x / 8.2) ** 2
    mid = 397.4 + 3.4 * smile * k - 0.8 * smile - 1.4 * pout * k
    half = np.array([0.3, 0.6, 0.7, 0.6, 0.3]) + jaw * np.array([0, 3.0, 4.0, 3.0, 0])
    y = face_y(x, mid) - 0.9
    top, low = np.stack([x, y, mid + half], -1), np.stack([x, y + 0.02 * half, mid - half * (1 + jaw * 0.4)], -1)
    m = Paper()
    a, b = m.points(top), m.points(low)
    for i in range(4):
        m.tri([a[i], b[i], b[i + 1]], np.array([top[i], low[i], low[i + 1]])[:, [0, 2]], 0)
        m.tri([a[i], b[i + 1], a[i + 1]], np.array([top[i], low[i + 1], top[i + 1]])[:, [0, 2]], 0)
    return m


def frame():
    """Across the hand, toward the palm, and along it, for the left."""
    z = HAND
    palm = unit(np.array([-0.80, -0.25, -0.13]) - z * np.dot([-0.80, -0.25, -0.13], z))
    return np.cross(z, palm), palm, z


THUMB = [(-13, 4, 6), (-19, 6, 17), (-17, 8, 26), (-14, 9, 32)]  # across, palm, along
FIST = [(0, 0, 17), (0, 5, 29), (0, 9, 37), (0, 11, 42)]


def place(q):
    x, y, z = frame()
    q = np.asarray(q, float)
    along = np.where(q[..., 2:] > 0, 0.8, 1.0) * q[..., 2:]  # a small hand
    return WRIST + q[..., :1] * x * 0.94 + q[..., 1:2] * y + along * z


def finger_joints():
    return {"thumb": list(place(THUMB)), "fingers": list(place(FIST))}


def hand():
    """A small fist that hangs loose: one block for the fingers with folds between them, and a thumb."""
    m = Paper()

    def ringed(rows, mat, tags, end, seed, n=8):
        t = np.arange(n) * 2 * np.pi / n + np.pi / n
        p = [place(np.stack([cx + a * np.cos(t), cy + b * np.sin(t), np.full(n, float(z))], -1)) for cx, cy, z, a, b in rows]
        m.rings(np.array(p), mat, tag=np.repeat(tags, n), high=end, seed=seed)
    ringed([(0, 0, -14, 12, 10), (0, 0, 4, 13, 10), (0, 0.5, 17, 16, 11), (0, 4, 29, 15.5, 10.5), (0, 8, 40, 11, 8)], 0, [0, 0, 1.02, 1.45, 1.9], -3.0, 5)
    ringed([(-9, 3, 2, 6, 6), (-16, 5, 13, 6, 6), (-18, 7, 23, 5.4, 5.4), (-15.5, 9, 31, 3.4, 3.4)], 0, [0, 5.02, 5.5, 5.95], -2.0, 6, 6)
    return m
