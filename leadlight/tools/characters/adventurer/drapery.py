"""The tail of the scarf as one sheet down the back, and the shapes of the body it hangs on."""
import numpy as np
import scarf as F
import skeleton as S

ROWS, COLS = 30, 13
FACING = (1,)
PIN, FREE = (0.12, 0.02), (0.02, 0.08)
WIND = 5.0
# Trunk, coat and legs: place, bones, radius. A point that starts nearer than the radius keeps its distance.
TRUNK = [((14, 0, 385), {"spine_03": 1}, 34), ((16, 0, 345), {"spine_02": .6, "spine_03": .4}, 38), ((17, 0, 305), {"spine_01": .7, "pelvis": .3}, 48), ((20, 4, 275), {"pelvis": 1}, 50)]
LEGS = [((32, 8, 240), {"tail_l_02": 1}, 52), ((42, 10, 206), {"tail_l_03": 1}, 52), ((51, 4, 165), {"thigh_l": .75, "calf_l": .25}, 50), ((55, 6, 140), {"calf_l": .6, "thigh_l": .4}, 46),
        ((62, 14, 95), {"calf_l": 1}, 34), ((70, 10, 40), {"foot_l": 1}, 32)]


def sheets():
    """The rest places of the sheet, with the weights of its bones and of the folds it hangs from."""
    u, v = np.meshgrid(np.linspace(0, 1, COLS), np.linspace(0, 1, ROWS))
    x0 = F.tail_at(u, v, -0.7)[None]
    p = x0.reshape(-1, 3)
    names, w = S.weights("cape", p, F.code(u, v).ravel())
    top, k = S.weights("mantle", p, None)
    return x0, (names, w.reshape(*x0.shape[:3], -1)), (top, k.reshape(*x0.shape[:3], -1))
