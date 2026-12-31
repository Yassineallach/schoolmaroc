"""Workshop for whole-body costumes: shapes, paint, contact shading, bones that swing, export.

A costume shares the body, arms, feet, bones and clips of the dinosaur (dino_skin.py) and adds its own shapes. All
coordinates are the dinosaur's reference pixels: X = the character's left, D = forward, Z = up, 470 px = 1 m.
Every piece brings its own UVs, so its paint is a function of the place on the body and stays sharp in every size.

Texture: RGB = colour with contact shading, A = 1 where the player's costume colour goes.
Vertex colour: R = glossy, G = skin (takes the colour of the player's own body). Both can be a function of the place.
"""
import math
import os

import bpy
import numpy as np

import dino_skin as ds
import mascot_rig as rig
import orange_mascot as om

S = ds.S
A = lambda *v: np.array(v, float)
ROUND = 160.0                    # px round the body per radian, see _spots()
LIGHT = 0.62                     # triangles of the light model, on top of each piece's own share


def lin(h):
    c = np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)]) / 255.0
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def unit(v):
    v = np.asarray(v, float)
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)


# ------------------------------------------------------------------ paint
class Coat:
    """Colours of a set of points; lay() puts one more layer on top."""

    def __init__(self, n, base, suit=False):
        self.rgb = np.repeat(lin(base)[None], n, 0)
        self.a = np.full(n, 1.0 if suit else 0.0)

    def lay(self, d, col, suit=False, soft=1.2):
        """Paints where d < 0 (d in pixels); `soft` is the width of the edge."""
        k = np.clip(0.5 - np.asarray(d, float) / soft, 0, 1)
        c = lin(col) if isinstance(col, str) else np.asarray(col, float)
        self.rgb = self.rgb * (1 - k[:, None]) + c * k[:, None]
        self.a = self.a * (1 - k) + (1.0 if suit else 0.0) * k
        return self

    def tint(self, k, col):
        """Blends towards a colour without changing what belongs to the suit."""
        k = np.clip(k, 0, 1)[:, None]
        self.rgb = self.rgb * (1 - k) + lin(col) * k
        return self


def plain(col, suit=False):
    return lambda P, u, v: Coat(len(P), col, suit)


# Numbers as on a jersey: strokes with cut corners in a box 2 wide and 4 high.
_O = [(-1, -1.45), (-0.5, -2), (0.5, -2), (1, -1.45), (1, 1.45), (0.5, 2), (-0.5, 2), (-1, 1.45), (-1, -1.45)]
DIGITS = {
    0: [_O], 1: [[(-0.55, 1.35), (0.1, 2), (0.1, -2)], [(-0.6, -2), (0.8, -2)]],
    2: [[(-1, 1.2), (-1, 1.45), (-0.5, 2), (0.5, 2), (1, 1.45), (1, 0.5), (-1, -1.35), (-1, -2), (1, -2)]],
    3: [[(-1, 1.45), (-0.5, 2), (0.5, 2), (1, 1.45), (1, 0.45), (0.55, 0), (-0.25, 0)], [(0.55, 0), (1, -0.45), (1, -1.45), (0.5, -2), (-0.5, -2), (-1, -1.45)]],
    4: [[(0.45, -2), (0.45, 2), (-1.05, -0.75), (1.1, -0.75)]],
    5: [[(1, 2), (-1, 2), (-1, 0.35), (0.5, 0.35), (1, -0.15), (1, -1.45), (0.5, -2), (-0.5, -2), (-1, -1.45)]],
    7: [[(-1, 2), (1, 2), (-0.25, -2)]],
    8: [[(-0.55, 0), (-1, 0.45), (-1, 1.45), (-0.5, 2), (0.5, 2), (1, 1.45), (1, 0.45), (0.55, 0), (-0.55, 0), (-1, -0.45), (-1, -1.45), (-0.5, -2), (0.5, -2), (1, -1.45), (1, -0.45), (0.55, 0)]],
}


def number(x, y, text, size, fat=0.40, slant=0.16):
    """Distance to the outline of a number in the middle of the plane (x, y); size = its height."""
    k = size / (4.0 + 2 * fat)
    y = np.asarray(y, float) / k
    x = np.asarray(x, float) / k - slant * y
    out = np.full(len(x), 99.0)
    for i, ch in enumerate(str(text)):
        at = (i - (len(str(text)) - 1) / 2.0) * (2.55 + 2 * fat)
        for line in DIGITS[int(ch)]:
            for a, b in zip(line, line[1:]):
                a, b = A(*a), A(*b)
                e = b - a
                t = np.clip(((x - at - a[0]) * e[0] + (y - a[1]) * e[1]) / (e @ e), 0, 1)
                out = np.minimum(out, np.hypot(x - at - a[0] - t * e[0], y - a[1] - t * e[1]) - fat)
    return out * k


def star(x, y, r, inner=0.44, n=5):
    """Distance (roughly) to a star with straight edges, one point up."""
    w = math.pi / n
    a = np.abs((np.arctan2(x, y) + w) % (2 * w) - w)
    edge = r * inner * math.sin(w) / (np.sin(a) + inner * np.sin(w - a))
    return (np.hypot(x, y) - edge) * 0.7


def ball_d(P, c, r):
    return np.linalg.norm(P - np.asarray(c, float), axis=1) - r


# ------------------------------------------------------------------ pieces
class Piece:
    def __init__(self, name, P, faces, uvf, size, bone, paint, gloss=0.0, skin=0.0, limb=False, keep=0.25, tex=1.0):
        # cut into triangles here, so that the paint and the game agree on how every face bends
        cut = [(k, t) for k, f in enumerate(faces) for t in (((0, 1, 2), (0, 2, 3)) if len(f) == 4 else ((0, 1, 2),))]
        uvf = [np.asarray(uvf[k], float)[list(t)] for k, t in cut]
        self.name, self.P, self.faces, self.uvf = name, np.asarray(P, float), [[faces[k][i] for i in t] for k, t in cut], uvf
        self.size, self.bone, self.paint = size, bone, paint
        self.gloss, self.skin, self.limb, self.keep, self.tex = gloss, skin, limb, keep, tex
        self.twin = None

    def weights(self):
        n = len(self.P)
        b = self.bone
        if callable(b):
            b = b(self.P)
        return {b: np.ones(n)} if isinstance(b, str) else b


def flip_side(n):
    return n[:-1] + "R" if n.endswith(".L") else n.replace(".L.", ".R.")


class Costume:
    def __init__(self, name, shape):
        self.name, self.f, self.pieces, self.bones = name, shape, [], []

    # -------------------------------------------------------------- bookkeeping
    def add(self, name, P, faces, uvf, size, bone, paint, both=False, like=None, **kw):
        """both = mirrored to the right as well; like = takes its picture from an earlier piece of the same make."""
        a = Piece(name + (".L" if both else ""), P, faces, uvf, size, bone, paint, **kw)
        if like and like != a.name:
            a.twin = next(p for p in self.pieces if p.name == like)
        self.pieces.append(a)
        if both:
            w = {flip_side(k): v for k, v in a.weights().items()}
            b = Piece(name + ".R", a.P * [-1, 1, 1], [q[::-1] for q in faces], [q[::-1] for q in uvf], size, w, paint, **kw)
            b.twin = a.twin or a
            self.pieces.append(b)
        return a

    def bone(self, name, head, tail, parent, both=False):
        """`sw_` bones swing by themselves in the game."""
        self.bones.append((name, A(*head), A(*tail), parent))
        if both:
            self.bones.append((flip_side(name), A(*head) * [-1, 1, 1], A(*tail) * [-1, 1, 1], flip_side(parent)))

    def at(self, x, z, back=False, h=0.0):
        """Point and normal on the body, seen from the front (or from behind)."""
        f = self.f if not back else (lambda p: self.f(p * [1, -1, 1]))
        p = ds.lift([x], [z], f)[0]
        if back:
            p = p * [1, -1, 1]
        n = ds.normals(p[None], self.f)[0]
        return p + n * h, n

    def out(self, az, z, h=0.0, f=None):
        """Point and normal on the body at an angle (degrees, 0 = front, 90 = the left) and a height."""
        a = math.radians(az)
        f = f or self.f
        p = ds.ray(np.array([[0.0, 0.0, z]]), np.array([[math.sin(a), math.cos(a), 0.0]]), f)[0]
        n = ds.normals(p[None], f)[0]
        return p + n * h, n

    # -------------------------------------------------------------- shapes
    def ball(self, name, c, r, bone, paint, axis=None, taper=0.0, n=8, hidden=None, up=(0, 0, 1), **kw):
        """Ellipsoid. `axis` = direction of its third radius, taper narrows that end, `hidden` = where nobody looks."""
        p, q, _ = om.cube_sphere(n)
        p, q = unit(p), [f[::-1] for f in q]                 # D = -Y turns everything inside out
        r = np.broadcast_to(np.asarray(r, float), 3)
        w = 1 - taper * p[:, 2:3]
        v = np.c_[p[:, :2] * w, p[:, 2:]] * r
        if axis is not None:
            v = v @ ds.basis(axis, up).T
        c = np.asarray(c, float)
        if hidden is None:
            hidden = A(0, 0, 300) - c
        uvf, size = peel(v, q, hidden)
        return self.add(name, v + c, q, uvf, size * r.mean(), bone, paint, **kw)

    def tube(self, name, pts, radii, bone, paint, n=14, m=28, ends=(0.06, 0.06), flat=1.0, up=(0, 0, 1), **kw):
        """Round tube along a smooth curve; u runs round it (0.5 = the `up` side), v along it."""
        c, r = spline(pts, m + 1), np.interp(np.linspace(0, 1, m + 1), np.linspace(0, 1, len(radii)), radii)
        t = np.linspace(0, 1, m + 1)
        for e, k in ((ends[0], t), (ends[1], 1 - t)):
            if e > 0:
                r = r * np.sqrt(np.clip(1 - np.clip(1 - k / e, 0, 1) ** 2, 0, 1))
        T = unit(np.gradient(c, axis=0))
        s = unit(np.cross(T[0], up) if abs(T[0] @ unit(np.asarray(up, float))) < 0.95 else np.cross(T[0], (0, 1, 0.1)))
        side = [s]
        for k in range(1, m + 1):
            s = unit(s - T[k] * (s @ T[k]))
            side.append(s)
        side = np.array(side)
        top = np.cross(side, T)
        a = np.arange(n) * 2 * math.pi / n
        rings = [c[k] + r[k] * (np.outer(-np.sin(a), side[k]) + flat * np.outer(-np.cos(a), top[k])) for k in range(m + 1)]
        P, F, UV = rows(rings, closed=(ends[0] > 0, ends[1] > 0), ctr=(c[0], c[-1]))
        ln = np.linalg.norm(np.diff(c, axis=0), axis=1).sum()
        if callable(bone):
            bone = bone(np.clip(((P[:, None] - c[None]) ** 2).sum(2).argmin(1) / m, 0, 1))
        return self.add(name, P, F, UV, A(2 * math.pi * max(radii) * 0.8, ln), bone, paint, **kw)

    def lathe(self, name, prof, bone, paint, c=(0, 0, 0), axis=None, n=48, m=40, wave=None, up=(0, 0, 1), sx=1.0, sd=1.0, **kw):
        """Turned shape: prof = [(radius, height)]; u runs round it (0.5 = front), v along the profile."""
        q = spline([(a, 0, b) for a, b in prof], m + 1)[:, [0, 2]]
        q[:, 0] = np.maximum(q[:, 0], 0)
        a = np.arange(n) * 2 * math.pi / n - math.pi
        rings = []
        for k, (r, z) in enumerate(q):
            w = 1.0 if wave is None else wave(a, k / m)
            rings.append(np.stack([np.sin(a) * r * w * sx, np.cos(a) * r * w * sd, np.full(n, z)], 1))
        P, F, UV = rows(rings, closed=(prof[0][0] < 1, prof[-1][0] < 1), ctr=(A(0, 0, q[0, 1]), A(0, 0, q[-1, 1])))
        if axis is not None:
            P = P @ ds.basis(axis, up).T
        ln = np.linalg.norm(np.diff(q, axis=0), axis=1).sum()
        return self.add(name, P + np.asarray(c, float), F, UV, A(2 * math.pi * q[:, 0].max() * 0.8, ln), bone, paint, **kw)

    def puff(self, name, line, thick, o, e1, e2, bone, paint, k=6, n=44, bend=0.0, smooth=True, sharp=2.2, flat=False, mid=None, **kw):
        """Stuffed shape from an outline in the plane (e1, e2) through o. Both sides carry the same picture.
        paint gets u, v = the place in the outline's own coordinates."""
        line = np.asarray(line, float)
        e1, e2 = unit(e1), np.asarray(e2, float)
        e2 = unit(e2 - e1 * (e1 @ e2))
        nn = np.cross(e1, e2)
        c = (line.max(0) + line.min(0)) / 2 if mid is None else A(*mid)
        d = np.r_[line, line[:1]]
        if smooth:
            d = spline(np.c_[d, np.zeros(len(d))], 40 * len(line) + 1, loop=True)[:, :2]
        else:
            d = np.concatenate([np.linspace(d[i], d[i + 1], 40, endpoint=False) for i in range(len(line))])
        # rays from the middle to the outline
        q = d - c
        th = np.unwrap(np.arctan2(q[:, 1], q[:, 0]))
        if th[-1] < th[0]:
            th, q = th[::-1], q[::-1]
        rr = np.hypot(q[:, 0], q[:, 1])
        o_ = np.argsort(th)
        s = np.r_[0, np.cumsum(np.hypot(*np.diff(q[o_], axis=0).T))]
        a = np.interp(np.linspace(0, s[-1], n + 1)[:-1], s, th[o_])
        R = np.interp(a, np.r_[th[o_] - 2 * math.pi, th[o_], th[o_] + 2 * math.pi], np.r_[rr[o_], rr[o_], rr[o_]])
        rim = np.stack([np.cos(a), np.sin(a)], 1) * R[:, None]
        rad = np.sin(np.linspace(0, 1, k + 1) * math.pi / 2)
        P, Q, F = [], [], []
        for sgn in (1, -1):
            for j, x in enumerate(rad):
                if sgn < 0 and j == k:
                    continue
                h = (thick * (1 - x ** sharp) ** 0.5 if not (flat and sgn < 0) else 0.0) * sgn
                pts = rim * x if j else rim[:1] * 0
                P += [np.r_[p, h] for p in pts]
        P = np.array(P)
        front = lambda j, i: 0 if j == 0 else 1 + (j - 1) * n + i % n
        off = 1 + k * n
        backv = lambda j, i: front(j, i) if j == k else (off if j == 0 else off + 1 + (j - 1) * n + i % n)
        for g, rev in ((front, False), (backv, True)):
            for j in range(k):
                for i in range(n):
                    f = [g(j, i), g(j + 1, i), g(j + 1, i + 1)] + ([g(j, i + 1)] if j else [])
                    F.append(f[::-1] if rev else f)
        lo, hi = d.min(0), d.max(0)
        uv = (P[:, :2] + c - lo) / (hi - lo)
        W = np.asarray(o, float) + np.outer(P[:, 0] + c[0], e1) + np.outer(P[:, 1] + c[1], e2)
        W += np.outer(P[:, 2] + bend * ((P[:, 0] + c[0]) / 100.0) ** 2, nn)
        F = outward(W, F)
        p = lambda X, u, v: paint(X, lo[0] + u * (hi - lo)[0], lo[1] + v * (hi - lo)[1])
        return self.add(name, W, F, [uv[f] for f in F], (hi - lo), bone, p, **kw)

    # -------------------------------------------------------------- what lies on the body
    def _spots(self, x, y, c, d, r, up, f):
        """Places and normals on a surface. Without `c`: x = way round the body (0 = front, to its left), y = height.
        With `c`: seen from that point in the direction `d`, x and y are the way to the side at the distance `r`."""
        x, y = np.asarray(x, float), np.asarray(y, float)
        if c is None:
            a = x / ROUND
            P = ds.ray(np.stack([0 * y, 0 * y, y], 1), np.stack([np.sin(a), np.cos(a), 0 * a], 1), f)
        else:
            B = ds.basis(d, up)
            P = ds.ray(np.repeat(A(*c)[None], len(x), 0), B[:, 2] * r + np.outer(x, B[:, 0]) + np.outer(y, B[:, 1]), f)
        return P, ds.normals(P, f)

    def plate(self, name, line, thick, bone=None, paint=None, c=None, d=(0, 1, 0), r=150.0, up=(0, 0, 1), f=None, k=5, n=44, smooth=True, sharp=5.0,
              lift=0.0, hollow=0.0, mid=None, **kw):
        """A pad or a panel that follows the body. `line` = outline, see _spots(); lift = how far it stands off,
        hollow = how much deeper its middle is than its edge. paint gets the outline's own coordinates as u, v."""
        line = np.asarray(line, float)
        m0 = (line.max(0) + line.min(0)) / 2 if mid is None else A(*mid)
        q = np.r_[line, line[:1]]
        if smooth:
            q = spline(np.c_[q, np.zeros(len(q))], 40 * len(line) + 1, loop=True)[:, :2]
            q = q[np.linspace(0, len(q) - 1, n + 1).round().astype(int)[:-1]]
        else:
            ln = np.r_[0, np.cumsum(np.hypot(*np.diff(q, axis=0).T))]
            t = np.linspace(0, ln[-1], n + 1)[:-1]
            for v in ln[:-1]:                                # every corner gets a point of its own
                t[np.abs(t - v).argmin()] = v
            q = np.stack([np.interp(t, ln, q[:, i]) for i in (0, 1)], 1)
        f = f or self.f
        rad = np.r_[np.linspace(0, 1, k) * 0.93, 1.0, 1.0]
        high = np.r_[thick * np.clip(1 - np.linspace(0, 0.93, k) ** sharp, 0, 1) ** 0.5, thick * 0.12, -3.0 - lift]
        high[:k] -= hollow * (1 - rad[:k] ** 2)
        F2 = np.concatenate([m0[None]] + [m0 + (q - m0) * x for x in rad[1:]])
        P, N = self._spots(F2[:, 0], F2[:, 1], c, d, r, up, f)
        h = np.r_[high[0], np.repeat(high[1:], n)] + lift
        P = P + N * h[:, None]
        at = lambda j, i: 0 if j == 0 else 1 + (j - 1) * n + i % n
        F = [[at(j, i), at(j + 1, i), at(j + 1, i + 1)] + ([at(j, i + 1)] if j else []) for j in range(len(rad) - 1) for i in range(n)]
        t = sum(np.dot(np.cross(P[a[1]] - P[a[0]], P[a[2]] - P[a[0]]), N[a[0]]) for a in F[:n * 3])
        F = [a[::-1] for a in F] if t > 0 else F
        lo, hi = q.min(0), q.max(0)
        uv = (F2 - lo) / (hi - lo)
        go = lambda X, u, v: (paint or plain("ffffff"))(X, lo[0] + u * (hi - lo)[0], lo[1] + v * (hi - lo)[1])
        return self.add(name, P, F, [uv[a] for a in F], hi - lo, bone or ds.column_weights, go, **kw)

    def strap(self, name, path, w, h, bone=None, paint=None, c=None, d=(0, 1, 0), r=150.0, up=(0, 0, 1), f=None, m=40, loop=False, lift=0.0, rnd=0.16, **kw):
        """A band that lies on the body along a path, see _spots(). w = half its width, h = how thick it is. paint gets u = across
        (0 to 1) and v = along (0 to 1)."""
        q = np.asarray(path, float)
        if loop and c is None:                               # once round the body: the way goes on past the last point
            on = A(2 * math.pi * ROUND, 0)
            q = spline(np.c_[np.r_[q[-1:] - on, q, q[:2] + on], np.zeros(len(q) + 3)], 100 * m)[:, :2]
            a, b = (np.hypot(*(q - e).T).argmin() for e in (np.asarray(path[0], float), np.asarray(path[0], float) + on))
            q = q[np.linspace(a, b, m + 1).round().astype(int)]
        else:
            q = spline(np.c_[np.r_[q, q[:1]] if loop else q, np.zeros(len(q) + loop)], m + 1, loop=loop)[:, :2]
        P, N = self._spots(q[:, 0], q[:, 1], c, d, r, up, f or self.f)
        if loop:
            P[-1], N[-1] = P[0], N[0]
        T = np.gradient(P, axis=0)
        if loop:
            T[0] = T[-1] = P[1] - P[-2]
        T = unit(T)
        B = unit(np.cross(T, N))
        w = np.interp(np.linspace(0, 1, m + 1), np.linspace(0, 1, len(np.atleast_1d(w))), np.atleast_1d(w)) if np.ndim(w) else np.full(m + 1, float(w))
        prof = [(-1.0, -0.45), (-1.0, 0.55), (-1 + rnd, 1.0), (0.0, 1.06), (1 - rnd, 1.0), (1.0, 0.55), (1.0, -0.45)]
        rows_ = [P + B * (w * a)[:, None] + N * (h * b + lift) for a, b in prof]
        V = np.stack(rows_, 1).reshape(-1, 3)
        g = len(prof)
        us = np.r_[0, np.cumsum([math.hypot((b[0] - a[0]) * np.mean(w), (b[1] - a[1]) * h) for a, b in zip(prof, prof[1:])])]
        us /= us[-1]
        F, UV = [], []
        for i in range(m):
            for j in range(g - 1):
                F.append([i * g + j, i * g + j + 1, (i + 1) * g + j + 1, (i + 1) * g + j])
                UV.append(np.array([[us[j], i / m], [us[j + 1], i / m], [us[j + 1], (i + 1) / m], [us[j], (i + 1) / m]]))
        t = sum(np.dot(np.cross(V[a[1]] - V[a[0]], V[a[2]] - V[a[0]]), N[a[0] // g]) for a in F)
        if t > 0:
            F, UV = [a[::-1] for a in F], [a[::-1] for a in UV]
        if not loop:                                         # close both ends
            for i, rev in ((0, False), (m, True)):
                a = [i * g + j for j in range(g)]
                for j in range(1, g - 1):
                    F.append([a[0], a[j], a[j + 1]][::-1 if rev else 1])
                    UV.append(np.repeat([[0.5, i / m]], 3, 0))
        ln = np.linalg.norm(np.diff(P, axis=0), axis=1).sum()
        return self.add(name, V, F, UV, A(2 * np.mean(w) + 2 * h, ln), bone or ds.column_weights, paint or plain("ffffff"), **kw)

    def cuff(self, name, t, w, h, paint, both=True, **kw):
        """A band round the arm; t = the place between the shoulder (0) and the hand (1)."""
        ab = unit(ds.ARM_H - ds.ARM_A)
        c = ds.ARM_A + (ds.ARM_H - ds.ARM_A) * t
        a = np.linspace(0, 2 * math.pi, 25)[:-1]
        B = ds.basis(ab)
        P = ds.ray(np.repeat(c[None], 24, 0), np.outer(np.cos(a), B[:, 0]) + np.outer(np.sin(a), B[:, 1]), ds.arm_f, 120.0)
        out = unit(P - c)
        prof = [(-1.0, -0.5), (-0.92, 0.7), (-0.4, 1.0), (0.4, 1.0), (0.92, 0.7), (1.0, -0.5)]
        V = np.stack([P + ab * (w * x) + out * (h * y) for x, y in prof], 1).reshape(-1, 3)
        g, F, UV = len(prof), [], []
        for i in range(24):
            j2 = (i + 1) % 24
            for j in range(g - 1):
                F.append([i * g + j, i * g + j + 1, j2 * g + j + 1, j2 * g + j])
                UV.append(np.array([[i, j / (g - 1) * 24], [i, (j + 1) / (g - 1) * 24], [i + 1, (j + 1) / (g - 1) * 24], [i + 1, j / (g - 1) * 24]]) / 24)
        s = sum(np.dot(np.cross(V[a[1]] - V[a[0]], V[a[2]] - V[a[0]]), out[a[0] // g]) for a in F)
        if s > 0:
            F, UV = [a[::-1] for a in F], [a[::-1] for a in UV]
        k = {b + ".L": v for b, v in ds.arm_weights(V).items()}
        return self.add(name, V, F, UV, A(300, 2 * w + 2 * h), k, paint, both=both, limb=True, **kw)

    # -------------------------------------------------------------- the shared body
    def body(self, paint, n=26, gloss=0.0, skin=0.0, **kw):
        c = A(0, 0, 285)
        p, q, _ = om.cube_sphere(n)
        q = [f[::-1] for f in q]
        P = ds.ray(np.repeat(c[None], len(p), 0), unit(p), self.f)
        mean = ds.averager(ds.neighbours(len(P), q))
        for _ in range(30):
            P = ds.project(P + 0.5 * (mean(P) - P), self.f, 2)
        P = ds.project(P, self.f, 4)
        # the picture is spread by the way along the surface, so the head gets as many pixels as the belly
        t = np.linspace(0, math.pi, 200)
        line = ds.ray(np.repeat(c[None], 200, 0), np.stack([np.sin(t), 0 * t, np.cos(t)], 1), self.f)
        arc = np.r_[0, np.cumsum(np.linalg.norm(np.diff(line, axis=0), axis=1))]
        uvf, _ = peel(unit(p), q, A(0, 0, -1), lambda th: np.interp(th, t, arc / arc[-1]) * math.pi)
        # opening for the face: what lies inside goes, the edge moves under the rim
        side = (np.abs(P[:, 0]) / 121.0) ** 2.6 + (np.abs(P[:, 2] - ds.FACE_Z) / 85.0) ** 2.6
        inside = (P[:, 1] > 20) & (side < 0.97)
        keep = [i for i, f in enumerate(q) if not inside[f].all()]
        used = np.unique([v for i in keep for v in q[i]])
        m = inside & np.isin(np.arange(len(P)), used)
        g = (0.97 / np.maximum(side[m], 1e-6)) ** (1 / 2.6)
        P[m] = ds.lift(P[m, 0] * g, ds.FACE_Z + (P[m, 2] - ds.FACE_Z) * g, self.f)
        to = np.full(len(P), -1)
        to[used] = np.arange(len(used))
        return self.add("Body", P[used], [[int(to[v]) for v in q[i]] for i in keep], [uvf[i] for i in keep], A(1, 1) * arc[-1] * 1.75, ds.column_weights, paint,
                        gloss=gloss, skin=skin, keep=kw.pop("keep", 0.36), **kw)

    def window(self, col, r=13.0, hw=121.0, hh=85.0, gloss=0.0, paint=None, n=56, proud=2.0, lip=None):
        """Opening for the face with a stuffed rim, the face itself and its eyes."""
        q = ds.superellipse(n, hw, hh, ds.FACE_Z, 2.6)
        P = ds.lift(q[:, 0], q[:, 1], self.f)
        for _ in range(4):
            P[:, 1] = P[:, 1] * 0.5 + 0.25 * (np.roll(P[:, 1], 1) + np.roll(P[:, 1], -1))
        N = ds.normals(P, self.f)
        P = P + N * proud
        T = unit(np.roll(P, -1, 0) - np.roll(P, 1, 0))
        N = unit(N - T * (N * T).sum(1)[:, None])
        B = np.cross(T, N)
        m = 12
        a = np.arange(m) * 2 * math.pi / m
        rings = [P + r * (math.cos(t) * N + math.sin(t) * B) for t in a]
        V = np.concatenate(rings)
        F, UV = [], []
        for j in range(m):
            for i in range(n):
                j2, i2 = (j + 1) % m, (i + 1) % n
                F.append([j * n + i, j * n + i2, j2 * n + i2, j2 * n + i])
                UV.append(np.array([[i / n, j / m], [(i + 1) / n, j / m], [(i + 1) / n, (j + 1) / m], [i / n, (j + 1) / m]]))
        self.rim = P, N
        self.add("Rim", V, outward(V, F, ring=P, k=n), UV, A(660, 2 * math.pi * r), "head", paint or plain(col), gloss=gloss, keep=0.34)
        # from the rim back to the face
        k = np.array([0, 0, ds.FACE_Z])
        deep = ds.lift(q[:, 0], q[:, 1], ds.torso)[:, 1] - 9
        back = np.stack([q[:, 0], np.minimum(P[:, 1] - 2, deep), q[:, 1]], 1)
        w = [P - N * proud, (P + back) / 2, back]
        V = np.concatenate([(x - k) * [t, 1, t] + k for x, t in zip(w, (1.0, 0.985, 0.985))])
        F = [[j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i] for j in range(2) for i in range(n)]
        UV = [np.array([[i / n, j / 2], [(i + 1) / n, j / 2], [(i + 1) / n, (j + 1) / 2], [i / n, (j + 1) / 2]]) for j in range(2) for i in range(n)]
        t = sum(np.dot(np.cross(V[f[1]] - V[f[0]], V[f[2]] - V[f[0]]), (k - V[f[0]]) * [1, 0, 1]) for f in F)
        if t > 0:
            F, UV = [f[::-1] for f in F], [x[::-1] for x in UV]
        self.add("Lip", V, F, UV, A(400, 40), "head", plain(lip or col), keep=0.6)
        d, faces = ds.disc_grid(12)
        rr, t = np.linalg.norm(d, axis=1), np.arctan2(d[:, 0], d[:, 1])
        e = 2 / 2.6
        x = (hw + 3) * rr * np.sign(np.sin(t)) * np.abs(np.sin(t)) ** e
        z = ds.FACE_Z + (hh + 3) * rr * np.sign(np.cos(t)) * np.abs(np.cos(t)) ** e
        b = ds.lift(x, z, ds.torso)
        F = b + ds.normals(b, ds.torso) * 1.0
        self.add("Face", F, front_up(F, faces), [np.stack([d[f, 0], d[f, 1]], 1) * 0.5 + 0.5 for f in front_up(F, faces)], A(2 * hw, 2 * hh),
                 "head", plain("ff7a0a"), skin=1.0, keep=0.4)
        ex, ey, ez = 38.5, 24.2, 36.4
        d, faces = ds.disc_grid(10)
        k = len(d)
        loop = [i for i in range(10)] + [11 * j + 10 for j in range(10)] + [110 + i for i in range(10, 0, -1)] + [11 * j for j in range(10, 0, -1)]
        d2 = np.r_[d, d[loop]]
        rr = np.minimum(np.linalg.norm(d2, axis=1), 1.0)
        b = ds.lift(ex + d2[:, 0] * ey, 345.0 + d2[:, 1] * ez, ds.torso)
        nn = ds.normals(b, ds.torso).mean(0)
        h = 9.0 * (1 - rr ** 2) ** 0.62 + 2.0
        h[k:] = -6
        P = b + np.outer(h, nn)
        faces = faces + [[loop[i], k + i, k + (i + 1) % 40, loop[(i + 1) % 40]] for i in range(40)]
        F = front_up(P, faces, 60)
        c = b[:k].mean(0)
        self.eye = c, nn
        self.add("Eye", P, F, [d2[f] * 0.5 + 0.5 for f in F], A(50, 74), "eye.L", plain("15120f"), both=True, gloss=1.0, limb=True, keep=0.45)

    def arms(self, paint, **kw):
        p, q, _ = om.cube_sphere(11)
        q = [f[::-1] for f in q]
        P = ds.ray(np.repeat(ds.ARM_C[None], len(p), 0), unit(p), ds.arm_f, 160.0)
        mean = ds.averager(ds.neighbours(len(P), q))
        for _ in range(14):
            P = ds.project(P + 0.5 * (mean(P) - P), ds.arm_f, 3)
        uvf, size = peel(unit(p), q, A(-54, -33, 32))
        w = {b + ".L": v for b, v in ds.arm_weights(P).items()}
        self.add("Arm", P, q, uvf, size * 62, w, paint, both=True, limb=True, keep=kw.pop("keep", 0.34), **kw)

    def feet(self, paint, k=1.0, toes=None, **kw):
        p, q, _ = om.cube_sphere(9)
        p = unit(p)
        f, cx, cy = om.latitude(p)
        lat = (f - 0.5) * math.pi
        up = lat >= 0
        sup = lambda v, e: np.sign(v) * np.abs(v) ** e
        rad = np.where(up, np.cos(lat) ** 0.84, np.cos(lat) ** 0.62)
        hl = 63.0 * k
        z = np.where(up, 38.0 * k * sup(np.sin(lat), 0.95), 23.0 * sup(np.sin(lat), 0.80))
        r = (np.abs(cx) ** 2.2 + np.abs(cy) ** 2.2) ** (-1 / 2.2)
        x, d = 51.0 * k * rad * r * cx, -hl * rad * r * cy
        z = z - 6.0 * (d / hl) * (z > 0)
        a = math.radians(5)
        P = np.stack([77 + x * math.cos(a) + d * math.sin(a), -7 - x * math.sin(a) + d * math.cos(a), 23 + z], 1)
        F = outward(P, q)
        uvf, size = peel(p, F, A(0, 0.3, 1))
        self.add("Foot", P, F, uvf, size * 48, "foot.L", paint, both=True, keep=kw.pop("keep", 0.45), **kw)
        for i, (c, rr) in enumerate(ds.TOES if toes else []):
            self.ball("Toe%d" % i, c, rr, "foot.L", plain(toes), n=5, both=True, hidden=A(77, -7, 24) - A(*c), keep=0.4)

    def dot_eye(self, x, z, r, tall=1.0, white=None, d=0.4):
        """A small eye on the hood, with a glint."""
        p, n = self.at(x, z)
        if white:
            self.ball("HoodEyeWhite", p, A(1, 1, 0.75) * white, "head", plain("ffffff"), axis=n, both=True, gloss=1.0, keep=0.35)
            p = p + n * white * 0.55
        self.ball("HoodEye", p, (r, r * tall, r * d if white else r * 0.7), "head", plain("15120f"), axis=n, both=True, gloss=1.0, keep=0.35)
        g = p + n * (r * d if white else r * 0.62) + A(-0.32 * r, 0, 0.42 * r * tall)
        self.ball("HoodGlint", g, r * 0.26, "head", plain("ffffff"), n=4, both=True, gloss=1.0, keep=0.6)


# ------------------------------------------------------------------ geometry helpers
def spline(pts, n, loop=False):
    """Smooth curve through the points, evenly sampled."""
    p = np.asarray(pts, float)
    if len(p) == 2:
        return np.linspace(p[0], p[1], n)
    e = np.r_[p[-2:-1], p, p[1:2]] if loop else np.r_[2 * p[:1] - p[1:2], p, 2 * p[-1:] - p[-2:-1]]
    out = []
    for i in range(1, len(e) - 2):
        t = np.linspace(0, 1, 40, endpoint=False)[:, None]
        a, b, c, d = e[i - 1], e[i], e[i + 1], e[i + 2]
        out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3))
    q = np.concatenate(out + [p[-1:]])
    s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))]
    t = np.linspace(0, s[-1], n)
    return np.stack([np.interp(t, s, q[:, k]) for k in range(3)], 1)


def rows(rings, closed, ctr):
    """Rings of points -> mesh with strip UVs; closed ends get one point in the middle."""
    n, m = len(rings[0]), len(rings) - 1
    P, F, UV = [], [], []
    first = 1 if closed[0] else 0
    last = m - 1 if closed[1] else m
    if closed[0]:
        P.append(ctr[0][None])
    base = len(P)
    P += [rings[k] for k in range(first, last + 1)]
    P = np.concatenate(P + ([ctr[1][None]] if closed[1] else []))
    vid = lambda k, i: base + (k - first) * n + i % n
    for k in range(first, last):
        for i in range(n):
            F.append([vid(k, i), vid(k, i + 1), vid(k + 1, i + 1), vid(k + 1, i)])
            UV.append(np.array([[i, k], [i + 1, k], [i + 1, k + 1], [i, k + 1]]) / [n, m])
    for on, k, tip, kk in ((closed[0], first, 0, 0), (closed[1], last, len(P) - 1, m)):
        if on:
            for i in range(n):
                f, uv = [vid(k, i), vid(k, i + 1), tip], np.array([[i, k], [i + 1, k], [i + 0.5, kk]]) / [n, m]
                F.append(f if kk else f[::-1])
                UV.append(uv if kk else uv[::-1])
    G = outward(P, F)
    if G is not F:
        UV = [q[::-1] for q in UV]
    return P, G, UV


def outward(P, F, ring=None, k=0):
    """Counter-clockwise from outside in Blender's space (D = -Y makes the pixel space left-handed)."""
    s = 0.0
    c = P.mean(0)
    for f in F:
        a, b, d = P[f[0]], P[f[1]], P[f[2]]
        o = ring[f[0] % k] if ring is not None else c
        s += np.linalg.det(np.array([a - o, b - o, d - o])) if ring is None else np.dot(np.cross(b - a, d - a), (a + b + d) / 3 - o)
    return [f[::-1] for f in F] if s > 0 else F


def front_up(P, F, i=0):
    f = F[i]
    return F if np.cross(P[f[1]] - P[f[0]], P[f[2]] - P[f[0]])[1] < 0 else [g[::-1] for g in F]


def peel(v, F, hidden, spread=lambda th: th):
    """UVs of a ball-like shape: one round piece, opened on the side nobody sees. v = the directions on the ball the
    shape was made from, not on the shape itself: where that overhangs, the picture would fold over."""
    B = ds.basis(-np.asarray(hidden, float))
    d = unit(v @ B)
    th, az = spread(np.arccos(np.clip(d[:, 2], -1, 1))) / math.pi, np.arctan2(d[:, 1], d[:, 0])
    uv = 0.5 + 0.5 * th[:, None] * np.stack([np.cos(az), np.sin(az)], 1)
    out = []
    for f in F:
        q = uv[f]
        if np.ptp(q, axis=0).max() > 0.45:
            q = np.repeat(q[:1], len(q), 0)
        out.append(q)
    return out, A(2.2, 2.2)


# ------------------------------------------------------------------ atlas
def pack(items, margin):
    """Fills the picture from the bottom up along its skyline; returns the places and the largest scale that fits."""
    order = sorted(range(len(items)), key=lambda i: -max(items[i][1], items[i][0] * 0.6))

    def place(s):
        sky, out = [(0.0, 0.0)], {}                          # (x, height from here on)
        for i in order:
            w, h = items[i][0] * s + 2 * margin, items[i][1] * s + 2 * margin
            best = None
            for x, _ in sky:
                if x + w > 1:
                    continue
                y = max(b for k, (a, b) in enumerate(sky) if a < x + w - 1e-9 and (sky[k + 1][0] if k + 1 < len(sky) else 1.0) > x + 1e-9)
                if y + h <= 1 and (best is None or (y + h, x) < best[:2]):
                    best = (y + h, x, y)
            if best is None:
                return None
            t, x, y = best
            out[i] = (x + margin, y + margin, items[i][0] * s, items[i][1] * s)
            after = [b for a, b in sky if a <= x + w + 1e-9][-1]
            sky = [p for p in sky if p[0] < x - 1e-9] + [(x, t)] + ([(x + w, after)] if x + w < 1 - 1e-9 else []) + [p for p in sky if p[0] > x + w + 1e-9]
        return out
    lo, hi = 0.0, 0.02
    for _ in range(26):
        m = (lo + hi) / 2
        lo, hi = (m, hi) if place(m) else (lo, m)
    return place(lo), lo


def bake_image(objs, others, size, samples, graph):
    img = bpy.data.images.new("bake", size, size, alpha=False, float_buffer=True)
    img.colorspace_settings.name = "Non-Color"
    m = bpy.data.materials.new("bake")
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    out, em, tx = (nt.nodes.new("ShaderNode" + k) for k in ("OutputMaterial", "Emission", "TexImage"))
    tx.image = img
    nt.nodes.active = tx
    nt.links.new(graph(nt), em.inputs["Color"])
    nt.links.new(em.outputs[0], out.inputs["Surface"])
    sc = bpy.context.scene
    sc.render.engine, sc.cycles.samples, sc.cycles.use_denoising = "CYCLES", samples, False
    for ob in objs + others:
        ob.data.materials.clear()
        ob.data.materials.append(m)
    for ob in objs:
        for o in objs + others:
            o.hide_render = o != ob and o not in ob["with"]
        bpy.ops.object.select_all(action="DESELECT")
        ob.select_set(True)
        bpy.context.view_layer.objects.active = ob
        bpy.ops.object.bake(type="EMIT", margin=max(4, size // 170), margin_type="EXTEND", use_clear=False)
    px = np.empty(size * size * 4, np.float32)
    img.pixels.foreach_get(px)
    return px.reshape(size, size, 4)[..., :3]


def g_position(nt):
    return nt.nodes.new("ShaderNodeNewGeometry").outputs["Position"]


def g_shade(nt):
    c = nt.nodes.new("ShaderNodeCombineXYZ")
    for i, d in enumerate((0.045, 0.26)):
        ao = nt.nodes.new("ShaderNodeAmbientOcclusion")
        ao.samples = 8
        ao.inputs["Distance"].default_value = d
        nt.links.new(ao.outputs["AO"], c.inputs[i])
    return c.outputs[0]


def mesh_of(name, pieces, places=None):
    """One Blender mesh from several pieces."""
    P, F, UV, off = [], [], [], 0
    for p in pieces:
        P.append(ds.W(p.P))
        F += [[v + off for v in f] for f in p.faces]
        if places:
            x, y, w, h = places[p.twin.name if p.twin else p.name]
            UV += [q * [w, h] + [x, y] for q in p.uvf]
        off += len(p.P)
    P = np.concatenate(P)
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(v) for v in P], [], [list(map(int, f)) for f in F])
    me.shade_smooth()
    if places:
        me.uv_layers.new(name="Atlas").data.foreach_set("uv", np.concatenate(UV).astype(np.float32).ravel())
    col = me.color_attributes.new("Color", "FLOAT_COLOR", "POINT")
    c = np.concatenate([np.stack([np.broadcast_to(p.gloss(p.P) if callable(p.gloss) else p.gloss, len(p.P)),
                                  np.broadcast_to(p.skin(p.P) if callable(p.skin) else p.skin, len(p.P)).astype(float), np.zeros(len(p.P)), np.ones(len(p.P))], 1) for p in pieces])
    col.data.foreach_set("color", c.astype(np.float32).ravel())
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    off = 0
    for p in pieces:
        for b, w in p.weights().items():
            g = ob.vertex_groups.get(b) or ob.vertex_groups.new(name=b)
            for i in np.nonzero(np.asarray(w) > 1e-3)[0]:
                g.add([int(off + i)], float(w[i]), "REPLACE")
        off += len(p.P)
    return ob


def finish(cos, out, hq=2048):
    """Paints, shades and exports a costume: <name>_hq.glb, <name>_mobile.glb, <name>_hq.png, <name>_mobile.png."""
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    mine = [p for p in cos.pieces if p.twin is None]
    names = [p.name for p in cos.pieces]
    assert len(set(names)) == len(names), sorted(n for n in names if names.count(n) > 1)
    spots, scale = pack([np.asarray(p.size) * p.tex for p in mine], 0.004)
    places = {p.name: spots[i] for i, p in enumerate(mine)}
    main = mesh_of("main", [p for p in mine if not p.limb], places)
    limb = mesh_of("limb", [p for p in mine if p.limb], places)
    shade_r = mesh_of("shade_r", [p for p in cos.pieces if p.twin and not p.limb])
    main["with"], limb["with"] = [shade_r], []
    pos = bake_image([main, limb], [shade_r], hq, 1, g_position)
    sh = bake_image([main, limb], [shade_r], hq // 2, int(os.environ.get("BAKE", "16")), g_shade)
    k = np.array([1, 4, 6, 4, 1]) / 16.0
    for ax in (0, 1):
        sh = sum(w * np.roll(sh, i - 2, ax) for i, w in enumerate(k))
    sh = np.repeat(np.repeat(sh, 2, 0), 2, 1)
    sh = (sh + np.roll(sh, 1, 0) + np.roll(sh, 1, 1) + np.roll(np.roll(sh, 1, 0), 1, 1)) / 4
    gamma = 1 + 0.95 * (1 - np.clip(sh[..., 0], 0, 1)) + 0.5 * (1 - np.clip(sh[..., 1], 0, 1))
    img = np.zeros((hq, hq, 4), np.float32)
    img[..., :3] = 0.5
    pad = 0.004
    for p in mine:
        x, y, w, h = places[p.name]
        i0, i1, j0, j1 = (int(max(0, min(hq, v * hq))) for v in (x - pad, x + w + pad, y - pad, y + h + pad))
        jj, ii = np.mgrid[j0:j1, i0:i1]
        u, v = np.clip(((ii + 0.5) / hq - x) / w, 0, 1).ravel(), np.clip(((jj + 0.5) / hq - y) / h, 0, 1).ravel()
        Q = pos[j0:j1, i0:i1].reshape(-1, 3) * [1 / S, -1 / S, 1 / S]
        c = p.paint(Q, u, v)
        g = gamma[j0:j1, i0:i1].reshape(-1, 1)
        rgb = np.clip(c.rgb, 0, 1) ** np.where(p.limb and p.name.startswith("Eye"), 1.0, g)
        img[j0:j1, i0:i1] = np.c_[ds.srgb(rgb), c.a].reshape(j1 - j0, i1 - i0, 4)
    small = img.reshape(hq // 4, 4, hq // 4, 4, 4).mean((1, 3))
    for lod, px in (("hq", img), ("mobile", small)):
        n = len(px)
        im = bpy.data.images.new("atlas_" + lod, n, n, alpha=True)
        im.alpha_mode = "CHANNEL_PACKED"
        im.pixels.foreach_set(px.astype(np.float32).ravel())
        im.filepath_raw, im.file_format = os.path.join(out, "%s_%s.png" % (cos.name, lod)), "PNG"
        im.save()
    for o in (main, limb, shade_r):
        bpy.data.objects.remove(o, do_unlink=True)
    # skeleton: the dinosaur's, plus what swings
    rig.TORSO[:] = ds.RIG_TORSO
    c, n = cos.eye
    e = {s: dict(centre=ds.W([c * [m, 1, 1]])[0], normal=unit(ds.W([n * [m, 1, 1]])[0])) for s, m in (("L", 1), ("R", -1))}
    bones = ds.bones(e) + [(nm, tuple(ds.W([a])[0]), tuple(ds.W([b])[0]), par) for nm, a, b, par in cos.bones]
    arm = rig.build_armature(bones, bpy.context.scene.collection)
    for lod in ("hq", "mobile"):
        made = []
        for p in cos.pieces:
            ob = mesh_of("p_" + p.name, [p], places)
            if lod == "mobile" and p.keep < 1:
                d = ob.modifiers.new("d", "DECIMATE")
                d.ratio = p.keep * LIGHT
                dg = bpy.context.evaluated_depsgraph_get()
                me = bpy.data.meshes.new_from_object(ob.evaluated_get(dg), preserve_all_data_layers=True, depsgraph=dg)
                ob.modifiers.clear()
                ob.data = me
                me.shade_smooth()
            made.append(ob)
        bpy.ops.object.select_all(action="DESELECT")
        for ob in made:
            ob.select_set(True)
        bpy.context.view_layer.objects.active = made[0]
        bpy.ops.object.join()
        ob = made[0]
        ob.name = ob.data.name = "Mascot"
        ob.data.color_attributes.active_color_index = 0
        ob.data.color_attributes.render_color_index = 0
        ob.parent = arm
        ob.modifiers.new("Armature", "ARMATURE").object = arm
        arm.select_set(True)
        path = os.path.join(out, "%s_%s.glb" % (cos.name, lod))
        bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_yup=True, export_apply=False,
                                  export_texcoords=True, export_normals=True, export_materials="NONE", export_vertex_color="ACTIVE",
                                  export_all_vertex_colors=False, export_skins=True, export_all_influences=False,
                                  export_animations=False, export_def_bones=False)
        ob.data.calc_loop_triangles()
        print("COSTUME %-10s %-6s %6d triangles %5.0f kB, atlas %.2f px per unit, %d pieces, %d swinging bones" % (
            cos.name, lod, len(ob.data.loop_triangles), os.path.getsize(path) / 1e3, scale * hq * (1 if lod == "hq" else 0.25),
            len(cos.pieces), len(cos.bones)))
        bpy.data.objects.remove(ob, do_unlink=True)
