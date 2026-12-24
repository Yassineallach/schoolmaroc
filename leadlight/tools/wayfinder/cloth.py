"""The clothes, each a piece of real cloth with thickness. Slots of the materials are named below."""
import numpy as np
from lib import Mesh, smooth, spline, even, patch, tube, unit, normals, frames, lengths
from body import SHOULDER, ELBOW, WRIST, HAND

TAU = 2 * np.pi


def ring(z, w, yf, yb, n, sq=2.0, a0=0.0):
    """A closed loop round the body, from the front over the character's left side."""
    a = np.linspace(0, TAU, n, endpoint=False) + a0
    s, c = np.sin(a), np.cos(a)
    r = (np.abs(s) ** sq + np.abs(c) ** sq) ** (-1 / sq)
    return np.stack([w * r * s, (yf + yb) / 2 + (yf - yb) / 2 * r * c, np.full(n, float(z))], -1)


# Chest and waist of the tunic: z, half width, front y, back y.
TORSO = np.array([[286, 47, -47, 42], [300, 44.5, -45, 39], [318, 42.5, -43.5, 36], [334, 42.5, -43, 35], [352, 44, -43, 37], [370, 43.5, -41, 38],
                  [386, 38, -35, 34], [398, 28, -28, 27], [408, 20, -22.5, 22], [414, 17.5, -20, 20.5]], float)


BELT = np.array([[290, 49.4, -50.8, 44], [293, 50.0, -51, 44.4], [300, 47.8, -49.4, 41.8], [311, 45.6, -47.6, 39.2], [322, 45.0, -47.0, 38.2], [331, 45.6, -47.6, 38.6]], float)


def on_torso(x, z, out=0.0, back=False, TORSO=TORSO):
    """The point of the tunic at x and z, moved out by a little."""
    x, z = np.broadcast_arrays(np.asarray(x, float), np.asarray(z, float))
    w, yf, yb = [np.interp(z, TORSO[:, 0], TORSO[:, i]) for i in (1, 2, 3)]
    w, yf, yb = w + out, yf - out, yb + out
    sq = 2.3
    q = np.clip(1 - np.abs(x / w) ** sq, 0.0, 1) ** (1 / sq)
    mid, half = (yf + yb) / 2, (yb - yf) / 2
    return np.stack([x, mid + (half if back else -half) * q, z], -1)


def tunic():
    m = Mesh()
    k = spline(TORSO, 15, kind="pchip")
    p = np.array([ring(*r, 40, 2.3) for r in k])[::-1]
    # Its front is open down to the crossing of the lapels.
    a = np.linspace(-np.pi, np.pi, 40, endpoint=False) + np.pi
    a = np.angle(np.exp(1j * a))
    top = 414 - 44 * np.exp(-(a / 0.62) ** 4)
    z = p[..., 2]
    z2 = 286 + (z - 286) * (top - 286)[None] / 128
    for c in range(40):
        p[:, c] = np.stack([np.interp(-z2[:, c], -z[:, c], p[:, c, i]) for i in (0, 1)] + [z2[:, c]], -1)
    m.cloth(p, 1.6, closed=True, flip=True)
    return m


def strip_on(path, widths, across, lift, thick=1.4, prof=None):
    """A band of cloth along a path. across is the way its width runs, lift the bulge of its middle."""
    path = np.asarray(path, float)
    t = unit(np.gradient(path, axis=0))
    s = np.broadcast_to(np.asarray(across, float), path.shape)
    s = unit(s - t * np.sum(s * t, -1, keepdims=True))
    n = np.cross(t, s)
    w = np.broadcast_to(np.asarray(widths, float), len(path))
    u = np.linspace(-1, 1, 5) if prof is None else np.asarray(prof)[:, 0]
    h = (1 - u ** 2) * lift if prof is None else np.asarray(prof)[:, 1] * lift
    return path[:, None] + s[:, None] * (u[None] * w[:, None] / 2)[..., None] + n[:, None] * h[None, :, None]


def inner_collar():
    """The grey undershirt, crossed at the throat, and the dark band inside it."""
    m = Mesh()

    def lapel(s, out, low, high, w0, w1, mat):
        # From the nape round the side of the neck, then down across the middle.
        k = np.array([[0, 17.5, 429], [9 * s, 15, 429], [15 * s, 5, 427], [15.5 * s, -6, 422], [12 * s, -15.5, 412], [5 * s, -21.5, 401], [-5 * s, -28.5, 388], [-12 * s, -32.0, 376], [-15 * s, -31.0, 366]], float)
        k += unit(k * [1, 1, 0]) * out
        k[:, 2] += low
        p = spline(k, 26)
        t = np.linspace(0, 1, 26)
        side = np.stack([0.75 * s * smooth(0.35, 0.7, t), -0.35 * smooth(0.35, 0.7, t), -1 + 0.35 * smooth(0.35, 0.7, t)], -1)
        g = strip_on(p, w0 + (w1 - w0) * smooth(0.2, 0.7, t), side * s, 0.5 * s)
        k = len(m.f)
        m.cloth(g, 1.2, mat, flip=s > 0)
        # The edge at the throat is navy.
        rows, cols = g.shape[0] - 1, g.shape[1] - 1
        top = 0 if g[:, 0, 2].mean() > g[:, -1, 2].mean() else cols - 1
        for f in range(k, k + 2 * rows * cols):
            if (f - k) % cols == top:
                m.m[f] = 1
    lapel(-1, 0.6, 0, 0, 12, 15, 0)
    lapel(1, 3.4, 0, 0, 12, 15, 0)
    return m


def front_panel():
    """The ivory front of the robe, pleated, between the straps."""
    m = Mesh()
    x = np.linspace(0, 1, 15)
    rows = []
    for zz in np.linspace(411, 331, 17):
        w = np.interp(zz, [326, 350, 378, 398, 414], [23, 26, 29.5, 31, 30])
        v = np.interp(zz, [326, 376, 414], [0, 0, 24])  # the opening at the throat
        xs = v + (w - v) * x
        pleat = -0.9 * np.exp(-((xs - 11) / 1.2) ** 2) - 0.8 * np.exp(-(xs / 1.0) ** 2) * (zz < 356) - 0.6 * np.exp(-((xs - 18) / 1.0) ** 2)
        rows.append(on_torso(xs, np.full(15, zz), 2.0 + pleat * smooth(395, 370, zz)))
    m.cloth(np.array(rows), 1.2, flip=True)
    return m.both()


def straps():
    """Gold bands from the collar to the belt, on both sides of the panel."""
    m = Mesh()
    z = np.linspace(415, 331.5, 16)
    x = np.interp(z, [326, 352, 377, 398, 415], [24.0, 27, 30, 30.5, 28])
    w = np.interp(z, [326, 377, 415], [14, 11.5, 8.5])
    u = np.array([-1, -0.8, -0.72, 0, 0.72, 0.8, 1.0])
    h = np.array([0.6, 0.9, 0.0, 0.15, 0.0, 0.9, 0.6])
    p = np.array([on_torso(xx + u * ww / 2, np.full(7, zz), 3.0) for xx, ww, zz in zip(x, w, z)])
    p += normals(p)[..., :] * -1 * h[None, :, None]
    m.cloth(p, 1.4, flip=True)
    return m.both()


def gold_collar():
    """The stand-up collar: a band round the back of the neck that opens into two lapels."""
    m = Mesh()
    # Outer and inner edge from the middle of the back to the point on the chest.
    low = np.array([[0, 28.5, 420], [12, 26, 420], [22.5, 15, 419], [28, 1, 417.5], [33, -15, 414], [27, -27, 402], [15, -37.5, 388], [2.2, -44.2, 375.5]], float)
    top = np.array([[0, 24.5, 437], [10, 22.5, 437], [18.5, 13, 436.5], [21, 0, 434.5], [20, -12.5, 428], [16.5, -22.5, 411], [9, -32.5, 394], [0.4, -42.4, 379.5]], float)
    t = np.linspace(0, 1, 30)
    a, b = spline(low, at=t), spline(top, at=t)
    u = np.array([0, 0.07, 0.13, 0.5, 0.87, 0.93, 1.0])
    h = np.array([0.2, 0.8, 0.0, 0.5, 0.0, 0.8, 0.2])
    p = a[:, None] * (1 - u[None, :, None]) + b[:, None] * u[None, :, None]
    n = normals(p)
    out = np.sign(np.sum(n * (p - [0, 0, 380]), -1, keepdims=True))
    p = p + n * out * h[None, :, None]
    both = np.concatenate([(p * [-1, 1, 1])[::-1], p[1:]])
    m.cloth(both, 1.8, 0, lining=1, flip=False, rim=0)
    return m


def neck_wings():
    """The two stiff ribbons that stand out behind the neck."""
    m = Mesh()
    k = np.array([[17, 23, 427], [25, 29, 433], [36, 37, 437.5], [49, 47, 437], [60, 57, 430], [66, 65, 415]], float)
    p = spline(k, 16)
    t = np.linspace(0, 1, 16)
    w = np.interp(t, [0, 0.25, 0.7, 0.9, 1], [4, 9, 12.5, 9.5, 1.2])
    u = np.array([-1, -0.86, -0.74, 0, 0.74, 0.86, 1])
    prof = np.stack([u, np.array([0.3, 0.6, 0, 0.35, 0, 0.6, 0.3])], -1)
    side = np.stack([0.55 - 0.5 * t, 0 * t - 0.42, 0 * t - 0.85], -1)
    g = strip_on(p, w, side, 0.9, prof=prof)
    m.cloth(g, 1.0, 0, lining=0)
    return m.both()


def belt():
    """The navy sash: a broad band, gold cords along its edges and a gathered wrap across it."""
    m = Mesh()
    prof = [(332, 44.5, -46.5, 37.5), (330, 45.6, -47.6, 38.6), (322, 45.0, -47.0, 38.2), (311, 45.6, -47.6, 39.2), (300, 47.8, -49.4, 41.8), (293, 50.0, -51, 44.4),
            (290.5, 49.4, -50.4, 43.8)]
    p = np.array([ring(*r, 44, 2.3) for r in prof])
    m.cloth(p, 2.5, 0, closed=True, flip=True)
    for z, w, yf, yb, r in ((331.6, 45.6, -47.6, 38.6, 1.75), (291.6, 50.4, -51.4, 44.8, 2.0)):
        c = ring(z, w, yf, yb, 44, 2.3)
        c = np.vstack([c, c[:1]])
        out = unit((c - c[:-1].mean(0)) * [1, 1, 0])
        a = np.linspace(0, TAU, 8, endpoint=False)
        q = c[:-1, None] + r * (np.cos(a)[None, :, None] * out[:-1, None] + np.sin(a)[None, :, None] * np.array([0, 0, 1.25]))
        grid = q.transpose(1, 0, 2)
        i = m.points(grid).reshape(8, 44)
        i = np.vstack([i, i[:1]])
        m.sheet(i, lengths(np.concatenate([grid, grid[:1]]), True), 1, closed=True, flip=False)
    # The wrap runs from each stud round the back, in three soft rolls.
    a = np.linspace(0.62, TAU - 0.62, 40)
    t = np.linspace(0, 1, 40)
    base = np.stack([np.interp(a, np.linspace(0, TAU, 89), np.vstack([ring(311.5, 45.8, -47.8, 39.4, 88, 2.3), ring(311.5, 45.8, -47.8, 39.4, 88, 2.3)[:1]])[:, i]) for i in range(3)], -1)
    out = unit((base - [0, -4, 311.5]) * [1, 1, 0])
    pinch = 0.32 + 0.68 * smooth(0, 0.14, t) * smooth(1, 0.86, t)
    u = np.linspace(-1, 1, 13)
    roll = 1.1 + 1.0 * np.abs(np.cos(u * np.pi * 1.5))
    q = base[:, None] + np.array([0, 0, 1.0]) * (u[None] * 9.5 * pinch[:, None])[..., None] + out[:, None] * (roll[None] * (0.55 + 0.45 * pinch[:, None]) * np.where(np.abs(u) == 1, 0.1, 1))[..., None]
    m.cloth(q, 1.0, 0)
    return m


def panel(x0, x1, z0, z1, y0, y1, pleats, nu=13, nv=12, point=0.0, slant=0.0, bow=1.0, back=False):
    """A hanging panel, given its left and right edges at the top (x0) and bottom (x1)."""
    u, v = np.linspace(0, 1, nu), np.linspace(0, 1, nv)
    p = np.zeros((nv, nu, 3))
    for i, vv in enumerate(v):
        a = x0[0] + (x1[0] - x0[0]) * vv, x0[1] + (x1[1] - x0[1]) * vv
        x = a[0] + (a[1] - a[0]) * u
        z = z0 + (z1 - z0) * vv - point * vv * (1 - np.abs(2 * u - 1)) - slant * vv * (u - 0.5)
        d = 0
        for c, depth, wide in pleats:
            d = d + depth * np.exp(-((u - c) / wide) ** 2) * (0.35 + 0.65 * vv)
        y = y0(x) * (1 - vv) + y1(x) * vv
        y = y - bow * np.sin(vv * np.pi) * (1 if not back else -1) * 2.0 + d * (1 if not back else -1)
        p[i] = np.stack([x, y, z], -1)
    return p


_over = {}


def over_trousers(x, z, out, back=False):
    """Depth of the trousers at x and z with room for a layer over them."""
    if not _over:
        from scipy.interpolate import LinearNDInterpolator
        p = trousers().all()
        for side in (False, True):
            q = p[(p[:, 1] > 4) == side]
            _over[side] = LinearNDInterpolator(q[:, [0, 2]], q[:, 1])
    x, z = np.broadcast_arrays(np.asarray(x, float), np.asarray(z, float))
    y = _over[back](np.stack([np.clip(np.abs(x), 4.5, None), z], -1))
    y = np.where(np.isnan(y), 0.0, y)
    return y + out if back else y - out


def lay(p, out, back=False):
    """Moves a panel off the trousers where it would cut into them, with a soft transition."""
    y = over_trousers(p[..., 0], p[..., 2], out, back)
    d = (y - p[..., 1]) * (1 if back else -1)
    d = np.log1p(np.exp(np.clip(d / 1.5, -30, 30))) * 1.5
    p = p.copy()
    p[..., 1] += d * (1 if back else -1)
    return p


def skirt_front(grid=False):
    """The white middle panel and the two gold ones over it."""
    white, gold = Mesh(), Mesh()
    top = lambda out: (lambda x: on_torso(x, np.full(np.shape(x), 294.0), out + 1.5)[..., 1])
    low = lambda y, c: (lambda x: y + c * (x / 60) ** 2)
    pl = [(0.5, 2.0, 0.026), (0.2, 1.5, 0.024), (0.8, 1.5, 0.024), (0.35, 1.0, 0.022), (0.65, 1.0, 0.022)]
    p = lay(panel((-16, 16), (-29, 29), 293, 102, top(-0.6), low(-72, 10), [], 33, 15, bow=1.2, point=6), 3.0)
    u = np.linspace(0, 1, 33)
    for c, depth, wide in pl:
        p[..., 1] += depth * np.exp(-((u - c) / wide) ** 2)[None] * np.linspace(0.4, 1, 15)[:, None]
    white.cloth(p, 1.4, flip=True)
    for s in (1, -1):
        q = lay(panel((13.5, 38), (18, 51.5), 293, 160, top(0.8), low(-70, 16), [], 25, 12, slant=-9, bow=1.0), 6.4)
        u = np.linspace(0, 1, 25)
        for c, depth, wide in ((0.27, 1.3, 0.035), (0.73, 1.3, 0.035)):
            q[..., 1] += depth * np.exp(-((u - c) / wide) ** 2)[None]
        gold.cloth(q * [s, 1, 1], 1.6, flip=s > 0)
    return (p, q * [-1, 1, 1] * [s, 1, 1]) if grid else (white, gold)


def coat_tail():
    """The back of the robe: two ivory panels, a grey pleat between them and grey sides."""
    m = Mesh()
    top = lambda x: on_torso(np.clip(x, -46, 46), np.full(np.shape(x), 292.0), -0.8, True)[..., 1]
    low = lambda x: 66 - 30 * (np.abs(x) / 82) ** 2.6
    g = panel((-9, 9), (-22, 22), 292, 129, lambda x: top(x) - 2.5, lambda x: low(x) - 7 + 0.18 * np.abs(x), [(0.5, -1.0, 0.05)], 13, 12, back=True)
    g = lay(g, 2.4, True)
    m.cloth(g, 1.2, 1)
    for s in (1, -1):
        q = panel((1.0, 30), (15, 79), 292, 133, top, low, [(0.45, 1.6, 0.16), (0.8, -1.3, 0.10)], 17, 12, slant=0, back=True)
        v = np.linspace(0, 1, 12)[:, None]
        u = np.linspace(0, 1, 17)[None]
        q[..., 2] += 30 * v * u ** 1.6
        q = lay(q, 6.0, True)
        m.cloth(q * [s, 1, 1], 1.5, 0, lining=0, flip=s < 0)
        r = panel((27, 46), (70, 86), 292, 168, lambda x: top(x) - 2, lambda x: 52 - 0.95 * (np.abs(x) - 68), [(0.5, 1.4, 0.2)], 9, 12, back=True)
        r = lay(r, 3.0, True)
        m.cloth(r * [s, 1, 1], 1.2, 1, flip=s < 0)
    return m


def sleeve():
    """A puffed sleeve, gathered at the cuff."""
    m = Mesh()
    axis = spline([SHOULDER + [-9, 0, 3], SHOULDER + [6, 0, -6], (SHOULDER + ELBOW) / 2, ELBOW + [3, 0, -4], WRIST + [-9, 1, 14], WRIST + [-2, 0, 3.5]], 17)
    t = np.linspace(0, 1, 17)
    r = np.interp(t, [0, 0.12, 0.35, 0.55, 0.72, 0.84, 0.93, 1.0], [15, 17, 17.5, 20.5, 24.0, 24.5, 19.0, 11.0])
    r = np.convolve(np.pad(r, 1, mode="edge"), [0.2, 0.6, 0.2], "valid")
    r[-1] = 11.2
    n = 28
    g = tube(axis, r, n, up=(0, -1, 0), flat=0.94)
    a = np.linspace(0, TAU, n, endpoint=False)
    rng = np.random.default_rng(3)
    fold = np.zeros((17, n))
    for k, amp in ((5, 0.5), (9, 0.8), (14, 0.7)):
        fold += amp * np.cos(k * a + rng.random() * TAU)[None] * smooth(0.55, 0.97, t)[:, None]
    # Slack cloth hangs under the arm and creases at the elbow.
    sag = np.clip(-(g - axis[:, None])[..., 2] / r[:, None], 0, 1)
    c = g - axis[:, None]
    ln = np.linalg.norm(c, axis=-1, keepdims=True)
    crease = -1.1 * np.exp(-((t[:, None] - 0.47 - 0.05 * np.sin(a)[None]) / 0.035) ** 2) * (0.4 + 0.6 * np.cos(a - 1.2)[None])
    g = axis[:, None] + c * (1 + (fold + crease) [..., None] / np.maximum(ln, 6)) - np.array([0, 0, 1]) * (sag * 5 * np.sin(np.pi * np.clip((t - 0.35) / 0.6, 0, 1))[:, None])[..., None]
    m.cloth(g, 1.3, closed=True, flip=True)
    return m


def cuff():
    """Bands of the cuff from the sleeve to the hand: gold, navy, white, gold. Slots 0 to 2."""
    m = Mesh()
    d = unit(WRIST - ELBOW) * 0.55 + HAND * 0.45
    d = unit(d)
    o = WRIST + [-4.0, 0.3, 5.5]
    prof = [(0, 11.5, 1), (0.6, 13.0, 1), (2.4, 13.2, 1), (3.0, 12.4, 1), (3.2, 12.6, 2), (7.0, 12.9, 2), (7.2, 12.6, 0), (11.6, 13.2, 0), (11.9, 13.2, 1), (12.4, 14.2, 1), (14.4, 14.3, 1),
            (15.2, 13.4, 1), (14.8, 11.4, 1), (9, 10.6, 0)]
    up = np.array([0, -1.0, 0])
    s = unit(np.cross(d, up))
    u = np.cross(s, d)
    a = np.linspace(0, TAU, 20, endpoint=False)
    p = np.array([o + d * h + r * (np.cos(a)[:, None] * s + 0.94 * np.sin(a)[:, None] * u) for h, r, _ in prof])
    i = m.points(p).reshape(p.shape[:2])
    uv = lengths(p, True)
    for k in range(len(prof) - 1):
        m.sheet(i[k:k + 2], uv[k:k + 2], prof[k + 1][2] if k else 1, closed=True, flip=True)
    return m


def trousers():
    """Wide trousers in one piece: a waist that parts into two legs, gathered above the ankle."""
    m = Mesh()
    n = 34  # round one leg, without the inner seam
    k = 5   # points of the crotch from front to back
    a = np.linspace(0, np.pi, n + 1)  # from the middle of the front round the left side to the back

    def half(z, w, yf, yb, sq=2.2):
        r = (np.abs(np.sin(a)) ** sq + np.abs(np.cos(a)) ** sq) ** (-1 / sq)
        return np.stack([w * r * np.sin(a), (yf + yb) / 2 + (yf - yb) / 2 * r * np.cos(a), np.full(n + 1, float(z))], -1)
    waist = [half(*q) for q in ((297, 43, -42, 38), (285, 48, -44, 42), (268, 57, -46, 47), (248, 67, -48, 51), (226, 77, -49.5, 54), (206, 86, -50.5, 56))]
    crotch = np.stack([np.zeros(k), np.linspace(-44, 50, k + 2)[1:-1], 196 - 9 * np.sin(np.linspace(0, np.pi, k + 2))[1:-1]], -1)
    # Legs: z, inner x, outer x, front y, back y, how strongly the cloth is gathered.
    legs = [(186, 4, 93, -51, 57, 0), (166, 3.5, 100, -51, 58, 0.05), (148, 4, 104.5, -49, 58, 0.2), (134, 7, 103.5, -45, 56, 0.4), (124, 11, 99, -40.5, 52, 0.7), (116, 16.5, 92.5, -34, 46, 0.95), (111, 21, 87, -29, 41, 1.0),
            (105.5, 29, 78, -19, 34, 0.8), (103.5, 33.5, 73, -13, 28, 0)]
    N = n + 1 + k
    rng = np.random.default_rng(8)
    ph = rng.random(4) * TAU
    rows = []
    for z, xi, xo, yf, yb, g in legs:
        cx, cy, rx, ry = (xi + xo) / 2, (yf + yb) / 2, (xo - xi) / 2, (yb - yf) / 2
        # Points in the order front, outside, back, then along the inner side to the front.
        b = np.r_[np.linspace(0, np.pi, n + 1) * 1.08 - 0.13, np.linspace(np.pi * 1.08 - 0.13, TAU - 0.13, k + 2)[1:-1]]
        sq = 2.25
        r = (np.abs(np.sin(b)) ** sq + np.abs(np.cos(b)) ** sq) ** (-1 / sq)
        f = 1 + g * (0.075 * np.cos(9 * b + ph[0]) + 0.04 * np.cos(13 * b + ph[1]) + 0.055 * np.cos(5 * b + ph[2]))
        rows.append(np.stack([cx + rx * r * f * np.sin(b), cy - ry * r * f * np.cos(b), np.full(N, float(z))], -1))
    rows = np.array(rows)
    w = np.array(waist)
    fold = np.linspace(0, 1, 6)[:, None] * (0.9 * np.cos(7 * a + 1.0) + 0.7 * np.cos(11 * a))[None]
    w[1:, 1:-1] += (normals(w) * fold[..., None])[1:, 1:-1] * 0.8
    for side in (1, -1):
        s = np.array([side, 1, 1.0])
        if side == 1:
            wi = m.points(w * s).reshape(6, n + 1)
            ci = m.points(crotch)
        else:
            inner = m.points((w * s)[:, 1:-1]).reshape(6, n - 1)
            wi = np.concatenate([left[:, :1], inner, left[:, -1:]], 1)
        left = wi if side == 1 else left
        uv = lengths(w)
        m.sheet(wi, uv, flip=side > 0)
        li = m.points(rows * s).reshape(len(rows), N)
        first = np.r_[wi[-1], ci[::-1]]
        full = np.vstack([first[None], li])
        pts = np.concatenate([np.concatenate([w[-1], crotch[::-1]])[None], rows])
        uvl = lengths(pts, True)
        uvl[..., 1] += uv[-1, 0, 1]
        uvl[..., 0] += uv[-1, :, 0].mean() - uvl[0, :n + 1, 0].mean()
        m.sheet(full, uvl, closed=True, flip=side > 0)
    return m


def leg_cuff():
    """The ribbed band under the trousers."""
    m = Mesh()
    n = 64
    a = np.linspace(0, TAU, n, endpoint=False)
    rows = []
    for z, r, g in ((108, 21.5, 0.3), (106, 23.4, 1), (100, 24.0, 1), (90, 24.2, 1), (84.5, 24.0, 1), (82.5, 23.0, 0.6), (83, 19.5, 0), (92, 18.5, 0)):
        rr = r + g * 0.85 * np.cos(16 * a)
        x = 53 + (107 - z) * 0.02
        rows.append(np.stack([x + rr * np.sin(a), 8.5 - rr * 1.06 * np.cos(a), np.full(n, float(z))], -1))
    m.grid(np.array(rows), closed=True, flip=True)
    return m


# ---- cape ----

def mantle_net(sink=0.0, drop=0.0):
    """Half of the shoulder cape as a net: rows from the neck to the hem, columns front to back."""
    return np.array([
        [[31, -19, 415], [31.5, -9, 419.5], [28, 3, 423], [22, 15, 425], [12, 23.5, 425], [0, 26.5, 425]],
        [[34, -30, 402], [43, -20, 409], [47, 4, 411.5], [38, 24, 410], [20, 34, 408], [0, 37, 407]],
        [[36, -38, 388], [57, -30, 393], [68, 4, 395], [58, 37, 392], [31, 45, 389], [0, 47, 388]],
        [[36.5, -43.5, 378], [68, -35, 374], [87, 3, 371], [76, 43, 374], [40, 52, 374], [0, 54, 369]]], float)


def mantle():
    """The upper cape: it lies on the shoulders and gathers at the two buttons."""
    m = Mesh()
    half = patch(mantle_net(), 25, 31)
    p = np.concatenate([half, (half * [-1, 1, 1])[:, :-1][:, ::-1]], 1)
    u = np.linspace(-1, 1, 61)  # -1 and 1 at the buttons, 0 in the middle of the back
    v = np.linspace(0, 1, 25)[:, None]
    n = normals(p)
    n *= np.sign(np.sum(n * (p - [0, 0, 370]), -1, keepdims=True))
    e = 1 - np.abs(u)[None]  # distance from the button
    fan = np.cos((e ** 0.62) * 34 - v * 2.0) * np.exp(-((e - 0.16) / 0.17) ** 2) * smooth(0.25, 0.9, v) * 2.3
    # Soft rolls hang from button to button round the back, deepest behind the neck.
    k = 1 - np.abs(u)[None]
    cowl = 0
    for at, sag, tall, wide in ((0.20, 0.10, 2.6, 0.060), (0.38, 0.17, 3.4, 0.070), (0.58, 0.20, 3.0, 0.075), (0.80, 0.12, 2.0, 0.060)):
        d = (v - at - sag * (k ** 1.4 - 0.5)) / wide
        cowl = cowl + tall * (np.exp(-d ** 2) - 0.55 * np.exp(-((d - 1.5) / 0.8) ** 2)) * smooth(0.02, 0.35, k)
    hem = 0.9 * smooth(0.93, 1.0, v) + 0.7 * np.cos(u * 21)[None] * smooth(0.5, 1, v) * smooth(0.02, 0.3, e)
    p = p + n * (fan + cowl + hem + 1.2)[..., None]
    m.cloth(p, 1.8, 0, lining=1, flip=True)
    return m


def band_net():
    return np.array([
        [[36, -42, 379], [58, -37, 380], [79, -20, 379], [86, 3, 377], [80, 28, 379], [66, 44, 380], [50, 49, 380]],
        [[37, -43, 377], [63, -40, 369], [87, -23, 361], [97.5, 3, 355], [91, 33, 360], [74, 47, 368], [54, 51.5, 373]],
        [[37.5, -43.5, 375], [67, -42, 358], [93, -25, 344], [106, 3, 336], [99.5, 37, 343], [80, 50, 357], [57, 53, 367]]], float)


def shoulder_band(grid=False):
    """The gold band that shows under the upper cape on each arm."""
    m = Mesh()
    p = patch(band_net(), 9, 26, kv="cubic")
    n = normals(p)
    n *= np.sign(np.sum(n * (p - [30, 3, 350]), -1, keepdims=True))
    h = np.array([-3.5, -3.0, -2.0, -0.8, 0, 0, 0.0, 1.3, 1.0])
    p = p + n * h[:, None, None]
    m.cloth(p, 1.6, 0, flip=True)
    return (m, p, n) if grid else m.both()


def back_plaque(grid=False):
    """The gold point in the middle of the back."""
    m = Mesh()
    u = np.linspace(-1, 1, 25)
    rows = []
    for v, inset in ((0, 0), (0.3, 0), (0.62, 0), (0.86, 0), (0.9, 0), (0.97, 0), (1.0, 0)):
        low = 333 + 41 * np.abs(u) ** 0.93
        top = 374 + 1.0 * np.abs(u)
        z = top + (low - top) * v
        x = u * 55
        y = 51.5 - 4.6 * u ** 2 - 0.5 * v
        rows.append(np.stack([x, y + (0.2 if v < 0.88 or v == 1 else 1.4), z], -1))
    p = np.array(rows)
    m.cloth(p, 1.6, 0, flip=False)
    return p if grid else m


def cape_net():
    """One side of the long cape: rows from the shoulder to the hem, columns from the front edge
    round the outside to the edge at the back."""
    return np.array([
        [[36.5, -41, 379], [58, -32, 382], [74, 3, 381], [64, 34, 380], [48, 43, 378], [38, 47, 377]],
        [[45, -39, 357], [73, -31, 356], [94, 0, 350], [87, 39, 352], [63, 51, 355], [40, 51, 352]],
        [[74, -28, 332], [98, -20, 328], [111, 8, 320], [106, 50, 318], [76, 64, 320], [43, 56, 318]],
        [[112, 4, 296], [122, 18, 288], [122, 40, 280], [112, 66, 272], [82, 76, 270], [50, 62, 272]],
        [[128, 30, 232], [134, 48, 224], [131, 70, 216], [118, 88, 210], [90, 90, 206], [63, 68, 208]],
        [[140, 50, 170], [146, 68, 160], [142, 90, 150], [126, 106, 143], [100, 99, 136], [77, 71, 134]],
        [[147, 62, 118], [153, 82, 101], [149, 103, 88], [132, 116, 75], [109, 103, 61], [92, 72, 50]]], float)


def cape(settle=None):
    """The long cape. It hangs from the shoulder over the upper arm and falls behind it.
    settle: a last change to its grid, see drape.py."""
    m = Mesh()
    p = patch(cape_net(), 30, 37)
    u, v = np.linspace(0, 1, 37)[None], np.linspace(0, 1, 30)[:, None]
    n = normals(p)
    n *= np.sign(np.sum(n * (p - [40, 10, 240]), -1, keepdims=True))
    grow = smooth(0.12, 0.9, v)
    a = u * TAU * 2.2 + 0.4 + 0.8 * np.sin(u * 5 + 1) + v * 0.5
    ridge = np.cos(a)
    fold = 8.5 * (np.sign(ridge) * np.abs(ridge) ** 0.8) * grow ** 1.2 + 1.8 * np.cos(u * TAU * 4.3 + 2 - v) * grow
    fold *= 0.35 + 0.65 * smooth(0, 0.12, u) * smooth(1, 0.9, u)
    fan = 1.3 * np.cos((u ** 0.6) * 26) * np.exp(-((v - 0.16) / 0.12) ** 2) * smooth(0.55, 0.1, u) * smooth(0, 0.08, v)
    p = p + n * (fold + fan)[..., None]
    p = settle(p) if settle else p
    _, inside = m.cloth(p, 2.6, 0, lining=1, rim=0, flip=True)
    # A raised arm creases the shoulder and lets the lining through, so it is ivory up there.
    top = set(inside[:7].ravel().tolist())
    m.m = [0 if top.issuperset(f) else k for f, k in zip(m.f, m.m)]
    return m


# ---- shoes ----

def sole_line(n, grow=0.0):
    """Outline of the left sole on its own axes: x to the outside, y to the toe."""
    k = np.array([[0, 58], [10.5, 53.5], [17.3, 41], [18.5, 25], [15.8, 6], [14.2, -10], [14.0, -22], [9.5, -31.5], [0, -34.5], [-9.5, -31.5], [-13.6, -22], [-13.0, -10],
                  [-13.6, 6], [-16.4, 25], [-14.6, 41], [-8.4, 53.5]], float)
    p = spline(k, 240, closed=True)
    p = even(p, n + 1)[:-1]
    d = unit(np.roll(p, -1, 0) - np.roll(p, 1, 0))
    return p + np.stack([-d[:, 1], d[:, 0]], -1) * grow * (1 if True else -1)


TURN = np.radians(17)


def foot(p):
    """From the shoe's axes to the body's: the toes point a little outward."""
    x, y, z = np.moveaxis(np.asarray(p, float), -1, 0)
    c, s = np.cos(TURN), np.sin(TURN)
    return np.stack([53.5 + x * c + y * s, 3.5 + x * s - y * c, z], -1)


def shoe_upper(n=44):
    """Rows of the leather from the sole to the opening, on the shoe's own axes."""
    base = sole_line(n)
    ang = np.arctan2(base[:, 0], base[:, 1] + 12)
    # The opening round the ankle rises to a point in front and dips at the sides.
    fr = smooth(1.05, 0.0, np.abs(ang))
    bk = smooth(2.2, 3.0, np.abs(ang))
    top = np.stack([15.8 * np.sin(ang), -13.0 + 17.0 * np.cos(ang), 40 + 17 * fr ** 1.3 + 5 * bk], -1)
    w = smooth(1.15, 0.2, np.abs(ang))[:, None]
    rows = []
    for sf, zf, sb, zb in ((0, 9, 0, 9), (-0.012, 13, -0.05, 14), (0.03, 17, -0.045, 20), (0.17, 20.0, 0.03, 26), (0.38, 22.0, 0.17, 31), (0.60, 25.5, 0.40, 35), (0.80, 30.5, 0.66, 37.0),
                          (0.93, 40.5, 0.88, 39), (1.0, 1, 1.0, 1)):
        k = sf * w + sb * (1 - w)
        z = zf * w[:, 0] + zb * (1 - w[:, 0]) if zf != 1 else top[:, 2]
        xy = base * (1 - k) + top[:, :2] * k
        rows.append(np.concatenate([xy, np.broadcast_to(z, n)[:, None]], -1))
    p = np.array(rows)
    p[-2, :, 2] = np.minimum(p[-2, :, 2], top[:, 2] - 3)
    return p


def shoe():
    """White upper, gold strap, sole with a heel. Slots: 0 white, 1 gold, 2 sole, 3 tread."""
    m = Mesh()
    n = 44
    base = sole_line(n)
    p = shoe_upper(n)
    q = p[-1] * [0.86, 0.86, 1] + [0, -1.3, -1.0]
    full = np.concatenate([p, q[None], (q - [0, 0, 9])[None]])
    m.grid(foot(full), 0, closed=True, flip=False)
    # Strap over the instep, a little above the leather.
    st = m_strap(p)
    m.cloth(foot(st), 1.3, 1, flip=False)
    # Sole: a welt, a heel set off by the arch, and a tread that stands on the ground.
    line = lambda g, z: np.concatenate([sole_line(n, g), np.broadcast_to(np.asarray(z, float), n)[:, None]], -1)
    arch = 3.4 * smooth(-13.5, -9.5, base[:, 1]) * smooth(3, -3, base[:, 1])
    rows = [line(0.2, 10.4), line(2.0, 10.2), line(2.4, 8.6), line(1.5, 7.9), line(2.0, 7.2), line(1.8, 2.8 + arch), line(0.6, 1.6 + arch)]
    for k in (0.8, 0.4, 0.0):
        q = line(0, 1.4 + arch)
        q[:, 0] *= k
        q[:, 1] *= 0.82 + 0.18 * k
        rows.append(q)
    m.grid(foot(np.array(rows)), 2, closed=True, flip=True)

    def bar(c, wide):
        c = np.asarray(c, float)
        g = np.stack([c + [0, wide, 2.0], c + [0, wide * 0.8, 0.1], c + [0, -wide * 0.8, 0.1], c + [0, -wide, 2.0]])
        g[1:3, 0, 0] += 0.5
        g[1:3, -1, 0] -= 0.5
        g = np.concatenate([g[:, :1] * [1, 1, 0] + [0, 0, 2.2], g, g[:, -1:] * [1, 1, 0] + [0, 0, 2.2]], 1)
        m.grid(foot(g), 3, flip=True)
    x = np.linspace(-1, 1, 9)
    for y in (46, 39.5, 33, 26.5, 20, 13.5, 7):
        w = np.interp(y, [7, 20, 33, 46], [12.0, 14.0, 13.6, 9.5])
        bar(np.stack([x * w + 0.4, y + 2.4 * np.abs(np.sin(x * np.pi)) - 1.2, 0 * x], -1), 1.9)
    for y in (-17, -22.5, -28):
        w = 10.5 if y > -25 else 7.8
        bar(np.stack([x * w, y + 1.4 * np.cos(x * np.pi), 0 * x], -1), 1.7)
    return m


def m_strap(p):
    """Cuts a band out of the upper between two lines across the foot."""
    n = p.shape[1]
    rows = []
    for y in (25.5, 24.0, 19.0, 14.0, 12.5):
        # Intersect with the plane at y: walk the rows on both sides.
        pts = []
        for r in p[1:8]:
            for k in range(n):
                a, b = r[k], r[(k + 1) % n]
                if (a[1] - y) * (b[1] - y) < 0:
                    t = (y - a[1]) / (b[1] - a[1])
                    pts.append(a + (b - a) * t)
        for k in range(n):
            for r in range(1, 7):
                a, b = p[r, k], p[r + 1, k]
                if (a[1] - y) * (b[1] - y) < 0:
                    t = (y - a[1]) / (b[1] - a[1])
                    pts.append(a + (b - a) * t)
        pts = np.array(pts)
        pts = np.vstack([[[-pts[:, 0].max() * 1.0, y, 9.5]], pts, [[pts[:, 0].max(), y, 9.5]]])
        c = np.array([0, y, 9.0])
        an = np.arctan2(pts[:, 2] - 9.0, pts[:, 0])
        o = np.argsort(-an)
        pts, an = pts[o], an[o]
        rad = np.linalg.norm(pts - c, axis=1)
        w = np.linspace(np.pi * 0.985, np.pi * 0.015, 17)
        rr = np.interp(-w, -an, rad)
        rr = np.convolve(np.pad(rr, 1, mode="edge"), [0.25, 0.5, 0.25], "valid") + 1.5
        rows.append(np.stack([rr * np.cos(w), np.full(17, y) + 3.0 * np.sin(w), 9.0 + rr * np.sin(w)], -1))
    rows = np.array(rows)
    rows[1:-1, :, 2] += 0.35
    return rows


def shaft():
    """The gold covering of the ankle."""
    m = Mesh()
    a = np.linspace(0, TAU, 24, endpoint=False)
    rows = []
    for z, rx, ry, cy in ((96, 15.8, 17.6, 8.5), (80, 15.8, 17.4, 10), (66, 14.8, 16.0, 12), (54, 13.8, 15.0, 13.4), (44, 13.6, 14.6, 14.2), (34, 13.6, 14.4, 14.6)):
        seam = 1 + 0.03 * np.exp(-(np.angle(np.exp(1j * a)) / 0.12) ** 2)
        rows.append(np.stack([53.2 + rx * np.sin(a) * seam, cy - ry * np.cos(a) * seam, np.full(24, float(z))], -1))
    m.grid(np.array(rows), closed=True, flip=True)
    return m
