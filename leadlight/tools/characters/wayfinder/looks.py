"""The measures of the Wayfinder's head and body, in pixels of his sheet."""
import numpy as np
from lib import bump, unit

# Rings from the crown to below the collar: front y z, side x y z, back y z, squareness of the front.
RINGS = np.array([
    [0, 550, 0, 0, 550, 0, 550, 2.0],
    [-30, 545, 28, 2, 545, 32, 543, 2.0],
    [-51, 532, 41, 2, 530, 46, 526, 2.1],
    [-60, 512, 46, 2, 508, 54, 503, 2.3],
    [-60, 495, 46, 2, 490, 53, 485, 2.6],
    [-57, 480, 43.5, 1, 475, 48, 468, 2.8],
    [-55.5, 468, 41.5, -2, 463, 40, 455, 2.7],
    [-55, 456, 37.5, -6, 452, 30, 444, 2.45],
    [-54, 446, 31.5, -13, 445, 23, 436, 2.25],
    [-50.5, 437, 22.5, -21, 438.2, 17, 430, 2.1],
    [-43, 431.8, 14, -17, 433.5, 15.5, 425, 2.0],
    [-24, 431.5, 12.4, -3, 429, 15, 420, 2.0],
    [-16.5, 424, 12.6, -1, 418, 15, 413, 2.0],
    [-17, 412, 14.5, 0, 408, 16, 405, 2.0],
    [-21, 398, 21, 2, 396, 19, 396, 2.0]], float)

EYE = np.array([20.6, 473.6])  # where the iris looks from, seen from the front
BALL, BALL_R = np.array([13.7, -26.6, 473.6]), 26.0
UPPER = np.array([[12.8, 473.4], [15.0, 478.2], [19.0, 480.6], [24.0, 481.0], [29.5, 479.3], [35.4, 475.6]])
LOWER = np.array([[12.8, 473.4], [14.6, 468.4], [18.6, 465.4], [23.5, 464.7], [30.0, 467.2], [35.4, 475.6]])
LID = 1.0  # size of the lids against the first character
BROW = np.array([[10.6, 490.6], [14, 492.2], [20, 494.0], [27, 493.2], [33.5, 489.2]])
BROW_THICK = 1.9
MOUTH = np.array([7.2, 447.6])  # half width, height
MOUTH_BLOCK = 4  # columns of the face to each side that the mouth is sewn into; must be wider than it
EAR_AT, EAR_SIZE, EAR_OUT = np.array([47.0, 4.2, 470.5]), 1.0, 0.30
IRIS = 6.7, 8.8, 3.0, 4.2, .6  # half sizes of the iris and the pupil, and how much higher the pupil sits
GLINT = [((-2.3, 3.1), (2.3, 3.1), 1.45, 1.75), ((2.0, -3.9), (-2.0, -3.9), 0.65, 0.75)]
# Columns and rows of the net of the face. Columns 3 to 12 hold an eye, rows 8 to 16 too, 18 to 23 the mouth.
COLS = [0, 2.2, 4.8, 7.6, 11, 14.6, 18.2, 21.8, 25.4, 29, 32.6, 36.2, 39.6]
ZF = [546.5, 540, 531, 521, 511, 503, 496.5, 491.5, 487.5, 484, 480.4, 476.8, 473.2, 469.6, 466, 462.6, 459.6, 456.8,
      453.6, 450.8, 447.6, 444.4, 441.4, 438.2, 435.2]

# Blush: place, reach and strength of each spot.
BLUSH = [((25, -40, 455), (10, 30, 6.5), .42), ((0, -64, 461), (5, 12, 4), .35), ((0, -52, 440), (7, 20, 3), .30), ((0, -52, 447.6), (6.5, 20, 1.5), .85)]
LASH, LASH_LOW, WING = 1.0, 1.0, 1.0
EAR_DEEP, SMILE = 1.0, 0.25

# Joints of the character's left side. The rig uses the same numbers.
HIP, KNEE, ANKLE = np.array([21.0, 4, 205]), np.array([40.0, 1, 128]), np.array([52.0, 13, 52])
BALL_JOINT, TOE = np.array([64.0, -29, 12]), np.array([70.0, -52, 9])
FOOT_ENDS = 24, 21  # the tip of the toes ahead of the ball, the heel behind the ankle
CLAV, SHOULDER = np.array([8.0, -2, 400]), np.array([37.0, 3, 392])
ELBOW, WRIST = np.array([78.0, 5, 337]), np.array([113.0, -5, 284])
HAND = unit(np.array([0.50, -0.10, -0.86]))  # the way the hand points
TRUNK = np.array([[196, 14, -10, 16], [203, 30, -27, 32], [215, 38, -33, 38], [240, 40.5, -34, 36], [268, 38, -34, 31], [300, 34.5, -34, 27],
                  [325, 35, -35, 27], [350, 38.5, -36, 31], [372, 39.5, -33, 33], [388, 35, -27, 31], [398, 24, -21, 24], [404, 17, -18, 18]], float)  # height, half width, front, back

ARM_R = [10, 11.5, 10.5, 8.6, 8.8, 6.6, 6.2]
LEG_R = [17, 18, 16, 12.5, 12.0, 8.6, 9.5]
# Size of the hand: across the palm, along it, its depth, the fingers' length and thickness.
HAND_SIZE = dict(palm=(1, 1, 1), long=1, thick=1, curl=(0.16, 0.2, 0.24, 0.3))

# Balls round the hand that keep cloth away: place along the hand and radius of the cuff and the wrist, then the radii of palm, knuckles, fingers.
REACH = dict(cuff=(3, 14.5), wrist=(9, 9.5), palm=10.5, root=5.5, finger=5.0)

# The volume of the hair: its middle, radii (side, front, back, up, down) and the parting.
HAIR_AT, HAIR_R = np.array([0.0, -4.0, 494.0]), (51.0, 60.0, 62.0, 60.0, 58.0)
# Cross section of a lock: place across, height, and depth of its strands.
STRANDS = [(-1.0, 0, 0), (-0.72, 0.62, 0.10), (-0.38, 0.9, -0.16), (0, 1.0, 0.12), (0.38, 0.9, -0.16), (0.72, 0.62, 0.10), (1.0, 0, 0), (0.55, -0.32, 0), (0, -0.42, 0), (-0.55, -0.32, 0)]
PART = np.array([0.0, -30.0, 550.0])


def relief(x, z):
    """How far the face stands out."""
    x = np.abs(x)
    nose = 5.2 * np.exp(-(x / 3.6) ** 2) * np.where(z > 459, np.exp(-((z - 459) / 5.0) ** 2), np.exp(-((z - 459) / 2.7) ** 2))
    d = nose + 1.2 * bump(x, z, 0, 470, 6, 9) + 0.9 * bump(x, z, 3.1, 457, 1.9, 1.7)
    d += -2.4 * bump(x, z, 17, 478, 11, 8) + 2.2 * bump(x, z, 23, 456, 11, 8) + 0.8 * bump(x, z, 18, 491, 12, 4)
    d += 1.9 * bump(x, z, 0, 448, 9, 6) + 1.0 * bump(x, z, 2, 450.6, 4.2, 1.5) + 1.3 * bump(x, z, 0, 445.0, 5, 1.8)
    return d - 1.3 * bump(x, z, 0, 441.3, 6, 2.0) + 1.6 * bump(x, z, 0, 435.5, 8, 4) - 0.5 * bump(x, z, 0, 453.4, 1.3, 1.6)
