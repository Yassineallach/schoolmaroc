"""The wings of the cape as two sheets, and the shapes of the body they hang on."""
import numpy as np
import cloth as K
import skeleton as S

ROWS, COLS = 26, 11
FACING = (1, -1)
PIN, FREE = (0.14, 0.03), (0.04, 0.12)
WIND = 4.0
# Trunk and legs: place, bones, radius. A point that starts nearer than the radius keeps its distance.
TRUNK = [((12, 0, 325), {"spine_03": 1}, 30), ((14, 0, 290), {"spine_02": .5, "spine_03": .5}, 34), ((16, 0, 250), {"spine_01": .6, "spine_02": .4}, 40), ((18, 0, 216), {"pelvis": 1}, 44)]
LEGS = [((28, 4, 184), {"tail_l_01": 1}, 48), ((32, 6, 150), {"tail_l_02": 1}, 50), ((42, 1, 120), {"thigh_l": .8, "calf_l": .2}, 46), ((45, 1, 98), {"thigh_l": .5, "calf_l": .5}, 46), ((45, 1, 80), {"calf_l": 1}, 42),
        ((45, 5, 48), {"calf_l": 1}, 33), ((46, 2, 18), {"foot_l": 1}, 30)]


def sheets():
    """The rest places of both sheets, with the weights of their bones and of the cloth they hang from."""
    u, v = np.meshgrid(np.linspace(0, 1, COLS), np.linspace(0, 1, ROWS))
    left = K.wing_at(u.ravel(), v.ravel()).reshape(ROWS, COLS, 3)
    x0 = np.stack([left, left * [-1, 1, 1]])
    p, t = x0.reshape(-1, 3), np.tile(K.code(u, v).ravel(), 2)
    names, w = S.weights("cape", p, t)
    top, k = S.weights("mantle", p, None)
    return x0, (names, w.reshape(*x0.shape[:3], -1)), (top, k.reshape(*x0.shape[:3], -1))
