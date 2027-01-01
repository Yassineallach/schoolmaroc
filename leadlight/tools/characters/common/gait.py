"""Legs that walk and run. While a foot stands, it rolls from heel to toe and keeps its place on the ground;
while it swings, the thigh, the knee and the ankle turn by curves that meet both ends without a kink.
Lengths are written for legs of the first characters: K takes them to those of this one."""
import numpy as np
from scipy.interpolate import CubicSpline, PchipInterpolator
import body as B
import looks
import skeleton as S
from lib import smooth
from weighting import SPINE_Y

K = getattr(looks, "LEGS", 1.0)
HIP, KNEE, ANKLE, BALL, TOE = (p / K for p in (B.HIP, B.KNEE, B.ANKLE, B.BALL, B.TOE))
FOOT_ENDS = tuple(d / K for d in looks.FOOT_ENDS)
L1, L2 = np.linalg.norm(KNEE - HIP), np.linalg.norm(ANKLE - KNEE)
PELVIS = np.array([0, SPINE_Y["pelvis"], S.SPINE["pelvis"]], float) / K
SHIN_BACK = np.degrees(np.arctan2(ANKLE[1] - KNEE[1], KNEE[2] - ANKLE[2]))  # of the shin at rest


def about(axis, deg):
    c, s = np.cos(np.radians(deg)), np.sin(np.radians(deg))
    i, j = [k for k in range(3) if k != axis]
    m = np.eye(3)
    m[i, i] = m[j, j] = c
    m[j, i], m[i, j] = (s, -s) if axis != 1 else (-s, s)
    return m


def hip(p, side):
    """Where the hip joint of a side is once the pelvis is posed. side is 1 for the left, -1 for the right."""
    r = about(1, -p["prz"]) @ about(2, p["pry"]) @ about(0, p["prx"])
    return r @ (HIP * [side, 1, 1] - PELVIS) + PELVIS + [p["px"], p["py"], p["pz"]]


def sole(yaw):
    """From the ankle to the ball and to the heel of a foot that stands flat."""
    c, s = np.cos(np.radians(yaw)), np.sin(np.radians(yaw))
    m = np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])
    d = (TOE - ANKLE) * [1, 1, 0]
    d = d / np.linalg.norm(d)
    return m @ (BALL - ANKLE), m @ (-d * FOOT_ENDS[1] - [0, 0, ANKLE[2]])


def rolled(flat, pitch, yaw=None):
    """The ankle of a foot that is pitched by some degrees and still touches where it stood flat."""
    v = sole(-S.STRAIGHT if yaw is None else yaw)[0 if pitch > 0 else 1]
    return flat + v - about(0, pitch) @ v


def bend(h, a):
    """Angles of thigh and knee that take the ankle to a. The third number tells how far the leg is stretched."""
    d = a - h
    n = min(np.linalg.norm(d), (L1 + L2) * 0.9999)
    knee = np.arccos((n * n - L1 * L1 - L2 * L2) / (2 * L1 * L2))
    thigh = np.arctan2(-d[1], -d[2]) + np.arcsin(L2 * np.sin(knee) / n)
    return np.degrees(thigh), np.degrees(knee), np.linalg.norm(d) / (L1 + L2)


class Gait:
    """speed: ground covered in one round. hold: share of it that a foot stands. start: how far the ankle is
    behind the middle as it lands. roll: pitch of the standing foot as (time, degrees). swing: (time, thigh, knee, ankle)."""

    def __init__(self, body, speed, hold, start, track, roll, swing, tilt=0.0):
        self.tilt = tilt  # of the pelvis at rest
        self.body, self.speed, self.hold, self.start, self.track = body, speed, hold, start, track
        t, d = np.array(roll, float).T
        self.roll = PchipInterpolator(t * hold, d)
        self.air = {}
        for side in (1, -1):
            a, b = self.angles(hold, side), self.angles(0, side)
            e = 0.004
            da, db = (a - self.angles(hold - e, side)) / e, (self.angles(e, side) - b) / e
            keys = [a] + [np.array(k[1:], float) for k in swing] + [b]
            at = [hold] + [k[0] for k in swing] + [1.0]
            self.air[side] = CubicSpline(at, keys, bc_type=((1, da), (1, db)))

    def hip(self, t, side):
        p = self.body(t if side == 1 else t + 0.5)
        return hip({**p, "prx": p["prx"] + self.tilt}, side)

    def stand(self, t):
        pitch = float(self.roll(t))
        flat = np.array([0, self.start + self.speed * t, ANKLE[2]])
        return rolled(flat, pitch), pitch

    def angles(self, t, side):
        a, pitch = self.stand(t)
        h = self.hip(t, side)
        thigh, knee, _ = bend(h * [0, 1, 1], a)
        return np.array([thigh, knee, pitch - (knee - thigh - SHIN_BACK)])

    def foot(self, t, side):
        """Ankle, pitch and turn of the toes at a time after this foot has landed."""
        t = t % 1
        if t <= self.hold:
            a, pitch = self.stand(t)
            return a, pitch, max(pitch, 0)
        thigh, knee, ankle = self.air[side](t)
        h = self.hip(t, side)
        u, w = np.radians(thigh), np.radians(thigh - knee)
        a = h * [0, 1, 1] - [0, L1 * np.sin(u) + L2 * np.sin(w), L1 * np.cos(u) + L2 * np.cos(w)]
        last = float(self.roll(self.hold))
        return a, knee - thigh - SHIN_BACK + ankle, last * (1 - smooth(0, 0.12, t - self.hold))

    def pose(self, t):
        p = dict(self.body(t))
        for s, side in (("l", 1), ("r", -1)):
            a, pitch, toes = self.foot(t if side == 1 else t + 0.5, side)
            p.update({s + "x": self.track + getattr(S, "WIDER", 0) - ANKLE[0] + S.NARROW, s + "y": a[1] - ANKLE[1], s + "z": a[2] - ANKLE[2], s + "p": pitch, s + "t": float(toes)})
        return p
