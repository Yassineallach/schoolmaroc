"""Ornaments: strokes, leaves and beads in relief on the clothes. Slots: 0 gold, 1 navy."""
import numpy as np
from lib import Mesh, smooth, spline, unit, tube, patch, normals
import cloth as K

TAU = 2 * np.pi


class On:
    """A place to draw: f turns flat coordinates into points of a surface, out is a direction that
    leaves it."""

    def __init__(self, f, out):
        self.f, self.out = f, np.asarray(out, float)

    def at(self, q):
        q = np.asarray(q, float)
        e = 0.4
        p = self.f(q[..., 0], q[..., 1])
        du = self.f(q[..., 0] + e, q[..., 1]) - self.f(q[..., 0] - e, q[..., 1])
        dv = self.f(q[..., 0], q[..., 1] + e) - self.f(q[..., 0], q[..., 1] - e)
        n = unit(np.cross(du, dv))
        return p, n * np.sign(np.sum(n * self.out, -1, keepdims=True) + 1e-9)


def ribbon(m, on, path, width, shape, lift=0.0, mat=0):
    """Points of a flat path get a cross section: shape holds (place across, height)."""
    path = np.asarray(path, float)
    d = unit(np.gradient(path, axis=0))
    side = np.stack([-d[:, 1], d[:, 0]], -1)
    q = path[:, None] + side[:, None] * (shape[None, :, 0] * width[:, None])[..., None]
    p, n = on.at(q)
    size = np.minimum(1, width / max(width.max(), 1e-6)) ** 0.7
    p = p + n * (shape[None, :, 1] * size[:, None] + lift)[..., None]
    g = normals(p)
    flip = np.mean(np.sum(g * n, -1)) < 0
    m.grid(p, mat, flip=bool(flip))


STROKE = np.array([[-1, -0.5], [-0.62, 0.75], [0, 1.0], [0.62, 0.75], [1, -0.5]])
LEAF = np.array([[-1, -0.5], [-0.55, 0.95], [0, 0.45], [0.55, 0.95], [1, -0.5]])


def stroke(m, on, pts, w=0.9, h=1.0, n=14, ends=(0.25, 0.25), closed=False, lift=0.0, mat=0):
    path = spline(pts, n, kind="cubic" if len(pts) > 2 else "linear")
    t = np.linspace(0, 1, n)
    width = w * (1 - (1 - ends[0]) * smooth(0.3, 0, t)) * (1 - (1 - ends[1]) * smooth(0.7, 1, t))
    ribbon(m, on, path, width, STROKE * [1, h], lift, mat)


def leaf(m, on, a, b, w, h=1.4, bend=0.0, n=9, fat=0.42, lift=0.0, shape=LEAF, mat=0):
    a, b = np.asarray(a, float), np.asarray(b, float)
    d = b - a
    mid = (a + b) / 2 + np.array([-d[1], d[0]]) * bend
    path = spline([a, mid, b], n)
    t = np.linspace(0, 1, n)
    g = np.where(t < fat, np.clip(np.sin(t / fat * np.pi / 2), 0, 1) ** 0.8, np.clip(np.cos((t - fat) / (1 - fat) * np.pi / 2), 0, 1) ** 0.85)
    ribbon(m, on, path, w * np.maximum(g, 0.06), shape * [1, h], lift, mat)


def scroll(m, on, at, r, turn, start, w=0.8, h=1.0, hand=1, tail=None, n=22):
    """A spiral that opens out from its eye. It ends r away from `at` in direction start."""
    a = start + hand * np.linspace(turn * TAU, 0, n)
    rad = r * np.linspace(0.12, 1, n) ** 0.85
    p = np.stack([at[0] + rad * np.cos(a), at[1] + rad * np.sin(a)], -1)
    if tail is not None:
        p = np.vstack([p, spline([p[-1], *tail], 8)[1:]])
    t = np.linspace(0, 1, len(p))
    ribbon(m, on, p, w * (0.55 + 0.45 * smooth(0, 0.4, t)) * (1 - 0.7 * smooth(0.75, 1, t)), STROKE * [1, h])
    bead(m, on, at, r * 0.2 + 0.3, h * 1.1, 8, 2)


def bead(m, on, at, r, h, n=12, rings=3, lift=0.0, mat=0, rim=None):
    """A dome. rim adds a ring round its foot."""
    p0, nrm = on.at(np.asarray(at, float)[None])
    p0, nrm = p0[0], nrm[0]
    s = unit(np.cross(nrm, [0.1, 0.2, 1]))
    u = np.cross(nrm, s)
    a = np.linspace(0, TAU, n, endpoint=False)
    prof = []
    if rim:
        prof += [(r + rim, -0.8), (r + rim, h * 0.30), (r + rim * 0.75, h * 0.44), (r + rim * 0.25, h * 0.36), (r, h * 0.12)]
    else:
        prof += [(r, -0.8)]
    prof += [(r * np.cos(k), h * (0.15 * (rim is not None) + (1 - 0.15 * (rim is not None)) * np.sin(k))) for k in np.linspace(0.15, 1.35, rings)]
    g = np.array([p0 + nrm * (z + lift) + q * (np.cos(a)[:, None] * s + np.sin(a)[:, None] * u) for q, z in prof])
    i = m.grid(g, mat, closed=True, flip=True)
    k = len(m.f)
    m.cap(i[-1], mat, dome=h * 0.02)
    # Both parts must look outward.
    pts = m.all()
    f = m.f[k]
    if np.dot(np.cross(pts[f[1]] - pts[f[0]], pts[f[2]] - pts[f[0]]), nrm) < 0:
        for j in range(k, len(m.f)):
            m.f[j], m.uv[j] = m.f[j][::-1], m.uv[j][::-1]


def net(p, out):
    """Draw on a grid of points: x runs along its middle row in pixels, y down from its top."""
    nv, nu, _ = p.shape
    along = np.r_[0, np.cumsum(np.linalg.norm(np.diff(p[nv // 2], axis=0), axis=1))]
    down = np.r_[0, np.cumsum(np.linalg.norm(np.diff(p[:, nu // 2], axis=0), axis=1))]

    def f(x, y):
        u = np.interp(x, along, np.arange(nu))
        v = np.interp(y, down, np.arange(nv))
        i, j = np.clip(v.astype(int), 0, nv - 2), np.clip(u.astype(int), 0, nu - 2)
        a, b = (v - i)[..., None], (u - j)[..., None]
        return (p[i, j] * (1 - a) + p[i + 1, j] * a) * (1 - b) + (p[i, j + 1] * (1 - a) + p[i + 1, j + 1] * a) * b
    o = On(f, out)
    o.width, o.height = along[-1], down[-1]
    return o


def chest():
    """The bow with a drop on the breast, and the marks round it."""
    m = Mesh()
    on = On(lambda x, z: K.on_torso(x, z, 3.0), (0, -1, 0))
    for s in (1, -1):
        leaf(m, on, (0.5 * s, 373.2), (16.5 * s, 378.0), 3.9, 2.4, 0.16 * s, fat=0.68)
        leaf(m, on, (0.5 * s, 372.0), (16.0 * s, 370.0), 3.0, 2.0, -0.12 * s, fat=0.66)
        leaf(m, on, (1.0 * s, 370.5), (9.0 * s, 362.5), 1.5, 1.4, -0.1 * s)
        stroke(m, on, [(2 * s, 375), (7 * s, 380.5), (12.5 * s, 381.5)], 0.7, 1.0, 9)
        leaf(m, on, (12.5 * s, 386.5), (19.5 * s, 381.0), 1.9, 1.2, 0.18 * s, fat=0.5)
        leaf(m, on, (10.5 * s, 357.5), (15.0 * s, 352.0), 2.3, 1.5, 0.0, fat=0.5)
    leaf(m, on, (0, 370.5), (0, 349.0), 5.2, 2.4, 0, n=11, fat=0.52)
    leaf(m, on, (0, 366.0), (0, 353.0), 2.0, 1.2, 0, n=8, fat=0.5, lift=2.0, shape=STROKE)
    bead(m, on, (0, 373), 2.5, 3.4, 12, 3, lift=0.8)
    return m


def buttons():
    """Two buttons that hold the cape, with leaves above them and cords to the robe."""
    m = Mesh()
    on = On(lambda x, z: K.on_torso(x * 0.94, z, 5.6), (0, -1, 0))
    bead(m, on, (38, 377), 3.4, 4.4, 14, 3, rim=1.3)
    # The leaves lie on the cape.
    h = K.mantle_net()
    p = patch(h, 40, 80)
    q = p.reshape(-1, 3)
    from scipy.interpolate import LinearNDInterpolator
    keep = q[:, 1] < 6
    y = LinearNDInterpolator(q[keep][:, [0, 2]], q[keep][:, 1])

    def over(x, z):
        v = y(np.stack([x, z], -1))
        return np.stack([x, np.where(np.isnan(v), -43.5, v) - 4.2, z], -1)
    c = On(over, (0.3, -1, 0.2))
    leaf(m, c, (39.5, 380.5), (48.5, 398.0), 3.1, 2.2, -0.10, fat=0.55)
    leaf(m, c, (41.5, 379.0), (58.0, 385.0), 2.9, 2.2, 0.12, fat=0.55)
    leaf(m, c, (40.5, 380.0), (52.5, 390.5), 1.3, 1.6, 0.0, fat=0.5)
    b = On(lambda x, z: K.on_torso(x, z, 5.0), (0, -1, 0))
    stroke(m, b, [(35, 374), (28, 368.5), (20.5, 363)], 1.0, 1.4, 9, ends=(1, 0.6))
    stroke(m, b, [(34, 372.5), (27, 365.5), (19.8, 360.0)], 0.7, 1.1, 9, ends=(1, 0.6))
    return m.both()


def belt():
    """The frame and the flower in the middle of the sash, and the two studs."""
    m = Mesh()
    on = On(lambda x, z: K.on_torso(x, z, 0.3, TORSO=K.BELT), (0, -1, 0))
    for s in (1, -1):
        for t in (1, -1):
            pts = [(23.5 * s, 312 + 1.0 * t), (17 * s, 312 + 3.6 * t), (12 * s, 312 + 7.6 * t), (6 * s, 312 + 9.8 * t), (0, 312 + 12.2 * t)]
            stroke(m, on, pts, 1.05, 1.5, 16, ends=(0.6, 1))
            stroke(m, on, [(15 * s, 312 + 5 * t), (11.8 * s, 312 + 5.6 * t), (9.4 * s, 312 + 9.2 * t)], 0.7, 1.2, 8)
            leaf(m, on, (17.5 * s, 312 + 3.6 * t), (21.0 * s, 312 + 6.4 * t), 0.9, 1.2, 0.1)
        bead(m, on, (7.5 * s, 312 + 9.0), 1.0, 1.5, 8, 2)
        bead(m, on, (7.5 * s, 312 - 9.0), 1.0, 1.5, 8, 2)
        leaf(m, on, (0.5 * s, 312), (8.0 * s, 312.0), 2.1, 1.9, 0, fat=0.6)
        bead(m, on, (29 * s, 312), 4.1, 4.6, 16, 4, rim=1.9)
    leaf(m, on, (0, 312), (0, 319), 2.0, 1.9, 0, fat=0.6)
    leaf(m, on, (0, 312), (0, 304.5), 2.0, 1.9, 0, fat=0.6)
    for t in (1, -1):
        leaf(m, on, (0, 312 + 9.8 * t), (0, 312 + 15 * t), 1.6, 1.6, 0)
    bead(m, on, (0, 312), 1.6, 2.4, 10, 2, lift=0.6)
    return m


def skirt():
    """The filigree that hangs below the sash and the marks on the gold panels."""
    m = Mesh()
    white, gold = K.skirt_front(grid=True)
    on = net(white, (0, -1, 0))
    c = on.width / 2
    for s in (1, -1):
        scroll(m, on, (c + 6.4 * s, 6.5), 3.4, 1.1, np.pi / 2 if s > 0 else np.pi / 2, 0.8, 1.3, hand=s, tail=[(c + 3.0 * s, 13), (c + 0.8 * s, 18)])
        leaf(m, on, (c + 1.0 * s, 4.5), (c + 13.5 * s, 3.5), 1.9, 1.6, 0.14 * s, fat=0.6)
        leaf(m, on, (c + 4.5 * s, 9.0), (c + 10.5 * s, 14.0), 1.5, 1.5, -0.15 * s)
        leaf(m, on, (c + 1.0 * s, 15), (c + 5.5 * s, 20.0), 1.2, 1.3, -0.15 * s)
    leaf(m, on, (c, 2), (c, 15), 2.3, 2.0, 0, fat=0.5)
    leaf(m, on, (c, 14), (c, 28.5), 2.7, 2.0, 0, fat=0.6)
    bead(m, on, (c, 14.5), 1.5, 2.6, 10, 2)
    one = Mesh()
    g = net(gold, (0, -1, 0))
    w = g.width
    mid = w * 0.5
    for s in (1, -1):
        scroll(one, g, (mid + 3.2 * s, 9), 2.6, 1.0, -np.pi / 2, 0.6, 1.0, hand=s, tail=[(mid + 1.2 * s, 14), (mid + 0.3 * s, 18)])
        stroke(one, g, [(mid, 62), (mid + 2.3 * s, 66), (mid, 70)], 0.42, 0.7, 7, ends=(0.8, 0.8))
        stroke(one, g, [(mid, 74), (mid + 1.5 * s, 77), (mid, 80)], 0.4, 0.7, 7, ends=(0.8, 0.8))
    leaf(one, g, (mid, 6), (mid, 13), 1.2, 1.2, 0)
    stroke(one, g, [(mid, 52), (mid, 61)], 0.4, 0.7, 5)
    stroke(one, g, [(mid, 81), (mid, 90)], 0.4, 0.7, 5)
    out = one if one.all()[:, 0].mean() > 0 else one.mirror()
    return m.add(out.both())


def straps():
    """Small knots on the straps above the sash and on the collar."""
    m = Mesh()
    on = On(lambda x, z: K.on_torso(x, z, 3.6), (0, -1, 0))
    for s in (1, -1):
        scroll(m, on, (24.6 + 1.9 * s, 343), 1.7, 1.0, -np.pi / 2, 0.45, 0.8, hand=s, tail=[(24.6 + 0.8 * s, 338.5), (24.6, 336)])
        stroke(m, on, [(24.6, 351), (24.6 + 2.2 * s, 348.3), (24.6, 346)], 0.42, 0.7, 7, ends=(0.8, 0.8))
    return m.both()


def band():
    """Scrolls and leaves on the gold band over each arm."""
    m = Mesh()
    _, p, n = K.shoulder_band(grid=True)
    on = net(p, (0, 0, 1))
    on.out = n[4].mean(0) * 0 + np.array([0.75, 0.1, 0.55])
    w, h = on.width, on.height
    c = w * 0.60
    y = h * 0.56
    for s in (1, -1):
        scroll(m, on, (c + 9.5 * s, y - 2.5), 6.0, 1.25, np.pi / 2, 1.25, 2.2, hand=s, tail=[(c + 4 * s, y + 6.5), (c + 0.5 * s, y + 3)])
        scroll(m, on, (c + 21.5 * s, y + 0.5), 4.4, 1.1, -np.pi / 2, 1.0, 1.8, hand=-s, tail=[(c + 16 * s, y - 6), (c + 11 * s, y - 9.0)])
        leaf(m, on, (c + 13.5 * s, y + 4), (c + 23.5 * s, y + 9.0), 2.0, 1.9, 0.18 * s)
        leaf(m, on, (c + 24.5 * s, y - 2), (c + 34.0 * s, y + 0.5), 2.0, 1.8, -0.15 * s)
        leaf(m, on, (c + 3.0 * s, y - 6), (c + 10.5 * s, y - 11.0), 1.9, 1.8, -0.2 * s)
        stroke(m, on, [(c + 33 * s, y + 1), (c + 39 * s, y + 3.2), (c + 45 * s, y + 3.0)], 0.7, 1.0, 9)
    leaf(m, on, (c, y + 9.5), (c, y - 10.5), 3.4, 2.8, 0, n=11, fat=0.5)
    bead(m, on, (c, y + 1.0), 2.0, 3.8, 10, 3)
    return m.both()


def plaque():
    """The ornament on the point at the back."""
    m = Mesh()
    p = K.back_plaque(grid=True)
    f = lambda x, z: np.stack([x, 51.5 - 4.6 * (x / 55) ** 2 - 0.5 * (374 - z) / 41 + 0.2, z], -1)
    on = On(f, (0, 1, 0))
    for s in (1, -1):
        stroke(m, on, [(29 * s, 371), (24 * s, 366.0), (13 * s, 354.5), (1.0 * s, 343.0)], 1.0, 1.5, 16, ends=(0.6, 1))
        stroke(m, on, [(23.0 * s, 369.5), (17 * s, 363.5), (8 * s, 354)], 0.55, 0.9, 10)
        scroll(m, on, (10.5 * s, 365.5), 4.6, 1.2, -np.pi / 2, 1.0, 1.7, hand=s, tail=[(5 * s, 358.5), (1.2 * s, 352.5)])
        leaf(m, on, (14.5 * s, 367.5), (21.5 * s, 371.5), 1.7, 1.5, -0.1 * s)
        leaf(m, on, (3.0 * s, 364), (7.0 * s, 372), 1.6, 1.5, 0.15 * s)
        leaf(m, on, (1.5 * s, 355), (7.5 * s, 358.0), 1.2, 1.3, 0.15 * s)
    leaf(m, on, (0, 372), (0, 351), 2.6, 2.3, 0, n=11, fat=0.5)
    leaf(m, on, (0, 351), (0, 343.5), 1.7, 1.6, 0)
    bead(m, on, (0, 361.5), 1.7, 3.4, 10, 2)
    return m


def collar_marks():
    m = Mesh()
    on = On(lambda x, z: np.stack([x, 27.6 - 0.02 * x ** 2 - (z - 428) * 0.22, z], -1), (0, 1, 0))
    for t in (1, -1):
        leaf(m, on, (0, 428.5), (0, 428.5 + 4.2 * t), 1.1, 1.0, 0)
    for s in (1, -1):
        leaf(m, on, (0, 428.5), (3.0 * s, 428.5), 0.8, 0.9, 0)
    return m


def boots():
    """A leaf on each shin and a star on each toe cap."""
    m = Mesh()

    def shin(x, z):
        k = np.array([[34, 13.6, 14.4, 14.6], [44, 13.6, 14.6, 14.2], [54, 13.8, 15.0, 13.4], [66, 14.8, 16.0, 12], [80, 15.8, 17.4, 10], [96, 15.8, 17.6, 8.5]])
        rx, ry, cy = [np.interp(z, k[:, 0], k[:, i]) for i in (1, 2, 3)]
        a = x / 15.0
        return np.stack([53.2 + (rx + 0.3) * np.sin(a), cy - (ry + 0.3) * np.cos(a), z], -1)
    on = On(shin, (0, -1, 0))
    leaf(m, on, (0, 81), (0, 64), 2.1, 1.9, 0, n=10, fat=0.45)
    for s in (1, -1):
        leaf(m, on, (0.3 * s, 77), (7.5 * s, 79.5), 1.8, 1.7, 0.16 * s)
        leaf(m, on, (0.3 * s, 74), (5.5 * s, 68.5), 1.7, 1.6, -0.16 * s)
        stroke(m, on, [(0.8 * s, 66), (3.5 * s, 62), (8.5 * s, 57.5)], 0.6, 1.0, 9)
    stroke(m, on, [(0, 65), (0, 58)], 0.6, 1.0, 5)
    bead(m, on, (0, 75.5), 1.4, 2.6, 8, 2)

    from scipy.interpolate import LinearNDInterpolator
    p = K.shoe_upper()
    y = LinearNDInterpolator(p[1:8].reshape(-1, 3)[:, :2] + 1e-6 * np.random.default_rng(1).random((p[1:8].size // 3, 2)), p[1:8].reshape(-1, 3)[:, 2])

    def top(x, v):
        z = y(np.stack([x, v], -1))
        return K.foot(np.stack([x, v, np.where(np.isnan(z), 15, z)], -1))
    on = On(top, (0, -0.4, 1))
    for a, l in ((90, 11.5), (90 + 72, 7.0), (90 - 72, 7.0), (90 + 144, 6.0), (90 - 144, 6.0)):
        a = np.radians(a)
        leaf(m, on, (0.4 + 0.5 * np.cos(a), 31.5 + 0.5 * np.sin(a)), (0.4 + l * np.cos(a), 31.5 + l * np.sin(a)), 1.4, 1.5, 0, n=7)
    bead(m, on, (0.4, 31.5), 1.4, 2.2, 8, 2)
    return m.both()


def tassels():
    """Cords and tassels that hang from the studs. The one on his right is navy, the other gold."""
    m = Mesh()

    def y(x, z, out):
        a = float(np.ravel(K.over_trousers(x, z, out))[0])
        b = float(np.ravel(K.on_torso(x, max(z, 292.0), 3.0, TORSO=K.BELT)[..., 1])[0])
        return min(a, b) if z < 296 else b

    def hang(x, z0, z1, z2, mat, wide):
        for dx in (-1.3, 1.3):
            zs = np.linspace(z0, z1 + 2, 9)
            path = np.array([[x + dx * np.sin(np.pi * k / 8) * 1.3, y(x, z, 9.0) - 0.8, z] for k, z in enumerate(zs)])
            m.rod(tube(path, 1.0, 6, up=(0, -1, 0)), 1, dome=0.3)
        c = np.array([x, y(x, z1, 9.5) - 1.8])
        c2 = np.array([x * 1.01, y(x, z2, 10.5) - 2.2])
        n = 20
        a = np.linspace(0, TAU, n, endpoint=False)
        rows = []
        for t, r, f in ((-0.12, 1.2, 0), (-0.05, 2.4, 0), (0.03, 2.7, 0), (0.10, 2.0, 0), (0.13, 2.3, 0.1), (0.24, 3.0, 0.5), (0.55, 3.4, 0.9), (0.9, 3.5, 1), (1.0, 3.3, 1), (0.97, 1.5, 0)):
            z = z1 + (z2 - z1) * t
            cc = c + (c2 - c) * max(t, 0)
            rr = r * wide * (1 + 0.16 * f * np.cos(10 * a))
            rows.append(np.stack([cc[0] + rr * np.sin(a), cc[1] - 0.8 * rr * np.cos(a), np.full(n, z) - (0.9 * (np.arange(n) % 4 == 0) if t > 0.85 else 0)], -1))
        i = m.points(np.array(rows)).reshape(len(rows), n)
        from lib import lengths
        uv = lengths(np.array(rows), True)
        m.sheet(i[:4], uv[:4], 0, closed=True, flip=True)
        m.sheet(i[3:], uv[3:], mat, closed=True, flip=True)
    hang(-31.0, 307, 268, 243, 1, 1.25)
    hang(31.0, 307, 277, 250, 0, 1.05)
    return m
