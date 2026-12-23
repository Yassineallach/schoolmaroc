"""Painted colour on the points of a mesh: shade in the folds, and a second tint per part."""
import numpy as np
from lib import smooth, unit


def _edges(shape):
    e = [(f[i], f[(i + 1) % len(f)]) for f in shape.f for i in range(len(f))]
    e = np.array(e)
    return np.unique(np.sort(e, 1), axis=0)


def point_normals(shape):
    p, n = shape.all(), np.zeros((shape.n, 3))
    for k in (3, 4):
        f = np.array([q for q in shape.f if len(q) == k])
        if len(f):
            c = np.cross(p[f[:, 2]] - p[f[:, 0]], p[f[:, -1]] - p[f[:, 1]])
            for i in range(k):
                np.add.at(n, f[:, i], c)
    return unit(n)


def shade(shape, reach=5, depth=1.6):
    """0 on open cloth, up to 1 in a hollow. Negative on ridges."""
    p, n, e = shape.all(), point_normals(shape), _edges(shape)
    deg = np.bincount(e.ravel(), minlength=shape.n)[:, None] + 1e-9
    q = p.copy()
    for _ in range(reach):
        s = np.zeros_like(q)
        np.add.at(s, e[:, 0], q[e[:, 1]])
        np.add.at(s, e[:, 1], q[e[:, 0]])
        q = 0.4 * q + 0.6 * s / deg
    d = np.sum((q - p) * n, 1) / depth
    for _ in range(2):
        s = np.zeros(shape.n)
        np.add.at(s, e[:, 0], d[e[:, 1]])
        np.add.at(s, e[:, 1], d[e[:, 0]])
        d = 0.5 * d + 0.5 * s / deg[:, 0]
    return np.clip(d, -1, 1)


def spot(p, at, r):
    return np.exp(-np.sum(((p - np.asarray(at, float)) / r) ** 2, -1))


def skin(shape):
    """Blush on the cheeks, the nose and the ears."""
    p = shape.all()
    q = p * [1, 1, 1]
    q[:, 0] = np.abs(q[:, 0])
    return np.clip(0.42 * spot(q, (25, -40, 455), (10, 30, 6.5)) + 0.35 * spot(q, (0, -64, 461), (5, 12, 4)) + 0.30 * spot(q, (0, -52, 440), (7, 20, 3))
                   + 0.85 * spot(q, (0, -52, 447.6), (6.5, 20, 1.5)), 0, 1)


def ear(shape):
    p = shape.all()
    return np.clip(0.35 * smooth(-20, 14, p[:, 1]) + 0.2, 0, 1)


def hand(shape):
    """Warm finger tips and knuckles."""
    t = shape.tags()
    k = t - np.floor(t)
    on = t > 0.01
    return np.where(on, 0.15 + 0.5 * smooth(0.6, 1.0, k) + 0.25 * np.exp(-((k - 0.36) / 0.06) ** 2), 0.12)


def hair(shape):
    """1 at the roots, 0 from the middle of a lock on."""
    return 1 - smooth(0.0, 0.62, shape.tags())


def iris(shape, c, rx, rz):
    p = shape.all()
    x, z = (np.abs(p[:, 0]) - c[0]) / rx, (p[:, 2] - c[1]) / rz
    r, a = np.hypot(x, z), np.arctan2(z, x)
    dark = np.clip(smooth(0.74, 0.98, r) + 0.95 * smooth(-0.30, 0.45, z) + 0.10 * np.cos(a * 16) * smooth(0.3, 0.7, r), 0, 1)
    glow = np.clip(1.1 * np.exp(-((x / 0.72) ** 2 + ((z + 0.52) / 0.36) ** 2)), 0, 1)
    return dark, glow
