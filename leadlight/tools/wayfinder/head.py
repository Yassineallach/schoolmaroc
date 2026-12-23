"""The head: one mesh with loops round the eyes and the mouth, so that he can blink and speak.
Every expression is the same mesh built again with other numbers."""
import numpy as np
from scipy.interpolate import CloughTocher2DInterpolator, PchipInterpolator
from lib import Mesh, bump, smooth, spline, tube, unit

# Rings from the crown to below the collar: front y z, side x y z, back y z, squareness of the front.
RINGS = np.array([
    [0, 550, 0, 0, 550, 0, 550, 2.0],
    [-30, 545, 28, 2, 545, 32, 543, 2.0],
    [-51, 532, 41, 2, 530, 46, 526, 2.1],
    [-60, 512, 46, 2, 508, 54, 503, 2.3],
    [-60, 495, 46, 2, 490, 53, 485, 2.6],
    [-57, 480, 43.5, 1, 475, 48, 468, 2.8],
    [-55.5, 468, 41.5, -2, 463, 40, 455, 2.7],
    [-55, 456, 37.5, -6, 452, 30, 444, 2.45],
    [-54, 446, 31.5, -13, 445, 23, 436, 2.25],
    [-50.5, 437, 22.5, -21, 438.2, 17, 430, 2.1],
    [-43, 431.8, 14, -17, 433.5, 15.5, 425, 2.0],
    [-24, 431.5, 12.4, -3, 429, 15, 420, 2.0],
    [-16.5, 424, 12.6, -1, 418, 15, 413, 2.0],
    [-17, 412, 14.5, 0, 408, 16, 405, 2.0],
    [-21, 398, 21, 2, 396, 19, 396, 2.0]], float)
_ring = PchipInterpolator(np.arange(len(RINGS)), RINGS)
SKIN, MOUTH = 0, 1

EYE = np.array([20.6, 473.6])  # where the iris looks from, seen from the front
BALL, BALL_R = np.array([13.7, -26.6, 473.6]), 26.0


def shell(a, s):
    """The head without a face. a is the angle from the front, s the ring."""
    k = _ring(s)
    yf, zf, sx, ys, zs, yb, zb, n = np.moveaxis(k, -1, 0)
    sn, cs = np.sin(a), np.cos(a)
    front = cs > 0
    n = np.where(front, n, 2.0)
    r = (np.abs(sn) ** n + np.abs(cs) ** n) ** (-1 / n)
    y = ys + np.where(front, yf - ys, ys - yb) * r * cs
    z = zs + np.where(front, zf - zs, zb - zs) * cs ** 2
    return np.stack([sx * r * sn, y, z], -1)


def relief(x, z):
    """How far the face stands out."""
    x = np.abs(x)
    nose = 5.4 * np.exp(-(x / 3.3) ** 2) * np.where(z > 459, np.exp(-((z - 459) / 6.5) ** 2), np.exp(-((z - 459) / 2.7) ** 2))
    d = nose + 1.7 * bump(x, z, 0, 470, 4, 9) + 0.9 * bump(x, z, 3.1, 457, 1.9, 1.7)
    d += -2.4 * bump(x, z, 17, 478, 11, 8) + 2.2 * bump(x, z, 23, 456, 11, 8) + 0.8 * bump(x, z, 18, 491, 12, 4)
    d += 1.9 * bump(x, z, 0, 448, 9, 6) + 1.0 * bump(x, z, 2, 450.6, 4.2, 1.5) + 1.3 * bump(x, z, 0, 445.0, 5, 1.8)
    return d - 1.3 * bump(x, z, 0, 441.3, 6, 2.0) + 1.6 * bump(x, z, 0, 435.5, 8, 4) - 0.5 * bump(x, z, 0, 453.4, 1.3, 1.6)


_a, _s = np.meshgrid(np.linspace(-1.45, 1.45, 121), np.linspace(1.5, 9.4, 150))
_p = shell(_a, _s).reshape(-1, 3)
_face = CloughTocher2DInterpolator(_p[:, [0, 2]], _p[:, 1])


def face_y(x, z):
    return _face(np.stack([x, z], -1)) - relief(x, z)


def ball_y(x, z, r=BALL_R):
    """Front of the eyeball on the character's left side."""
    q = r ** 2 - (x - BALL[0]) ** 2 - (z - BALL[2]) ** 2
    return BALL[1] - np.sqrt(np.maximum(q, 9.0))


UPPER = np.array([[12.8, 473.4], [15.0, 478.2], [19.0, 481.6], [24.0, 482.3], [29.5, 480.6], [35.4, 476.6]])
LOWER = np.array([[12.8, 473.4], [14.6, 468.4], [18.6, 465.4], [23.5, 464.7], [29.5, 467.4], [35.4, 476.6]])


def lids(shut=0.0, wide=0.0, squint=0.0):
    """Edges of the upper and the lower lid as curves of 41 points, from the inner corner out."""
    up, low = [spline(k, at=np.linspace(0, 1, 41)) for k in (UPPER, LOWER)]
    mid = low + [0, 1.6] * np.sin(np.linspace(0, np.pi, 41))[:, None]
    up = up + (mid - up) * shut + [0, 1.6 * wide] * np.sin(np.linspace(0, np.pi, 41))[:, None]
    low = low + (mid - low) * min(1.0, shut + 0.9 * squint) + [0, 2.2 * squint] * np.sin(np.linspace(0, np.pi, 41))[:, None]
    return up, low


COLS = [0, 2.2, 4.8, 7.6, 11, 14.6, 18.2, 21.8, 25.4, 29, 32.6, 36.2, 39.6]
EYE_COLS, EYE_ROWS = (3, 12), None
MOUTH_COLS = (-4, 4)


def _columns():
    x = np.linspace(0, np.pi / 2, 4000)
    at = np.interp(COLS, shell(x, np.full(4000, 5.35))[:, 0], x)
    rest = np.linspace(at[-1], np.pi, 13)[1:]
    half = np.r_[at, rest]  # the last one is the middle of the back
    return np.r_[-half[1:-1][::-1], half], len(half) - 2


ZF = [546.5, 540, 531, 521, 511, 503, 496.5, 491.5, 487.5, 484, 480.4, 476.8, 473.2, 469.6, 466, 462.6, 459.6, 456.8,
      453.6, 450.8, 447.6, 444.4, 441.4, 438.2, 435.2]


def _rows():
    s = np.linspace(0, 9.4, 4000)
    z = _ring(s)[:, 1]
    first = np.interp([-v for v in ZF], -z, s)
    return np.r_[first, 9.55, 10.0, 10.5, 11, 11.5, 12, 12.6, 13.3, 14]


ANG, MID = _columns()
ROWS = _rows()
ER = (8, 16)   # rows of the block that holds an eye
MR = (18, 23)  # and the mouth


def _border(r, c):
    """Grid places round a block, clockwise from its top left."""
    out = [(r[0], j) for j in range(c[0], c[1])] + [(i, c[1]) for i in range(r[0], r[1])]
    return out + [(r[1], j) for j in range(c[1], c[0], -1)] + [(i, c[0]) for i in range(r[1], r[0], -1)]


def _pick(up, low, c, border):
    """The point of an outline that belongs to each point of the border, by angle."""
    loop = np.vstack([up, low[::-1][1:-1]])
    half = np.ptp(loop, axis=0) / 2 + 1e-6
    half[1] = max(half[1], 0.4 * half[0])
    # Corner to corner: angles are measured on the open shape so that the points stay in order.
    a = np.unwrap(np.arctan2((loop[:, 1] - c[1]) / half[1], (loop[:, 0] - c[0]) / half[0]))
    return loop, a


def head(shut=(0, 0), wide=0.0, squint=0.0, jaw=0.0, smile=0.0, pout=0.0, puff=0.0):
    """shut has one number for the character's left eye and one for the right."""
    m = Mesh()
    a, s = np.meshgrid(ANG, ROWS)
    p = shell(a, s)
    front = np.cos(a) > 0.05
    x, z = p[..., 0], p[..., 2]
    p[..., 1] -= np.where(front, relief(x, z) * smooth(9.8, 9.2, s) * smooth(0.05, 0.35, np.cos(a)), 0)

    def expression(q):
        """Moves cheeks, jaw and corners of the mouth."""
        x, z = q[..., 0], q[..., 2]
        fr = smooth(-15, -35, q[..., 1])
        low = smooth(449, 440, z) * smooth(415, 431, z) * fr * smooth(34, 14, np.abs(x))
        q = q.copy()
        q[..., 2] -= jaw * 5.5 * low
        q[..., 1] += jaw * 2.0 * low
        q[..., 1] -= (puff * 2.5 + smile * 1.4) * bump(np.abs(x), z, 22, 456, 9, 7) * fr
        q[..., 2] += smile * 1.6 * bump(np.abs(x), z, 20, 457, 9, 8) * fr
        return q

    eye_cols = {+1: (MID + EYE_COLS[0], MID + EYE_COLS[1]), -1: (MID - EYE_COLS[1], MID - EYE_COLS[0])}
    mouth_cols = (MID + MOUTH_COLS[0], MID + MOUTH_COLS[1])

    def inside(v, u):
        if MR[0] <= v < MR[1] and mouth_cols[0] <= u < mouth_cols[1]:
            return True
        return ER[0] <= v < ER[1] and any(c[0] <= u < c[1] for c in eye_cols.values())

    used = np.ones(p.shape[:2], bool)
    for v in range(p.shape[0]):
        for u in range(p.shape[1]):
            if (ER[0] < v < ER[1] and any(c[0] < u < c[1] for c in eye_cols.values())) or \
                    (MR[0] < v < MR[1] and mouth_cols[0] < u < mouth_cols[1]):
                used[v, u] = False
    idx = np.full(p.shape[:2], -1)
    idx[used] = m.points(expression(p[used]))
    uv = np.stack([np.concatenate([ANG, [np.pi]]) [None].repeat(len(ROWS), 0) * 38, -np.r_[0, np.cumsum(np.linalg.norm(np.diff(p[:, MID], axis=0), axis=1))][:, None].repeat(len(ANG) + 1, 1)], -1)
    uv[:, -1, 0] = np.pi * 38
    m.sheet(idx, uv, SKIN, closed=True, flip=True, skip=inside)
    k = m.points([[0, 0, 550.2]])[0]
    n = len(ANG)
    for u in range(n):
        m.face([idx[0, u], idx[0, (u + 1) % n], k], [uv[0, u], uv[0, u + 1], uv[0, u] + [0, 6]], SKIN)

    def ring_uv(q):
        """UVs of points in a block, from the grid round it."""
        return np.stack([np.interp(np.abs(q[:, 0]), p[12, MID:MID + 13, 0], ANG[MID:MID + 13]) * 38 * np.sign(q[:, 0] + 1e-9),
                         np.interp(-q[:, 2], -p[:26, MID, 2], uv[:26, MID, 1])], -1)

    def fill(border, rings, mats):
        """Sews rings of points to the border of a block. border and rings run clockwise."""
        last, lastuv = np.array([idx[b] for b in border]), np.array([uv[b] for b in border])
        for q, mat in zip(rings, mats):
            i = m.points(q)
            t = ring_uv(q)
            for k in range(len(i)):
                j = (k + 1) % len(i)
                m.face([last[k], i[k], i[j], last[j]], [lastuv[k], t[k], t[j], lastuv[j]], mat)
            last, lastuv = i, t
        return last

    for side, lid in ((1, shut[0]), (-1, shut[1])):
        c = eye_cols[side]
        border = _border(ER, c)
        q = np.array([p[b] for b in border])
        q[:, 0] *= side
        up, low = lids(lid, wide, squint)
        ref_up, ref_low = lids()
        loop, ang = _pick(ref_up, ref_low, np.array([24.0, 473.8]), None)
        now = np.vstack([up, low[::-1][1:-1]])
        want = np.arctan2((q[:, 2] - 474.0) / 13.0, (q[:, 0] - 23.0) / 15.5)
        order = np.argsort(ang)
        full = np.r_[ang[order] - 2 * np.pi, ang[order], ang[order] + 2 * np.pi]
        rim = np.stack([np.interp(want, full, np.tile(now[order, i], 3)) for i in (0, 1)], -1)
        rings = []
        for t in (0.34, 0.62, 0.84, 1.0):
            xz = q[:, [0, 2]] * (1 - t) + rim * t
            skin = face_y(xz[:, 0], xz[:, 1])
            on = ball_y(xz[:, 0], xz[:, 1]) - 1.1
            y = skin + (on - skin) * smooth(0.25, 0.95, t)
            above = smooth(474, 480, q[:, 2])
            y += {0.62: 0.9, 0.84: -0.5}.get(t, 0) * above  # the fold over the lid
            y = np.minimum(y, on - 0.5 * (1 - t))
            rings.append(expression(np.stack([xz[:, 0] * side, y, xz[:, 1]], -1)))
        back = rings[-1].copy()
        back[:, 1] += 3.0
        fill(border, rings + [back], [SKIN] * 5)

    border = _border(MR, mouth_cols)
    q = np.array([p[b] for b in border])
    want = np.arctan2((q[:, 2] - 447.6) / 8.0, q[:, 0] / 11.0)
    w = 7.2 * (1 + 0.14 * smile - 0.28 * pout)
    ca, sa = np.cos(want), np.sin(want)
    line = 447.5 - 0.35 * (1 - (ca) ** 2) + (1.7 * smile + 0.25) * np.abs(ca) ** 2.5 - 0.2
    gap = -0.06 + pout * 1.1 + jaw * 0.1
    rim = np.stack([w * np.sign(ca) * np.abs(ca) ** 0.8, line + np.where(sa > 0, gap + 0.3 * jaw, -gap) * np.abs(sa) ** 0.7 * np.sign(sa) * np.sign(sa)], -1)
    rings = []
    for t in (0.4, 0.75, 1.0):
        xz = q[:, [0, 2]] * (1 - t) + rim * t
        y = face_y(xz[:, 0], xz[:, 1]) + (0.9 if t == 1 else 0) - 1.2 * pout * t
        r = expression(np.stack([xz[:, 0], y, xz[:, 1]], -1))
        if jaw:  # the lower lip goes with the jaw, the upper one stays
            drop = 5.2 * jaw * smooth(0.05, -0.45, sa) * t
            base = np.stack([xz[:, 0], y, xz[:, 1]], -1)
            r[:, 2] = r[:, 2] * (1 - t) + (base[:, 2] - drop * 1.0) * t
        rings.append(r)
    bag = []
    for d, grow in ((2.0, 1.0), (7, 1.15), (15, 1.0)):
        b = rings[-1].copy()
        c = b.mean(0)
        b = c + (b - c) * [grow, 1, 1]
        b[:, 2] = c[2] + (rings[-1][:, 2] - c[2]) + np.where(sa > 0, 1.0, -1.0) * min(d, 7) * 0.45 * np.abs(sa)
        b[:, 1] = rings[-1][:, 1] * 0.4 + c[1] * 0.6 + d
        bag.append(b)
    last = fill(border, rings + bag, [SKIN] * 3 + [MOUTH] * 3)
    m.cap(last, MOUTH, flip=False, dome=0)
    return m


def eyeball(r=BALL_R):
    """The white of the character's left eye: the front part of a ball."""
    m = Mesh()
    t, a = np.linspace(0.08, 1.15, 9), np.linspace(0, 2 * np.pi, 24, endpoint=False)
    d = np.array([[[np.sin(i) * np.cos(j), -np.cos(i), np.sin(i) * np.sin(j)] for j in a] for i in t])
    g = m.grid(BALL + r * d, closed=True, flip=True)
    m.cap(g[0], flip=False, dome=0.02)
    return m


def disc(rx, rz, lift, at=(0, 0), rings=5, n=24, dish=0.0, power=2.0):
    """A round patch on the eyeball. The tags run from 0 in the middle to 1 at its edge."""
    m = Mesh()
    t, a = np.linspace(0.12, 1, rings), np.linspace(0, 2 * np.pi, n, endpoint=False)
    rad = (np.abs(np.cos(a)) ** power + np.abs(np.sin(a)) ** power) ** (-1 / power)
    x = EYE[0] + at[0] + rx * t[:, None] * (np.cos(a) * rad)[None]
    z = EYE[1] + at[1] + rz * t[:, None] * (np.sin(a) * rad)[None]
    y = ball_y(x, z, BALL_R + lift) + dish * (1 - t[:, None] ** 2)
    uv = np.stack([np.cos(a), np.sin(a)], -1)[None] * t[:, None, None]
    uv = np.concatenate([uv, uv[:, :1]], 1) * 0.5 + 0.5
    g = m.grid(np.stack([x, y, z], -1), closed=True, flip=True, tag=np.repeat(t, n), uv=uv)
    m.cap(g[0], dome=0.0)
    for k in range(len(m.uv) - n, len(m.uv)):
        m.uv[k] = np.array([uv[0, (k - len(m.uv) + n)], uv[0, (k - len(m.uv) + n) + 1], [0.5, 0.5]])
    return m


def lashes(shut=0.0, wide=0.0, squint=0.0):
    """The dark edge of the upper lid with a wing at the outer corner, and a thin one below."""
    m = Mesh()
    up, low = lids(shut, wide, squint)

    def strip(edge, thick, off, n):
        e = edge[np.linspace(0, len(edge) - 1, n).astype(int)]
        t = np.linspace(0, 1, n)
        d = np.gradient(e, axis=0)
        nrm = unit(np.stack([-d[:, 1], d[:, 0]], -1)) * off
        h = thick(t)[:, None]
        rows = [e - nrm * 0.35, e + nrm * h * 0.55, e + nrm * h]
        y = [np.minimum(ball_y(r[:, 0], r[:, 1]) - 1.1, face_y(r[:, 0], r[:, 1])) + 0.7 for r in rows]
        lift = [0.6, 2.2, 1.1]
        front = np.stack([np.stack([r[:, 0], yy - l, r[:, 1]], -1) for r, yy, l in zip(rows, y, lift)])
        back = front[[2, 0]] + [0, 1.6, 0]
        m.grid(np.concatenate([front, back, front[:1]]), flip=off > 0)

    tip = up[-1] + [2.6, 1.5 - 1.5 * shut]
    top = np.vstack([up, tip])
    strip(top, lambda t: 0.5 + 2.9 * smooth(0, 0.35, t) * (1 - 0.9 * smooth(0.8, 1, t)), 1, 16)
    strip(low[20:], lambda t: 0.15 + 0.6 * smooth(0.0, 0.8, t) * smooth(1.05, 0.85, t), -1, 8)
    return m


def brow(lift=0.0, tilt=0.0):
    """The character's left eyebrow. tilt above 0 is angry, below 0 sad."""
    m = Mesh()
    k = np.array([[10.6, 490.6], [14, 492.2], [20, 494.0], [27, 493.2], [33.5, 489.2]])
    p = spline(k, 12)
    t = np.linspace(0, 1, 12)
    p[:, 1] += 3.2 * lift * (0.6 + 0.4 * np.sin(t * np.pi)) - 3.4 * tilt * (1 - t) + 1.2 * tilt * t
    p[:, 0] -= 1.2 * max(tilt, 0) * (1 - t)
    y = face_y(p[:, 0], p[:, 1])
    path = np.stack([p[:, 0], y - 0.4, p[:, 1]], -1)
    r = 1.9 * smooth(-0.12, 0.2, t) * (1 - 0.86 * smooth(0.45, 1, t))
    ring = tube(path, r, 6, up=(0, -1, 0), flat=0.5)
    m.rod(ring[:, ::-1], dome=0.2)
    return m


def ear():
    """The character's left ear, as rings from its hollow to its edge and round to the back."""
    m = Mesh()
    n = 22
    a = np.linspace(0, 2 * np.pi, n, endpoint=False)
    edge = spline(np.array([[13.5, 0.5], [12.6, 9], [7, 15.6], [-0.5, 15.6], [-5.2, 9], [-6.2, 1], [-6.6, -7], [-5.8, -13.5], [-1.5, -16.6], [4.5, -13.6], [10.5, -7.5]]),
                  at=np.arange(n) / n, closed=True)
    c = np.array([-0.5, -1.0])
    front = np.cos(np.arctan2(edge[:, 1], edge[:, 0]) - np.pi)  # 1 where the ear meets the face
    # share of the way to the edge, how far it stands out
    prof = [(0.12, -1.0), (0.32, -1.2), (0.5, 0.6), (0.62, 1.4), (0.75, 0.0), (0.88, 1.5), (1.0, 1.3), (1.05, -0.4), (0.98, -2.2), (0.7, -4.5), (0.55, -9)]
    rows = []
    for k, (t, h) in enumerate(prof):
        e = c + (edge - c) * t
        if 2 <= k <= 5:
            h = h * (1 - 0.8 * smooth(0.2, 0.9, front)) + 0.4 * smooth(0.2, 0.9, front)
        # The ear stands off the head, more at its back and top.
        out = 47.0 + 0.30 * (e[:, 0] + 6) + 0.10 * e[:, 1] + h
        rows.append(np.stack([out, 4.2 + e[:, 0] - 0.06 * e[:, 1], 470.5 + e[:, 1]], -1))
    g = m.grid(np.array(rows), closed=True, flip=True, tag=np.repeat(np.linspace(0, 1, len(prof)), n))
    m.cap(g[0], dome=0.0)
    return m


def teeth_and_tongue():
    m = Mesh()
    a = np.linspace(-1.0, 1.0, 11)
    arc = np.stack([6.8 * np.sin(a), -53 + 7 * (1 - np.cos(a)), np.full(11, 449.6)], -1)
    m.cloth(np.stack([arc, arc - [0, 0, 2.6]]), 1.0, 0, flip=True)
    t = spline([[0, -38, 444], [0, -45, 445.2], [0, -51, 443.6]], 6)
    m.rod(tube(t, [3.2, 4.4, 4.8, 4.4, 3.4, 1.6], 10, flat=0.42), 1, dome=0.8)
    return m
