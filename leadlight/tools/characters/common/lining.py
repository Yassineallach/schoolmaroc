"""Lets coat panels lie on the trousers: the points of the panels stay outside of the real surface."""
import numpy as np
from scipy.spatial import cKDTree
from lib import unit
from clearance import outward
import skeleton as S

SOME = 170  # points watched on each panel
ROOM = 2.5


class Lining:
    def __init__(self, parts, chains, x0):
        by = {m["name"]: m for m in parts}
        m = by[S.UNDER]
        self.p = m["shape"].all()
        self.n = outward(self.p, m["shape"].f)
        self.names, self.w = S.weights(m["move"], self.p, m["shape"].tags())
        tree = cKDTree(self.p)
        rng = np.random.default_rng(3)
        at, part, first, off, room = [], [], [], [], []
        for name, kind in S.PANELS.items():
            q = by[name]["shape"].all()
            names, w = S.weights(by[name]["move"], q, by[name]["shape"].tags())
            for chain, bones, k, m, *_ in chains:
                if not chain.startswith(kind):
                    continue
                own = [names.index(b) for b in bones if b in names]
                mine = np.nonzero(w[:, own].sum(1) > 0.5)[0] if own else []
                if not len(mine):
                    continue
                g = q[rng.choice(mine, min(SOME, len(mine)), replace=False)]
                z = x0[k:k + m, 2]
                s = np.interp(-g[:, 2], -z, np.arange(m))
                i = np.minimum(s.astype(int), m - 2)
                t = (s - i)[:, None]
                line = x0[k + i] * (1 - t) + x0[k + i + 1] * t
                d, j = tree.query(g)
                d = np.where(np.sum((g - self.p[j]) * self.n[j], 1) < 0, -d, d)
                part.append(k + i), at.append(t), off.append(g - line), room.append(np.minimum(ROOM, d - 0.2))
        self.i, self.t, self.off, self.room = np.concatenate(part), np.vstack(at), np.vstack(off), np.concatenate(room)
        self.dir = unit(x0[self.i + 1] - x0[self.i])

    def pose(self, carry):
        """The surface of the trousers in this frame."""
        R, t = zip(*(carry(b) for b in self.names))
        p = np.einsum("pb,bij,pj->pi", self.w, np.array(R), self.p) + self.w @ np.array(t)
        return p, unit(np.einsum("pb,bij,pj->pi", self.w, np.array(R), self.n)), cKDTree(p), carry("pelvis")[0]

    def push(self, x, surface):
        """Moves the joints of the panels until no watched point is under the surface."""
        now, up, tree, hip = surface
        a, b = x[self.i], x[self.i + 1]
        d0, d1 = self.dir @ hip.T, unit(b - a)
        o = self.off @ hip.T
        # The offsets turn with their piece of the panel.
        v, c = np.cross(d0, d1), np.sum(d0 * d1, 1)[:, None]
        o = o + np.cross(v, o) + np.cross(v, np.cross(v, o)) / (1 + np.maximum(c, -0.9))
        q = a * (1 - self.t) + b * self.t + o
        d, j = tree.query(q, k=6, distance_upper_bound=60)
        ok = np.isfinite(d[:, 0])
        j = np.where(np.isfinite(d), j, 0)
        n = up[j].mean(1)
        high = np.einsum("pkc,pkc->pk", q[:, None] - now[j], up[j]).mean(1)
        deep = np.clip(np.where(ok, self.room - high, 0), 0, 6)
        out = np.zeros_like(x)
        for k, w in ((self.i, 1 - self.t[:, 0]), (self.i + 1, self.t[:, 0])):
            by = deep * w
            for p in np.unique(k[by > 0.05]):
                mine = np.nonzero((k == p) & (by > 0.05))[0]
                # The deepest points count most, but none decides alone, or the way would flip between frames.
                w3 = by[mine] ** 3
                go = unit((n[mine] * w3[:, None]).sum(0)) * by[mine].max()
                if by[mine].max() > np.linalg.norm(out[p]):
                    out[p] = go
        x += 0.5 * out
