"""The measures of the Glazier. One pixel of the sheet is 1.1526 of these units, and he is 565 of them tall."""
import numpy as np
from lib import unit

LEGS = 0.74  # length of the legs against the first characters, for whom the poses are written
HIP, KNEE, ANKLE = np.array([31.0, 3, 150]), np.array([37.5, -2, 90]), np.array([44.0, 6, 31])
BALL_JOINT, TOE = np.array([47.0, -26, 9]), np.array([48.5, -46, 8])
FOOT_ENDS = 20, 27  # the tip of the toes ahead of the ball, the heel behind the ankle
CLAV, SHOULDER = np.array([8.0, -2, 334]), np.array([52.0, 4, 322])
ELBOW, WRIST = np.array([78.0, 5, 257]), np.array([97.0, -3, 190])
HAND = unit(np.array([0.16, -0.08, -0.98]))
SPINE = {"pelvis": 160, "spine_01": 214, "spine_02": 252, "spine_03": 292, "neck_01": 350, "head": 377}
FINGERS = {5: "thumb", 1: "fingers"}
BALL = np.array([32.0, -20.0, 434.0])  # what an eye turns about

# Balls round the hand that keep cloth away: place along the hand and radius, then palm and fingers.
REACH = dict(cuff=(-6, 25.0), wrist=(4, 23.0), palm=17.0, root=12.0, finger=12.0)


def ring(turn, rx, front, back):
    """A point round the body: turn 0 is the front, positive to his left."""
    c = np.cos(turn)
    return np.stack([rx * np.sin(turn), np.where(c > 0, -front * c, -back * c)], -1)


# Tunic, from the neck to the hem: height, half width, front, back.
TUNIC = np.array([[352, 27, 26, 26], [340, 45, 33, 33], [322, 54, 39, 37], [296, 54, 42, 39], [256, 58, 49, 41], [222, 61, 54, 43],
                  [190, 70, 58, 46], [150, 82, 62, 50], [80, 95, 68, 56]], float)


def tunic(turn, z, out=0.0):
    k = TUNIC[::-1]
    r = [np.interp(z, k[:, 0], k[:, i]) + out for i in (1, 2, 3)]
    return np.concatenate([ring(np.asarray(turn, float), *r), np.broadcast_to(z, np.shape(turn))[..., None]], -1)
