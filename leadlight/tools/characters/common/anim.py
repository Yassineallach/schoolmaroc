"""Poses and actions. The body is posed by numbers, then the skirts, tassels and ribbons are simulated as
chains of points that keep clear of the legs and the cape as a sheet (drape.py), and everything is keyed."""
import multiprocessing
import os
import bpy
import numpy as np
from mathutils import Matrix, Quaternion, Vector
from scipy.interpolate import CubicSpline
from lib import SCALE, calm, slowed, smooth
import body as B
import clearance
import drape
import lining
import skeleton as S
from looks import FOOT_ENDS

FPS = 30
REST = dict(
    px=0, py=0, pz=0, prx=0, pry=0, prz=0,  # pelvis: place in pixels, then lean, turn, tilt in degrees
    sx=0, sy=0, sz=0, hx=0, hy=0, hz=0,  # spine and head
    lux=.50, luy=.03, luz=-.86, lfx=.36, lfy=-.22, lfz=-.90, lhx=8, lc=.25, lcl=0,  # left arm: upper, lower, hand, curl, collarbone
    rux=.50, ruy=.03, ruz=-.86, rfx=.36, rfy=-.22, rfz=-.90, rhx=8, rc=.25, rcl=0,  # right arm, as if it were the left
    lx=0, ly=0, lz=0, lp=0, lt=0, lyaw=0, rx=0, ry=0, rz=0, rp=0, rt=0, ryaw=0,  # feet: place, pitch, toes, turn
    kl=0, kr=0,  # knees outward
    Blink=0, Smile=0, Jaw_Open=0, Brows_Up=0, Brows_Down=0, Eyes_Wide=0, Eyes_Squint=0, Pout=0, Brows_Angry=0, Brows_Sad=0, look_x=0, look_z=0)
TAU = 2 * np.pi


def ease(t):
    return t * t * (3 - 2 * t)


def keyed(keys):
    """keys: list of (time from 0 to 1, pose). Gives a function of time."""
    ks = [(t, {**REST, **p}) for t, p in keys]

    def f(t):
        for (a, p), (b, q) in zip(ks[:-1], ks[1:]):
            if t <= b:
                k = ease(np.clip((t - a) / (b - a), 0, 1))
                return {n: p[n] * (1 - k) + q[n] * k for n in p}
        return dict(ks[-1][1])
    return f


def idle(t):
    w = np.sin(TAU * t)
    blink = np.exp(-((t - 0.62) / 0.018) ** 2)
    return {**REST, "pz": -1.5 + 0.9 * w, "sx": 1.2 - 1.4 * w, "hx": -0.8 + 1.0 * np.sin(TAU * t - 0.6), "hz": 1.5 * np.sin(TAU * t + 1), "lcl": 1.5 * w, "rcl": 1.5 * w,
            "lux": .47 + .015 * w, "rux": .47 + .015 * w, "Blink": float(blink), "Smile": 0.25, "px": 1.2 * np.sin(TAU * t + 0.5)}


def step(t, reach, lift, hold):
    """One foot over a cycle: on the ground for `hold` of it, then swinging forward."""
    t = t % 1
    if t < hold:
        k = t / hold
        return -reach + 2 * reach * k, 0.0, k
    k = (t - hold) / (1 - hold)
    return reach - 2 * reach * ease(k), lift * np.sin(np.pi * k) ** 0.9, 1 + k


def gait(t, reach, lift, hold, toe, heel):
    y, z, k = step(t, reach, lift, hold)
    if k < 1:
        pitch = -heel * np.clip(1 - k / 0.18, 0, 1) + toe * ease(np.clip((k - 0.62) / 0.38, 0, 1))
        toes = pitch if k > 0.6 else 0
        # On the ball of the foot the ankle rises.
        z = 0.52 * max(pitch, 0)
    else:
        j = k - 1
        pitch = toe * (1 - ease(np.clip(j / 0.55, 0, 1))) - heel * ease(np.clip((j - 0.55) / 0.45, 0, 1))
        toes, z = 0, z + 0.52 * toe * (1 - ease(np.clip(j / 0.4, 0, 1)))
    return y, z, pitch, toes


def walk(t):
    p = dict(REST)
    for s, off in (("l", 0.0), ("r", 0.5)):
        y, z, pit, toe = gait(t + off, 30, 15, 0.58, 34, 18)
        p.update({s + "x": -9, s + "y": y, s + "z": z, s + "p": pit, s + "t": toe})
    w, c = np.cos(TAU * t), np.cos(2 * TAU * t)
    p.update(pz=-6.5 - 2.2 * np.cos(2 * TAU * (t - 0.02)), px=2.5 * np.sin(TAU * t + 0.3), prx=2, pry=-6 * w, prz=2.0 * np.sin(TAU * t), sx=2, sy=11 * w, hy=-5 * w, hx=1 + 1.2 * c, Smile=0.2)
    p.update(lux=.46, luy=.02 - .40 * -w, luz=-.88, lfx=.30, lfy=-.32 + .28 * w, lfz=-.86)
    p.update(rux=.46, ruy=.02 - .40 * w, ruz=-.88, rfx=.30, rfy=-.32 - .28 * w, rfz=-.86)
    return p


def run(t):
    p = dict(REST)
    for s, off in (("l", 0.0), ("r", 0.5)):
        y, z, pit, toe = gait(t + off, 46, 44, 0.40, 52, 6)
        p.update({s + "x": -12, s + "y": y - 4, s + "z": z, s + "p": pit, s + "t": toe})
    w = np.cos(TAU * t)
    air = np.cos(2 * TAU * (t - 0.45))
    p.update(pz=-9 + 6 * air, prx=9, pry=-9 * w, sx=8, sy=17 * w, hx=-9, hy=-7 * w, lc=.75, rc=.75, Eyes_Squint=0.1, Jaw_Open=0.12, Brows_Down=0.3)
    p.update(lux=.44, luy=.06 + .52 * w, luz=-.80, lfx=.10, lfy=-.80 + .25 * w, lfz=-.10 - .50 * w - .1)
    p.update(rux=.44, ruy=.06 - .52 * w, ruz=-.80, rfx=.10, rfy=-.80 - .25 * w, rfz=-.10 + .50 * w - .1)
    return p


# The foot of a running leg from landing to landing: when, how far back, how high, pitch. It lands ahead of
# him, pushes off behind, kicks up its heel, and the knee brings it through high.
HOLD_RUN, LAND, OFF = 0.25, -66, 96
PUSH = (OFF - LAND) / HOLD_RUN
SWING = np.array([(HOLD_RUN, OFF, 0, 50), (.36, 122, 52, 78), (.50, 70, 88, 72), (.64, -22, 84, 34), (.78, -86, 58, 4), (.90, -98, 24, -10), (1, LAND, 0, -4)])
THROUGH = CubicSpline(SWING[:, 0], SWING[:, 1:], bc_type=((1, (PUSH, 200, 260)), (1, (PUSH, -120, 40))))


def stride(t):
    t = t % 1
    if t > HOLD_RUN:
        y, z, pitch = THROUGH(t)
        return y, max(z, 0), pitch, max(0, 50 * (1 - (t - HOLD_RUN) / .10))
    pitch = -4 * max(0, 1 - t / .05) + 50 * ease(np.clip((t - .12) / (HOLD_RUN - .12), 0, 1))
    return LAND + PUSH * t, 0, pitch, max(pitch, 0)


def sprint(t):
    """The run of the game, at the pace he crosses the islands."""
    p = run(t)
    for s, off in (("l", 0.0), ("r", 0.5)):
        y, z, pit, toe = stride(t + off)
        p.update({s + "x": -19, s + "y": y, s + "z": z, s + "p": pit, s + "t": toe})
    w = np.cos(TAU * (t + .07))
    bob = -np.cos(2 * TAU * (t - .13))
    p.update(pz=-13 + 13 * bob, px=4 * np.sin(TAU * (t + .12)), prx=11, pry=-10 * w, prz=2.5 * np.sin(TAU * (t + .12)), sx=9 - 2 * bob, sy=20 * w, hx=-13 + 2 * bob, hy=-9 * w, Smile=.25, Brows_Down=.1)
    p.update(luy=.02 + .62 * w, lfy=-.74 + .30 * w, lfz=-.12 - .52 * w, ruy=.02 - .62 * w, rfy=-.74 - .30 * w, rfz=-.12 + .52 * w)
    return p


CROUCH = dict(pz=-62, py=8, prx=24, sx=18, hx=-26, lx=2, rx=2, ly=-8, ry=16, rp=26, rt=26, rz=12, kl=26, kr=26, lux=.42, luy=-.35, luz=-.80, lfx=.02, lfy=-.72, lfz=-.60, rux=.50, ruy=-.10, ruz=-.80,
              rfx=.10, rfy=-.62, rfz=-.72)
AIR = dict(pz=34, prx=6, sx=-2, hx=-8, ly=-26, lz=52, lp=14, ry=22, rz=30, rp=40, lux=.80, luy=-.15, luz=.12, lfx=.66, lfy=-.40, lfz=.45, rux=.80, ruy=.15, ruz=.05, rfx=.70, rfy=-.35, rfz=.40, lc=.1,
           rc=.1, Eyes_Wide=.4, Jaw_Open=.35, Smile=.3, Brows_Up=.5)
DIP = dict(pz=-34, prx=20, sx=12, hx=-14, py=6, kl=8, kr=8, lux=.45, luy=.60, luz=-.68, lfx=.30, lfy=.40, lfz=-.86, rux=.45, ruy=.60, ruz=-.68, rfx=.30, rfy=.40, rfz=-.86, Brows_Down=.4)
# Arms that swing far back would hook the cape on the way up.
WIND = {**DIP, "luy": -.10, "ruy": -.10, "luz": -.86, "ruz": -.86, "lux": .44, "rux": .44, "lfy": -.10, "rfy": -.10}
jump = keyed([(0, {}), (.32, WIND), (.60, {**AIR, "pz": 16, "lz": 6, "rz": 2, "lp": 42, "rp": 46, "ly": 4, "ry": 10}), (.82, AIR), (1, {**AIR, "pz": 38})])
FRONT = dict(luy=-.42, ruy=-.34, lux=.62, rux=.62, luz=-.62, ruz=-.62, lfx=.30, rfx=.30, lfy=-.62, rfy=-.58, lfz=-.62, rfz=-.62)  # hands inside the opening of the cape
land = keyed([(0, {**AIR, "pz": 30, "lz": 24, "rz": 22, "ry": 6, "ly": -8, "rp": 24}), (.25, {**DIP, **FRONT, "pz": -8, "lux": .8, "luz": -.25, "rux": .8, "ruz": -.25}),
              (.45, {**DIP, **FRONT, "pz": -46, "Blink": .5}), (.75, dict(pz=-10, prx=5, sx=4)), (1, {})])


def turn(t):
    """A quarter turn to his left, in three steps so that the boots never meet."""
    bit = lambda at, long: ease(np.clip((t - at) / long, 0, 1))
    k, a1, b, a2 = bit(.1, .75), bit(.06, .28), bit(.32, .34), bit(.64, .28)
    a = (a1 + a2) / 2
    up = np.sin(np.pi * a1) + np.sin(np.pi * a2)
    p = dict(REST)
    yaw = 90

    def foot(side, w):
        c = np.array([(B.ANKLE[0] - S.NARROW) * side, B.ANKLE[1]])
        g = np.radians(-yaw * w)
        q = np.array([c[0] * np.cos(g) + c[1] * np.sin(g), -c[0] * np.sin(g) + c[1] * np.cos(g)])
        return q - c
    l, r = foot(1, a), foot(-1, b)
    p.update(lx=l[0], ly=l[1], lz=11 * up, lyaw=yaw * a, rx=-r[0], ry=r[1], rz=13 * np.sin(np.pi * b), ryaw=-yaw * b, lp=12 * up, rp=20 * np.sin(np.pi * b))
    lead = np.clip(k + 0.0, 0, 1)
    p.update(pry=yaw * lead, sy=20 * np.sin(np.pi * np.clip(t / .7, 0, 1)), hy=26 * np.sin(np.pi * np.clip(t / .62, 0, 1)), pz=-6 * np.sin(np.pi * k) - 1, px=0,
             lux=.55, rux=.55, look_x=10 * np.sin(np.pi * np.clip(t / .5, 0, 1)))
    return p


def climb(t):
    p = dict(REST)
    w = np.sin(TAU * t)
    up = lambda s: 0.5 + 0.5 * s
    for s, k in (("l", up(w)), ("r", up(-w))):
        p.update({s + "ux": .56, s + "uy": -.62 + .1 * k, s + "uz": -.05 + .72 * k, s + "fx": .06, s + "fy": -.55 + .2 * k, s + "fz": .62 + .3 * k, s + "hx": -20, s + "c": .8, s + "cl": 16 * k})
    for s, k in (("r", up(w)), ("l", up(-w))):
        p.update({s + "x": -6, s + "y": -34, s + "z": 20 + 46 * k, s + "p": 16, "k" + s: 22})
    p.update(py=4, pz=20 + 3 * np.cos(2 * TAU * t), prx=2, prz=4 * w, sz=-5 * w, sx=-3, hx=-20, Brows_Down=.3)
    return p


REACH = dict(rux=.30, ruy=-.86, ruz=.42, rfx=.05, rfy=-.88, rfz=.46, rhx=-6, rc=.08, rcl=14, sx=4, sy=16, hy=-8, hx=-14, prx=5, ly=-14, ry=12, rp=14, rt=14, rz=6, pz=-3, Eyes_Wide=.3, Jaw_Open=.12, look_z=8,
             lux=.55, luy=.22, luz=-.80)
reach = keyed([(0, {}), (.45, REACH), (.7, {**REACH, "rfy": -.92, "sy": 18}), (1, {})])
DOWN = {**CROUCH, "pz": -80, "prx": 33, "sx": 34, "hx": -10, "rux": .26, "ruy": -.88, "ruz": -.55, "rfx": -.05, "rfy": -.80, "rfz": -.62, "rhx": 0, "rc": .1, "lux": .5, "luy": -.45, "luz": -.74, "lfx": -.3, "lfy": -.8, "lfz": -.5}
HOLD = dict(rux=.34, ruy=-.45, ruz=-.82, rfx=-.10, rfy=-.92, rfz=.30, rhx=-10, rc=.7, hx=16, hy=-6, look_z=-6, Smile=.5, Brows_Up=.4)
pick_up = keyed([(0, {}), (.38, DOWN), (.5, {**DOWN, "rc": .8}), (.85, HOLD), (1, HOLD)])


def push(t):
    p = dict(REST)
    for s, off in (("l", 0.0), ("r", 0.5)):
        y, z, pit, toe = gait(t + off, 24, 9, 0.66, 38, 4)
        p.update({s + "x": -6, s + "y": y + 22, s + "z": z, s + "p": max(pit, 0), s + "t": toe})
    w = np.cos(TAU * t)
    p.update(pz=-20 + 1.5 * np.cos(2 * TAU * t), prx=20, py=6, sx=14, sy=5 * w, hx=-20, pry=-4 * w, Brows_Angry=.45, Eyes_Squint=.25)
    for s in "lr":
        p.update({s + "ux": .42, s + "uy": -.80, s + "uz": -.28, s + "fx": -.02, s + "fy": -.90, s + "fz": .36, s + "hx": -52, s + "c": .02, s + "cl": 6})
    return p


GRAB = dict(rux=.24, ruy=-.88, ruz=.30, rfx=-.16, rfy=-.90, rfz=.34, rc=.9, rhx=0, lux=.16, luy=-.90, luz=.22, lfx=-.24, lfy=-.90, lfz=.30, lc=.9, lhx=0, prx=8, sx=6, ly=-16, ry=16, rp=10, rt=10, rz=4, pz=-5, hx=-8)
PULL = {**GRAB, **dict(ruy=-.30, ruz=-.86, rux=.42, rfx=-.20, rfy=-.90, rfz=-.12, luy=-.34, luz=-.84, lux=.36, lfx=-.28, lfy=-.90, lfz=-.12, prx=-8, py=16, pz=-26, sx=2, hx=2, Brows_Angry=.5, Eyes_Squint=.3)}
pull_lever = keyed([(0, {}), (.28, GRAB), (.38, GRAB), (.68, PULL), (.8, PULL), (1, {})])
LOOK = dict(prx=16, sx=16, hx=4, hz=8, pz=-10, py=8, ly=-14, ry=12, rp=10, rt=10, rz=5, rux=.30, ruy=-.50, ruz=-.80, rfx=-.52, rfy=-.52, rfz=.68, rhx=22, rc=.55, lux=.50, luy=-.06, luz=-.85, lfx=.05, lfy=-.35, lfz=-.92,
            Eyes_Squint=.2, Brows_Down=.3, look_z=-10)
inspect = keyed([(0, {}), (.3, LOOK), (.6, {**LOOK, "hz": -7, "hy": 9, "look_x": -8, "Brows_Down": 0, "Brows_Up": .7, "Eyes_Squint": 0}), (1, {**LOOK, "hz": 4})])
crouch = keyed([(0, {}), (.45, CROUCH), (1, CROUCH)])

ACTIONS = {  # name -> function of time, frames, loops
    "Idle": (idle, 90, True), "Walk": (walk, 30, True), "Run": (run, 20, True), "Sprint": (sprint, 15, True), "Jump": (jump, 26, False), "Land": (land, 26, False), "Turn_Left": (turn, 30, False), "Crouch": (crouch, 30, False),
    "Climb": (climb, 40, True), "Reach": (reach, 50, False), "Pick_Up": (pick_up, 56, False), "Push": (push, 40, True), "Pull_Lever": (pull_lever, 60, False), "Inspect": (inspect, 80, False)}


# How far the ball of the foot is ahead of the ankle, the tip ahead of the ball, and the heel behind.
AHEAD, TIP, HEEL = np.linalg.norm((B.BALL - B.ANKLE)[:2]), *FOOT_ENDS


def clear(z, pitch, toes):
    """Lifts the ankle until the ball, the toes and the heel of the pitched foot are on the ground."""
    up, low = B.ANKLE[2], B.BALL[2]
    ball = z + up - (up - low) * np.cos(pitch) - AHEAD * np.sin(pitch)
    toe = ball - (low - B.TOE[2]) * np.cos(pitch - toes) - TIP * np.sin(pitch - toes)
    heel = z + up - up * np.cos(pitch) + HEEL * np.sin(pitch)
    return z + max(0, low - ball, B.TOE[2] - toe, -heel)


class Puppet:
    def __init__(self, rig):
        self.ob, self.pb = rig, rig.pose.bones
        self.rest = {b.name: b.matrix_local.copy() for b in rig.data.bones}
        for names in S.CHAINS.values():
            for n in names:
                self.pb[n].rotation_mode = "QUATERNION"
        for n in ("upperarm", "lowerarm"):
            for e in ("_l", "_r"):
                self.pb[n + e].rotation_mode = "QUATERNION"

    def update(self):
        bpy.context.view_layer.update()

    def aim(self, name, d):
        """Turns a bone by the shortest way until it points along d, seen from the chest."""
        b = self.pb[name]
        par = b.parent.matrix @ self.rest[b.parent.name].inverted() @ self.rest[name]
        d = self.pb["spine_03"].matrix.to_3x3() @ self.rest["spine_03"].to_3x3().inverted() @ Vector(d).normalized()
        q = par.to_3x3().col[1].rotation_difference(d)
        b.rotation_quaternion = (par.to_3x3().normalized().inverted() @ q.to_matrix() @ par.to_3x3().normalized()).to_quaternion()

    def body(self, p):
        pb, r = self.pb, np.radians
        pb["pelvis"].location = (p["px"] * SCALE, p["pz"] * SCALE, -p["py"] * SCALE)
        pb["pelvis"].rotation_euler = (r(p["prx"]), r(p["pry"]), r(p["prz"]))
        for n, k in (("spine_01", .3), ("spine_02", .35), ("spine_03", .35)):
            pb[n].rotation_euler = (r(p["sx"] * k), r(p["sy"] * k), r(p["sz"] * k))
        for n, k in (("neck_01", .4), ("head", .6)):
            pb[n].rotation_euler = (r(p["hx"] * k), r(p["hy"] * k), r(p["hz"] * k))
        face = pb["ctrl_face"]
        for k in ("Blink", "Smile", "Jaw_Open", "Brows_Up", "Brows_Down", "Eyes_Wide", "Eyes_Squint", "Pout", "Brows_Angry", "Brows_Sad"):
            face[k] = float(np.clip(p[k], 0, 1))
        pb["ctrl_eyes"].location = (p["look_x"] * 6 * SCALE, 0, p["look_z"] * 4 * SCALE)
        for s, e in (("l", "_l"), ("r", "_r")):
            m = 1 if s == "l" else -1
            pb["clavicle" + e].rotation_euler = (0, 0, r(p[s + "cl"]) * m)
            bone = self.rest["ctrl_foot" + e]
            at = Vector(((p[s + "x"] - S.NARROW) * m * SCALE, p[s + "y"] * SCALE, clear(p[s + "z"], r(p[s + "p"]), r(p[s + "t"])) * SCALE))
            turn = Matrix.Rotation(r(p[s + "yaw"] - S.STRAIGHT) * m, 3, "Z") @ Matrix.Rotation(r(p[s + "p"]), 3, "X")
            pb["ctrl_foot" + e].matrix_basis = bone.inverted() @ (Matrix.Translation(at + bone.translation) @ turn.to_4x4() @ bone.to_3x3().to_4x4())
            pb["ball" + e].rotation_euler = (r(p[s + "t"]), 0, 0)
            pole = self.rest["ctrl_knee" + e]
            yaw = Matrix.Rotation(r(p["pry"] * 0.5 + p[s + "yaw"] * m * 0.5), 3, "Z")
            q = yaw @ (pole.translation + Vector(((p["k" + s] * 2.2 + (p[s + "x"] - S.NARROW) * .5) * m * SCALE, p[s + "y"] * .5 * SCALE - .1, p[s + "z"] * .6 * SCALE)))
            pb["ctrl_knee" + e].matrix_basis = pole.inverted() @ Matrix.Translation(q) @ pole.to_3x3().to_4x4()
        self.update()
        for part, keys in (("upperarm", "u"), ("lowerarm", "f")):
            for s, e in (("l", "_l"), ("r", "_r")):
                m = 1 if s == "l" else -1
                self.aim(part + e, (p[s + keys + "x"] * m, p[s + keys + "y"], p[s + keys + "z"]))
            self.update()
        for s, e in (("l", "_l"), ("r", "_r")):
            pb["hand" + e].rotation_euler = (r(p[s + "hx"]), 0, 0)
            c = p[s + "c"]
            for f in S.FINGERS.values():
                for k, a in ((1, 62), (2, 78), (3, 48)):
                    if f == "thumb":
                        a *= .45
                    pb["%s_%02d%s" % (f, k, e)].rotation_euler = (r(a * (c - .15)), 0, 0)
        self.update()


class Cloth:
    """Points of all chains, with their rest places, pulled back by length, shape and solids."""
    def __init__(self, puppet, parts):
        self.p = puppet
        R = puppet.rest
        self.chains, pts = [], []
        for name, bones in S.CHAINS.items():
            if name.startswith("cape"):
                continue  # that is a sheet of its own, in drape.py
            k = len(pts)
            pts += [R[n].translation / SCALE for n in bones]
            last = puppet.ob.data.bones[bones[-1]]
            pts.append(last.tail_local / SCALE)
            self.chains.append((name, bones, k, len(bones) + 1, puppet.pb[bones[0]].parent.name, S.SPEC[name.split("_")[0]]))
        self.x0 = np.array([tuple(q) for q in pts])
        n = len(pts)
        self.stiff, self.hang, self.keep = np.zeros(n), np.zeros(n), np.zeros(n)
        self.fixed, self.panel = np.zeros(n, bool), np.zeros(n, bool)
        for name, bones, k, m, par, (a, h, d, _, _) in self.chains:
            way = np.linspace(0, 1, m)
            self.stiff[k:k + m] = a * (1.6 - way)
            self.hang[k:k + m], self.keep[k:k + m] = h, d
            self.fixed[k] = True
            self.panel[k:k + m] = name.startswith(("skirt", "tail"))
        # Places that must stay out of the solids: joints, and the middles between them. Each is a
        # blend of two points, with a fixed offset for the outer edges of the broad tail.
        a, b, off, room = [], [], [], []
        at = {c[0]: c for c in self.chains}

        def watch(i, j, legs, o=(0, 0, 0)):
            a.append(i), b.append(j), off.append(o), room.append(legs)
        for name, bones, k, m, *_ in self.chains:
            legs, wide = S.SPEC[name.split("_")[0]][3:]
            s = -1 if name.endswith("_r") else 1
            for i in range(k + 1, k + m):
                watch(i, i, legs)
                watch(i - 1, i, legs)
                if wide:
                    a0, a1 = np.array(wide) * [s, 1, 1]
                    watch(i, i, 2, a0 + a1 * (i - k))
        self.wa, self.wb, self.off, room = np.array(a), np.array(b), np.array(off, float), np.array(room, float)
        w0 = (self.x0[self.wa] + self.x0[self.wb]) / 2 + self.off
        self.solids = []
        for place, by, r in S.SOLIDS:
            arm = any("arm" in b or "hand" in b for b in by)
            on = 0 if arm else room
            for s, e in ((1, "_l"), (-1, "_r")):
                q = np.array(place, float) * [s, 1, 1]
                d = np.linalg.norm(w0 - q, axis=1)
                self.solids.append((q, {b if b == "pelvis" else b + e: w for b, w in by.items()}, np.minimum(r + on, np.maximum(d - 0.5, 1))))
        self.x = self.v = None
        self.under = lining.Lining(parts, self.chains, self.x0) if S.UNDER else None

    def carry(self, bone):
        m = self.p.pb[bone].matrix @ self.p.rest[bone].inverted()
        return np.array(m.to_3x3()), np.array(m.translation) / SCALE

    def targets(self):
        out = np.zeros_like(self.x0)
        for name, bones, k, m, par, _ in self.chains:
            r, t = self.carry(par)
            q = self.x0[k:k + m]
            stiff = q @ r.T + t
            yaw = np.arctan2(r[1, 0], r[0, 0])
            if name.startswith(("skirt", "tail")):
                hang = stiff  # their driver already turns them out of the way of the legs
                ry, ty = self.carry("pelvis")
                yaw = np.arctan2(ry[1, 0], ry[0, 0])
            c, s = np.cos(yaw), np.sin(yaw)
            hang = stiff[:1] + (q - q[:1]) @ np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]]).T
            h = self.hang[k:k + m, None]
            out[k:k + m] = stiff * (1 - h) + hang * h
        return out

    def spheres(self):
        out = []
        for q, by, r in self.solids:
            at = np.zeros(3)
            for b, w in by.items():
                rot, t = self.carry(b)
                at += w * (rot @ q + t)
            out.append((at, r))
        return out

    def step(self, tgt, balls, last_tgt, last_balls, subs=6):
        if self.x is None:
            self.x, self.old = tgt.copy(), tgt.copy()
            last_tgt, last_balls = tgt, balls
        across = self.carry("pelvis")[0][:, 0]
        for s in range(subs):
            k = (s + 1) / subs
            T = last_tgt * (1 - k) + tgt * k
            v = (self.x - self.old) * self.keep[:, None] ** (1 / 1.5)
            self.old = self.x.copy()
            self.x = self.x + v + (T - self.x) * self.stiff[:, None]
            free = self.x.copy()
            for it in range(3):
                for (c0, _), (c1, r) in zip(last_balls, balls):
                    c = c0 * (1 - k) + c1 * k
                    d = (self.x[self.wa] + self.x[self.wb]) / 2 + self.off - c
                    n = np.linalg.norm(d, axis=1)
                    q = np.nonzero(n < r)[0]
                    if len(q):
                        push = d[q] / np.maximum(n[q], 1e-6)[:, None] * (r[q] - n[q])[:, None] * 0.8
                        one = self.wa[q] == self.wb[q]
                        np.add.at(self.x, self.wa[q], push)
                        np.add.at(self.x, self.wb[q][~one], push[~one])
                # Coat panels rise over a thigh, they do not slip off to its side.
                side = (self.x - T)[self.panel] @ across
                self.x[self.panel] -= (side - np.clip(side, -S.SIDEWAYS, S.SIDEWAYS))[:, None] * across
                self.x[:, 2] = np.maximum(self.x[:, 2], 3)
                self.x[self.fixed] = T[self.fixed]
                self.lengths(self.x)
            self.old = slowed(self.x, self.old, free)
        return self.x

    def lengths(self, x):
        for name, bones, k, m, par, _ in self.chains:
            for i in range(k + 1, k + m):
                d = x[i] - x[i - 1]
                x[i] = x[i - 1] + d / max(np.linalg.norm(d), 1e-6) * np.linalg.norm(self.x0[i] - self.x0[i - 1])

    def lay(self, x, below, turns):
        """Lays the panels on the trousers. Every frame is solved by itself, so that nothing can swing up."""
        for y, (T, across, surface) in zip(x, below):
            for _ in range(turns):
                self.under.push(y, surface)
                side = (y - T)[self.panel] @ across
                y[self.panel] -= (side - np.clip(side, -S.SIDEWAYS, S.SIDEWAYS))[:, None] * across
                y[self.fixed] = T[self.fixed]
                self.lengths(y)
        return x

    def run(self, pose, frames, loop):
        """The points for each frame of an action. pose(i) puts the body in frame i."""
        self.x, xs, back, below, last = None, [], [], [], (None, None)
        warm = max(2 * frames, 50) if loop else 20
        for i in range(-warm, frames + 1):
            pose(i)
            now = self.targets(), self.spheres()
            self.step(*now, *last)
            last = now
            xs.append(self.x.copy()), back.append(self.carry("pelvis"))
            if i >= 0 and self.under:
                below.append((now[0], back[-1][0][:, 0], self.under.pose(self.carry)))
        x, R, t = np.array(xs[-frames - 1:]), *map(np.array, zip(*back[-frames - 1:]))
        if loop:  # the end runs over into the round before, which ends where this one starts
            k = smooth(frames * 0.6, frames, np.arange(frames + 1))[:, None, None]
            x = x * (1 - k) + np.array(xs[-2 * frames - 1:-frames]) * k
        x = calm(x, R, t, loop)
        if self.under:
            x = calm(self.lay(x, below, 16), R, t, loop)
            x = calm(self.lay(x, below, 5), R, t, loop, 0.9)
        return x

    def apply(self):
        """Turns the bones so that they run through the points."""
        out = {}
        R = self.p.rest
        for name, bones, k, m, par, _ in self.chains:
            pose = self.p.pb[par].matrix.to_3x3()
            pn = par
            for i, b in enumerate(bones):
                base = (pose @ R[pn].to_3x3().inverted() @ R[b].to_3x3()).normalized()
                d = Vector(self.x[k + i + 1] - self.x[k + i])
                q = base.col[1].rotation_difference(d)
                now = q.to_matrix() @ base
                out[b] = (base.inverted() @ now).to_quaternion()
                self.p.pb[b].rotation_quaternion = out[b]
                pose, pn = now, b
        return out


HAIR = S.HAIR_SWAY


def sway(puppet, state, last):
    """Hair lags behind the head: a spring for each group, driven by how the head moves."""
    m = puppet.pb["head"].matrix
    at = np.array(m @ Vector((0, .25, 0))) / SCALE
    if state is None:
        state = dict(at=at, vel=np.zeros(3), a={k: np.zeros(2) for k in HAIR}, w={k: np.zeros(2) for k in HAIR})
    vel = at - state["at"]
    acc = vel - state["vel"]
    local = np.array(m.to_3x3().inverted() @ Vector(acc * .55 + vel * .12))  # x side, y up, z forward
    for i, (k, g) in enumerate(HAIR.items()):
        push = np.array([-local[2], local[0]]) * g
        for _ in range(2):
            state["w"][k] = state["w"][k] * .80 + (push * 1.1 - state["a"][k]) * (.13 + .012 * i)
            state["a"][k] = state["a"][k] + state["w"][k]
        fx, side = np.clip(state["a"][k], -14, 14)
        b = puppet.pb[k]
        rest = puppet.rest[k].to_3x3().inverted() @ puppet.rest["head"].to_3x3()
        axis = rest @ Vector((np.radians(fx), 0, np.radians(-side)))
        b.rotation_euler = Quaternion(axis.normalized(), axis.length).to_euler() if axis.length > 1e-6 else (0, 0, 0)
    state["at"], state["vel"] = at, vel
    return state


def key(puppet, f, names, face=True):
    for n in names:
        b = puppet.pb[n]
        b.keyframe_insert("rotation_quaternion" if b.rotation_mode == "QUATERNION" else "rotation_euler", frame=f, group=n)
        if n == "pelvis" or n.startswith(("ctrl_", "cape")):
            b.keyframe_insert("location", frame=f, group=n)
    if face:
        for k in ("Blink", "Smile", "Jaw_Open", "Brows_Up", "Brows_Down", "Eyes_Wide", "Eyes_Squint", "Pout", "Brows_Angry", "Brows_Sad"):
            puppet.pb["ctrl_face"].keyframe_insert('["%s"]' % k, frame=f, group="ctrl_face")


def hang(puppet, turns, back):
    """Puts the bones of the cape where the sheet wants them. turns: bone -> turn, shift from rest.
    back: the bones they hang from, in that frame."""
    R = puppet.rest
    full = {n: Matrix.Translation(Vector(t) * SCALE) @ Matrix([list(q) for q in r]).to_4x4() @ R[n] for n, (r, t) in turns.items()}
    for n, m in full.items():
        b = puppet.pb[n]
        up = b.parent.name
        basis = (R[up].inverted() @ R[n]).inverted() @ (full[up] if up in full else back[up]).inverted() @ m
        q = basis.to_quaternion()
        if b.rotation_quaternion.dot(q) < 0:
            q.negate()
        b.location, b.rotation_quaternion = basis.to_translation(), q


def side_by_side(f, jobs):
    """These jobs are plain numbers, without Blender, so the actions can be worked out in parallel."""
    with multiprocessing.get_context("fork").Pool(min(4, os.cpu_count())) as pool:
        return pool.map(f, jobs, chunksize=1)


def give(p, room, i):
    """Swings the arms away from the clothes as clearance.py asks for frame i."""
    p = dict(p)
    for s, (way, w) in room.items():
        for c, k in zip("xyz", way):
            p[s + "u" + c] += k * w[i]
            p[s + "f" + c] += k * w[i] * clearance.FOREARM
    return p


def whole(p):
    """The same pose with arm directions of length one."""
    p = dict(p)
    for s in ("lu", "lf", "ru", "rf"):
        n = np.sqrt(sum(p[s + c] ** 2 for c in "xyz"))
        for c in "xyz":
            p[s + c] /= n
    return p


def close(turns, rest, over=6):
    """Spreads what a round of the cape misses over its last frames, so that it ends where it began."""
    first, last = turns[0], turns[-1]
    for i in range(len(turns) - over, len(turns)):
        k = ease((i - len(turns) + 1 + over) / over)
        for n, (r, t) in turns[i].items():
            at = np.array(rest[n].translation) / SCALE
            (r0, t0), (r1, t1) = first[n], last[n]
            turn = Matrix((np.array(r0) @ np.array(r1).T).tolist()).to_quaternion()
            q = np.array(Quaternion().slerp(turn, k).to_matrix()) @ np.array(r)
            p = np.array(r) @ at + t + k * (np.array(r0) @ at + t0 - np.array(r1) @ at - t1)
            turns[i] = {**turns[i], n: (q, p - q @ at)}


def make(rig, parts, only=None):
    pup = Puppet(rig)
    arms = clearance.Arms(parts) if S.NEAR_HANDS else None
    cape = drape.Cape(parts)
    capes = [n for k, c in S.CHAINS.items() if k.startswith("cape") for n in c]
    roots = {pup.pb[n].parent.name for n in capes} - set(capes)
    seen = [b.name for b in rig.data.bones if b.use_deform and b.name not in capes]
    meshes = [o for o in rig.children if o.type == "MESH"]
    for o in meshes:
        o.hide_viewport = True  # posing is much faster without them
    names = [b.name for b in pup.pb if b.name not in capes and not b.name.startswith(("ctrl_hand", "ctrl_elbow", "ctrl_eye_", "ctrl_face", "eye_", "skirt_drive", "tail_drive", "root", "thigh", "calf", "foot"))]
    if not rig.animation_data:
        rig.animation_data_create()
    todo = {n: a for n, a in ACTIONS.items() if not only or n in only}
    beats = {n: (lambda i, f=f, frames=frames, loop=loop: whole(f((i % frames) / frames if loop else max(i, 0) / frames))) for n, (f, frames, loop) in todo.items()}
    # A first look at the clothes tells how far the hands have to stay away.
    cloth, looks = Cloth(pup, parts), []
    for name, (_, frames, loop) in todo.items():
        held = []
        for i, cloth.x in enumerate(cloth.run(lambda i: pup.body(beats[name](i)), frames, loop)):
            pup.body(beats[name](i))
            cloth.apply()
            pup.update()
            held.append({n: cloth.carry(n) for n in seen})
        looks.append((held, [beats[name](i) for i in range(frames + 1)], loop))
    rooms = side_by_side(arms.solve, looks) if S.NEAR_HANDS else [{}] * len(looks)
    jobs = []
    for (name, (_, frames, loop)), room in zip(todo.items(), rooms):
        print("%-10s arms give way by %s" % (name, ", ".join("%s %.2f %s" % (s, w.max(), way) for s, (way, w) in room.items())), flush=True)
        act = bpy.data.actions.new(name)
        act.use_fake_user = True
        rig.animation_data.action = act
        body = lambda i: pup.body(give(beats[name](i), room, i % frames if loop else max(i, 0)))
        xs = cloth.run(body, frames, loop)
        warm = max(2 * frames, 50) if loop else 14
        state = None
        poses, backs = [], []
        for i in range(-warm, frames + 1):
            body(i)
            state = sway(pup, state, None)
            if i >= 0:
                cloth.x = xs[i]
                cloth.apply()
                pup.update()
                key(pup, i + 1, names)
                poses.append({n: cloth.carry(n) for n in seen})
                backs.append({n: pup.pb[n].matrix.copy() for n in roots})
        jobs.append((act, frames, backs, (poses, loop)))
        act.use_frame_range = True
        act.frame_start, act.frame_end, act.use_cyclic = 1, frames + 1, loop
    done = side_by_side(cape.solve, [j[3] for j in jobs])
    for (act, frames, backs, (_, loop)), (turns, deep) in zip(jobs, done):
        if loop:
            close(turns, pup.rest)
        print("%-10s the cape is at most %.1f px too near an arm" % (act.name, deep.max()), flush=True)
        rig.animation_data.action = act
        for i, (turn, back) in enumerate(zip(turns, backs)):
            hang(pup, turn, back)
            key(pup, i + 1, capes, False)
    for o in meshes:
        o.hide_viewport = False
    pick = "Idle" if not only else only[0]
    rig.animation_data.action = bpy.data.actions[pick]
    s = bpy.context.scene
    s.frame_start, s.frame_end = 1, ACTIONS[pick][1]
    s.frame_set(1)
