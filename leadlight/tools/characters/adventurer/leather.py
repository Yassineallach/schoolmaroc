"""Belts, strap, pouch, gloves and boots, with their buckles and stitching."""
import numpy as np
from lib import Mesh, smooth, spline, even, unit, normals, tube
from sew import cast, triangles, around
from body import WRIST, ELBOW, HAND, ANKLE
import body as B
import cloth as K
from cloth import on, rounded, TAU

_tri = {}


def under(name):
    """Triangles of what a piece of leather lies on."""
    if name not in _tri:
        f, b = K.coat() if name == "hips" else (None, None)
        _tri[name] = triangles(*{"hips": lambda: (f, b, K.shirt()), "torso": lambda: (K.shirt(), K.vest()), "boot": lambda: (boot_upper(),), "arm": lambda: (glove_skin(),)}[name]())
    return _tri[name]


def loop(m, at, axis, front, name, half, thick, mat=0, n=48, out=0.6, tight=False):
    """A belt all the way round, with a rounded edge. A tight one follows what it lies on."""
    a = np.linspace(0, TAU, n, endpoint=False)
    w = np.array([-1, -0.82, 0, 0.82, 1]) * half
    p, d = around(under(name), at, axis, front, a, w, 0 if tight else 2)
    c = np.asarray(at) + unit(np.asarray(axis, float)) * w[:, None]
    r = np.linalg.norm(p - c[:, None], axis=-1)
    if not tight:
        r = np.broadcast_to(r.max(0), r.shape)
    for _ in range(3):
        r = r * 0.5 + 0.25 * (np.roll(r, 1, 1) + np.roll(r, -1, 1))
    h = np.array([thick * 0.55, thick, thick * 1.05, thick, thick * 0.55])
    outer = c[:, None] + d[None] * (r + out + h[:, None])[..., None]
    inner = c[[4, 0]][:, None] + d[None] * (r[[4, 0]] - 1.0)[..., None]
    g = np.concatenate([outer, inner, outer[:1]])
    m.grid(g[:-1], mat, closed=True, flip=np.dot(np.cross(d[0], d[1]), unit(np.asarray(axis, float))) > 0)
    mid = np.vstack([outer[2], outer[2][:1]])
    return lambda ang: np.stack([np.interp(np.mod(ang, TAU), np.r_[a, TAU], q) for q in mid.T], -1)


def stitches(m, path, out, mat, every=3.2, long=1.9, w=0.32):
    """A row of short threads along a path."""
    L = np.linalg.norm(np.diff(path, axis=0), axis=1).sum()
    n = max(int(L / every), 2)
    q = even(np.asarray(path, float), n * 8 + 1)
    out = np.broadcast_to(np.asarray(out, float), np.shape(path))
    way = np.linspace(0, len(out) - 1, n)
    out = np.stack([np.interp(way, np.arange(len(out)), c) for c in out.T], -1)
    for k in range(n):
        s = q[k * 8:k * 8 + int(8 * long / every) + 1]
        if len(s) > 1:
            rounded(m, s[[0, len(s) // 2, -1]] if len(s) > 2 else s, w, w, out[k], mat, flat=1.0, n=5)


def frame(m, at, x, y, a, b, w, h, mat, sq=5.0, n=28):
    """A buckle: a closed ring with half sizes a and b in the plane of x and y."""
    x, y = unit(np.asarray(x, float)), unit(np.asarray(y, float))
    y = unit(y - x * np.dot(x, y))
    z = np.cross(x, y)
    t = np.linspace(0, TAU, n, endpoint=False)
    c, s = np.cos(t), np.sin(t)
    r = (np.abs(c) ** sq + np.abs(s) ** sq) ** (-1 / sq)
    e = np.stack([r * c, r * s], -1)
    rows = []
    for i in np.linspace(0, TAU, 9)[:-1]:
        k = w * np.cos(i)
        q = e * [a + k, b + k]
        rows.append(np.asarray(at) + q[:, :1] * x + q[:, 1:] * y + z * (h * np.sin(i)))
    rows = np.array(rows)
    i = m.points(rows).reshape(8, n)
    from lib import lengths
    m.sheet(np.vstack([i, i[:1]]), lengths(np.concatenate([rows, rows[:1]]), True), mat, closed=True, flip=True)


def stud(m, at, way, r, h, mat, n=10):
    way = unit(np.asarray(way, float))
    s = unit(np.cross(way, [0.1, 0.3, 1]))
    u = np.cross(way, s)
    t = np.linspace(0, TAU, n, endpoint=False)
    ring = np.cos(t)[:, None] * s + np.sin(t)[:, None] * u
    i = m.grid(np.array([np.asarray(at) + way * k + ring * q for q, k in ((r, -0.8), (r, h * .4), (r * .7, h * .85), (r * .3, h))]), mat, closed=True, flip=False)
    m.cap(i[-1], mat, dome=0.02)


def belts():
    """The broad belt with the ring buckle, the narrow one that carries the pouch, and the torn cloth in it.
    Slots: belt, edge, bronze, tan."""
    m = Mesh()
    at = loop(m, (0, -5, 295.5), (0, -0.03, 1), (0, -1, 0), "hips", 11.0, 2.4, 0)
    for dz in (-8.8, 8.8):
        a = np.linspace(0.42, TAU - 0.42, 90)
        p = at(a) + [0, 0, dz]
        stitches(m, p + unit((p - [0, -5, 0]) * [1, 1, 0]) * 0.1, unit((p - [0, -5, 0]) * [1, 1, 0]), 3, 5.0, 3.0)
    lo = loop(m, (0, -6, 277.5), (0.13, 0.02, 1), (0, -1, 0), "hips", 6.6, 2.0, 0, tight=True)
    # Ring buckle with a domed middle and a pin.
    c = np.array([0.5, -59.5, 294.5])
    front = np.array([0, -1, 0.02])
    n = 40
    t = np.linspace(0, TAU, n, endpoint=False)
    ring = np.stack([np.cos(t), 0 * t, np.sin(t)], -1)
    rows = [c + front * h + ring * r for r, h in ((18.6, -3.2), (19.0, 0.2), (18.2, 2.2), (16.6, 2.9), (15.0, 2.2), (14.2, 0.8), (13.4, 0.6), (12.9, -0.4), (12.9, -3.2))]
    m.grid(np.array(rows), 2, closed=True, flip=True)
    i = m.grid(np.array([c + front * h + ring * r for r, h in ((13.4, -2.6), (10.5, -1.8), (7.6, -1.2), (7.0, 0.6), (4.5, 1.6), (2.0, 2.0))]), 0, closed=True, flip=True)
    m.cap(i[-1], 0, flip=True, dome=0.1)
    for s in (1, -1):
        rounded(m, c + np.array([[21.5 * s, 1.5, 0], [17 * s, -2.6, 0], [12 * s, -2.8, 0], [7.5 * s, -1.0, 0]]), [1.0, 1.6, 1.4, 1.0], 1.2, front, 2, n=8)
        stud(m, c + [23.0 * s, 2.0, 0], front, 2.2, 1.6, 2)
    # Keeper loops and studs on the belt.
    for ang in (0.62, -0.60, 1.25, -1.9, 2.5):
        p = at(np.array([ang]))[0]
        o = unit((p - [0, -5, p[2]]) * [1, 1, 0])
        z = np.linspace(-11.8, 11.8, 9)
        rounded(m, p + o * 0.5 + np.stack([0 * z, 0 * z, z], -1), 2.3, 1.1, o, 1)
    for ang in (0.85, 1.0, -0.85, 2.9, -2.6):
        p = at(np.array([ang]))[0]
        stud(m, p, unit((p - [0, -5, p[2]]) * [1, 1, 0]), 1.6, 1.0, 2)
    # The small buckle of the narrow belt, before the pouch.
    p = lo(np.array([-0.72]))[0]
    o = unit((p - [0, -6, p[2]]) * [1, 1, 0])
    x = unit(np.cross([0.13, 0, 1], o))
    frame(m, p + o * 0.9, x, np.cross(o, x), 4.6, 7.6, 1.1, 1.1, 2)
    # A strip of cloth is wound round the belts on his left. Its pleats run along it and its ends hang torn.
    u, v = np.meshgrid(np.linspace(0, 1, 45), np.linspace(0, 1, 15))
    a = 0.46 + 1.0 * u
    end = 5 + 14 * smooth(0.0, 0.55, u[0]) - 5 * smooth(0.6, 1.0, u[0]) + 5 * K.tooth(u[0] * 1.3 + .2) * smooth(0.2, 0.5, u[0]) + 13 * np.exp(-((u[0] - .52) / .07) ** 2) + 9 * np.exp(-((u[0] - .74) / .06) ** 2)
    pleat = 1 - np.abs(np.sin(7.5 * v * (0.5 + 0.7 * u) - 4.2 * u + 0.5))
    g = on(a, 287 - 3 * u - v * (end + 7), 10.4 + 1.6 * np.sin(np.pi * u) - 2.0 * pleat ** 2 - 2.2 * smooth(0.5, 1.0, v), K.HIPS)
    m.cloth(g, 1.3, 3, flip=True)
    return m


def strap():
    """From the brooch across the chest to the belt. Slots: belt, edge, bronze, tan."""
    m = Mesh()
    k = np.array([[43, 398], [36, 384], [25, 363], [12, 338], [0, 316], [-9, 299]], float)
    path = spline(k, 26)
    d = unit(np.gradient(path, axis=0))
    side = np.stack([d[:, 1], -d[:, 0]], -1)
    u = np.array([-1, -0.84, 0, 0.84, 1])
    q = path[:, None] + side[:, None] * u[None, :, None] * 5.8
    o = np.stack([q[..., 0], np.full(q.shape[:2], -5.0), q[..., 1]], -1)
    p = cast(under("torso"), o, np.array([0, -1.0, 0]))
    y = np.minimum.reduce([p[:, i, 1] for i in range(5)])
    for _ in range(4):
        y = np.minimum(y, np.convolve(np.pad(y, 1, mode="edge"), [.5, 0, .5], "valid"))
    y = np.convolve(np.pad(y, 2, mode="edge"), [.1, .2, .4, .2, .1], "valid")
    tilt = np.convolve(np.pad(p[:, 4, 1] - p[:, 0, 1], 4, mode="edge"), np.ones(9) / 9, "valid")[:, None] * u[None] * 0.35
    p[..., 1] = y[:, None] + tilt - 1.3 - np.array([-0.5, 0.8, 1.0, 0.8, -0.5])
    n = normals(p)
    m.cloth(p, 2.0, 0, flip=bool(n[..., 1].mean() > 0))
    for i in (1, 3):
        e = p[:, i] + [0, -0.25, 0]
        stitches(m, e, [0, -1, 0], 3, 3.6, 2.2)
    # A slide with its buckle, and a worked patch further down.
    for i, wide in ((7, 7.4), (9, 7.4)):
        e = p[i]
        rounded(m, np.array([e[0] - [0, -1.5, 0], e[1] - [0, 0.6, 0], e[2] - [0, 0.8, 0], e[3] - [0, 0.6, 0], e[4] - [0, -1.5, 0]]), 1.4, 1.0, [0, -1, 0], 1)
    c = p[8, 2] + [0, -1.4, 0]
    dx, dz = d[8], side[8]
    frame(m, c, [dx[0], 0, dx[1]], [dz[0], 0, dz[1]], 5.2, 7.2, 0.9, 0.9, 2)
    for i in (13, 14, 15, 16):
        e = p[i]
        rounded(m, np.array([e[1], e[2], e[3]]) + [0, -0.5, 0], 0.7, 0.7, [0, -1, 0], 1, n=6)
    return m


def box(m, f, nu, nv, mat, flip=False):
    """A soft closed box from a function of the angle and the way through it."""
    rows = np.array([f(t) for t in nv])
    i = m.grid(rows, mat, closed=True, flip=flip)
    m.cap(i[0], mat, flip=not flip, dome=0)
    m.cap(i[-1], mat, flip=flip, dome=0)


def pouch():
    """The bag on his right hip: a body, a flap that comes down over it, piping and a clasp.
    Slots: belt, edge, bronze, tan."""
    m = Mesh()
    at = np.array([-73.0, -23.0, 258.0])
    out = unit(np.array([-0.80, -0.58, 0.12]))  # the way its front looks
    x = unit(np.cross([0, 0, 1], out))
    up = unit(np.array([0.20, 0.10, 1.0]))
    up = unit(up - out * np.dot(up, out))
    x = np.cross(up, out)
    P = lambda a, b, c: at + np.asarray(a)[..., None] * x + np.asarray(b)[..., None] * up + np.asarray(c)[..., None] * out
    n = 36
    t = np.linspace(0, TAU, n, endpoint=False)
    c, s = np.cos(t), np.sin(t)
    r = (np.abs(c) ** 4 + np.abs(s) ** 4) ** (-1 / 4)

    def shape(k):
        """Outline of the bag: broader below, k shrinks it."""
        b = 30 * r * s * k - 1
        a = (20.5 - 0.075 * b) * r * c * k
        return a, b
    rows = []
    for k, d in ((0.0, -13), (0.6, -13), (0.93, -12.6), (1.0, -10), (1.02, -2), (1.02, 5), (0.99, 9), (0.92, 11.6), (0.6, 12.6), (0.0, 12.8)):
        if k:
            a, b = shape(k)
            rows.append(P(a, b, d + 1.5 * (0.5 - b / 60) * (d > 0)))
    i = m.grid(np.array(rows), 0, closed=True, flip=True)
    m.cap(i[0], 0, flip=True, dome=0)
    m.cap(i[-1], 0, flip=False, dome=0.4)
    k = [q for q in m.f]
    # Piping along the front and the back edge.
    for d in (9.4, -10.4):
        a, b = shape(1.015)
        p = P(a, b, np.full(n, d) + 1.5 * (0.5 - b / 60) * (d > 0))
        p = np.vstack([p, p[:1]])
        tb = tube(p, 1.15, 7, up=out)
        m.grid(tb[:-1].transpose(1, 0, 2), 1, closed=True, flip=False) if False else m.rod(tb[:, ::-1], 1, dome=0.0)
    # The flap: over the top and halfway down the front.
    w = np.linspace(-1, 1, 21)
    prof = np.array([[22, -14.6], [29, -13.6], [31.6, -8], [32.2, 0], [31.4, 8], [28, 13.4], [20, 15.4], [10, 16.0], [2, 16.2], [-4, 15.8]], float)
    pr = spline(prof, 20)
    g = []
    for q, (b, d) in enumerate(pr):
        v = q / 19
        half = 21.0 + 0.5 * smooth(0.4, 0.8, v)
        drop = 5.5 * (1 - np.abs(w) ** 2.4) * smooth(0.62, 1, v)
        sag = -0.9 * np.abs(w) ** 6 * (d > 0)
        g.append(P(half * w, b - drop, d + sag - 1.3 * np.abs(w) ** 10))
    g = np.array(g)
    nn = normals(g)
    m.cloth(g, 1.9, 0, flip=bool(np.sum(nn[-3] * out, -1).mean() < 0))
    edge = np.vstack([g[8:, 0], g[-1, 1:-1], g[8:, -1][::-1]])
    rounded(m, even(edge, 60) + out * 0.3, 1.2, 0.9, out, 1, n=8)
    inset = np.vstack([g[9:-2, 2], g[-3, 3:-3], g[9:-2, -3][::-1]])
    stitches(m, even(inset, 60) + out * 0.2, out, 3, 3.4, 2.0)
    # A tongue with a clasp holds it shut.
    tg = [P(np.array(0.), np.array(b), np.array(d)) for b, d in ((9, 16.8), (2, 17.4), (-6, 17.4), (-13, 14.8), (-17, 14.2))]
    rounded(m, np.array(tg), [2.4, 3.0, 3.0, 2.8, 1.8], 1.2, out, 1)
    frame(m, P(np.array(0.), np.array(-5.0), np.array(18.6)), x, up, 4.4, 3.6, 0.9, 0.9, 2)
    stud(m, P(np.array(0.), np.array(-12.2), np.array(15.8)), out, 1.7, 1.4, 2)
    # Loops to the belts.
    for a in (-11, 11):
        rounded(m, np.array([P(np.array(a * 1.), np.array(b * 1.), np.array(d * 1.)) for b, d in ((18, -13.5), (30, -11), (41, -12), (45, -16))]), 3.6, 1.2, out, 1)
    return m


# Gloves.

def glove_skin():
    return B.hand()[0]


def glove():
    """A fingerless glove: the hand itself, a little bigger, cut off at the middle joints. Slots: leather, edge, bronze."""
    m = Mesh()
    h = glove_skin()
    p, t = h.all(), h.tags()
    from paint import point_normals
    n = point_normals(h)
    finger = np.floor(t + 1e-4)
    way = (t - finger) * 3.001
    keep = (finger == 0) | (way < 1.2)
    faces = [f for f in h.f if keep[f].all()]
    faces = [f for f in faces if not ((p[f] - WRIST) @ HAND < -6).all()]
    used = np.unique(np.concatenate(faces))
    grow = np.where(finger > 0, 1.25, 1.7)
    grow = grow + 0.75 * ((way > 1.0) & (finger > 0))
    at = np.full(len(p), -1)
    at[used] = m.points(p[used] + n[used] * grow[used, None], t[used])
    low = np.full(len(p), -1)
    low[used] = m.points(p[used] + n[used] * 0.05, t[used])
    uvs = {id(f): u for f, u in zip(h.f, h.uv)}
    count = {}
    for f in faces:
        m.face(at[f], uvs[id(f)], 0)
        for a, b in zip(f, f[1:] + f[:1]):
            count[a, b] = f
    for (a, b) in count:
        if (b, a) not in count:
            m.face([at[b], at[a], low[a], low[b]], [[0, 0], [3, 0], [3, 1], [0, 1]], 1)
    # The plate on the back of the hand.
    back = unit(np.array([0.80, 0.25, 0.46]))
    back = unit(back - HAND * np.dot(back, HAND))
    across = np.cross(back, HAND)
    across = across if across[1] < 0 else -across
    tri = triangles(m)
    c = WRIST + HAND * 18.5
    u, v = np.meshgrid(np.linspace(-1, 1, 11), np.linspace(-1, 1, 9))
    sq = lambda x, y: (x * np.sqrt(1 - y ** 2 * 0.22), y * np.sqrt(1 - x ** 2 * 0.22))
    uu, vv = sq(u, v)
    q = c + across * (uu * 11.5)[..., None] + HAND * (vv * 9.0)[..., None]
    g = cast(tri, q, back)
    lift = 1.7 * np.minimum(1, (1 - np.maximum(np.abs(u), np.abs(v))) * 5 + 0.15)
    g = g + back * lift[..., None]
    nn = normals(g)
    m.cloth(g, 1.5, 0, flip=bool((nn @ back).mean() < 0), tag=0.0)
    rim = np.vstack([g[0], g[1:, -1], g[-1, ::-1][1:], g[::-1, 0][1:]])
    rounded(m, even(rim, 48) + back * 0.2, 0.9, 0.8, back, 1, n=6)
    return m


def cuff():
    """The leather round the wrist: a flared sleeve with a rolled edge and a buckled band. Slots: leather, edge, bronze."""
    m = Mesh()
    fore = unit(WRIST - ELBOW)
    d = unit(fore * 0.7 + HAND * 0.3)
    s = unit(np.cross(d, [0, -1, 0]))
    u = np.cross(s, d)
    n = 32
    a = np.linspace(0, TAU, n, endpoint=False)
    ring = np.cos(a)[:, None] * s + 0.98 * np.sin(a)[:, None] * u
    o = WRIST - d * 21
    axis = lambda k: o + d * k + (HAND - d) * max(k - 19, 0) * 0.8

    def turn(prof, mat):
        i = m.grid(np.array([axis(k) + ring * r for k, r in prof]), mat, closed=True, flip=True)
        return i
    turn([(7, 13.0), (2, 13.5), (0.2, 14.4), (0, 15.8), (1.4, 17.2), (3.6, 17.5), (5.6, 16.8), (6.0, 16.0)], 1)
    turn([(5, 15.6), (9, 15.6), (14, 15.0), (19, 14.6), (23, 14.7), (25.5, 14.4), (28, 13.4), (30, 12.0)], 0)
    turn([(16.6, 14.4), (16.4, 16.6), (17.4, 17.6), (20.2, 17.9), (23.0, 17.6), (24.0, 16.7), (23.8, 14.4)], 1)
    # Buckle and stud on the outside of the band.
    w = unit(np.array([0.7, -0.35, 0.6]))
    w = unit(w - d * np.dot(w, d))
    c = axis(20.2) + w * 18.3
    x = np.cross(d, w)
    frame(m, c, x, d, 4.4, 4.6, 0.85, 0.9, 2)
    rounded(m, np.array([c - x * 3.5 + w * .4, c + w * .9, c + x * 4.5 + w * .4]), 0.7, 0.7, w, 2, n=6)
    stud(m, axis(20.2) + unit(w * 0.6 + x * 0.8) * 17.8, unit(w * 0.6 + x * 0.8), 1.4, 1.0, 2)
    # A lace of piping down the inside.
    return m


# Boots.
TURN = np.radians(17)
FOOT = np.array([79.0, 13.5])  # where the axes of the boot stand
ART = np.array([-9.0, -4.0])  # the middle of the shaft on these axes


def sole_line(n, grow=0.0):
    """Outline of the left sole on its own axes: x to the outside, y to the toe."""
    k = np.array([[0.5, 69], [13, 65.5], [23, 54], [27, 37], [24.5, 17], [21.5, 0], [21.5, -18], [19, -32], [10, -40], [0, -41.5], [-10, -40], [-18, -32], [-19.5, -18], [-19, 0], [-21.5, 17], [-24.0, 37],
                  [-20.5, 54], [-11, 65.5]], float)
    p = even(spline(k, 300, closed=True), n + 1)[:-1]
    d = unit(np.roll(p, -1, 0) - np.roll(p, 1, 0))
    return p + np.stack([-d[:, 1], d[:, 0]], -1) * grow


def foot(p):
    """From the boot's axes to the body's: the toes point a little outward."""
    x, y, z = np.moveaxis(np.asarray(p, float), -1, 0)
    c, s = np.cos(TURN), np.sin(TURN)
    return np.stack([FOOT[0] + x * c + y * s, FOOT[1] + x * s - y * c, z], -1)


LEAN = 0.10  # the shaft leans in toward the knee


def boot_rows(n=48):
    """The leather from the sole up the shaft, on the boot's own axes."""
    base = sole_line(n, -1.5)
    ang = np.arctan2(base[:, 0] - ART[0], base[:, 1] - ART[1])
    ell = lambda rx, rf, rb: np.stack([rx * np.sin(ang), np.where(np.cos(ang) > 0, rf, rb) * np.cos(ang)], -1) + ART
    # A round toe, a dip at the instep, a straight heel.
    fr = np.clip(np.cos(ang * 0.5), 0, 1) ** 3
    top = np.concatenate([ell(22.0, 24.0, 23.6), np.full((n, 1), 66.0)], -1)
    rows = []
    for sf, zf, sb, zb in ((0.0, 12, 0.0, 12), (-0.05, 18, -0.04, 18), (-0.055, 25, -0.02, 25), (0.0, 31.5, 0.06, 32), (0.12, 36.5, 0.22, 38), (0.30, 39.5, 0.42, 44), (0.50, 42.5, 0.62, 49), (0.70, 47.5, 0.80, 54), (0.88, 55.5, 0.93, 60)):
        k = (sf * fr + sb * (1 - fr))[:, None]
        z = zf * fr + zb * (1 - fr)
        rows.append(np.concatenate([base * (1 - k) + top[:, :2] * k, z[:, None]], -1))
    rows.append(top)
    for z, rx, rf, rb in ((76, 21.8, 23.8, 23.8), (88, 22.2, 24.2, 24.6), (98, 22.2, 24.2, 24.8), (107, 21.8, 23.8, 24.8), (111, 21.4, 23.4, 24.4)):
        crease = 0.7 * np.sin(ang * 3 + z / 5) * smooth(116, 100, z)
        e = ell(rx, rf, rb) - [LEAN * (z - 66), 0]
        rows.append(np.concatenate([e + unit(e - ART) * crease[:, None], np.full((n, 1), float(z))], -1))
    return np.array(rows)


def boot_upper():
    m = Mesh()
    m.grid(foot(boot_rows()), 0, closed=True, flip=False)
    return m


def boot():
    """Upper and sole. Slots: leather, cuff, bronze, sole."""
    m = Mesh()
    n = 48
    p = boot_rows(n)
    q = p[-1] * [0.88, 0.88, 1] + np.r_[(ART - [LEAN * 45, 0]) * 0.12, 0.4]
    m.grid(foot(np.concatenate([p, q[None], (q - [0, 0, 14])[None]])), 0, closed=True, flip=False)
    tri = triangles(boot_upper())
    # The cap over the toes is a second layer of leather with a raised edge.
    a = np.linspace(-1.7, 1.7, 25)
    e = np.stack([26 * np.sin(a) * 1.05, 26 + 11 * np.cos(a) * np.cos(a) - 3, 0 * a], -1)
    o = foot(np.stack([0 * a, np.interp(np.abs(a), [0, 1.7], [27, 28]), np.full(25, 15.0)], -1))
    d = np.stack([np.sin(a), 0.18 * np.cos(a), np.cos(a)], -1)
    d = foot(d * 1.0) - foot(np.zeros(3))
    seam = cast(tri, o, d)
    rounded(m, seam, 1.0, 0.9, unit(d), 1, n=6)
    stitches(m, cast(tri, o - (foot(np.array([0, 2.6, 0.])) - foot(np.zeros(3))), d) + unit(d) * 0.1, unit(d), 1, 3.2, 2.0, 0.35)
    # Heel counter: its seam rises round the back.
    a = np.linspace(-1.9, 1.9, 25)
    o = foot(np.stack([0 * a, 0 * a - 12.0, 24 + 24 * np.cos(a * 0.8) ** 2], -1))
    d = foot(np.stack([np.sin(a), -np.cos(a), 0 * a], -1)) - foot(np.zeros(3))
    rounded(m, cast(tri, o, d), 0.8, 0.7, unit(d), 1, n=6)
    # The seam up the back and the front of the shaft.
    for s in (1, -1):
        z = np.linspace(60, 108, 14)
        o = foot(np.stack([0 * z, 0 * z + ART[1], z], -1))
        d = foot(np.array([0.93 * s, 0.35, 0])) - foot(np.zeros(3))
        rounded(m, cast(tri, o, d), 0.6, 0.6, d, 0, n=6)
    # The sole: a welt with a groove, a heel, and grooves across the tread.
    base = sole_line(n)
    line = lambda g, z: np.concatenate([sole_line(n, g), np.broadcast_to(np.asarray(z, float), n)[:, None]], -1)
    arch = 3.8 * smooth(-12, -9, base[:, 1]) * smooth(4, -6, base[:, 1])
    rows = [line(-2.5, 14.4), line(0.4, 14.6), line(2.4, 13.6), line(2.8, 11.4), line(1.7, 10.2), line(2.4, 9.2), line(2.6, 2.6 + arch), line(1.2, 1.4 + arch)]
    for k in (0.8, 0.4, 0.0):
        q = line(0, 1.6 + arch)
        q[:, 0] *= k
        q[:, 1] *= 0.84 + 0.16 * k
        rows.append(q)
    m.grid(foot(np.array(rows)), 3, closed=True, flip=True)

    def bar(c, wide):
        c = np.asarray(c, float)
        g = np.stack([c + [0, wide, 2.2], c + [0, wide * 0.8, 0.1], c + [0, -wide * 0.8, 0.1], c + [0, -wide, 2.2]])
        g[1:3, 0, 0] += 0.6
        g[1:3, -1, 0] -= 0.6
        g = np.concatenate([g[:, :1] * [1, 1, 0] + [0, 0, 2.4], g, g[:, -1:] * [1, 1, 0] + [0, 0, 2.4]], 1)
        m.grid(foot(g), 3, flip=True)
    x = np.linspace(-1, 1, 9)
    for y in (58, 49.5, 41, 32.5, 24, 15.5, 7):
        bar(np.stack([x * np.interp(y, [7, 24, 41, 58], [17.5, 21.0, 21.5, 13.5]) + 0.8, y + 1.6 * np.cos(x * 1.4) - 1, 0 * x], -1), 2.9)
    for y in (-17, -24, -31):
        bar(np.stack([x * (16.5 if y > -30 else 12.5), y + 0 * x, 0 * x], -1), 2.4)
    return m


def boot_cuff():
    """The top of the boot, folded down and notched in front, and the gaiter that shows over it. Slots: leather, cuff."""
    m = Mesh()
    n = 49
    a = np.linspace(-np.pi - 0.05, np.pi + 0.05, n)  # the ends lap behind
    c = lambda r, z, k=1.12: foot(np.stack([(r + 0.8 * a / np.pi) * np.sin(a) + ART[0] - LEAN * (np.broadcast_to(z, n) - 66), (r + 0.8 * a / np.pi) * k * np.cos(a) + ART[1], np.broadcast_to(z, n)], -1))
    # Notch: the fold parts in a V in front.
    gap = np.exp(-(a / 0.24) ** 2)
    low = 83.5 + 24 * np.clip(1 - np.abs(a) / 0.36, 0, 1) - 2.5 * np.exp(-((np.abs(a) - 0.5) / 0.2) ** 2) + 1.2 * np.sin(4 * a)
    rows = [c(20.8, 101.0), c(21.4, 107.0), c(22.8, 111.2), c(24.8, 112.4), c(26.8, 110.6), c(27.4, 107.0)]
    for t in (0.3, 0.62, 0.9, 1.0):
        rows.append(c(27.4 + 2.0 * t - 2.0 * gap * t + 0.8 * np.sin(5 * a + 1) * t, 107 * (1 - t) + low * t))
    p = np.array(rows)
    m.cloth(p, 2.0, 1, flip=False)
    rounded(m, p[-1][1:-1] + [0, 0, 1.6], 1.1, 0.9, unit((p[-1][1:-1] - foot(np.array([ART[0] - LEAN * 29, ART[1], 95.]))) * [1, 1, 0]), 0, n=6)
    # The legging between the boot and the trousers, wound in three turns.
    b = np.linspace(0, TAU, 32, endpoint=False)
    rows = []
    knee = np.array([58.5, 9.5])
    ank = foot(np.array([ART[0] - LEAN * 34, ART[1], 0.0]))[:2]
    for z, r in ((104, 18.5), (109, 19.0), (112, 20.2), (116, 20.6), (119, 19.6), (120.5, 20.6), (125, 20.8), (128, 19.8), (133, 19.0), (138, 18)):
        k = (z - 100) / 38
        q = ank * (1 - k) + knee * k
        rows.append(np.stack([q[0] + r * np.sin(b), q[1] - r * 1.06 * np.cos(b), z + 1.0 * np.sin(b + 1)], -1))
    m.grid(np.array(rows), 0, closed=True, flip=True)
    return m


def over(m, at, axis, front, half):
    """The strap over the instep. Both ends run down to the heel, so it is open behind."""
    ax, f = unit(axis), unit(front)
    s = np.cross(ax, f)
    a = np.linspace(-1.95, 1.95, 40)
    d = np.cos(a)[:, None] * f + np.sin(a)[:, None] * s
    tri = triangles(boot_upper())
    # The strap rests on the highest of three lines across its width.
    r = np.max([np.linalg.norm(cast(tri, at + ax * w, d) - at - ax * w, axis=-1) for w in (-half * 0.7, 0, half * 0.7)], 0)
    for _ in range(4):
        r[1:-1] = r[1:-1] * 0.5 + 0.25 * (r[2:] + r[:-2])
    p = at + d * (r + 0.7)[:, None]
    rounded(m, p, half, 1.5, d, 1, flat=0.35, n=12)
    top = p + d * 1.4
    return lambda ang: np.stack([np.interp((np.asarray(ang) + np.pi) % TAU - np.pi, a, q) for q in top.T], -1)


def boot_straps():
    """Two buckled straps: one round the ankle, one over the instep down to the heel. Slots: leather, cuff, bronze."""
    m = Mesh()
    up = lambda *v: foot(np.array(v, float)) - foot(np.zeros(3))
    for at, axis, half, look, buckle in (((ART[0], ART[1], 62.5), (-0.16, 0.0, 1), 6.4, (0.55, 0.84, 0), (0.72, 0.69, 0)), ((-1.0, 3.0, 26.0), (0.0, -0.50, 0.87), 5.3, (0, 0.87, 0.50), (0.80, 0.52, 0.30))):
        o, ax = foot(np.array(at)), up(*axis)
        if at[2] > 50:
            ring = loop(m, o, ax, up(*look), "boot", half, 2.0, 1, n=44, out=0.5)
        else:
            ring = over(m, o, ax, up(*look), half)
        ax = unit(ax)
        f = unit(up(*look) - ax * np.dot(up(*look), ax))
        s = np.cross(ax, f)
        b = unit(up(*buckle) - ax * np.dot(up(*buckle), ax))
        g = np.arctan2(b @ s, b @ f)
        p = ring(np.array([g, g + 0.12, g - 0.12]))
        x = unit(p[1] - p[2])
        w = unit(np.cross(x, ax))
        w = w if w @ b > 0 else -w
        frame(m, p[0] + w * 1.0, x, ax, 6.0, half + 1.6, 1.05, 1.1, 2)
        rounded(m, np.array([p[0] - x * 5.4 + w * 1.1, p[0] + w * 2.0, p[0] + x * 6.0 + w * 1.3]), 0.8, 0.8, w, 2, n=6)
        q = ring(np.array([g + 0.42]))[0]
        z = np.linspace(-half - .7, half + .7, 7)
        rounded(m, q + ax * z[:, None] + unit(q - o) * 0.4, 1.8, 1.0, unit(q - o), 1)
    return m
