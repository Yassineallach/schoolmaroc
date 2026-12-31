"""Folded paper: shapes of flat triangles. Each corner knows its place on the pattern of its part, in pixels."""
import numpy as np
from scipy.spatial import Delaunay
from lib import Mesh, unit


def inside(p, poly):
    x, y = p[:, 0], p[:, 1]
    a, b = poly, np.roll(poly, -1, 0)
    hit = np.zeros(len(p), bool)
    for (x0, y0), (x1, y1) in zip(a, b):
        if y0 != y1:
            hit ^= ((y0 > y) != (y1 > y)) & (x < (x1 - x0) * (y - y0) / (y1 - y0) + x0)
    return hit


def cut(outline, inner=()):
    """Triangles of a pattern with any outline. Sides are split until all of them are edges."""
    line = np.asarray(outline, float)
    inner = np.asarray(inner, float).reshape(-1, 2)
    if len(inner):
        inner = inner[inside(inner, line)]
    area = np.sum(line[:, 0] * np.roll(line[:, 1], -1) - line[:, 1] * np.roll(line[:, 0], -1))
    if area < 0:
        line = line[::-1]
    for _ in range(8):
        p = np.vstack([line, inner])
        t = Delaunay(p, qhull_options="QJ").simplices
        mid = p[t].mean(1)
        t = t[inside(mid, line)]
        a, b, c = p[t[:, 0]], p[t[:, 1]], p[t[:, 2]]
        size = (b[:, 0] - a[:, 0]) * (c[:, 1] - a[:, 1]) - (b[:, 1] - a[:, 1]) * (c[:, 0] - a[:, 0])
        t[size < 0] = t[size < 0][:, ::-1]
        t = t[np.abs(size) > 1e-3]
        have = {tuple(sorted((f[i], f[i - 1]))) for f in t.tolist() for i in range(3)}
        lost = [i for i in range(len(line)) if tuple(sorted((i, (i + 1) % len(line)))) not in have]
        if not lost:
            return p, t, len(line)
        for i in reversed(lost):
            line = np.insert(line, i + 1, (line[i] + line[(i + 1) % len(line)]) / 2, 0)
    raise ValueError("this pattern cannot be cut")


class Paper(Mesh):
    def tri(self, idx, st, mat=0):
        self.face(idx, st, mat)

    def sheet(self, outline, inner, shape, thick=2.4, mat=0, lining=None, rim=None, flip=False, tag=0.0):
        """A piece of paper with two sides. shape gives the place in space for points of the pattern."""
        p, t, n = cut(outline, inner)
        q = shape(p)
        if flip:
            t = t[:, ::-1]
        nor = np.zeros_like(q)
        for f in t:
            nor[f] += np.cross(q[f[1]] - q[f[0]], q[f[2]] - q[f[0]])
        nor = unit(nor)
        tag = tag(p) if callable(tag) else tag
        a = self.points(q, tag)
        for f in t:
            self.tri(a[f], p[f], mat)
        if not thick:
            return a
        b = self.points(q - nor * thick, tag)
        lining = mat if lining is None else lining
        for f in t:
            self.tri(b[f[::-1]], p[f[::-1]], lining)
        for i in range(n):
            j = (i + 1) % n
            f = [a[i], b[i], b[j], a[j]] if not flip else [a[j], b[j], b[i], a[i]]
            u = [p[i], p[i], p[j], p[j]] if not flip else [p[j], p[j], p[i], p[i]]
            rm = mat if rim is None else rim
            self.tri([f[0], f[1], f[2]], [u[0], u[1], u[2]], rm)
            self.tri([f[0], f[2], f[3]], [u[0], u[2], u[3]], rm)
        return a

    def rings(self, p, mat=0, closed=True, tag=0.0, flip=False, low=False, high=False, seed=0, st=None):
        """Triangles between rows of points, with folds that run both ways."""
        p = np.asarray(p, float)
        r, c = p.shape[:2]
        rng = np.random.default_rng(seed)
        i = self.points(p, tag).reshape(r, c)
        if st is None:
            q = np.concatenate([p, p[:, :1]], 1)
            s = np.cumsum(np.pad(np.linalg.norm(np.diff(q, axis=1), axis=2), ((0, 0), (1, 0))), 1)
            v = np.cumsum(np.pad(np.linalg.norm(np.diff(p, axis=0), axis=2).mean(1), (1, 0)))
            st = np.stack([s, np.repeat(v[:, None], c + 1, 1)], -1)
        for a in range(r - 1):
            for b in range(c if closed else c - 1):
                k = (b + 1) % c
                q = [i[a, b], i[a, k], i[a + 1, k], i[a + 1, b]]
                u = [st[a, b], st[a, b + 1], st[a + 1, b + 1], st[a + 1, b]]
                m = mat if np.ndim(mat) == 0 else mat[a]
                for f in ((0, 1, 2), (0, 2, 3)) if rng.random() < 0.5 else ((0, 1, 3), (1, 2, 3)):
                    f = f if flip else f[::-1]
                    if len({q[x] for x in f}) == 3 and np.linalg.norm(np.cross(self.at(q[f[1]]) - self.at(q[f[0]]), self.at(q[f[2]]) - self.at(q[f[0]]))) > 1e-3:
                        self.tri([q[x] for x in f], [u[x] for x in f], m)
        # low closes the first row and high the last one, domed away from the rest by so much.
        for on, row, near, way in ((low, 0, 1, not flip), (high, -1, -2, flip)):
            if on is not False:
                self.fan(i[row], mat if np.ndim(mat) == 0 else mat[row], way, unit(p[row].mean(0) - p[near].mean(0)) * abs(on))
        return i

    def at(self, i):
        k = 0
        for v in self.v:
            if i < k + len(v):
                return v[i - k]
            k += len(v)

    def fan(self, ring, mat, flip, dome=0.0):
        """Closes a ring of corners. dome is a shift of the middle."""
        p = self.all()[ring]
        c = p.mean(0)
        n = unit(sum(np.cross(p[k] - c, p[(k + 1) % len(p)] - c) for k in range(len(p))))
        t = self.tags()[ring[0]]
        k = self.points(c + dome, t)[0]
        x = unit(p[0] - c)
        y = np.cross(n, x)
        q = np.stack([(p - c) @ x, (p - c) @ y], -1)
        for a in range(len(ring)):
            b = (a + 1) % len(ring)
            f, u = [ring[a], ring[b], k], [q[a], q[b], np.zeros(2)]
            self.tri(f if flip else f[::-1], u if flip else u[::-1], mat)

    def solid(self, p, faces, mat=0, tag=0.0):
        """A shape from its corners and triangles. Turned round if it is inside out."""
        p = np.asarray(p, float)
        q = p[np.asarray(faces)]
        c = p.mean(0)
        size = np.einsum("ij,ij->i", q[:, 0] - c, np.cross(q[:, 1] - c, q[:, 2] - c)).sum()
        i = self.points(p, tag)
        for k, f in enumerate(faces):
            f = list(f) if size > 0 else list(f)[::-1]
            a, b, d = p[f]
            x = unit(b - a)
            y = d - a - x * ((d - a) @ x)
            st = [(0, 0), (np.linalg.norm(b - a), 0), ((d - a) @ x, np.linalg.norm(y))]
            self.tri(i[f], np.array(st) + k * 37.0, mat if np.ndim(mat) == 0 else mat[k])
        return i

    def mirror(self):
        o = super().mirror()
        q = Paper()
        q.__dict__.update(o.__dict__)
        return q

    def both(self):
        o = Paper().add(self).add(self.mirror())
        o.mirrored = len(self.f)
        return o


def grain(a, b, c, d, step, seed, wild=0.32):
    """Uneven points in a rectangle, about `step` apart, for a pattern that is not a grid."""
    rng = np.random.default_rng(seed)
    out = []
    ys = np.arange(c + step * 0.6, d - step * 0.3, step * 0.87)
    for k, y in enumerate(ys):
        x = np.arange(a + step * (0.55 if k % 2 else 0.95), b - step * 0.35, step)
        out.append(np.stack([x, np.full(len(x), y)], -1))
    p = np.concatenate(out) if out else np.zeros((0, 2))
    return p + rng.uniform(-wild, wild, p.shape) * step


def edge(a, b, step):
    """Points from a to b without b, about `step` apart."""
    a, b = np.asarray(a, float), np.asarray(b, float)
    n = max(1, int(round(np.linalg.norm(b - a) / step)))
    return a + (b - a) * (np.arange(n) / n)[:, None]


def outline(corners, step):
    c = np.asarray(corners, float)
    return np.concatenate([edge(c[i], c[(i + 1) % len(c)], step) for i in range(len(c))])
