"""Loose cloth on the shoulders. A sheet of points hangs from them and is pushed by the sleeves, the
hands, the trunk and the legs. Its bones are then fitted to the sheet. drapery.py of the character holds its shape."""
import numpy as np
from scipy.spatial import cKDTree
from lib import calm, normals, slowed, smooth, unit
from clearance import outward
import skeleton as S
from capsules import arm_shapes, gaps
from drapery import sheets, TRUNK, LEGS, FACING, PIN, FREE, WIND

SUBS = 14  # steps in one frame


def flip(by):
    return {n[:-2] + "_r" if n.endswith("_l") else n: w for n, w in by.items()}


class Shapes:
    """Capsules on the left and right, carried by the bones."""

    def __init__(self):
        a, r, rows, pair = arm_shapes()
        n = len(a)
        body = [np.array([q for q, _, _ in t], float) for t in (TRUNK, LEGS)]
        pts = np.concatenate([a, *body])
        rad = np.r_[r, [k[2] for k in TRUNK + LEGS]]
        rows = rows + [k[1] for k in TRUNK + LEGS]
        m, k = len(TRUNK), n
        pair = np.array([*pair, *[(k + i, k + i + 1) for i in range(m - 1)], *[(k + m - 1 + i, k + m + i) for i in range(len(LEGS))]])
        self.arm = np.array([j < n for _, j in pair])
        self.arm_points = n
        self.hand = np.array([i >= 10 for i, _ in pair])
        self.pair, self.rad = pair, rad
        self.sides = [(pts, rows), (pts * [-1, 1, 1], [flip(b) for b in rows])]
        self.names = sorted({n for _, rs in self.sides for b in rs for n in b})
        self.w = [np.array([[b.get(n, 0) for n in self.names] for b in rs]) for _, rs in self.sides]
        self.w = [w / w.sum(1, keepdims=True) for w in self.w]

    def place(self, pose):
        """Places of all balls for a pose: name -> (turn, shift)."""
        R = np.array([pose[n][0] for n in self.names])
        t = np.array([pose[n][1] for n in self.names])
        return np.stack([np.einsum("pb,bij,pj->pi", w, R, q) + w @ t for (q, _), w in zip(self.sides, self.w)])


class Back:
    """The real surface of the clothes behind him. The sheet stays outside of it."""

    def __init__(self, parts, x):
        by = {m["name"]: m for m in parts}
        self.pieces, self.tree = [], None
        for name in S.BEHIND:
            m = by[name]
            p, n = m["shape"].all(), outward(m["shape"].all(), m["shape"].f)
            # Only the outer side of the back half counts, not the lining.
            on = (np.sum(n[:, :2] * p[:, :2], 1) > 0) & (p[:, 1] > -8)
            names, w = S.weights(m["move"], p, m["shape"].tags())
            self.pieces.append((names, w[on], p[on], n[on]))
        self.room = np.full(len(x), 3.0)
        self.pose({b: (np.eye(3), np.zeros(3)) for names, *_ in self.pieces for b in names})
        self.room = np.minimum(self.room, self.high(x)[0] - 0.3)

    def pose(self, pose):
        p, n = [], []
        for names, w, q, m in self.pieces:
            R, t = np.array([pose[b][0] for b in names]), np.array([pose[b][1] for b in names])
            p.append(np.einsum("pb,bij,pj->pi", w, R, q) + w @ t)
            n.append(np.einsum("pb,bij,pj->pi", w, R, m))
        self.p, self.n = np.vstack(p), unit(np.vstack(n))
        self.tree = cKDTree(self.p)

    def high(self, x):
        """How far each point is above the surface, and which way is out."""
        d, j = self.tree.query(x, k=6, distance_upper_bound=26)
        ok = np.isfinite(d).all(1)
        j = np.where(np.isfinite(d), j, 0)
        h = np.einsum("pkc,pkc->pk", x[:, None] - self.p[j], self.n[j]).mean(1)
        return np.where(ok, h, 99), unit(self.n[j].mean(1))

    def push(self, x):
        h, n = self.high(x.reshape(-1, 3))
        return (n * np.clip(self.room - h, 0, 5)[:, None] * 0.6).reshape(x.shape)


class Cape:
    def __init__(self, parts=()):
        self.x0, (self.names, self.w), self.mantle = sheets()
        self.sheets, rows = self.x0.shape[:2]
        self.shapes = Shapes()
        v = np.linspace(0, 1, rows)
        self.pin = smooth(*PIN, v)[None, :, None, None]
        self.way = v[None, :, None, None]
        self.free = smooth(*FREE, v)
        self.links = []
        for (di, dj), k in {(0, 1): .9, (1, 0): .9, (1, 1): .35, (1, -1): .35, (0, 2): .12, (2, 0): .12, (0, 4): .05, (4, 0): .05}.items():
            self.link(di, dj, k)
        # The trunk and the legs never push the cape further out than it hangs at rest.
        a = self.shapes.place({n: (np.eye(3), np.zeros(3)) for n in self.shapes.names})
        self.room = {(i, s): self.distance(self.x0[i], a[s])[0] for i in range(self.sheets) for s in (0, 1)}
        self.back = Back(parts, self.x0.reshape(-1, 3)) if S.BEHIND else None
        self.x = None

    def link(self, di, dj, k):
        """Pairs of points in batches in which no point comes twice."""
        rows, c = self.x0.shape[1:3]
        i, j = np.mgrid[0:rows, 0:c]
        on = (i + di < rows) & (j + dj < c) & (j + dj >= 0)
        i, j = i[on], j[on]
        turn = (i // di) % 2 if di else (j // dj) % 2
        for t in (0, 1):
            a, b = (i * c + j)[turn == t], ((i + di) * c + j + dj)[turn == t]
            q = self.x0.reshape(self.sheets, -1, 3)
            self.links.append((a, b, np.linalg.norm(q[:, a] - q[:, b], axis=-1), k))

    def distance(self, x, balls, some=slice(None)):
        a, b = self.shapes.pair[some].T
        return gaps(x.reshape(-1, 3), balls[a], balls[b], self.shapes.rad[a], self.shapes.rad[b])

    def near(self, x, places):
        """The points and capsules of each pair of sides that can meet in this frame."""
        self.close = {}
        for i in range(self.sheets):
            for s in (0, 1):
                g = np.min([self.distance(x[i], q[s])[0] for q in places], 0)
                if not self.own(i, s):
                    g[:, ~self.shapes.hand] = 99
                self.close[i, s] = np.nonzero(g.min(1) < 22)[0], np.nonzero(g.min(0) < 22)[0]

    def own(self, i, s):
        """Whether the arm on side s hangs over sheet i. A single sheet is near both."""
        return self.sheets == 1 or i == s

    def push(self, x, balls, gap):
        """Moves points of one side out of the shapes. Returns the shift and how hard each was touched."""
        q = x.reshape(-1, 3)
        out, hit = np.zeros_like(q), np.zeros(len(q))
        for s in (0, 1):
            pts, caps = self.close[self.side, s]
            if not len(pts) or not len(caps):
                continue
            gone, way = self.distance(q[pts] + out[pts], balls[s], caps)
            if self.own(self.side, s):
                arm = self.shapes.arm[caps]
                keep = np.where(arm, gap, np.minimum(3.5, self.room[self.side, s][np.ix_(pts, caps)] - 0.3))
                depth = (keep - gone) * np.where(arm, np.repeat(self.free, x.shape[1])[pts][:, None], 1)
            else:  # the other arm reaches over at most with its hand
                depth = gap - gone
            i = np.arange(len(pts))
            k = np.argmax(depth, 1)
            d = np.maximum(depth[i, k], 0)
            out[pts] += way[i, k] * d[:, None]
            hit[pts] = np.maximum(hit[pts], d)
        return out.reshape(x.shape), hit.reshape(x.shape[:2])

    def carried(self, pose, phase=0.0):
        """Where the mantle would take each point, and where the cape would hang at ease."""
        names, w = self.mantle
        R, t = np.array([pose[n][0] for n in names]), np.array([pose[n][1] for n in names])
        top = np.einsum("srcb,bij,srcj->srci", w, R, self.x0) + w @ t
        r, _ = pose["spine_03"]
        yaw = np.arctan2(r[1, 0], r[0, 0])
        turn = np.array([[np.cos(yaw), -np.sin(yaw), 0], [np.sin(yaw), np.cos(yaw), 0], [0, 0, 1]])
        lean = 0.8 * turn + 0.2 * r
        root, root0 = top[:, 1:3].mean((1, 2)), self.x0[:, 1:3].mean((1, 2))
        ease = (self.x0 - root0[:, None, None]) @ lean.T + root[:, None, None]
        if WIND:  # a slow wave runs down the cloth
            v, u = self.way, np.linspace(0, 1, self.x0.shape[2])[None, None, :, None]
            ease = ease + turn[:, 1] * WIND * v * np.sin(phase - 5.0 * v + 1.6 * u) + turn[:, 0] * WIND * 0.5 * v * np.sin(phase - 3.5 * v + 1)
        return top, ease, turn, pose["spine_03"][1] + r @ np.array([0, 0, float(S.SPINE["spine_03"])])

    def step(self, now, last):
        """One frame, from the last pose to this one."""
        self.near(self.x, (last[0], now[0]))
        for s in range(SUBS):
            k = (s + 1) / SUBS
            blend = [a * (1 - k) + b * k for a, b in zip(last, now)]
            balls, top, ease, turn, chest = blend
            v = (self.x - self.old) * 0.985
            self.old = self.x.copy()
            x = self.x + v + (ease - self.x) * (0.012 * (1.5 - self.way))
            x = x + (top - x) * self.pin ** 2
            for it in range(2):
                q = x.reshape(self.sheets, -1, 3)
                for a, b, rest, stiff in self.links:
                    d = q[:, b] - q[:, a]
                    n = np.linalg.norm(d, axis=-1)
                    f = d * ((n - rest) / np.maximum(n, 1e-6) * 0.5 * stiff)[..., None]
                    q[:, a] += f
                    q[:, b] -= f
                x = q.reshape(self.x.shape)
                x[:, :2] = top[:, :2]
                if it == 0:
                    continue
                # The arms come last: cloth may touch the coat, never a hand.
                if self.back and self.back.tree:
                    free = x.copy()
                    x += self.back.push(x)
                    self.old = slowed(x, self.old, free)
                for self.side in range(self.sheets):
                    out, hit = self.push(x[self.side], balls, 4.5)
                    x[self.side] += out
                    # Cloth that is touched goes along with the arm a little.
                    drag = np.clip(hit / 4, 0, 1)[..., None] * 0.12
                    self.old[self.side] += (x[self.side] - self.old[self.side]) * drag
                # The two halves stay on their own side of the spine, and off the ground.
                for i, m in ((0, 1), (1, -1)) if self.sheets == 2 else ():
                    side = (x[i] - chest) @ turn[:, 0] * m
                    x[i] += turn[:, 0] * (m * np.maximum(4 - side, 0))[..., None]
                x[..., 2] = np.maximum(x[..., 2], 4)
            self.x = x
        return self.x

    def run(self, poses, loop):
        """The sheet for each pose of an action. A loop runs until it repeats."""
        turns = max(1, round(len(poses) / 48))
        at = [(self.shapes.place(p), *self.carried(p, 2 * np.pi * turns * i / (len(poses) - 1))) for i, p in enumerate(poses)]
        still = {n: (np.eye(3), np.zeros(3)) for n in poses[0]}
        rest = (self.shapes.place(still), *self.carried(still))
        self.x, self.old = self.x0.copy(), self.x0.copy()
        last = rest

        def frame(i):
            if self.back:
                self.back.pose(poses[i])
            return self.step(at[i], at[i - 1]).copy()
        if self.back:
            self.back.tree = None
        for i in range(1, 61):  # the arms come down from the rest pose, then the cloth calms down
            k = float(smooth(0, 30, i))
            now = tuple(a * (1 - k) + b * k for a, b in zip(rest, at[0]))
            if self.back and i == 31:
                self.back.pose(poses[0])
            self.step(now, last)
            last = now
        n = len(poses) - 1
        if not loop:
            out = [self.x.copy()]
            for i in range(1, n + 1):
                out.append(frame(i))
            return at, np.array(out)
        cycles = []
        for c in range(max(3, -(-120 // n))):
            out = [self.x.copy()]
            for i in range(1, n + 1):
                out.append(frame(i))
            cycles.append(np.array(out))
        a, b = cycles[-1], cycles[-2]
        k = smooth(n * 0.6, n, np.arange(n + 1))[:, None, None, None, None]
        return at, a * (1 - k) + b * k

    def face(self, y):
        """Which way each point of the two sheets faces."""
        return np.stack([k * normals(q) for k, q in zip(FACING, y)])

    def solve(self, job):
        poses, loop = job
        at, sheets = self.run(poses, loop)
        if self.back:
            sheets = calm(sheets, *zip(*(p["spine_03"] for p in poses)), loop, 1.0)
        return self.fit(at, sheets, poses)

    def fit(self, at, sheets, poses):
        """Turn and shift of each bone so that the skin follows the sheet and stays off the arms."""
        bones = [k for k, n in enumerate(self.names) if n.startswith("cape")]
        fixed = [k for k in range(len(self.names)) if k not in bones]
        # Points on both sides of the sheet, so that a bone also turns the way the cloth faces.
        thick = 9.0
        both = lambda y: np.stack([y + thick * self.face(y), y - thick * self.face(y)]).reshape(-1, 3)
        p, w = both(self.x0), np.tile(self.w.reshape(-1, len(self.names)), (2, 1))
        some = {b: np.nonzero(w[:, b] > 0.02)[0] for b in bones}
        R, t = np.tile(np.eye(3), (len(self.names), 1, 1)), np.zeros((len(self.names), 3))
        out, worst = [], []
        for f, (a, y) in enumerate(zip(at, sheets)):
            for k in fixed:
                R[k], t[k] = poses[f][self.names[k]]
            goal, y = both(y), y.copy()
            if self.back:
                self.back.pose(poses[f])
            for turn in range(4):
                part = np.einsum("bij,pj->bpi", R, p) + t[:, None]
                part *= w.T[..., None]
                total = part.sum(0)
                for it in range(12 if f == 0 and turn == 0 else 3):
                    for b in bones:
                        i = some[b]
                        wi = w[i, b][:, None]
                        q = goal[i] - (total[i] - part[b, i])
                        ww = (wi ** 2).sum()
                        pc, qc = (wi ** 2 * p[i]).sum(0) / ww, (wi * q).sum(0) / ww
                        U, _, Vt = np.linalg.svd((wi * (p[i] - pc)).T @ (q - wi * qc))
                        d = np.sign(np.linalg.det(Vt.T @ U.T))
                        R[b] = Vt.T @ np.diag([1, 1, d]) @ U.T
                        t[b] = qc - R[b] @ pc
                        new = wi * (p[i] @ R[b].T + t[b])
                        total[i] += new - part[b, i]
                        part[b, i] = new
                skin = total.reshape(2, *self.x0.shape).mean(0)
                self.near(skin, (a[0],))
                deep = 0
                for self.side in range(self.sheets):
                    o, hit = self.push(skin[self.side], a[0], 3.0)
                    y[self.side] += o * 1.3
                    deep = max(deep, hit[7:].max())
                if self.back:
                    y += 1.2 * self.back.push(skin) * (hit < 0.05)[..., None]
                goal = both(y)
            worst.append(deep)
            out.append({self.names[b]: (R[b].copy(), t[b].copy()) for b in bones})
        return out, np.array(worst)
