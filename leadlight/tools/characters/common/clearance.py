"""Keeps hands and forearms out of the clothes: finds how far each arm must swing away in every frame."""
import numpy as np
from scipy.ndimage import gaussian_filter1d, maximum_filter1d
from scipy.spatial import cKDTree
from lib import unit
from capsules import arm_shapes
import body as B
import skeleton as S

# Ways for the upper and the lower arm to give, for the left: the whole arm swings, or mostly the forearm.
WAYS = [(np.array(u, float), np.array(u, float) * 0.85) for u in ([1, 0, 0], [0.75, -0.65, 0], [0, -1, 0], [0.75, 0.65, 0], [0.6, -0.4, 0.7], [0, -0.7, 0.7])]
WAYS += [(np.array(f, float) * 0.35, np.array(f, float)) for f in ([1, 0, 0], [0.85, -0.55, 0], [0.4, -0.9, 0])]
STEP = 0.1
STEPS = np.arange(0, 1.21, STEP)
DEEP = 24.0  # further from the cloth than this counts as outside
GAP = 0.8


def turn(a, b):
    """The shortest rotation from direction a to each direction b."""
    v, c = np.cross(a, b), b @ a
    k = np.zeros((len(b), 3, 3))
    k[:, 0, 1], k[:, 0, 2], k[:, 1, 2] = -v[:, 2], v[:, 1], -v[:, 0]
    k -= k.transpose(0, 2, 1)
    return np.eye(3) + k + k @ k / (1 + c)[:, None, None]


class Arms:
    def __init__(self, parts):
        p, n, w = [], [], []
        self.names = sorted(S.bones())
        for m in parts:
            if m["name"] in S.NEAR_HANDS:
                q = m["shape"].all()
                names, v = S.weights(m["move"], q, m["shape"].tags())
                full = np.zeros((len(q), len(self.names)))
                full[:, [self.names.index(b) for b in names]] = v
                o = outward(q, m["shape"].f)
                # Of cloth with two faces only the outer one counts.
                keep = (o[:, 0] * q[:, 0] + o[:, 1] * q[:, 1] > 0) if m["name"].startswith(("Coat", "Banner", "Vest")) else np.ones(len(q), bool)
                p.append(q[keep]), n.append(o[keep]), w.append(full[keep])
        p, n, w = np.concatenate(p), np.concatenate(n), np.concatenate(w)
        used = w.any(0)
        self.p, self.n, self.w, self.bones = p, n, w[:, used], [b for b, u in zip(self.names, used) if u]
        pts, rad, rows, _ = arm_shapes()
        far = [i for i, r in enumerate(rows) if not any(b.startswith(("upper", "clav", "spine")) for b in r)]
        self.balls, self.rad, self.rows = pts[far], rad[far], [rows[i] for i in far]

    def scene(self, pose):
        R, t = np.array([pose[b][0] for b in self.bones]), np.array([pose[b][1] for b in self.bones])
        p = np.einsum("pb,bij,pj->pi", self.w, R, self.p) + self.w @ t
        return cKDTree(p), p, unit(np.einsum("pb,bij,pj->pi", self.w, R, self.n))

    def depth(self, pose, side, aim, way, scene, steps=STEPS):
        """How deep the arm is in the clothes for each step along one way."""
        m, e = (1, "_l") if side == "l" else (-1, "_r")
        k = np.array([m, 1, 1.0])
        chest = pose["spine_03"][0]
        u = unit(np.array([aim[side + "u" + c] for c in "xyz"]) + steps[:, None] * way[0]) * k @ chest.T
        f = unit(np.array([aim[side + "f" + c] for c in "xyz"]) + steps[:, None] * way[1]) * k @ chest.T
        Rc, tc = pose["clavicle" + e]
        U = turn(Rc @ unit((B.ELBOW - B.SHOULDER) * k), u) @ Rc
        elbow = Rc @ (B.SHOULDER * k) + tc + U @ ((B.ELBOW - B.SHOULDER) * k)
        axis = U @ unit((B.WRIST - B.ELBOW) * k)
        L = np.array([turn(a, b[None])[0] for a, b in zip(axis, f)]) @ U
        shift = elbow - L @ (B.ELBOW * k)
        # What hangs on the lower arm keeps its place against it.
        R0, t0 = pose["lowerarm" + e]
        at = np.zeros((len(self.balls), 3))
        for i, r in enumerate(self.rows):
            for b, v in r.items():
                R, t = pose[b[:-2] + e]
                at[i] += v * (R @ (self.balls[i] * k) + t)
        local = (at - t0) @ R0
        q = np.einsum("sij,pj->spi", L, local) + shift[:, None]
        tree, p, n = scene
        d, i = tree.query(q.reshape(-1, 3), k=3)
        d = d * np.where((d[:, 0] < DEEP) & (np.einsum("qkc,qkc->qk", q.reshape(-1, 1, 3) - p[i], n[i]).mean(1) < 0), -1, 1)[:, None]
        return (GAP + self.rad - d[:, 0].reshape(len(steps), -1)).max(1)

    def solve(self, job):
        """For each side the way to give, and how far in each frame."""
        poses, aims, loop = job
        out = {}
        scenes = [self.scene(p) for p in poses]
        for side in "lr":
            best = None
            if max(self.depth(p, side, a, WAYS[0], sc, STEPS[:1])[0] for p, a, sc in zip(poses, aims, scenes)) <= 0:
                out[side] = np.array(WAYS[0]), np.zeros(len(poses))
                continue
            for way in WAYS:
                w = []
                for pose, aim, sc in zip(poses, aims, scenes):
                    d = self.depth(pose, side, aim, way, sc)
                    free = np.nonzero(d <= 0)[0]
                    if d[0] <= 0:
                        w.append(0.0)
                    elif len(free):
                        i = free[0]
                        w.append(STEPS[i - 1] + STEP * d[i - 1] / (d[i - 1] - d[i]))
                    else:
                        w.append(STEPS[np.argmin(d)] + 1)
                cost = np.sum(np.square(w)) * (way[0] @ way[0] + 0.45 * way[1] @ way[1]) * (1 + 2.5 * max(way[0][2], 0))  # lifted elbows look tense
                if best is None or cost < best[0] - 1e-6:
                    best = cost, way, np.array(w)
            _, way, w = best
            mode = "wrap" if loop else "nearest"
            w = w[:-1] if loop else w
            w = gaussian_filter1d(maximum_filter1d(w, 5, mode=mode), 1.6, mode=mode)
            out[side] = np.array(way), np.append(w, w[0]) if loop else w
        return out


def outward(p, faces):
    n = np.zeros_like(p)
    for f in faces:
        q = p[f]
        a = np.cross(q[1] - q[0], q[2] - q[0]) if len(f) == 3 else np.cross(q[2] - q[0], q[3] - q[1])
        n[f] += a
    return n / np.maximum(np.linalg.norm(n, axis=1), 1e-9)[:, None]
