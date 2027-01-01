"""Shirt, vest, sleeves, coat panels, banner and trousers. Each is real cloth with thickness."""
import numpy as np
from lib import Mesh, smooth, spline, patch, tube, unit, normals, lengths
import body as B
from body import SHOULDER, ELBOW, WRIST

TAU = 2 * np.pi

# The shirt: height, half width, front, back.
TORSO = np.array([[272, 50, -45, 38], [284, 52, -49, 38], [296, 51, -50, 37], [306, 49.5, -50, 35], [316, 51.5, -52, 36], [328, 51, -50, 34], [342, 50.5, -47, 33], [356, 50, -44.5, 33], [370, 48, -41, 33],
                  [383, 42, -36, 31], [394, 33, -30, 28], [404, 24, -25, 24], [412, 20, -22, 21]], float)
SQ = 2.35


def on(a, z, out=0.0, table=TORSO):
    """The point of the torso at angle a (0 in front, his left positive) and height z."""
    a, z, out = np.broadcast_arrays(np.asarray(a, float), np.asarray(z, float), np.asarray(out, float))
    w, yf, yb = [np.interp(z, table[:, 0], table[:, i]) for i in (1, 2, 3)]
    s, c = np.sin(a), np.cos(a)
    r = (np.abs(s) ** SQ + np.abs(c) ** SQ) ** (-1 / SQ)
    return np.stack([(w + out) * r * s, (yf + yb) / 2 - ((yb - yf) / 2 + out) * r * c, z], -1)


def angle(x, z, table=TORSO):
    """The angle at which the front of the torso has a given x."""
    k = np.linspace(-np.pi / 2, np.pi / 2, 721)
    x, z = np.broadcast_arrays(np.asarray(x, float), np.asarray(z, float))
    return np.array([np.interp(q, on(k, h, 0, table)[:, 0], k) for q, h in zip(x.ravel(), z.ravel())]).reshape(x.shape)


def rounded(m, path, w, h, out, mat=0, flat=0.45, n=8, tag=0.0):
    """A flat cord along a path, lying on what is below it. out is the way it faces."""
    path = np.asarray(path, float)
    t = unit(np.gradient(path, axis=0))
    o = np.broadcast_to(np.asarray(out, float), path.shape)
    s = unit(np.cross(t, o))
    o = np.cross(s, t)
    a = np.linspace(0, TAU, n, endpoint=False)
    c, k = np.cos(a), np.sin(a)
    c, k = np.sign(c) * np.abs(c) ** flat, np.sign(k) * np.abs(k) ** flat
    w = np.broadcast_to(np.asarray(w, float), len(path))[:, None, None]
    m.rod((path[:, None] + s[:, None] * (c[None, :, None] * w) + o[:, None] * k[None, :, None] * h)[:, ::-1], mat, dome=0.1, tag=np.repeat(tag, n) if np.ndim(tag) else tag)


def hem(m, edge, inner, w, mat, thick=1.1, lift=0.7):
    """A trim sewn over an edge. edge and inner are the edge of the cloth and a line inside it."""
    d = unit(inner - edge)
    t = unit(np.gradient(edge, axis=0))
    n = unit(np.cross(t, d))
    n *= np.sign(np.sum(n * (edge - np.array([0, 0, 0])) * [1, 1, 0], -1).mean() + 1e-9)
    prof = [(w, -0.2), (w, lift), (w * 0.5, lift * 1.5), (0, lift * 1.2), (-1.2, 0), (-0.8, -thick - 1.4), (w * 0.8, -thick - 1.6)]
    g = np.array([edge + d * u + n * h for u, h in prof])
    q = normals(g)
    m.grid(g, mat, flip=bool(np.mean(np.sum(q[1:4] * n, -1)) < 0))


def shirt():
    """Linen that is open to a point on the chest and blouses over the belt."""
    m = Mesh()
    n = 84
    a = np.linspace(0, TAU, n, endpoint=False) + np.pi
    a = np.angle(np.exp(1j * a))
    top = np.minimum(412, 352 + np.abs(a) * 82)
    v = np.linspace(0, 1, 40)[:, None]
    z = top[None] * (1 - v) + 272 * v
    pull = (1.0 * np.cos(9 * a + 0.4) + 0.8 * np.cos(15 * a + 1.9))[None] * np.exp(-((z - 309) / 13) ** 2)
    soft = 1.5 * np.exp(-((z - 313 - 4 * np.sin(a * 2.2 + 0.6)) / 7) ** 2)
    # Creases that slant toward the strap and the belt: angle and height of both ends, depth.
    for a0, z0, a1, z1, deep in ((-1.0, 316, -0.15, 337, 1.7), (-0.75, 312, -0.2, 321, 1.3), (1.05, 314, 0.55, 336, 1.6), (0.85, 311, 0.15, 319, 1.4), (0.5, 345, 0.62, 326, 1.0), (-0.95, 340, -0.55, 352, 0.9)):
        k = np.clip(((a - a0) * 45 * (a1 - a0) * 45 + (z - z0) * (z1 - z0)) / (((a1 - a0) * 45) ** 2 + (z1 - z0) ** 2), 0, 1)
        far = np.hypot((a - a0 - (a1 - a0) * k) * 45, z - z0 - (z1 - z0) * k)
        soft = soft + deep * (0.7 * np.exp(-((far - 5) / 3) ** 2) - np.exp(-(far / 2.6) ** 2)) * np.sin(np.pi * np.clip(k, 0.08, 0.95))
    p = on(a[None], z, pull + soft)
    m.cloth(p, 1.6, closed=True, flip=True)
    # A narrow facing along the slit, and its lace.
    for s in (1, -1):
        zz = np.linspace(351, 396, 12)
        p = on(s * (zz - 352) / 82, zz, 0.6)
        rounded(m, p, 1.9, 0.9, unit(p * [1, 1, 0] + [0, -8, 0]), 1)
    for k, (x0, z0, x1, z1) in enumerate(((-6, 364, 6, 369), (6, 364, -6, 369), (0.5, 352, -4.5, 343), (0.5, 352, 3.5, 341))):
        xs, zs = np.linspace(x0, x1, 7), np.linspace(z0, z1, 7)
        p = on(angle(xs, zs), zs, 1.9)
        rounded(m, p, 0.8, 0.8, [0, -1, 0.1], 1, flat=1.0, n=6)
    return m


def vest_edge(z):
    """Where the opening of the vest runs, as x on his left side."""
    return np.interp(z, [336, 342, 350, 365, 384, 404], [30, 23.5, 20.5, 19, 19, 17])


def vest():
    """Blue half vests that meet at the back. Slots: blue, trim."""
    m = Mesh()
    z = np.r_[np.linspace(404, 344, 13), np.linspace(340, 328, 4)]
    u = np.linspace(0, 1, 22) ** 1.15
    rows = []
    for k, zz in enumerate(z):
        x = vest_edge(max(zz, 336))
        a0 = angle(x, max(zz, 336))
        a = a0 + (np.pi - a0) * u
        # The hem climbs toward the opening.
        rise = 0.50 * np.clip(52 - on(a, zz)[:, 0], 0, 34) * (a < 1.5) * smooth(352, 328, zz)
        rows.append(on(a, zz + rise - 3 * smooth(350, 328, zz) * smooth(0.6, 1, u), 3.4 + 0.4 * np.sin(u * 14) * smooth(380, 350, zz)))
    p = np.array(rows)
    for s in (1, -1):
        g = p * [s, 1, 1]
        m.cloth(g, 1.7, 0, flip=s > 0)
        hem(m, g[:, 0], g[:, 1], 4.0, 1)
        hem(m, g[-1], g[-2], 4.2, 1)
        # Seam from the shoulder down the front.
        rounded(m, on(s * np.linspace(0.95, 0.86, 14), np.linspace(388, 338, 14), 2.9), 0.5, 0.5, np.stack([np.full(14, 0.8 * s), np.full(14, -0.6), 0 * np.arange(14)], -1), 0)
        for zz in (377, 371):
            q = on(angle(vest_edge(zz) + 6, zz) * s, zz, 3.4)
            rounded(m, q + np.array([[-1.8, 0, 0], [0, -0.5, 0], [1.8, 0, 0]]), 0.8, 0.7, [0, -1, 0], 1, n=6)
    return m


ARM = unit(ELBOW - SHOULDER)
FORE = unit(WRIST - ELBOW)


def sleeve():
    """The upper sleeve, rolled up twice above the elbow. Slots: linen, tab."""
    m = Mesh()
    n = 30
    a = np.linspace(0, TAU, n, endpoint=False)
    s = unit(np.cross(ARM, [0, -1, 0]))
    u = np.cross(s, ARM)
    prof = [(-12, 17, 0), (0, 21.5, 0), (14, 22.5, .3), (28, 23, .7), (38, 23, 1.0), (43, 22.2, 1.0),
            # first roll, then the second one over it
            (42.6, 24.6, .6), (44, 26.8, .5), (47.5, 28.0, .4), (51, 27.6, .4), (52.6, 26.0, .5), (53.4, 25.8, .5), (54.6, 27.2, .4), (58, 28.0, .3), (61.6, 26.8, .3), (63.4, 24.2, .3), (62.4, 21.4, .2), (57, 19.8, 0), (48, 19.2, 0)]
    rows = []
    for d, r, f in prof:
        fold = f * (0.8 * np.cos(7 * a + d / 11) + 0.6 * np.cos(11 * a - d / 8))
        roll = 1.0 * np.sin(a + 0.7) * (d > 43.5)
        c = SHOULDER + ARM * (d + roll)[:, None] if np.ndim(roll) else SHOULDER + ARM * d
        rows.append(c + (r + fold)[:, None] * (np.cos(a)[:, None] * s + 0.96 * np.sin(a)[:, None] * u))
    m.grid(np.array(rows), 0, closed=True, flip=True)
    # The buttoned tab that holds the roll, on the outside of the arm.
    o = unit(unit(np.array([0.75, 0.1, 0.65])) - ARM * np.dot(unit(np.array([0.75, 0.1, 0.65])), ARM))
    d = np.array([35, 40, 44, 48, 53, 58, 62.5, 64.5])
    r = np.array([24.4, 24.6, 27.0, 29.4, 29.0, 29.4, 28.0, 25.0])
    rounded(m, SHOULDER + ARM * d[:, None] + o * r[:, None], 4.6, 0.9, o, 1)
    return m


def cap_sleeve():
    """The short sleeve of the vest with its worn trim. Slots: blue, trim."""
    m = Mesh()
    n = 30
    a = np.linspace(0, TAU, n, endpoint=False)
    s = unit(np.cross(ARM, [0, -1, 0]))
    u = np.cross(s, ARM)
    up = unit(np.array([0, 0, 1]) - ARM * ARM[2])
    ring = np.cos(a)[:, None] * s + 0.96 * np.sin(a)[:, None] * u
    high = ring @ up  # 1 on top of the arm
    rows = []
    for t in np.linspace(0, 1, 8):
        d = -10 + (33 + 6.0 * high) * t
        r = 20.5 + 4.6 * smooth(0, 0.7, t) + 1.0 * t + 1.0 * np.clip(high, 0, 1) * (1 - t)
        rows.append(SHOULDER + ARM * np.broadcast_to(d, n)[:, None] + np.broadcast_to(r, n)[:, None] * ring)
    p = np.array(rows)
    m.cloth(p, 1.5, 0, closed=True, flip=True)
    e, i = np.vstack([p[-1], p[-1][:1]]), np.vstack([p[-2], p[-2][:1]])
    d = unit(i - e)
    o = np.vstack([ring, ring[:1]])
    g = np.array([e + d * k + o * h for k, h in ((4.4, -0.2), (4.4, 0.8), (2.0, 1.3), (0, 1.1), (-1.2, 0), (-0.8, -2.4), (3, -2.8))])
    m.grid(g[:, :-1], 1, closed=True, flip=True)
    return m


# The trousers, one leg: height, inner x, outer x, front, back, how strongly the cloth is gathered. They hang
# straight and full, and turn in sharply over the boots.
LEGS = [(180, 4, 89, -44, 47, 0.0), (165, 9, 94.5, -39, 48, 0.05), (151, 13, 97, -36, 49, 0.12), (139, 15.5, 95, -34.5, 47.5, 0.25), (131, 19, 91.5, -32, 44.5, 0.5), (125.5, 24.5, 87.5, -27, 40.5, 0.85),
        (121.5, 31, 83.5, -20, 36.5, 1.0), (119.5, 37, 81, -14, 33, 0.7), (120.5, 41, 79, -10.5, 29.5, 0)]
WAIST = [(296, 47, -44, 34), (282, 50, -46, 39), (264, 55, -47, 43), (244, 62, -47.5, 46), (222, 70, -47.5, 47), (200, 79.5, -46.5, 47)]


def trousers():
    """One piece: a waist that parts into two legs, gathered under the knee."""
    m = Mesh()
    n, k = 44, 6  # points round one leg without the inner seam, and along the crotch
    a = np.linspace(0, np.pi, n + 1)

    def half(z, w, yf, yb, sq=2.2):
        r = (np.abs(np.sin(a)) ** sq + np.abs(np.cos(a)) ** sq) ** (-1 / sq)
        return np.stack([w * r * np.sin(a), (yf + yb) / 2 + (yf - yb) / 2 * r * np.cos(a), np.full(n + 1, float(z))], -1)
    w = np.array([half(*q) for q in WAIST])
    c = np.linspace(0, np.pi, k + 2)
    crotch = np.stack([np.zeros(k), np.linspace(-40, 41, k + 2)[1:-1], 190 - 9 * np.sin(c)[1:-1]], -1)
    N = n + 1 + k
    rng = np.random.default_rng(8)
    ph = rng.random(4) * TAU
    rows = []
    table = spline(np.array(LEGS, float), 26)
    for z, xi, xo, yf, yb, g in table:
        g = max(g, 0)
        cx, cy, rx, ry = (xi + xo) / 2, (yf + yb) / 2, (xo - xi) / 2, (yb - yf) / 2
        b = np.r_[np.linspace(0, np.pi, n + 1) * 1.08 - 0.13, np.linspace(np.pi * 1.08 - 0.13, TAU - 0.13, k + 2)[1:-1]]
        r = (np.abs(np.sin(b)) ** 2.3 + np.abs(np.cos(b)) ** 2.3) ** (-1 / 2.3)
        f = 1 + g * (0.050 * np.cos(8 * b + ph[0]) + 0.035 * np.cos(13 * b + ph[1]) + 0.035 * np.cos(5 * b + ph[2]))
        # Soft rolls where the cloth stacks up over the boots, and long creases that run down into them.
        roll = 3.4 * np.sin((z - 128 - 5 * np.sin(b * 1.5 + 0.8) - 3 * np.sin(3 * b)) / 4.6) * np.exp(-((z - 138) / 11) ** 2) * (0.55 + 0.45 * np.cos(2 * b + 0.5))
        drop = 2.4 * np.cos(4 * b + 1.1 + (z - 150) / 22) * smooth(122, 140, z) * smooth(186, 160, z)
        q = np.stack([rx * r * f * np.sin(b), -ry * r * f * np.cos(b)], -1)
        q = q + unit(q) * (roll + drop)[:, None]
        rows.append(np.stack([cx + q[:, 0], cy + q[:, 1], z + 1.5 * g * np.cos(3 * b + ph[3])], -1))
    rows = np.array(rows)
    for side in (1, -1):
        s = np.array([side, 1, 1.0])
        if side == 1:
            wi = left = m.points(w).reshape(len(w), n + 1)
            ci = m.points(crotch)
        else:
            inner = m.points((w * s)[:, 1:-1]).reshape(len(w), n - 1)
            wi = np.concatenate([left[:, :1], inner, left[:, -1:]], 1)
        uv = lengths(w)
        m.sheet(wi, uv, flip=side > 0)
        li = m.points(rows * s).reshape(len(rows), N)
        full = np.vstack([np.r_[wi[-1], ci[::-1]][None], li])
        uvl = lengths(np.concatenate([np.concatenate([w[-1], crotch[::-1]])[None], rows]), True)
        uvl[..., 1] += uv[-1, 0, 1]
        uvl[..., 0] += uv[-1, :, 0].mean() - uvl[0, :n + 1, 0].mean()
        m.sheet(full, uvl, closed=True, flip=side > 0)
        # The seam down the outside.
        k0 = n // 2
        p = np.concatenate([(w * s)[1:, k0], (rows * s)[:-2, k0]])
        rounded(m, spline(p, 26, kind="pchip") + [0.2 * side, 0, 0], 0.7, 0.6, [side, 0, 0], 0, n=6)
    return m


# Outline of the legs and hips that panels must hang over: height, half width, front, back.
HIPS = np.array([[172, 92, -46, 49], [185, 87, -47, 49], [200, 81, -47.5, 49], [222, 72, -49, 49], [244, 64, -49, 48], [264, 57, -48.5, 45], [282, 53, -49.5, 40], [300, 52, -51, 38]], float)


def skirt_net(a0, a1, z0, z1, flare, nu, nv, top=290.0, out=3.0):
    """A panel of the coat from the belt down. The ends are angles and heights of the hem."""
    u, v = np.meshgrid(np.linspace(0, 1, nu), np.linspace(0, 1, nv))
    ta, ba = np.array(a0), np.array(a1)
    a = (ta[0] + (ta[1] - ta[0]) * u) * (1 - v) + (ba[0] + (ba[1] - ba[0]) * u) * v
    low = z0 + (z1 - z0) * u
    z = top + (low - top) * v
    return on(a, z, out + flare * v ** 1.4 + 1.3 * np.sin(u * 7 + 0.7) * v ** 1.5, HIPS), u, v


def coat():
    """The skirts of the coat in worn blue with a tan border: two in front, two behind. Slots: blue, trim."""
    f, b = Mesh(), Mesh()

    def add(m, p, edges):
        flip = np.mean(np.sum(normals(p) * (p * [1, 1, 0]), -1)) < 0
        m.cloth(p, 1.6, 0, flip=bool(flip))
        m0 = {"left": (p[:, 0], p[:, 1]), "right": (p[:, -1], p[:, -2]), "low": (p[-1], p[-2])}
        for e in edges:
            hem(m, *m0[e], 5.6, 1)
    for s in (1, -1):
        g, _, _ = skirt_net((0.50 * s, 2.02 * s), (0.62 * s, 2.08 * s), 178, 212, 6, 27, 13, out=4.6)
        add(f, g, ("left", "low", "right"))
    # Behind, the slit is on the side of the pouch.
    g, _, _ = skirt_net((-2.72, -1.80), (-2.50, -1.78), 187, 199, 8, 17, 13, out=1.8)
    add(b, g, ("left", "low"))
    g, _, _ = skirt_net((1.80, 3.72), (1.78, 3.42), 199, 181, 8, 33, 13, out=1.8)
    add(b, g, ("right", "low"))
    return f, b


BANNER = dict(top=284.0, low=183.0, point=32.0)


def banner_at(u, v, out=0.0):
    """Points of the banner: u from -1 at his right edge to 1, v down from the belt."""
    u, v = np.broadcast_arrays(np.asarray(u, float), np.asarray(v, float))
    half = np.interp(v, [0, 0.12, 0.5, 1.0], [20.5, 22.0, 27.0, 33.5])
    z = BANNER["top"] + (BANNER["low"] - BANNER["top"]) * v
    y = np.interp(v, [0, 0.15, 0.5, 1.0], [-54.5, -57.5, -60.0, -60.5]) + 4.0 * u ** 2 - 0.9 * np.cos(u * 9) * v - out
    return np.stack([half * u, y, z], -1)


def tooth(u):
    """Torn threads: a repeating saw with uneven teeth."""
    k = u * 3.4 + 0.35 * np.sin(u * 9.7)
    f = k - np.floor(k)
    deep = 0.55 + 0.45 * np.sin(np.floor(k) * 2.4 + 1)
    return deep * (1 - np.abs(2 * f - 1) ** 2.2)


def banner():
    """The red tabard with a tan border, a torn tan hem and the double diamond. Slots: red, tan, emblem."""
    m = Mesh()
    u = np.linspace(-1, 1, 29)
    v = np.linspace(0, 1, 15)[:, None]
    drop = BANNER["point"] / (BANNER["top"] - BANNER["low"])
    # The cloth ends in a point, so each column is stretched to its own length.
    end = 0.93 + drop * (1 - np.abs(u)) * 1.05
    red = banner_at(u * 0.86, v * end)
    m.cloth(red, 1.5, 0, flip=True)
    tan_end = 0.97 + drop * (1 - np.abs(np.linspace(-1, 1, 71))) * 1.02
    uu = np.linspace(-1, 1, 71)
    v2 = np.linspace(0, 1, 6)[:, None]
    torn = tan_end + 0.03 + 0.17 * tooth(uu)
    border = banner_at(uu, (tan_end - 0.20) * (1 - v2) + torn * v2, -0.8 + 0.5 * np.sin(uu * 21) * v2)
    m.cloth(border, 1.2, 1, flip=True)
    # The front of the hem lies over the red in a soft point.
    lap = banner_at(u * 0.93, np.linspace(0, 1, 4)[:, None] * 0.075 + end - 0.035, 1.1)
    m.cloth(lap, 1.2, 1, flip=True)
    for s in (1, -1):
        w = np.linspace(0, 1, 16)
        path = banner_at(0.90 * s, w * 1.0, 0.7)
        rounded(m, path, np.interp(w, [0, 1], [2.4, 3.6]), 1.0, [0.12 * s, -1, 0], 1)
    diamond(m, lambda x, z: banner_at(x / 27.5, (BANNER["top"] - z) / (BANNER["top"] - BANNER["low"]), 0.75), (0, 211), 20.5, 27.5, 2)
    return m


def diamond(m, f, at, w, h, mat, ring=0.36, core=0.27, tag=None, broken=None):
    """Two diamonds, one inside the other, laid on a surface: f turns flat coordinates into points.
    broken names the corners between which the outer one is left."""
    at, size = np.asarray(at, float), np.array([w, h], float)

    def put(g, closed=False):
        p = f(g[..., 0], g[..., 1])
        t = 0.0 if tag is None else np.ravel(tag(g[..., 0], g[..., 1]))
        front = normals(p, closed)[..., 1].mean() * (-1 if tag is None else 1) > 0
        m.cloth(p, 0.7, mat, flip=not front, closed=closed, tag=t)
    k = np.array([[1, 0], [0, 1], [-1, 0], [0, -1]], float)
    way = np.array([0, .04, .2, .4, .6, .8, .96])
    first, last = broken or (0, 4)
    line = np.concatenate([k[i % 4] * (1 - way[:, None]) + k[(i + 1) % 4] * way[:, None] for i in range(first, last)])
    if broken:
        line = np.vstack([line, k[last % 4]])
    put(np.array([at + line * size * r for r in np.linspace(1, 1 - ring, 4)]), closed=broken is None)
    if core:
        c = np.linspace(-1, 1, 5)
        x, y = np.meshgrid(c, c)
        put(at + np.stack([(x + y) / 2, (x - y) / 2], -1) * size * core)


def sleeve_round():
    """The whole arm with its sleeve, as the scarf feels it."""
    return Mesh().add(sleeve()).add(B.arm())
