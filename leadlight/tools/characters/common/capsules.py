"""Capsules round the arms: what the loose cloth must not enter."""
import functools
import numpy as np
from lib import unit
from looks import REACH
import body as B
import cloth as K
import skeleton as S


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


@functools.cache
def arm_shapes():
    """The left arm at rest: places, radii, weights by bone, and the pairs that make capsules."""
    path = np.array([B.SHOULDER, B.ELBOW, B.WRIST - unit(B.WRIST - B.ELBOW) * 6])
    c, r = round_shapes(K.sleeve_round().all(), path, 10)
    pts, rad, pair = [*c], [*r], [(i, i + 1) for i in range(len(c) - 1)]
    names, w = S.weights("arm", c, np.zeros(len(c)))
    rows = [{n: v for n, v in zip(names, q) if v} for q in w]

    def add(p, r, by, to=None):
        pts.append(np.asarray(p, float)), rad.append(r), rows.append(by)
        if to is not None:
            pair.append((to, len(pts) - 1))
        return len(pts) - 1
    h = {"hand_l": 1.0}
    cuff = add(B.WRIST + B.HAND * REACH["cuff"][0], REACH["cuff"][1], {"hand_l": .4, "lowerarm_l": .6}, len(c) - 1)
    wrist = add(B.WRIST + B.HAND * REACH["wrist"][0], REACH["wrist"][1], h, cuff)
    fj = S.finger_joints()
    palm = add(np.mean([fj[n][0] for n in ("index", "middle", "ring", "pinky")], 0), REACH["palm"], h, wrist)
    for n, j in fj.items():
        at = add(j[0], REACH["root"], h, wrist if n == "thumb" else palm)
        for k in range(3):
            at = add(j[k + 1], REACH["finger"], {"%s_%02d_l" % (n, k + 1): 1.0}, at)
    return np.array(pts), np.array(rad), rows, np.array(pair)


def gaps(p, a, b, ra, rb):
    """From each point to each capsule: distance from its skin, and the way out."""
    ab = b - a
    t = np.clip((p @ ab.T - np.sum(a * ab, -1)) / np.maximum(np.sum(ab * ab, -1), 1e-6), 0, 1)
    d = p[:, None] - a - t[..., None] * ab
    n = np.sqrt(np.einsum("pci,pci->pc", d, d))
    return n - (ra * (1 - t) + rb * t), d / np.maximum(n, 1e-6)[..., None]
