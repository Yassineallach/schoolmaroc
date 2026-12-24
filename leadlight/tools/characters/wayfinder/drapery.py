"""The cape as two sheets, one over each arm, and the shapes of the body it hangs on."""
import numpy as np
from scipy.ndimage import gaussian_filter
from lib import smooth
from capsules import arm_shapes, gaps
import cloth as K
import skeleton as S

ROWS, COLS = 30, 37  # the grid of the cape mesh
STEP = 2  # the sheet uses every second column
FACING = (1, -1)
PIN, FREE = (0.20, 0.03), (0.10, 0.22)  # where the mantle holds the cape, and where the sleeve may touch it unseen
WIND = 0.0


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


def sheets():
    """The rest places of both sheets, with the weights of their bones and of the mantle."""
    m = cape().both()
    p = m.all()
    n, half = ROWS * COLS, len(p) // 2
    idx = np.arange(n).reshape(ROWS, COLS)[:, ::STEP]
    x0 = np.stack([(p[k + idx] + p[k + n + idx]) / 2 for k in (0, half)])
    names, w = S.weights("cape", p, m.tags())
    top, v = S.weights("mantle", x0.reshape(-1, 3), None)
    return x0, (names, np.stack([w[idx], w[half + idx]])), (top, v.reshape(*x0.shape[:3], -1))
