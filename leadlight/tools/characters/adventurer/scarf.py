"""The red scarf: folds round the neck, a drape over the shoulders, the brooch, and the long torn tail."""
import numpy as np
from lib import Mesh, smooth, spline, patch, unit, normals
from cloth import diamond, rounded

TAU = 2 * np.pi
# The section of the folds: half width, front, back, then the height in front, at the side and behind.
FOLDS = np.array([
    [27, -27, 24, 396, 408, 416], [36, -36, 30, 401, 419, 427], [43, -43, 34, 407, 428, 434], [49, -50, 38, 411.5, 432.5, 436.5], [54, -56, 42.5, 409, 430, 433.5],
    [57, -60, 45, 402.5, 423, 426], [57, -60.5, 45, 396.5, 415.5, 418], [54.5, -57, 43, 392.5, 410.5, 412], [58, -59.5, 45.5, 392, 410, 411], [62.5, -62, 49.5, 389, 407, 407.5],
    [64, -62, 51, 384, 402, 400], [62.5, -58, 49.5, 380.5, 397.5, 394], [65.5, -58, 50.5, 380.5, 398, 393], [71, -58.5, 53, 379, 397, 388], [76.5, -56.5, 55, 377, 393.5, 379], [80, -53.5, 56, 375.5, 389.5, 368]], float)


def folds():
    m = Mesh()
    n = 72
    a = np.linspace(0, TAU, n, endpoint=False)
    k = spline(FOLDS, 176)
    s, c = np.sin(a)[None], np.cos(a)[None]
    # The creases wander up and down round the neck and fade where two folds run together.
    even_ = k.copy()
    for _ in range(220):
        even_[1:-1] = (even_[:-2] + 2 * even_[1:-1] + even_[2:]) / 4
    v = np.linspace(0, 1, 48)[:, None]
    at = v + np.sin(np.pi * v) ** 1.0 * (0.060 * np.sin(a - 0.9) + 0.030 * np.sin(2 * a + 1.3))[None]
    row = np.clip(at, 0, 1) * 175
    pick = lambda q: np.stack([np.interp(row, np.arange(176), q[:, i]) for i in range(6)])
    full = np.clip(0.62 + 0.55 * np.cos(a + 0.5)[None] * np.cos(np.pi * (v - 0.35) * 2.2), 0.15, 1.15) * smooth(0.10, 0.3, v)
    full = np.maximum(full, 1 - smooth(0.2, 0.36, v))
    w, yf, yb, zf, zs, zb = pick(even_) * (1 - full) + pick(k) * full
    sq = 2.0 + 0.25 * v
    r = (np.abs(s) ** sq + np.abs(c) ** sq) ** (-1 / sq)
    fr = np.clip(c, 0, 1)
    z = np.where(c > 0, zs + (zf - zs) * np.abs(c) ** 1.8, zs + (zb - zs) * np.abs(c) ** 1.35)
    p = np.stack([w * r * s, (yf + yb) / 2 - (yb - yf) / 2 * r * c, z], -1)
    # Creases run round at a slant and lose themselves on one side.
    a_ = (a + np.pi) % TAU - np.pi
    drop = smooth(0.12, 0.45, v) * np.sin(np.pi * np.clip(v, 0, 1)) ** 1.2 * (7 * np.exp(-((a_ - 0.12) / 0.62) ** 2) + 6 * np.exp(-((np.abs(a_) - np.pi) / 0.7) ** 2))[None]
    p[..., 2] -= drop
    q = normals(p, True)
    q *= np.sign(np.sum(q * (p - [0, -5, 398]), -1, keepdims=True))
    big = smooth(0.12, 0.3, v)
    # Round ridges with narrow valleys, that hang in a V in front and in a U behind.
    sag = 1.15 * np.exp(-((a_ - 0.12) / 0.75) ** 2) + 0.95 * np.exp(-((np.abs(a_) - np.pi) / 0.8) ** 2)
    ridge = 1 - 1.9 * (1 - np.abs(np.sin(v * 11.5 - 1.35 * sag[None] + 0.9 * np.sin(a + 0.6)[None] + 0.6))) ** 2.6
    f = 2.0 * ridge * big * (1 - smooth(0.9, 1.0, v))
    f = f + 1.1 * np.sin(v * 34 - 1.6 * np.cos(a - 1.0)[None]) * smooth(0.35, 0.6, v) * (0.5 - 0.5 * np.cos(a - 0.3))[None]
    f = f + 1.3 * np.cos(a * 7 + 2 * v[:, 0:1] * 3)[:] * smooth(0.75, 1.0, v)
    # The hem hangs a little unevenly.
    p = p + q * f[..., None]
    p[..., 2] += (1.6 * np.sin(5 * a + 1) + 1.0 * np.sin(11 * a))[None] * smooth(0.86, 1, v)
    m.cloth(p, 2.6, 0, closed=True, flip=True)
    return m


BROOCH, FACE = np.array([38.0, -53.5, 391.5]), unit(np.array([0.42, -0.88, 0.16]))


def brooch():
    """A round clasp of old bronze with a worn relief."""
    m = Mesh()
    s = unit(np.cross([0, 0, 1], FACE))
    u = np.cross(FACE, s)
    n = 36
    a = np.linspace(0, TAU, n, endpoint=False)
    ring = np.cos(a)[:, None] * s + np.sin(a)[:, None] * u
    prof = [(11, -4), (14.0, -2.0), (14.6, 1.0), (13.6, 3.4), (12.0, 3.6), (11.0, 2.2), (9.8, 1.8), (9.2, 2.8), (8.2, 2.9), (7.6, 2.0), (5, 2.5), (2.4, 2.8)]
    rows = [BROOCH + FACE * h + ring * r for r, h in prof]
    g = m.grid(np.array(rows), closed=True, flip=False)
    m.cap(g[-1], dome=0.1)
    fix(m, FACE)
    for t0, t1, r0, r1 in ((0.4, 2.6, 6.6, 2.2), (3.5, 5.7, 6.6, 2.2)):
        t = np.linspace(t0, t1, 10)
        r = np.linspace(r0, r1, 10)
        path = BROOCH + FACE * 2.7 + r[:, None] * (np.cos(t)[:, None] * s + np.sin(t)[:, None] * u)
        rounded(m, path, 0.95, 0.8, FACE, n=6)
    return m


def fix(m, way):
    """Turns a round piece so that its faces look along `way`."""
    p = m.all()
    f = m.f[-1]
    if np.dot(np.cross(p[f[1]] - p[f[0]], p[f[2]] - p[f[0]]), way) < 0:
        m.f, m.uv = [q[::-1] for q in m.f], [q[::-1] for q in m.uv]


# The tail, row by row: its right and left edge and its middle, from under the folds to the torn end.
TAIL = np.array([
    [[-41, 44, 386], [0, 52, 385], [44, 43, 387]], [[-43, 50, 372], [0, 57, 371], [45, 51, 371]], [[-36, 56, 345], [5, 66, 344], [50, 63, 344]],
    [[-24, 63, 314], [18, 77, 311], [59, 80, 312]], [[-7, 69, 283], [34, 91, 278], [70, 103, 280]], [[13, 74, 252], [52, 103, 246], [83, 123, 250]], [[35, 77, 221], [70, 114, 214], [97, 141, 222]],
    [[55, 80, 192], [87, 123, 184], [111, 158, 196]]], float)
ROWS, COLS = 45, 33


def tail_at(u, v, out=0.0):
    """Points of the tail: u from 0 at its right edge to 1, v from 0 to 1 down."""
    global _net
    try:
        _net
    except NameError:
        g = patch(TAIL, 91, 65)
        vv, uu = np.linspace(0, 1, 91)[:, None], np.linspace(0, 1, 65)[None]
        n = normals(g)
        n *= np.sign(n[..., 1:2].mean())
        wave = 2.6 * np.sin(uu * 9.0 + 0.6 + 1.2 * vv) * smooth(0.08, 0.5, vv) + 1.0 * np.sin(uu * 17 + 2) * smooth(0.3, 0.9, vv)
        g = g + n * wave[..., None]
        n = normals(g)
        n *= np.sign(n[..., 1:2].mean())
        from scipy.interpolate import RegularGridInterpolator as I
        ax = (np.linspace(0, 1, 91), np.linspace(0, 1, 65))
        _net = I(ax, g, bounds_error=False, fill_value=None), I(ax, n, bounds_error=False, fill_value=None)
    u, v = np.broadcast_arrays(np.asarray(u, float), np.asarray(v, float))
    q = np.stack([v, u], -1)
    n = unit(_net[1](q))
    return _net[0](q) + n * np.asarray(out)[..., None] if np.ndim(out) else _net[0](q) + n * out


def code(u, v):
    """One number that holds both places on the tail, for the weights."""
    u, v = np.broadcast_arrays(np.asarray(u, float), np.asarray(v, float))
    return np.round(np.clip(v, 0, 1) * 1000) + np.clip(u, 0, 1) * 0.9


def decode(t):
    v = np.floor(t + 1e-6)
    return (t - v) / 0.9, v / 1000


def tail():
    """The sheet with torn edges and holes, and the painted diamonds. Slots: red, lining, emblem."""
    m = Mesh()
    nu, nv = 57, 78
    u, v = np.meshgrid(np.linspace(0, 1, nu), np.linspace(0, 1, nv))
    uu = u[0]
    # Long rags at the end: each column stops at its own height.
    rag = np.interp(uu, [0, .06, .13, .20, .27, .36, .44, .52, .57, .66, .74, .81, .88, .94, 1.0], [.80, .87, .84, .95, .86, .93, .885, 1.0, .925, .965, .85, .94, .90, .885, .78])
    rag = rag + 0.006 * np.sin(uu * 53)
    v = v * rag[None]
    # Nicks along both sides.
    vv = v[:, 0]
    nick = lambda s: 0.03 * np.clip(np.sin(vv * 27 + s) + 0.6 * np.sin(vv * 49 + 2 * s), 0, 2) * smooth(0.15, 0.4, vv)
    a, b = nick(0.3)[:, None], 1 - nick(2.1)[:, None]
    u = a + (b - a) * u
    p = tail_at(u, v)
    skip = np.zeros((nv - 1, nu - 1), bool)
    for hu, hv, r in ((0.23, 0.74, 1.3), (0.62, 0.80, 1.6), (0.81, 0.63, 1.1), (0.43, 0.88, 1.2), (0.12, 0.58, 0.9)):
        i, j = np.unravel_index(np.argmin((u - hu) ** 2 + (v - hv) ** 2), u.shape)
        y, x = np.mgrid[0:nv - 1, 0:nu - 1]
        skip |= (y + .5 - i) ** 2 + ((x + .5 - j) * 1.1) ** 2 < r ** 2
    n = normals(p)
    m.slab(p, 1.5, 0, back=1, skip=skip, flip=bool(n[..., 1].mean() < 0), tag=code(u, v))
    # The emblem is drawn in the length of the cloth: x across, z along, both in units of the sheet.
    f = lambda x, z: tail_at(x / 90, z / 235, 0.8)
    g = lambda x, z: code(x / 90, z / 235)
    diamond(m, f, (47, 86), 31, 38, 2, ring=0.26, core=0.25, tag=g)
    diamond(m, f, (50, 157), 25, 30, 2, ring=0.27, core=0, tag=g, broken=(3, 6))
    return m
