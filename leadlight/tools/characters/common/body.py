"""The body under the clothes: trunk, arms and legs in a plain base layer, and the hands."""
import functools
import numpy as np
import looks
from lib import Mesh, smooth, spline, subdivided, tube, unit
from sew import cast, triangles
from looks import BALL as BALL_EYE, HIP, KNEE, ANKLE, BALL_JOINT as BALL, TOE, CLAV, SHOULDER, ELBOW, WRIST, HAND, HAND_SIZE, TRUNK, ARM_R, LEG_R


def trunk(waist=0):
    """Rings: z, half width, front y, back y."""
    k = TRUNK
    a = np.linspace(0, 2 * np.pi, 28, endpoint=False)
    k = spline(k, 20, kind="pchip")
    c, s = np.cos(a), np.sin(a)
    y = np.where(c[None] > 0, (k[:, 2:3] - k[:, 3:4]) / 2 * 1.0, (k[:, 2:3] - k[:, 3:4]) / 2) * c[None] + (k[:, 2:3] + k[:, 3:4]) / 2
    p = np.stack([k[:, 1:2] * s[None], y, k[:, :1].repeat(28, 1)], -1)
    m = Mesh()
    low = int(np.sum(k[:, 0] < waist))  # below it the cloth is that of the trousers
    g = m.grid(p[:low + 1], 1 if low else 0, closed=True)
    top = m.grid(p[low:], 0, closed=True)
    m.cap(g[0], 1 if low else 0, flip=False, dome=2)
    m.cap(top[-1], flip=True, dome=-1)
    return m


def limb(points, radii, n=14, rows=18, up=(0, -1, 0), flat=1.0):
    m = Mesh()
    p = spline(points, rows, kind="pchip")
    d = np.linspace(0, 1, len(radii))
    r = np.interp(np.linspace(0, 1, rows), d, radii)
    m.rod(tube(p, r, n, up=up, flat=flat), dome=1.5)
    return m


def arm():
    return limb([SHOULDER + [-6, 0, 2], SHOULDER, (SHOULDER + ELBOW) / 2, ELBOW, (ELBOW + WRIST) / 2, WRIST, WRIST + HAND * 4],
                ARM_R)


def leg():
    end = getattr(looks, "LEG_END", None)
    low = [ANKLE, ANKLE + [1, -2, -20]]
    if end:  # inside tall boots it stops above the ankle, or it would show there when the foot bends
        low = [ANKLE + (KNEE - ANKLE) * (z - ANKLE[2]) / (KNEE[2] - ANKLE[2]) for z in (end + 8, end)]
    return limb([HIP + [0, 0, 6], HIP + [2, 0, -10], (HIP + KNEE) / 2, KNEE, (KNEE + ANKLE) / 2 + [0, 3, 6], *low], LEG_R)


def facing(m):
    """Turns all faces outward if the shape is inside out."""
    p = m.all()
    c = p.mean(0)
    vol = sum(np.dot(np.cross(p[f[i]] - c, p[f[i + 1]] - c), p[f[0]] - c) for f in m.f for i in range(1, len(f) - 1))
    if vol < 0:
        m.f, m.uv = [f[::-1] for f in m.f], [u[::-1] for u in m.uv]


@functools.cache
def hand(spread=1.0):
    """A box-modelled hand: four fingers grow from the end of the palm and the thumb from its side.
    Points of the fingers carry tags: finger number plus the way along it."""
    m = Mesh()
    size, curl = np.array(HAND_SIZE["palm"], float), HAND_SIZE["curl"]
    # Local axes: X from the little finger to the index, Y along the hand, Z out of its back.
    along = HAND
    back = unit(np.array([0.80, 0.25, 0.46]))  # the back of the hand looks out, and a little forward
    back = unit(back - along * np.dot(back, along))
    across = np.cross(back, along)
    hand_ = 1.0
    if across[1] > 0:  # the thumb is in front
        across, hand_ = -across, -1.0
    o = WRIST + HAND * 1.0
    place = lambda p: o + np.asarray(p, float) * size @ np.array([across, along, back])
    hollow = lambda x: -0.10 * (x / 8) ** 2 * 8  # the palm is a little hollow

    xs = {0: np.array([-5.8, -2.9, 0, 2.9, 5.8]), 1: np.array([-7.6, -3.8, 0, 3.8, 7.4]), 2: np.array([-9.0, -4.5, 0, 4.6, 9.0]),
          3: np.array([-9.4, -4.8, 0, 4.9, 9.4])}
    ys = [np.zeros(5), np.full(5, 6.5), np.array([13.5, 14, 14.2, 14.2, 14]), np.array([20.0, 21.6, 22.8, 23.0, 21.8])]
    th = [(4.6, -4.6), (5.0, -5.2), (4.7, -5.4), (3.9, -3.9)]
    top, low = [], []
    for k in range(4):
        x, (t, b) = xs[k], th[k]
        dome = 1 - (np.abs(x) / 11.5) ** 2 * 0.35
        top.append(m.points(place(np.stack([x, ys[k], t * dome + hollow(x)], -1)), 0.0))
        low.append(m.points(place(np.stack([x, ys[k], b * dome + hollow(x)], -1)), 0.0))
    top, low = np.array(top), np.array(low)

    def quad(f):
        p = m.all()[f]
        e = unit(p[1] - p[0])
        g = unit(np.cross(np.cross(e, p[2] - p[0]), e))
        m.face(f, np.stack([(p - p[0]) @ e, (p - p[0]) @ g], -1))

    for v in range(3):
        for u in range(4):
            quad([top[v, u], top[v + 1, u], top[v + 1, u + 1], top[v, u + 1]])
            quad([low[v, u], low[v, u + 1], low[v + 1, u + 1], low[v + 1, u]])
    for v in range(3):
        quad([top[v, 0], low[v, 0], low[v + 1, 0], top[v + 1, 0]])  # the little finger's side
        if v != 1:
            quad([top[v, 4], top[v + 1, 4], low[v + 1, 4], low[v, 4]])

    def digit(ring, base, d, nrm, lens, rad, bend, tag, z=0.0):
        """Grows a digit from four points. Each joint has a loop on both sides of it."""
        d, nrm = unit(d), unit(nrm)
        at, last = np.asarray(base, float), ring
        step = [(0.45, 1.0, 0), (0.88, 0.98, 0), (0.12, 1.02, 1), (0.8, 0.92, 1), (0.14, 0.95, 2), (0.6, 0.86, 2), (0.93, 0.52, 2)]
        done = -1
        start = at.copy()
        for f, w, seg in step:
            if seg != done:
                if done >= 0:
                    start = start + d * lens[done]
                    a = bend * (1.0 if seg == 1 else 0.8)
                    d2 = d * np.cos(a) - nrm * np.sin(a)
                    nrm = nrm * np.cos(a) + d * np.sin(a)
                    d = unit(d2)
                done = seg
            c = start + d * lens[seg] * f
            side = hand_ * np.cross(nrm, d)
            r = rad * w * 1.22
            now = m.points([c - side * r + nrm * r * 0.92, c + side * r + nrm * r * 0.92, c + side * r - nrm * r * 0.92, c - side * r - nrm * r * 0.92],
                           tag + (seg + f) / 3.001)
            for i in range(4):
                j = (i + 1) % 4
                quad([last[j], last[i], now[i], now[j]])
            last = now
        quad(list(last)[::-1])
        return c, d, nrm

    ends = []
    lens = np.array([(11.0, 7.4, 6.4), (13.2, 9.0, 7.2), (14.2, 9.8, 7.6), (12.6, 8.8, 7.2)]) * HAND_SIZE["long"]
    rads = [r * HAND_SIZE["thick"] for r in (2.55, 2.85, 2.95, 2.95)]
    for f in range(4):  # from the little finger to the index
        ring = [top[3, f], top[3, f + 1], low[3, f + 1], low[3, f]]
        p = m.all()[ring].mean(0)
        fan = (f - 1.6) * 0.085 * spread
        d = along * np.cos(fan) + across * np.sin(fan)
        a = curl[3 - f]
        d1 = unit(d * np.cos(a) - back * np.sin(a))
        nrm = unit(back - d1 * np.dot(back, d1))
        ends.append(digit(ring, p, d1, nrm, lens[f], rads[f], a * 1.5, 4 - f))
    ring = [top[1, 4], low[1, 4], low[2, 4], top[2, 4]]
    p = m.all()[ring].mean(0)
    d = unit(across * 0.72 + along * 0.62 - back * 0.42)
    nrm = unit(across * 0.55 - along * 0.35 + back * 0.75)
    nrm = unit(nrm - d * np.dot(nrm, d))
    ring = [ring[k] for k in (0, 1, 2, 3)]
    # Turn the first loop so that it meets the ring without a twist.
    side = hand_ * np.cross(nrm, d)
    want = [(-1, 1), (1, 1), (1, -1), (-1, -1)]
    q = m.all()[ring] - p
    best = max(range(4), key=lambda k: sum(np.dot(q[(i + k) % 4], side * want[i][0] + nrm * want[i][1]) for i in range(4)))
    ring = [ring[(i + best) % 4] for i in range(4)]
    q = m.all()[ring] - p
    ends.append(digit(ring, p, d, nrm, np.array((8.5, 8.2, 7.0)) * HAND_SIZE["long"] * 1.05, 3.15 * HAND_SIZE["thick"], 0.28, 5))
    w = [top[0], low[0]]
    wrist = list(w[0]) + list(w[1][::-1])
    quadring = m.all()[wrist]
    inner = m.points(quadring - along * 9 * size[1], 0.0)
    for i in range(10):
        j = (i + 1) % 10
        quad([wrist[j], wrist[i], inner[i], inner[j]])
    facing(m)
    nails, skin = Mesh(), triangles(subdivided(m, 2))
    for k, (c, d, nrm) in enumerate(ends):
        r = (rads + [3.15 * HAND_SIZE["thick"]])[k]
        side = np.cross(d, nrm)
        u, v = np.meshgrid(np.linspace(-1, 1, 5), np.linspace(-1, 1, 5))
        x = u * np.sqrt(1 - v ** 2 / 2) * r * 0.62
        y = v * np.sqrt(1 - u ** 2 / 2) * r * 0.85
        at = c[None, None] - d * r * 0.9 + side * x[..., None] + d * y[..., None]
        g = cast(skin, at, nrm)
        nails.grid(g + nrm * 0.2 * r * (1 - 0.5 * np.maximum(np.abs(u), np.abs(v)))[..., None], flip=False, tag=k + 1)
    return m, nails
