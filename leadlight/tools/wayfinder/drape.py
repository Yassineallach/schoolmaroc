"""The cape as cloth. A sheet of points hangs from the shoulders and is pushed by the sleeves, the
hands, the trunk and the legs. The bones of the cape are then fitted to the sheet."""
import numpy as np
from scipy.ndimage import gaussian_filter
from lib import normals, smooth, unit
import body as B
import cloth as K
import skeleton as S

ROWS, COLS = 30, 37  # the grid of the cape mesh
STEP = 2  # the sheet uses every second column
SUBS = 14  # steps in one frame


def round_shapes(p, path, n, spread=95):
    """Balls along a path through a cloud of points: centres and radii of its slices."""
    s, ends = S.along(p, path)
    at = np.linspace(0, ends[-1], n)
    w = ends[-1] / (n - 1)
    c, r = [], []
    for a in at:
        q = p[np.abs(s - a) < w * 0.6]
        m = (q.min(0) + q.max(0)) / 2
        t = np.array([np.interp(np.clip(a + d, 0, ends[-1]), ends, path[:, k]) for d in (-4, 4) for k in range(3)]).reshape(2, 3)
        t = unit(t[1] - t[0])
        base = np.array([np.interp(a, ends, path[:, k]) for k in range(3)])
        m = m - t * ((m - base) @ t)
        d = (q - m) - ((q - m) @ t)[:, None] * t
        c.append(m), r.append(np.percentile(np.linalg.norm(d, axis=1), spread))
    return np.array(c), np.array(r)


def arm_shapes():
    """The left arm at rest: places, radii, weights by bone, and the pairs that make capsules."""
    path = np.array([B.SHOULDER, B.ELBOW, B.WRIST - unit(B.WRIST - B.ELBOW) * 6])
    c, r = round_shapes(K.sleeve().all(), path, 10)
    pts, rad, pair = [*c], [*r], [(i, i + 1) for i in range(len(c) - 1)]
    names, w = S.weights("arm", c, np.zeros(len(c)))
    rows = [{n: v for n, v in zip(names, q) if v} for q in w]

    def add(p, r, by, to=None):
        pts.append(np.asarray(p, float)), rad.append(r), rows.append(by)
        if to is not None:
            pair.append((to, len(pts) - 1))
        return len(pts) - 1
    h = {"hand_l": 1.0}
    cuff = add(B.WRIST + B.HAND * 3, 14.5, {"hand_l": .4, "lowerarm_l": .6}, len(c) - 1)
    wrist = add(B.WRIST + B.HAND * 9, 9.5, h, cuff)
    fj = S.finger_joints()
    palm = add(np.mean([fj[n][0] for n in ("index", "middle", "ring", "pinky")], 0), 10.5, h, wrist)
    for n, j in fj.items():
        at = add(j[0], 5.5, h, wrist if n == "thumb" else palm)
        for k in range(3):
            at = add(j[k + 1], 5.0, {"%s_%02d_l" % (n, k + 1): 1.0}, at)
    return np.array(pts), np.array(rad), rows, np.array(pair)


def gaps(p, a, b, ra, rb):
    """From each point to each capsule: distance from its skin, and the way out."""
    ab = b - a
    t = np.clip((p @ ab.T - np.sum(a * ab, -1)) / np.maximum(np.sum(ab * ab, -1), 1e-6), 0, 1)
    d = p[:, None] - a - t[..., None] * ab
    n = np.sqrt(np.einsum("pci,pci->pc", d, d))
    return n - (ra * (1 - t) + rb * t), d / np.maximum(n, 1e-6)[..., None]


def over_sleeve(p, gap=6.0):
    """Lays the grid of the left cape over the sleeve instead of through it."""
    c, r, _, pair = arm_shapes()
    a, b = pair.T
    free = smooth(0.08, 0.24, np.linspace(0, 1, len(p)))[:, None]
    base, move = p, np.zeros_like(p)
    for i in range(40):
        g, way = gaps((base + move).reshape(-1, 3), c[a], c[b], r[a], r[b])
        k = np.argmin(g, 1)
        n = np.arange(len(k))
        out = (way[n, k] * np.maximum(gap - g[n, k], 0)[:, None]).reshape(p.shape) * free[..., None]
        move = move + out
        if i < 34:
            move = gaussian_filter(move, (1.2, 1.6, 0), mode="nearest")
    return base + move


def cape():
    return K.cape(over_sleeve)


# Trunk and legs: place, bones, radius. A point that starts nearer than the radius keeps its distance.
TRUNK = [((14, 2, 385), {"spine_03": 1}, 24), ((15, 2, 345), {"spine_02": .6, "spine_03": .4}, 29), ((16, 2, 305), {"spine_01": .7, "pelvis": .3}, 32), ((20, 8, 275), {"pelvis": 1}, 46)]
LEGS = [((36, 4, 240), {"thigh_l": .45, "pelvis": .55}, 60), ((47, 5, 200), {"thigh_l": .85, "pelvis": .15}, 64), ((52, 4, 165), {"thigh_l": .75, "calf_l": .25}, 64), ((54, 6, 132), {"calf_l": .6, "thigh_l": .4}, 59),
        ((53, 8, 92), {"calf_l": 1}, 34), ((56, 6, 40), {"foot_l": 1}, 28)]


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


class Cape:
    def __init__(self):
        m = cape().both()
        p = m.all()
        n = ROWS * COLS
        half = len(p) // 2
        idx = np.arange(n).reshape(ROWS, COLS)[:, ::STEP]
        mid = lambda k: (p[k + idx] + p[k + n + idx]) / 2
        self.x0 = np.stack([mid(0), mid(half)])
        self.names, w = S.weights("cape", p, m.tags())
        self.w = np.stack([w[idx], w[half + idx]])
        names, w = S.weights("mantle", self.x0.reshape(-1, 3), None)
        self.mantle = names, w.reshape(2, ROWS, -1, len(names))
        self.shapes = Shapes()
        v = np.linspace(0, 1, ROWS)
        self.pin = smooth(0.20, 0.03, v)[None, :, None, None]
        self.way = v[None, :, None, None]
        self.free = smooth(0.10, 0.22, v)  # hidden under the mantle, the sleeve may touch the cape
        self.links = []
        for (di, dj), k in {(0, 1): .9, (1, 0): .9, (1, 1): .35, (1, -1): .35, (0, 2): .12, (2, 0): .12, (0, 4): .05, (4, 0): .05}.items():
            self.link(di, dj, k)
        # The trunk and the legs never push the cape further out than it hangs at rest.
        a = self.shapes.place({n: (np.eye(3), np.zeros(3)) for n in self.shapes.names})
        self.room = []
        for s in (0, 1):
            d = self.distance(self.x0[s], a[s])[0]
            self.room.append(d)
        self.x = None

    def link(self, di, dj, k):
        """Pairs of points in batches in which no point comes twice."""
        i, j = np.mgrid[0:ROWS, 0:self.x0.shape[2]]
        on = (i + di < ROWS) & (j + dj < self.x0.shape[2]) & (j + dj >= 0)
        i, j = i[on], j[on]
        turn = (i // di) % 2 if di else (j // dj) % 2
        c = self.x0.shape[2]
        for t in (0, 1):
            a, b = (i * c + j)[turn == t], ((i + di) * c + j + dj)[turn == t]
            q = self.x0.reshape(2, -1, 3)
            self.links.append((a, b, np.linalg.norm(q[:, a] - q[:, b], axis=-1), k))

    def distance(self, x, balls, some=slice(None)):
        a, b = self.shapes.pair[some].T
        return gaps(x.reshape(-1, 3), balls[a], balls[b], self.shapes.rad[a], self.shapes.rad[b])

    def near(self, x, places):
        """The points and capsules of each pair of sides that can meet in this frame."""
        self.close = {}
        for i in (0, 1):
            for s in (0, 1):
                g = np.min([self.distance(x[i], q[s])[0] for q in places], 0)
                if s != i:
                    g[:, ~self.shapes.hand] = 99
                self.close[i, s] = np.nonzero(g.min(1) < 22)[0], np.nonzero(g.min(0) < 22)[0]

    def push(self, x, balls, gap):
        """Moves points of one side out of the shapes. Returns the shift and how hard each was touched."""
        q = x.reshape(-1, 3)
        out, hit = np.zeros_like(q), np.zeros(len(q))
        for s in (0, 1):
            pts, caps = self.close[self.side, s]
            if not len(pts) or not len(caps):
                continue
            gone, way = self.distance(q[pts] + out[pts], balls[s], caps)
            if s == self.side:
                arm = self.shapes.arm[caps]
                keep = np.where(arm, gap, np.minimum(1.0, self.room[s][np.ix_(pts, caps)] - 0.3))
                depth = (keep - gone) * np.where(arm, np.repeat(self.free, x.shape[1])[pts][:, None], 1)
            else:  # the other arm reaches over at most with its hand
                depth = gap - gone
            i = np.arange(len(pts))
            k = np.argmax(depth, 1)
            d = np.maximum(depth[i, k], 0)
            out[pts] += way[i, k] * d[:, None]
            hit[pts] = np.maximum(hit[pts], d)
        return out.reshape(x.shape), hit.reshape(x.shape[:2])

    def carried(self, pose):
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
        return top, ease, turn, pose["spine_03"][1] + r @ np.array([0, 0, 366.0])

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
                q = x.reshape(2, -1, 3)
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
                for self.side in (0, 1):
                    out, hit = self.push(x[self.side], balls, 4.5)
                    x[self.side] += out
                    # Cloth that is touched goes along with the arm a little.
                    drag = np.clip(hit / 4, 0, 1)[..., None] * 0.12
                    self.old[self.side] += (x[self.side] - self.old[self.side]) * drag
                # The two halves stay on their own side of the spine, and off the ground.
                for i, m in ((0, 1), (1, -1)):
                    side = (x[i] - chest) @ turn[:, 0] * m
                    x[i] += turn[:, 0] * (m * np.maximum(4 - side, 0))[..., None]
                x[..., 2] = np.maximum(x[..., 2], 4)
            self.x = x
        return self.x

    def run(self, poses, loop):
        """The sheet for each pose of an action. A loop runs until it repeats."""
        at = [(self.shapes.place(p), *self.carried(p)) for p in poses]
        still = {n: (np.eye(3), np.zeros(3)) for n in poses[0]}
        rest = (self.shapes.place(still), *self.carried(still))
        self.x, self.old = self.x0.copy(), self.x0.copy()
        last = rest
        for i in range(1, 61):  # the arms come down from the rest pose, then the cloth calms down
            k = float(smooth(0, 30, i))
            now = tuple(a * (1 - k) + b * k for a, b in zip(rest, at[0]))
            self.step(now, last)
            last = now
        n = len(poses) - 1
        if not loop:
            out = [self.x.copy()]
            for i in range(1, n + 1):
                out.append(self.step(at[i], at[i - 1]).copy())
            return at, np.array(out)
        cycles = []
        for c in range(max(3, -(-120 // n))):
            out = [self.x.copy()]
            for i in range(1, n + 1):
                out.append(self.step(at[i], at[i - 1]).copy())
            cycles.append(np.array(out))
        a, b = cycles[-1], cycles[-2]
        k = smooth(n * 0.6, n, np.arange(n + 1))[:, None, None, None, None]
        return at, a * (1 - k) + b * k

    def face(self, y):
        """Which way each point of the two sheets faces."""
        return np.stack([normals(y[0]), -normals(y[1])])

    def solve(self, job):
        poses, loop = job
        at, sheets = self.run(poses, loop)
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
                for self.side in (0, 1):
                    o, hit = self.push(skin[self.side], a[0], 3.0)
                    y[self.side] += o * 1.3
                    deep = max(deep, hit[7:].max())
                goal = both(y)
            worst.append(deep)
            out.append({self.names[b]: (R[b].copy(), t[b].copy()) for b in bones})
        return out, np.array(worst)
