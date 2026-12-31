"""Shapes for the characters. Lengths are pixels of the reference sheet: x to the character's
left, y to the back, z up from the soles."""
import numpy as np
from scipy.interpolate import CubicSpline, PchipInterpolator

SCALE = 0.0023  # metres in one pixel, which makes him 1.3 m tall


def calm(x, turns, shifts, loop, frames=1.2):
    """Takes the flutter out of points over time, seen from the bone that carries them. x: frame, ..., 3."""
    from scipy.ndimage import gaussian_filter1d
    R, t = np.asarray(turns), np.asarray(shifts)
    many = x.reshape(len(x), -1, 3)
    q = np.einsum("fpi,fij->fpj", many - t[:, None], R)
    if loop:
        q = gaussian_filter1d(q[:-1], frames, axis=0, mode="wrap")
        q = np.concatenate([q, q[:1]])
    else:
        q = gaussian_filter1d(q, frames, axis=0, mode="nearest")
    return (np.einsum("fpi,fji->fpj", q, R) + t[:, None]).reshape(x.shape)


def slowed(new, old, free):
    """The last place of points that were pushed from free to new. Contact never makes them faster."""
    a = np.linalg.norm(free - old, axis=-1, keepdims=True)
    b = np.linalg.norm(new - old, axis=-1, keepdims=True)
    return new - (new - old) * np.minimum(1, a / np.maximum(b, 1e-9))


def smooth(a, b, x):
    t = np.clip((np.asarray(x, float) - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def bump(x, z, cx, cz, sx, sz):
    return np.exp(-((x - cx) / sx) ** 2 - ((z - cz) / sz) ** 2)


def unit(v):
    v = np.asarray(v, float)
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)


def spline(pts, n=None, at=None, kind="cubic", closed=False):
    """Runs a curve through points. `at` runs from 0 to 1 by length along the points."""
    pts = np.asarray(pts, float)
    if closed:
        pts = np.vstack([pts, pts[:1]])
    d = np.r_[0, np.cumsum(np.sqrt(np.linalg.norm(np.diff(pts, axis=0), axis=1)) + 1e-9)]
    d /= d[-1]
    at = np.linspace(0, 1, n) if at is None else np.asarray(at, float)
    if kind == "linear":
        return np.stack([np.interp(at, d, c) for c in pts.T], -1)
    if kind == "pchip":
        return PchipInterpolator(d, pts)(at)
    return CubicSpline(d, pts, bc_type="periodic" if closed else "natural")(at)


def even(path, n):
    """The same curve with points at equal distances."""
    d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))]
    t = np.linspace(0, d[-1], n)
    return np.stack([np.interp(t, d, c) for c in path.T], -1)


def patch(ctrl, nv, nu, ku="cubic", kv="cubic", au=None, av=None):
    """A surface through a net of points, rows first."""
    ctrl = np.asarray(ctrl, float)
    r, c, _ = ctrl.shape
    au = np.linspace(0, 1, nu) if au is None else au
    av = np.linspace(0, 1, nv) if av is None else av

    def run(keys, vals, at, kind):
        if kind == "linear" or len(keys) == 2:
            i = np.clip(np.searchsorted(keys, at, "right") - 1, 0, len(keys) - 2)
            t = ((at - keys[i]) / (keys[i + 1] - keys[i])).reshape(-1, *[1] * (vals.ndim - 1))
            return vals[i] * (1 - t) + vals[i + 1] * t
        return (PchipInterpolator if kind == "pchip" else CubicSpline)(keys, vals, axis=0)(at)

    def keys(steps):
        d = np.r_[0, np.cumsum(np.sqrt(steps) + 1e-6)]
        return d / d[-1]

    a = run(keys(np.linalg.norm(np.diff(ctrl, axis=1), axis=2).mean(0)), ctrl.transpose(1, 0, 2), au, ku)
    b = run(keys(np.linalg.norm(np.diff(ctrl, axis=0), axis=2).mean(1)), a.transpose(1, 0, 2), av, kv)
    return b


def normals(p, closed=False):
    """Normals of a grid of points, along (step in u) x (step in v)."""
    if closed:
        q = np.concatenate([p[:, -1:], p, p[:, :1]], 1)
        du = (q[:, 2:] - q[:, :-2])
    else:
        du = np.gradient(p, axis=1)
    dv = np.gradient(p, axis=0)
    return unit(np.cross(du, dv))


def frames(path, up):
    """Along, side and up vectors on a path. `up` is one vector or one for each point."""
    t = unit(np.gradient(path, axis=0))
    up = np.broadcast_to(np.asarray(up, float), path.shape)
    side = unit(np.cross(t, up))
    return t, side, np.cross(side, t)


def tube(path, r, n=8, up=(0, 0, 1), flat=1.0, spin=0.0):
    """Rings round a path. r is one radius or one for each point."""
    path = np.asarray(path, float)
    _, s, u = frames(path, up)
    a = np.linspace(0, 2 * np.pi, n, endpoint=False) + spin
    r = np.broadcast_to(np.asarray(r, float), len(path))[:, None, None]
    return path[:, None] + r * (np.cos(a)[None, :, None] * s[:, None] + flat * np.sin(a)[None, :, None] * u[:, None])


class Mesh:
    """Points, faces, UVs and one material slot for each face."""

    def __init__(self):
        self.v, self.f, self.uv, self.m, self.n = [], [], [], [], 0
        self.tag = []  # one number for each point, for weights and colours

    def points(self, p, tag=0.0):
        p = np.asarray(p, float).reshape(-1, 3)
        i = np.arange(self.n, self.n + len(p))
        self.v.append(p)
        self.tag.append(np.broadcast_to(np.asarray(tag, float).reshape(-1) if np.ndim(tag) else tag, len(p)))
        self.n += len(p)
        return i

    def face(self, idx, uv, mat=0):
        self.f.append([int(i) for i in idx])
        self.uv.append(np.asarray(uv, float))
        self.m.append(mat)

    def sheet(self, idx, uv, mat=0, flip=False, closed=False, skip=None):
        """Quads over a grid of point numbers. uv has one more column if the grid is closed."""
        nv, nu = idx.shape
        for v in range(nv - 1):
            for u in range(nu if closed else nu - 1):
                if skip is not None and skip(v, u):
                    continue
                w = (u + 1) % nu
                q = [idx[v, u], idx[v, w], idx[v + 1, w], idx[v + 1, u]]
                t = [uv[v, u], uv[v, u + 1], uv[v + 1, u + 1], uv[v + 1, u]]
                keep = [k for k in range(4) if q[k] != q[k - 1]]
                if len(keep) < 3:
                    continue
                q, t = [q[k] for k in keep], [t[k] for k in keep]
                if flip:
                    q, t = q[::-1], t[::-1]
                self.face(q, t, mat)

    def grid(self, p, mat=0, flip=False, closed=False, tag=0.0, uv=None):
        p = np.asarray(p, float)
        i = self.points(p, tag).reshape(p.shape[:2])
        self.sheet(i, lengths(p, closed) if uv is None else uv, mat, flip, closed)
        return i

    def cap(self, ring, mat=0, flip=False, dome=0.0, tag=0.0):
        """Closes a ring of point numbers with a fan round its middle."""
        p = self.all()[ring]
        c = p.mean(0)
        n = unit(sum(np.cross(p[i] - c, p[(i + 1) % len(p)] - c) for i in range(len(p))))
        k = self.points(c + n * dome, tag)[0]
        r = np.linalg.norm(p - c, axis=1).mean()
        for i in range(len(ring)):
            j = (i + 1) % len(ring)
            a, b = [2 * np.pi * x / len(ring) for x in (i, i + 1)]
            q = [ring[i], ring[j], k]
            t = [(r * np.cos(a), r * np.sin(a)), (r * np.cos(b), r * np.sin(b)), (0, 0)]
            self.face(q[::-1] if flip else q, t[::-1] if flip else t, mat)

    def rod(self, p, mat=0, dome=0.5, tag=0.0):
        """A closed tube from rings of points, with rounded ends."""
        i = self.grid(p, mat, closed=True, flip=True, tag=tag)
        self.cap(i[0], mat, dome=dome, tag=tag if not np.ndim(tag) else np.ravel(tag)[0])
        self.cap(i[-1], mat, flip=True, dome=-dome, tag=tag if not np.ndim(tag) else np.ravel(tag)[-1])
        return i

    def cloth(self, p, thick, mat=0, lining=None, closed=False, flip=False, rim=None, tag=0.0):
        """Cloth with an outer side, a lining and a rim. p is the outer side."""
        lining = mat if lining is None else lining
        rim = mat if rim is None else rim
        n = normals(p, closed) * (-1 if flip else 1)
        q = p - n * np.asarray(thick, float)[..., None] if np.ndim(thick) else p - n * thick
        uv = lengths(p, closed)
        a = self.grid(p, mat, flip, closed, tag, uv)
        b = self.grid(q, lining, not flip, closed, tag, uv)

        def edge(i, j, t, back):
            for k in range(len(i) if closed and back[1] else len(i) - 1):
                w = (k + 1) % len(i)
                f = [i[k], i[w], j[w], j[k]]
                uvs = [t[k], t[k + 1], t[k + 1] + 0.5, t[k] + 0.5]
                self.face(f[::-1] if back[0] else f, uvs[::-1] if back[0] else uvs, rim)
        edge(a[0], b[0], uv[0], (not flip, True))
        edge(a[-1], b[-1], uv[-1], (flip, True))
        if not closed:
            edge(a[:, 0], b[:, 0], uv[:, 0], (flip, False))
            edge(a[:, -1], b[:, -1], uv[:, -1], (not flip, False))
        return a, b

    def slab(self, p, thick, mat=0, back=None, skip=None, flip=False, tag=0.0, rim=None):
        """A sheet with thickness whose missing cells leave holes and ragged edges. skip and mat can
        be grids with one entry for each cell."""
        r, c = p.shape[0] - 1, p.shape[1] - 1
        keep = np.ones((r, c), bool) if skip is None else ~np.asarray(skip)
        mat = np.broadcast_to(mat, (r, c))
        n = normals(p) * (-1 if flip else 1)
        uv = lengths(p)
        used = np.zeros(p.shape[:2], bool)
        for a, b in ((0, 0), (0, 1), (1, 0), (1, 1)):
            used[a:r + a, b:c + b] |= keep
        tag = np.broadcast_to(np.reshape(tag, p.shape[:2]) if np.ndim(tag) else tag, p.shape[:2])
        sides = []
        for q in (p, p - n * thick):
            i = np.full(p.shape[:2], -1)
            i[used] = self.points(q[used], tag[used])
            sides.append(i)
        a, b = sides
        for v, u in zip(*np.nonzero(keep)):
            loop = [(v, u), (v, u + 1), (v + 1, u + 1), (v + 1, u)]
            if flip:
                loop = loop[::-1]
            k = int(mat[v, u])
            self.face([a[q] for q in loop], [uv[q] for q in loop], k)
            self.face([b[q] for q in loop[::-1]], [uv[q] for q in loop[::-1]], k if back is None else back)
            near = {((v, u), (v, u + 1)): (v - 1, u), ((v, u + 1), (v + 1, u + 1)): (v, u + 1), ((v + 1, u + 1), (v + 1, u)): (v + 1, u), ((v + 1, u), (v, u)): (v, u - 1)}
            for s, t in zip(loop, loop[1:] + loop[:1]):
                o = near.get((s, t)) or near[t, s]
                if 0 <= o[0] < r and 0 <= o[1] < c and keep[o]:
                    continue
                self.face([a[t], a[s], b[s], b[t]], [uv[t], uv[s], uv[s] + 0.5, uv[t] + 0.5], k if rim is None else rim)
        return a, b

    def all(self):
        return np.concatenate(self.v) if self.v else np.zeros((0, 3))

    def tags(self):
        return np.concatenate(self.tag)

    def add(self, other, shift=0):
        self.f += [[i + self.n for i in f] for f in other.f]
        self.uv += other.uv
        self.m += [m + shift for m in other.m]
        self.v.append(other.all())
        self.tag.append(other.tags())
        self.n += other.n
        return self

    def mirror(self):
        """The same shape on the other side of the body."""
        o = Mesh()
        o.v, o.tag, o.n = [self.all() * [-1, 1, 1]], [self.tags()], self.n
        o.f = [f[::-1] for f in self.f]
        o.uv = [u[::-1] for u in self.uv]
        o.m = list(self.m)
        return o

    def both(self):
        return Mesh().add(self).add(self.mirror())


def subdivided(m, times=1):
    """The mesh as the Subdivision modifier would round it."""
    p, faces = m.all(), m.f
    for _ in range(times):
        n = len(p)
        mid = np.array([p[f].mean(0) for f in faces])
        edge = {}
        for k, f in enumerate(faces):
            for a, b in zip(f, f[1:] + f[:1]):
                edge.setdefault((min(a, b), max(a, b)), []).append(k)
        ids = {e: n + len(faces) + i for i, e in enumerate(edge)}
        halves = np.array([(p[a] + p[b]) / 2 if len(k) < 2 else (p[a] + p[b] + mid[k[0]] + mid[k[1]]) / 4 for (a, b), k in edge.items()])
        F, R, c = np.zeros((n, 3)), np.zeros((n, 3)), np.zeros(n)
        rim, rc = np.zeros((n, 3)), np.zeros(n)
        for k, f in enumerate(faces):
            F[f] += mid[k]
            c[f] += 1
        for (a, b), k in edge.items():
            h = (p[a] + p[b]) / 2
            for v in (a, b):
                R[v] += h
                if len(k) < 2:
                    rim[v] += h
                    rc[v] += 1
        c = np.maximum(c, 1)[:, None]
        new = np.where(rc[:, None] > 0, (rim + 2 * p) / (np.maximum(rc, 0)[:, None] + 2), (F / c + 2 * R / c + (c - 3) * p) / c)
        out = []
        for k, f in enumerate(faces):
            for i, v in enumerate(f):
                a, b = f[i - 1], f[(i + 1) % len(f)]
                out.append([v, ids[min(v, b), max(v, b)], n + k, ids[min(v, a), max(v, a)]])
        p, faces = np.vstack([new, mid, halves]), out
    o = Mesh()
    o.points(p)
    o.f = faces
    return o


def split(m, most):
    """The same flat triangles cut into smaller ones, with no side longer than `most`."""
    p, t = m.all(), m.tags()
    pts, tags, faces = [p], [t], []
    n = len(p)
    todo = [tuple(f) for f in m.f]
    mids = {}
    while todo:
        q = np.concatenate(pts)
        k = np.concatenate(tags)
        nxt = []
        new, newt = [], []
        for f in todo:
            d = [np.linalg.norm(q[f[i]] - q[f[(i + 1) % 3]]) for i in range(3)]
            i = int(np.argmax(d))
            if d[i] <= most:
                faces.append(list(f))
                continue
            a, b, c = f[i], f[(i + 1) % 3], f[(i + 2) % 3]
            e = (min(a, b), max(a, b))
            if e not in mids:
                mids[e] = n + len(new)
                new.append((q[a] + q[b]) / 2), newt.append((k[a] + k[b]) / 2)
            nxt += [(a, mids[e], c), (mids[e], b, c)]
        if new:
            pts.append(np.array(new)), tags.append(np.array(newt))
            n += len(new)
        todo = nxt
    o = Mesh()
    o.points(np.concatenate(pts), np.concatenate(tags))
    o.f = faces
    return o


def lengths(p, closed=False):
    """UVs that keep the size of the cloth: pixels along u and v."""
    if closed:
        p = np.concatenate([p, p[:, :1]], 1)
    u = np.cumsum(np.pad(np.linalg.norm(np.diff(p, axis=1), axis=2), ((0, 0), (1, 0))), 1)
    u = u - u.mean(1, keepdims=True)
    v = np.cumsum(np.pad(np.linalg.norm(np.diff(p, axis=0), axis=2).mean(1), (1, 0)))
    return np.stack([u, np.broadcast_to(v[:, None], u.shape)], -1)
