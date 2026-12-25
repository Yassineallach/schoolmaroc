"""The measures of the Adventurer's head and body. One pixel of his sheet is 1.2876 of these units."""
import numpy as np
from lib import bump, smooth, unit

# Rings from the crown to below the collar: front y z, side x y z, back y z, squareness of the front.
RINGS = np.array([
    [0, 560, 0, 0, 560, 0, 560, 2.0],
    [-30, 555, 30, 2, 555, 34, 553, 2.0],
    [-51, 541, 43, 2, 539, 49, 535, 2.1],
    [-59, 520, 47.5, 2, 516, 58, 511, 2.3],
    [-60, 503, 48, 2, 498, 57, 493, 2.5],
    [-58, 487, 47, 1, 482, 52, 475, 2.6],
    [-57, 473, 45.5, -1, 468, 42, 460, 2.6],
    [-57.5, 460, 42.5, -5, 456, 31, 448, 2.4],
    [-57, 449, 36.5, -12, 448, 23, 439, 2.25],
    [-53.5, 438, 26, -20, 439.5, 17, 431, 2.1],
    [-45, 430.5, 16, -17, 433, 16.5, 425, 2.0],
    [-25, 430, 15, -4, 428, 17, 420, 2.0],
    [-19, 423, 15.5, -1, 417, 17, 413, 2.0],
    [-19, 411, 17.5, 0, 407, 17.5, 405, 2.0],
    [-22, 398, 23, 2, 396, 20, 396, 2.0]], float)

EYE = np.array([22.6, 483.2])  # where the iris looks from, seen from the front
BALL, BALL_R = np.array([13.0, -28.0, 483.2]), 28.0
UPPER = np.array([[12.6, 480.4], [14.6, 487.6], [19.6, 493.4], [26.5, 495.2], [33.4, 492.0], [38.4, 483.4]])
LOWER = np.array([[12.6, 480.4], [15.2, 475.0], [21.0, 471.8], [28.4, 471.6], [34.6, 475.6], [38.4, 483.4]])
LID = 1.4  # size of the lids against the first character
BROW = np.array([[12.5, 500.6], [16.5, 502.8], [23, 505.4], [31, 505.4], [40.5, 500.2]])
BROW_THICK = 4.7
MOUTH = np.array([12.6, 451.8])  # half width, height
MOUTH_BLOCK = 5  # columns of the face to each side that the mouth is sewn into; must be wider than it
EAR_AT, EAR_SIZE, EAR_OUT = np.array([42.5, 7.6, 470.5]), 1.12, 0.86
IRIS = 8.8, 11.4, 4.4, 6.5, 1.2  # half sizes of the iris and the pupil, and how much higher the pupil sits
GLINT = [((3.0, 4.6), (-3.0, 4.6), 1.55, 1.7), ((-3.2, 4.2), (3.2, 4.2), 0.8, 0.9)]
# Columns and rows of the net of the face. Columns 3 to 12 hold an eye, rows 8 to 16 too, 18 to 23 the mouth.
COLS = [0, 3.4, 6.6, 9.4, 13.4, 17.6, 21.4, 25.0, 28.6, 32.2, 35.8, 39.4, 42.6]
ZF = [556, 550, 541, 532, 523, 516, 510.5, 506.5, 502.8, 498.4, 493.6, 488.6, 483.6, 478.6, 473.8, 469.0, 464.6, 461.2,
      457.8, 455.0, 452.4, 449.8, 447.0, 443.8, 440.0]
# Blush: place, reach and strength of each spot.
BLUSH = [((29, -42, 464), (14, 30, 9.5), .5), ((0, -74, 465), (11, 26, 7.5), .8), ((0, -66, 453.5), (9, 14, 2.2), .8), ((0, -54, 443), (8, 20, 3), .15), ((0, -56, 451), (11, 20, 1.9), .75)]
LASH, LASH_LOW, WING = 0.9, 0.7, 0.4
EAR_DEEP, SMILE = 2.0, 3.0

# Joints of the character's left side. The rig uses the same numbers. The knee lies on the line from hip to
# ankle seen from the front, and before it seen from the side, so that the leg folds forward.
HIP, KNEE, ANKLE = np.array([32.0, 4, 205]), np.array([43.7, -1.5, 126]), np.array([56.0, 17, 43])
BALL_JOINT, TOE = np.array([73.0, -23.6, 11]), np.array([78.4, -48.7, 9])
DRAWN_ANKLE = np.array([69.5, 17, 50])  # where the sheet has it: he stands there with his legs apart
INWARD, TURNED = DRAWN_ANKLE[0] - ANKLE[0], np.radians(5)
LEG_END = 62  # height at which the bare leg stops inside the boot
FOOT_ENDS = 34, 35  # the tip of the toes ahead of the ball, the heel behind the ankle
CLAV, SHOULDER = np.array([9.0, -4, 396]), np.array([46.0, 5, 384])
ELBOW, WRIST = np.array([91.0, 9, 332]), np.array([128.0, 7, 290])
HAND = unit(np.array([0.42, -0.08, -0.90]))  # the way the hand points
TRUNK = np.array([[190, 16, -12, 16], [198, 33, -29, 32], [212, 42, -36, 38], [240, 45, -40, 36], [268, 43, -42, 31], [300, 41, -42, 28],
                  [325, 42, -41, 27], [350, 43, -39, 28], [372, 42, -35, 28], [388, 36, -28, 27], [398, 25, -22, 22], [404, 18, -19, 18]], float)  # height, half width, front, back
ARM_R = [15, 16, 15.5, 14.6, 13.6, 11.4, 10.4]
LEG_R = [18, 19, 17, 14.5, 13.5, 12.0, 11.0]
# Size of the hand against the first character: across the palm, along it, its depth, fingers' length and thickness.
HAND_SIZE = dict(palm=(1.78, 1.5, 1.6), long=1.14, thick=1.68, curl=(0.10, 0.14, 0.18, 0.24))

# Balls round the hand that keep cloth away: place along the hand and radius of the cuff and the wrist, then the radii of palm, knuckles, fingers.
REACH = dict(cuff=(1, 18.5), wrist=(10, 14.0), palm=14.0, root=8.0, finger=7.5)

# The volume of the hair: its middle, radii (side, front, back, up, down) and the point its locks spring from.
HAIR_AT, HAIR_R = np.array([0.0, 0.0, 506.0]), (59.0, 66.0, 66.0, 58.0, 64.0)
# Cross section of a lock: place across, height, and depth of its strands.
STRANDS = [(-1.0, 0, 0), (-0.80, 0.55, 0.06), (-0.62, 0.74, -0.16), (-0.40, 0.90, 0.10), (-0.18, 0.98, -0.20), (0.06, 1.0, 0.12), (0.30, 0.94, -0.18), (0.54, 0.80, 0.08), (0.76, 0.58, -0.08),
           (1.0, 0, 0), (0.55, -0.32, 0), (0, -0.42, 0), (-0.55, -0.32, 0)]
PART = np.array([17.0, -44.0, 553.0])


def relief(x, z):
    """How far the face stands out."""
    x = np.abs(x)
    nose = 10.5 * np.clip(1 - (x / 8.8) ** 2 - ((z - 465.4) / 7.5) ** 2, 0, 1) ** 0.45 + 2.2 * np.exp(-(x / 5.0) ** 2 - (np.maximum(z - 467, 0) / 11) ** 2 - (np.minimum(z - 467, 0) / 5) ** 2)
    d = nose + 1.5 * bump(x, z, 0, 478, 7, 11) + 1.6 * bump(x, z, 4.9, 463.4, 2.6, 2.3)
    d += -2.2 * bump(x, z, 19, 488, 12, 11) + 2.6 * bump(x, z, 27, 463, 12, 9) + 1.0 * bump(x, z, 21, 503, 14, 5)
    d += 1.8 * bump(x, z, 0, 452, 12, 7) + 0.9 * bump(x, z, 3, 455.0, 6.0, 1.8) + 1.5 * bump(x, z, 0, 448.6, 7, 2.2)
    return d - 1.3 * bump(x, z, 0, 444.2, 8, 2.2) + 1.6 * bump(x, z, 0, 437.0, 10, 4) - 0.5 * bump(x, z, 0, 459.0, 1.6, 1.8)


def under_him(p, foot=False):
    """Brings what is worn on the legs from the wide stand of the sheet in under the hips. A foot turns forward too."""
    p = np.array(p, float)
    side = np.where(p[..., 0] < 0, -1.0, 1.0)
    x, y = np.abs(p[..., 0]), p[..., 1]
    if foot:
        u, v, c, s = x - DRAWN_ANKLE[0], y - DRAWN_ANKLE[1], np.cos(TURNED), np.sin(TURNED)
        x, y = DRAWN_ANKLE[0] + u * c + v * s, DRAWN_ANKLE[1] - u * s + v * c
    x = x - INWARD * smooth(203, 140, p[..., 2]) * smooth(0, 22, x)
    return np.stack([x * side, y, p[..., 2]], -1)
