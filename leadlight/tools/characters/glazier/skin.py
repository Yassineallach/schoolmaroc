"""The paper skin: unfolds every part into flat nets, packs them on one sheet and paints them, pixel by pixel."""
import numpy as np
from scipy.spatial import ConvexHull
from palette import PAPERS
import patterns
import sheet

SIZE = 2048
GAP = 3  # pixels between two nets
HIDDEN = {"Tunic_Lining": .5, "Mantle_Lining": .5, "Cape_Lining": .75, "Cuff_Lining": .6, "Leather_Edge": .6, "Sole": .8, "Ink": .7, "Skin": 1.25, "Skin_Shade": 1.1, "Scalp": .35, "Hair": .9}
NAMES = list(PAPERS)


def rgb(h):
    return np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)])


def meet(a, b):
    """Whether two flat triangles overlap."""
    for t in (a, b):
        for i in range(3):
            e = t[(i + 1) % 3] - t[i]
            n = np.array([-e[1], e[0]])
            pa, pb = a @ n, b @ n
            tol = 1e-3 * np.linalg.norm(n) ** 2
            if pa.max() <= pb.min() + tol or pb.max() <= pa.min() + tol:
                return False
    return True


def nets(p, faces, mats, most=40, wide=120):
    """Groups of triangles with their flat places. Neighbours stay together until they would overlap."""
    by = {}
    for k, f in enumerate(faces):
        for i in range(3):
            by.setdefault((f[i], f[(i + 1) % 3]), []).append(k)
    left, out = set(range(len(faces))), []
    while left:
        k = min(left)
        a, b, c = faces[k]
        qa, qb = np.zeros(2), np.array([np.linalg.norm(p[b] - p[a]), 0.0])
        flat = {k: np.array([qa, qb, beyond(p, a, b, qa, qb, c)])}
        left.discard(k)
        queue = [k]
        while queue and len(flat) < most:
            k = queue.pop(0)
            for i in range(3):
                a, b = faces[k][i], faces[k][(i + 1) % 3]
                for j in by.get((b, a), ()):
                    if j not in left or mats[j] != mats[k]:
                        continue
                    f = faces[j]
                    at = f.index(b)
                    c = f[(at + 2) % 3]
                    qb, qa = flat[k][(i + 1) % 3], flat[k][i]
                    q = np.zeros((3, 2))
                    q[at], q[(at + 1) % 3], q[(at + 2) % 3] = qb, qa, beyond(p, b, a, qb, qa, c)
                    every = np.concatenate([*flat.values(), q])
                    if np.ptp(every, 0).max() > wide or any(meet(q, t) for t in flat.values()):
                        continue
                    flat[j] = q
                    left.discard(j)
                    queue.append(j)
        out.append(flat)
    return out


def beyond(p, b, a, qb, qa, c):
    """The third corner of the neighbour across the side from b to a, counter-clockwise like all others."""
    ba, bc = p[a] - p[b], p[c] - p[b]
    n = np.linalg.norm(ba)
    x = ba @ bc / n
    y = np.sqrt(max(bc @ bc - x * x, 0))
    e = (qa - qb) / max(np.linalg.norm(qa - qb), 1e-9)
    return qb + e * x + np.array([-e[1], e[0]]) * y


def upright(q):
    """Turns a net so that its box is as small as it can be."""
    h = q[ConvexHull(q).vertices]
    best = None
    for a, b in zip(h, np.roll(h, -1, 0)):
        e = (b - a) / max(np.linalg.norm(b - a), 1e-9)
        r = np.array([[e[0], e[1]], [-e[1], e[0]]])
        s = np.ptp(h @ r.T, 0)
        if best is None or s.prod() < best[0]:
            best = s.prod(), r if s[0] >= s[1] else np.array([[0, 1], [-1, 0]]) @ r
    return best[1]


def pack(sizes, side):
    """Places boxes on shelves with a skyline. Gives the corners, or nothing if they do not fit."""
    order = np.argsort(-sizes[:, 1] - 0.2 * sizes[:, 0])
    sky = np.zeros(side, int)
    at = np.zeros((len(sizes), 2), int)
    for k in order:
        w, h = sizes[k]
        if w > side:
            return None
        top = np.lib.stride_tricks.sliding_window_view(sky, w)[::2].max(1)
        i = int(np.argmin(top))
        x, y = i * 2, int(top[i])
        if y + h > side:
            return None
        at[k] = x, y
        sky[x:x + w] = y + h
    return at


class Skin:
    """parts: rows with name, shape and mats. The second half of a mirrored part shares the paper of the first."""

    def __init__(self, parts, size=SIZE):
        self.size, self.parts, self.charts = size, parts, []
        for m in parts:
            s = m["shape"]
            p = s.all()
            half = getattr(s, "mirrored", None)
            faces = s.f[:half]
            mats = [m["mats"][k] for k in s.m[:half]]
            for flat in nets(p, faces, mats):
                keys = list(flat)
                q = np.array([flat[k] for k in keys])
                r = upright(q.reshape(-1, 2))
                q = q @ r.T
                q = q - q.reshape(-1, 2).min(0)
                self.charts.append((m, keys, q, HIDDEN.get(mats[keys[0]], 1.0)))
        low, high = 0.5, 6.0
        for _ in range(12):
            k = (low + high) / 2
            boxes = np.array([np.ceil(q.reshape(-1, 2).max(0) * z * k).astype(int) + 2 * GAP + 1 for *_, q, z in self.charts])
            at = pack(boxes, size)
            low, high = (k, high) if at is not None else (low, k)
        self.scale = low
        boxes = np.array([np.ceil(q.reshape(-1, 2).max(0) * z * low).astype(int) + 2 * GAP + 1 for *_, q, z in self.charts])
        at = pack(boxes, size)
        for m in parts:
            m["uv"] = np.zeros((len(m["shape"].f), 3, 2))
        for (m, keys, q, z), o in zip(self.charts, at):
            m["uv"][keys] = q * z * low + o + GAP
        for m in parts:
            half = getattr(m["shape"], "mirrored", None)
            if half:
                # The faces of the other side run backwards.
                m["uv"][half:] = m["uv"][:half, ::-1]

    def raster(self):
        """For each pixel: its triangle, its place on the pattern and in space, and how far it is from a fold."""
        n = self.size
        self.face = np.full((n, n), -1, int)
        self.st, self.at = np.zeros((n, n, 2)), np.zeros((n, n, 3))
        self.fold, self.rim = np.full((n, n), 99.0), np.full((n, n), 99.0)
        self.mat, self.nor, self.owner, self.key = [], [], [], []
        near = np.full((n, n), -9.0)
        for m, keys, q, z in self.charts:
            s = m["shape"]
            p = s.all()
            nor = np.array([np.cross(p[s.f[k][1]] - p[s.f[k][0]], p[s.f[k][2]] - p[s.f[k][0]]) for k in keys])
            nor = nor / np.maximum(np.linalg.norm(nor, axis=1), 1e-9)[:, None]
            by = {}
            for c, k in enumerate(keys):
                f = s.f[k]
                for i in range(3):
                    by.setdefault(tuple(sorted((f[i], f[(i + 1) % 3]))), []).append(c)
            for c, k in enumerate(keys):
                uv, f = m["uv"][k], s.f[k]
                lo = np.maximum(np.floor(uv.min(0)).astype(int) - 2, 0)
                hi = np.minimum(np.ceil(uv.max(0)).astype(int) + 3, n)
                y, x = np.mgrid[lo[1]:hi[1], lo[0]:hi[0]] + 0.5
                g = np.stack([x, y], -1)
                (ax, ay), (bx, by_) = uv[1] - uv[0], uv[2] - uv[0]
                area = ax * by_ - ay * bx
                if abs(area) < 1e-6:
                    continue
                d = []
                for i in range(3):
                    a, b = uv[i], uv[(i + 1) % 3]
                    e = b - a
                    d.append(((g[..., 1] - a[1]) * e[0] - (g[..., 0] - a[0]) * e[1]) / max(np.linalg.norm(e), 1e-9) * np.sign(area))
                d = np.stack(d)
                deep = d.min(0)
                box = np.s_[lo[1]:hi[1], lo[0]:hi[0]]
                on = (deep > -2.2) & (deep > near[box])
                w = np.stack([d[1] * np.linalg.norm(uv[2] - uv[1]), d[2] * np.linalg.norm(uv[0] - uv[2]), d[0] * np.linalg.norm(uv[1] - uv[0])], -1) / abs(area)
                near[box][on] = deep[on]
                self.face[box][on] = len(self.mat)
                self.st[box][on] = (w @ np.asarray(s.uv[k], float))[on]
                self.at[box][on] = (w @ p[f])[on]
                fold, rim = np.full(g.shape[:2], 99.0), np.full(g.shape[:2], 99.0)
                px = 1 / (self.scale * z)
                for i in range(3):
                    pair = by[tuple(sorted((f[i], f[(i + 1) % 3])))]
                    h = np.abs(d[i]) * px
                    if len(pair) < 2:
                        rim = np.minimum(rim, h)
                        fold = np.minimum(fold, h)
                    elif nor[pair[0]] @ nor[pair[1]] < 0.9995:
                        fold = np.minimum(fold, h)
                self.fold[box][on], self.rim[box][on] = fold[on], rim[on]
                self.mat.append(m["mats"][s.m[k]]), self.nor.append(nor[c]), self.owner.append(m["name"]), self.key.append(k)
        self.nor, self.owner = np.array(self.nor), np.array(self.owner)
        self.px = 1 / self.scale

    def paint(self, shade=None, bold=1.0, tint={}):
        """The colours. shade: how open each pixel is to the sky, from 0 to 1. bold: width of the lines. tint: paper -> colour laid over it."""
        patterns.BOLD[0] = bold
        out = np.zeros((self.size, self.size, 3))
        on = self.face >= 0
        mats = np.array(self.mat)
        tone = np.random.default_rng(1).uniform(-1, 1, len(mats))
        for name in NAMES:
            sel = on & (mats[np.maximum(self.face, 0)] == name)
            if not sel.any():
                continue
            base, dark, light, line, width, _ = PAPERS[name]
            f = self.face[sel]
            x = dict(st=self.st[sel], at=self.at[sel], fold=self.fold[sel], rim=self.rim[sel], face=f, tone=tone[f], nor=self.nor[f], owner=self.owner[f], px=self.px / HIDDEN.get(name, 1.0),
                     base=rgb(base), dark=rgb(dark), light=rgb(light), line=rgb(line), width=width)
            out[sel] = patterns.PAINT.get(name, patterns.facets)(x) * tint.get(name, 1.0)
        drawn = out.copy()
        done = sheet.project(self, out)
        # Only the face keeps the soft paint of the sheet. Cloth is drawn, so its folds stay sharp.
        cloth = on & ~np.isin(mats, ("Skin", "Skin_Shade", "Ear"))[np.maximum(self.face, 0)]
        out[cloth], done = drawn[cloth], done & ~cloth
        if shade is not None:
            # Creases go darker and warmer, never black.
            strong = np.array([{"Skin": .5, "Skin_Shade": .5, "Ear": .5, "Hair": 1.15, "Linen": .8}.get(m, 1.0) for m in self.mat])[np.maximum(self.face, 0)]
            strong = np.where(done, 0.3 * strong, strong)  # the sheet has its own shade
            # Panels of the tunic and tufts of hair part in motion and show what they cover at rest.
            least = np.array([{"Tunic": 0.72, "Hair": 0.66, "Hair_Under": 0.62}.get(m, 0.0) for m in self.mat])[np.maximum(self.face, 0)]
            k = np.clip(1 - strong * (1 - shade), least, 1)[..., None]
            out = out * (k + (1 - k) * np.array([0.50, 0.42, 0.44]))
        from scipy.ndimage import distance_transform_edt
        near = distance_transform_edt(~on, return_distances=False, return_indices=True)
        return np.clip(out[tuple(near)], 0, 1)
