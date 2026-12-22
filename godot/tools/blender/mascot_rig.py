"""Skeleton, skin weights and animation set for the orange mascot (used by orange_mascot.py).

Poses are written in armature axes (X = the character's left, -Y = forward, Z = up):
    torso rx > 0  leans forward        upper_arm rx < 0  swings the arm forward and up
    upper_arm ry (raise)  lifts it out to the side        rz (open)  turns the hand outward
Bodies stay on the floor by construction: every frame of a clip is dropped so that its lowest point
sits exactly at the clip's `air` height.
"""
import math

import bpy
import numpy as np
from mathutils import Vector

from wob_rig import FPS, Pose, S, C, apply_pose, back_out, ease, ease_out, lerp, seg, spring

RIG = "MascotRig"
TORSO = [("torso", 0.20), ("spine", 0.39), ("chest", 0.52), ("head", 0.66)]       # weight centres (z)
SHOULDER = (0.300, 0.000, 0.520)


# ------------------------------------------------------------------ skeleton
def bone_layout(axis, eyes):
    bones = [
        ("root", (0, 0, 0), (0, 0, 0.12), None),
        ("hips", (0, 0, 0.07), (0, 0, 0.20), "root"),
        ("torso", (0, 0, 0.07), (0, 0, 0.30), "hips"),
        ("spine", (0, 0, 0.30), (0, 0, 0.46), "torso"),
        ("chest", (0, 0, 0.46), (0, 0, 0.60), "spine"),
        ("head", (0, 0, 0.60), (0, 0, 0.98), "chest"),
    ]
    for s, k in (("L", 1), ("R", -1)):
        sh = Vector((SHOULDER[0] * k, *SHOULDER[1:]))
        el, wr, tip = axis(0.48, k), axis(0.72, k), axis(1.0, k)
        inner = Vector((0.12 * k, 0.0, 0.50))
        c = Vector(eyes[s]["centre"])
        n = Vector(eyes[s]["normal"])
        up = (Vector((0, 0, 1)) - n * n.z).normalized()
        bones += [
            ("shoulder." + s, inner, sh, "chest"),
            ("upper_arm." + s, sh, el, "shoulder." + s),
            ("forearm." + s, el, wr, "upper_arm." + s),
            ("hand." + s, wr, tip, "forearm." + s),
            ("eye." + s, c, c + up * 0.07, "head"),
            ("foot." + s, (0.172 * k, 0.03, 0.075), (0.172 * k, -0.13, 0.045), "hips"),
        ]
    return bones


def build_armature(bones, coll):
    ad = bpy.data.armatures.new(RIG)
    ad.display_type = "STICK"
    arm = bpy.data.objects.new(RIG, ad)
    arm.show_in_front = True
    coll.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    arm.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    for name, h, t, parent in bones:
        b = ad.edit_bones.new(name)
        b.head, b.tail = Vector(h), Vector(t)
        d = (b.tail - b.head).normalized()
        b.align_roll(Vector((0, -1, 0)) if abs(d.z) > 0.7 else Vector((0, 0, 1)))
        b.use_deform = name not in ("root", "hips")
        if parent:
            b.parent = ad.edit_bones[parent]
    bpy.ops.object.mode_set(mode="OBJECT")
    for pb in arm.pose.bones:
        pb.rotation_mode = "QUATERNION"
    return arm


# ------------------------------------------------------------------ weights
def _smooth(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0, 1)
    return t * t * (3 - 2 * t)


def torso_weights(z):
    """Smooth column weights by height; the whole face (z > 0.66) follows the head bone alone."""
    w = {}
    for i, (name, c) in enumerate(TORSO):
        a = np.ones_like(z) if i == 0 else _smooth(TORSO[i - 1][1], c, z)
        b = np.ones_like(z) if i == len(TORSO) - 1 else 1 - _smooth(c, TORSO[i + 1][1], z)
        w[name] = np.minimum(a, b)
    tot = sum(w.values())
    return {k: v / tot for k, v in w.items()}


def _diffuse(nbr, val, fixed):
    """Harmonic interpolation of `val` over the free vertices."""
    free = np.where(~fixed)[0]
    ix = {v: i for i, v in enumerate(free)}
    A, b = np.eye(len(free)), np.zeros(len(free))
    for i, v in enumerate(free):
        for n in nbr[v]:
            if fixed[n]:
                b[i] += val[n] / len(nbr[v])
            else:
                A[i, ix[n]] -= 1.0 / len(nbr[v])
    out = val.copy()
    out[free] = np.linalg.solve(A, b)
    return out


def body_weights(ob):
    me = ob.data
    n = len(me.vertices)
    co = np.empty(n * 3)
    me.vertices.foreach_get("co", co)
    co = co.reshape(-1, 3)
    u, side = np.empty(n, np.float32), np.empty(n, np.float32)
    me.attributes["arm_u"].data.foreach_get("value", u)
    me.attributes["arm_side"].data.foreach_get("value", side)
    nbr = [[] for _ in range(n)]
    for e in me.edges:
        a, b = e.vertices
        nbr[a].append(b)
        nbr[b].append(a)
    ring = np.where(u >= 0, 0, 99)                     # edge distance from the arm root over the torso
    for d in range(1, 6):
        for v in range(n):
            if ring[v] == 99 and any(ring[b] == d - 1 for b in nbr[v]):
                ring[v] = d
    arm = _diffuse(nbr, (u >= 0.46).astype(float), (u >= 0.46) | (ring >= 3))
    flesh = _diffuse(nbr, (u >= 0.30).astype(float), (u >= 0.30) | (ring >= 5))
    arm = arm * arm * (3 - 2 * arm)
    flesh = np.maximum(flesh * flesh * (3 - 2 * flesh), arm)
    w = {k: v * (1 - flesh) for k, v in torso_weights(co[:, 2]).items()}
    fore, hand = _smooth(0.34, 0.62, u), _smooth(0.60, 0.86, u)
    sd = np.where(co[:, 0] >= 0, 1, -1)
    for s, k in (("L", 1), ("R", -1)):
        m = (sd == k).astype(float)
        w["shoulder." + s] = m * (flesh - arm)
        w["upper_arm." + s] = m * arm * (1 - fore)
        w["forearm." + s] = m * arm * fore * (1 - hand)
        w["hand." + s] = m * arm * fore * hand
    return co, w


def assign(ob, w):
    names = list(w)
    W = np.stack([w[k] for k in names], 1)
    order = np.argsort(-W, axis=1)[:, 4:]              # glTF / Godot: four influences per vertex
    np.put_along_axis(W, order, 0.0, 1)
    W[W < 1e-3] = 0
    W /= W.sum(1, keepdims=True)
    for j, k in enumerate(names):
        g = ob.vertex_groups.new(name=k)
        for v in np.where(W[:, j] > 0)[0]:
            g.add([int(v)], float(W[v, j]), "REPLACE")
    return names, W


def bind(ob, arm):
    ob.parent = arm
    mod = ob.modifiers.new("Armature", "ARMATURE")
    mod.object = arm
    ob.modifiers.move(len(ob.modifiers) - 1, 0)       # deform the light cage, then subdivide: always smooth


# ------------------------------------------------------------------ pose helpers
class MPose(Pose):
    """One frame. `air` is the height of the lowest point above the floor."""

    def __init__(self):
        super().__init__()
        self.air = 0.0

    def squash(self, k):                               # volume preserving; feet are not affected
        side = 1.0 / math.sqrt(max(0.3, k))
        return self.s("torso", side, side, k)

    def arm(self, s, up=0.0, raise_=0.0, open_=0.0, bend=0.0, wrist=0.0):
        """up: forward and up; raise_: out to the side; open_: hand turned outward;
        bend: forearm curls up; the shoulder carries a third of every large motion."""
        k = 1 if s == "L" else -1
        self.r("shoulder." + s, -up * 0.22, -raise_ * 0.30 * k, open_ * 0.15 * k)
        self.r("upper_arm." + s, -up * 0.58, -raise_ * 0.60 * k, open_ * 0.50 * k)
        self.r("forearm." + s, -up * 0.20 - bend * 0.7, -raise_ * 0.10 * k, open_ * 0.35 * k)
        self.r("hand." + s, -bend * 0.3 - wrist, 0, 0)
        return self

    def foot(self, s, fwd=0.0, up=0.0, pitch=0.0, out=0.0, yaw=0.0):
        """pitch > 0 lifts the toes."""
        k = 1 if s == "L" else -1
        self.l("foot." + s, out * k, -fwd, up)
        return self.r("foot." + s, -pitch, 0, yaw * k)

    def lean(self, rx=0.0, ry=0.0, rz=0.0):            # bend spread over the whole column
        self.r("torso", rx * 0.35, ry * 0.35, rz * 0.35)
        self.r("spine", rx * 0.30, ry * 0.30, rz * 0.30)
        self.r("chest", rx * 0.20, ry * 0.20, rz * 0.20)
        return self.r("head", rx * 0.15, ry * 0.15, rz * 0.15)

    def blink(self, k):
        """k = 1 fully closed."""
        for s in ("L", "R"):
            self.s("eye." + s, 1 + 0.06 * k, 1, 1 - 0.90 * k)
        return self

    def eyes(self, k):
        for s in ("L", "R"):
            self.s("eye." + s, k, 1, k)
        return self


def blink_at(u, *times, width=0.035):
    return max([max(0.0, 1 - abs(u - t) / width) for t in times] + [0.0]) ** 0.6


ANIMS = {}


def anim(name, dur, loop):
    def deco(fn):
        ANIMS[name] = (dur, loop, fn)
        return fn
    return deco


SIDES = (("L", 0.0), ("R", 0.5))


# ------------------------------------------------------------------ clips (u runs 0..1)
@anim("Idle", 3.2, True)
def _idle(u):
    p = MPose()
    b = S(2 * u)
    p.squash(1 + 0.022 * b).lean(1.2 * S(2 * u + 0.1), 2.6 * S(u), 0)
    p.r("head", -1.5 * S(2 * u + 0.2), 1.6 * S(u + 0.12), 3.5 * S(u + 0.2))
    for s, k in (("L", 1), ("R", -1)):
        p.arm(s, up=2 + 2.5 * S(2 * u + 0.15), raise_=4 + 4 * S(2 * u + 0.08), open_=3 * k * S(u + 0.1),
              wrist=3 * S(2 * u + 0.3))
    return p.blink(blink_at(u, 0.28, 0.80))


@anim("LookAround", 4.0, True)
def _look(u):
    p = MPose()
    turn = ease(seg(u, 0.08, 0.2)) - 2 * ease(seg(u, 0.40, 0.55)) + ease(seg(u, 0.80, 0.94))
    p.squash(1 + 0.018 * S(3 * u)).r("head", 2 * abs(turn), 3 * turn, 24 * turn)
    p.r("chest", 0, 2 * turn, 9 * turn).r("spine", 0, 0, 5 * turn)
    for s, k in (("L", 1), ("R", -1)):
        p.arm(s, up=3 + 5 * turn * k, raise_=5 + 3 * S(3 * u), open_=2)
    return p.blink(blink_at(u, 0.14, 0.47, 0.86, width=0.03))


@anim("Walk", 0.96, True)
def _walk(u):
    """A chubby waddle: weight rolls over the planted foot, the other foot swings through."""
    p = MPose()
    roll = S(u + 0.25)                                  # +1: over the left foot
    for s, ph in SIDES:
        c = (u + ph) % 1.0
        if c < 0.5:                                     # planted, sliding back under the body
            p.foot(s, fwd=lerp(0.085, -0.085, c / 0.5), pitch=10 * max(0.0, 1 - c / 0.1))
        else:                                           # swing
            t = (c - 0.5) / 0.5
            p.foot(s, fwd=lerp(-0.085, 0.085, ease(t)), up=0.050 * math.sin(math.pi * t),
                   pitch=lerp(-22, 12, t) * math.sin(math.pi * min(1, t * 1.05)))
        p.arm(s, up=6 - 26 * C(u + ph), raise_=9 + 4 * abs(roll), open_=4, wrist=6 * S(u + ph + 0.1))
    p.l("torso", 0.020 * roll, 0, 0.006 + 0.010 * -C(2 * u))
    p.squash(1 + 0.022 * -C(2 * u - 0.08))
    p.r("torso", 3, 6.0 * roll, 7 * C(u)).r("spine", 1, 0, -3 * C(u)).r("chest", 0, -1.5 * roll, -4 * C(u))
    p.r("head", -2 + 1.5 * S(2 * u + 0.1), -3.0 * S(u + 0.18), -2 * C(u))
    return p


@anim("Run", 0.56, True)
def _run(u):
    p = MPose()
    hop = abs(S(u + 0.05))
    p.air = 0.040 * max(0.0, hop - 0.35) / 0.65
    for s, ph in SIDES:
        c = (u + ph) % 1.0
        f = C(c)
        p.foot(s, fwd=0.15 * f, up=0.095 * max(0.0, -S(c)) ** 0.8, pitch=lerp(-30, 14, 0.5 + 0.5 * f))
        p.arm(s, up=26 - 44 * C(u + ph + 0.02), raise_=16, open_=6, bend=10 + 8 * S(u + ph), wrist=6 * S(u + ph + 0.1))
    p.l("torso", 0.010 * S(u + 0.25), 0, 0.004 + 0.012 * hop)
    p.squash(0.955 + 0.085 * hop)
    p.r("torso", 11, 4.5 * S(u + 0.25), 9 * C(u)).r("spine", 5, 0, -5 * C(u - 0.03)).r("chest", 2, 0, -5 * C(u - 0.06))
    p.r("head", -9 + 3 * S(2 * u + 0.25), -2 * S(u + 0.2), -1.5 * C(u))
    return p


def _crouch(p, k):
    p.squash(1 - 0.20 * k).lean(14 * k).r("head", -10 * k)
    for s in ("L", "R"):
        p.arm(s, up=-22 * k, raise_=16 * k).foot(s, out=0.012 * k)


@anim("JumpStart", 0.2, False)
def _jump_start(u):
    p = MPose()
    _crouch(p, ease_out(seg(u, 0, 0.85)))
    return p


@anim("Jump", 0.6, False)
def _jump(u):
    p = MPose()
    out = ease_out(seg(u, 0, 0.28))
    _crouch(p, 1 - out)
    st = math.sin(math.pi * seg(u, 0.0, 0.6))
    p.squash(1 + 0.15 * st - 0.03 * seg(u, 0.6, 1))
    p.air = 0.42 * (1 - (1 - seg(u, 0.08, 1.0)) ** 2)
    tuck = ease(seg(u, 0.30, 0.85))
    p.lean(-7 * out).r("head", -7 * out)
    for s, ph in (("L", 0.0), ("R", 0.12)):
        k = ease_out(seg(u, 0.05, 0.45))
        p.arm(s, up=64 * k + 5 * S(u * 1.5 + ph), raise_=86 * k, open_=88 * k)
        p.foot(s, up=lerp(-0.030 * out, 0.005, tuck), pitch=lerp(-34 * out, 8, tuck), fwd=0.03 * tuck)
    return p


@anim("Fall", 0.7, True)
def _fall(u):
    p = MPose()
    p.air = 0.42
    p.squash(1.05 + 0.02 * S(u)).lean(-4 + 2 * S(u + 0.2), 3 * S(u), 0).r("head", 4, 0, 3 * S(u + 0.2))
    for s, ph in SIDES:
        p.arm(s, up=34 + 16 * S(2 * u + ph), raise_=88 + 16 * S(2 * u + ph + 0.25), open_=78, wrist=12 * S(2 * u + ph + 0.1))
        p.foot(s, fwd=0.045 * S(u + ph), up=-0.014 + 0.012 * C(u + ph), pitch=-12 + 16 * S(u + ph + 0.1))
    return p.eyes(1.06)


@anim("Land", 0.5, False)
def _land(u):
    p = MPose()
    hit = ease_out(seg(u, 0, 0.16))
    k = hit if u < 0.16 else spring(seg(u, 0.16, 1), 1.5, 5.0)
    p.squash(1 - 0.24 * k).lean(9 * k).r("head", -5 * k)
    fall = 1 - ease(seg(u, 0.0, 0.5))
    for s in ("L", "R"):
        p.arm(s, up=34 * fall, raise_=80 * fall + 16 * max(0.0, k), open_=70 * fall)
        p.foot(s, out=0.018 * k)
    return p.blink(0.75 * max(0.0, k) * (u < 0.35))


@anim("Wave", 1.8, True)
def _wave(u):
    p = MPose()
    w = S(3 * u)
    p.squash(1 + 0.02 * S(2 * u)).lean(-1, -5 + 1.5 * w, 0).r("head", -2, -5 + 2 * S(3 * u + 0.1), -3)
    p.arm("L", up=78, raise_=74 + 15 * w, open_=88 + 10 * S(3 * u - 0.06), wrist=9 * S(3 * u - 0.12))
    p.arm("R", up=2, raise_=6 + 3 * S(2 * u), open_=2)
    return p.blink(blink_at(u, 0.42, width=0.05))


@anim("Victory", 1.0, True)
def _victory(u):
    """Two-footed cheer: squash, spring, arms up."""
    p = MPose()
    air = math.sin(math.pi * seg(u, 0.20, 0.72))
    k = max(0.0, 1 - abs(u - 0.10) / 0.12) + max(0.0, 1 - abs(u - 0.80) / 0.12)
    p.air = 0.17 * air
    p.squash(1 - 0.17 * k + 0.09 * air).lean(5 * k - 5 * air, 4 * S(u), 0).r("head", -5 * air, 3 * S(u + 0.1), 6 * S(u + 0.1))
    for s, ph in (("L", 0.0), ("R", 0.06)):
        p.arm(s, up=70 + 8 * air - 14 * k, raise_=78 + 9 * S(2 * u + ph) - 10 * k, open_=88 + 8 * S(2 * u + ph + 0.1))
        p.foot(s, up=-0.022 * air, pitch=-28 * air, out=0.012 * k)
    return p


@anim("Dance", 1.6, True)
def _dance(u):
    p = MPose()
    b = abs(S(2 * u))
    side = S(u)
    p.squash(0.95 + 0.075 * b).l("torso", 0.035 * side, 0, 0.004 * b)
    p.r("torso", 2, 9 * side, 12 * side).r("spine", 0, -5 * side, -4 * side).r("head", -2, -7 * S(u - 0.05), -5 * side)
    for s, k, ph in (("L", 1, 0.0), ("R", -1, 0.5)):
        lift = 0.5 + 0.5 * S(u + ph)
        p.arm(s, up=10 + 62 * lift, raise_=32 + 44 * lift, open_=30 + 58 * lift, wrist=8 * S(2 * u))
        p.foot(s, up=0.035 * max(0.0, -side * k), pitch=16 * max(0.0, -side * k))
    return p.blink(blink_at(u, 0.5, width=0.05))


def _prone(p, k):
    p.r("hips", 84 * k)
    p.squash(1 + 0.05 * k).lean(-34 * k).r("head", -20 * k)          # look where it is going
    for s in ("L", "R"):
        p.foot(s, pitch=-38 * k, up=-0.012 * k)


@anim("Dive", 0.5, False)
def _dive(u):
    p = MPose()
    k = back_out(seg(u, 0, 0.6), 1.0)
    _prone(p, k)
    p.air = 0.20 * math.sin(math.pi * seg(u, 0.0, 0.85))
    for s in ("L", "R"):
        p.arm(s, up=88 * ease_out(seg(u, 0, 0.45)), raise_=66 * k, open_=84 * k)
    return p


@anim("Grab", 0.3, False)
def _grab(u):
    p = MPose()
    _reach(p, back_out(seg(u, 0, 0.8), 2.0))
    return p


def _reach(p, k):
    p.lean(12 * k).r("head", -8 * k)
    for s in ("L", "R"):
        p.arm(s, up=50 * k, raise_=16 * k, open_=22 * k, bend=-6 * k)
    p.foot("L", fwd=0.04 * k).foot("R", fwd=-0.03 * k)


@anim("Hold", 0.8, True)
def _hold(u):
    p = MPose()
    _reach(p, 1.0)
    t = S(u)
    p.lean(-19 + 4 * t, 2.5 * S(u + 0.2), 0).squash(0.98 + 0.02 * t).l("torso", 0, 0.015 + 0.008 * t, 0)
    for s, ph in (("L", 0.0), ("R", 0.15)):
        p.arm(s, up=5 * S(u + ph), bend=5 * S(u + ph + 0.2))
    return p


@anim("Stumble", 0.9, False)
def _stumble(u):
    p = MPose()
    trip = math.sin(math.pi * seg(u, 0.0, 0.8)) ** 0.8
    p.lean(30 * trip, 9 * trip * S(1.3 * u), 0).r("hips", 7 * trip).r("head", -14 * trip)
    step = ease(seg(u, 0.12, 0.40)) * (1 - ease(seg(u, 0.7, 1.0)))
    p.foot("R", fwd=0.17 * step, up=0.05 * math.sin(math.pi * seg(u, 0.12, 0.40)), pitch=12 * step)
    p.foot("L", fwd=-0.06 * step, pitch=-18 * step)
    for s, ph in SIDES:
        p.arm(s, up=(32 + 30 * S(2.4 * u + ph)) * trip, raise_=(80 + 14 * S(2.4 * u + ph + 0.25)) * trip, open_=66 * trip)
    return p.squash(1 - 0.08 * spring(seg(u, 0.72, 1), 1.5, 4) * (u > 0.72)).eyes(1 + 0.08 * trip)


@anim("KnockBack", 0.8, False)
def _knockback(u):
    p = MPose()
    hit = ease_out(seg(u, 0, 0.14))
    rec = hit if u < 0.14 else spring(seg(u, 0.14, 1), 1.3, 4.0)
    p.lean(-34 * rec).r("hips", -7 * max(0.0, rec)).r("head", 10 * rec)
    p.squash(1 - 0.10 * hit * (1 - seg(u, 0.14, 0.45)))
    for s, ph in (("L", 0.0), ("R", 0.1)):
        p.arm(s, up=48 * max(0.0, rec) - 8 * max(0.0, -rec), raise_=62 * max(0.0, rec) + 14 * max(0.0, -rec), open_=48 * max(0.0, rec))
        p.foot(s, fwd=0.05 * max(0.0, rec) * (1 if s == "L" else 0.3), pitch=16 * max(0.0, rec))
    return p.blink(0.8 * hit * (1 - seg(u, 0.25, 0.4)))


@anim("Tumble", 0.7, True)
def _tumble(u):
    """Curled up and flailing while physics spins the body."""
    p = MPose()
    p.air = 0.25
    p.squash(0.90 + 0.03 * S(u)).lean(16 + 4 * S(u), 0, 5 * S(u + 0.3))
    for s, ph in SIDES:
        p.arm(s, up=44 + 26 * S(u + ph), raise_=78 + 16 * S(u + ph + 0.25), open_=74, wrist=12 * S(2 * u + ph))
        p.foot(s, fwd=0.05 + 0.03 * S(u + ph), pitch=14 + 14 * S(u + ph + 0.2))
    return p


@anim("GetUp", 1.1, False)
def _getup(u):
    p = MPose()
    lie = 1 - ease(seg(u, 0.22, 0.66))
    push = math.sin(math.pi * seg(u, 0.06, 0.60))
    _prone(p, lie)
    p.lean(-14 * push)
    settle = spring(seg(u, 0.66, 1), 1.6, 4.5) * (u > 0.66)
    p.squash(1 - 0.12 * settle)
    shake = seg(u, 0.72, 0.80) * (1 - seg(u, 0.92, 1.0))
    p.r("head", 0, 0, 14 * S(5 * u) * shake).r("chest", 0, 0, 6 * S(5 * u) * shake)
    for s in ("L", "R"):
        p.arm(s, up=88 * lie - 44 * push, raise_=66 * lie + 6 * push, open_=84 * lie)
    return p.blink(blink_at(u, 0.70, width=0.06))


@anim("Eliminated", 1.8, False)
def _eliminated(u):
    """Shock, a wobble, then a sad deflating slump."""
    p = MPose()
    shock = math.sin(math.pi * seg(u, 0.0, 0.24))
    slump = back_out(seg(u, 0.36, 0.66), 1.3)
    p.squash(1 + 0.09 * shock - 0.24 * slump + 0.02 * S(1.5 * u) * slump)
    p.lean(-9 * shock + 17 * slump, 5 * S(2.2 * u) * (1 - seg(u, 0.3, 0.7)), 0).r("head", 9 * slump, 0, 5 * slump)
    for s, ph in (("L", 0.0), ("R", 0.12)):
        p.arm(s, up=46 * shock + 3 * slump, raise_=70 * shock + 12 * slump, open_=62 * shock)
        p.foot(s, out=0.035 * slump, yaw=16 * slump, pitch=5 * slump)
    return p.eyes(1 + 0.10 * shock).blink(0.55 * ease(seg(u, 0.55, 0.8)))


# ------------------------------------------------------------------ baking
class Skin:
    """Numpy copy of the skinned cages, used to keep every frame on the floor."""

    def __init__(self, arm):
        self.arm, self.parts = arm, []
        self.inv = {b.name: np.array(b.matrix_local.inverted()) for b in arm.data.bones}

    def add(self, co, names, W, tag):
        self.parts.append((np.c_[co, np.ones(len(co))], names, W, tag))

    def deform(self, tag=None):
        out = []
        for co, names, W, t in self.parts:
            if tag and t != tag:
                continue
            M = np.stack([np.array(self.arm.pose.bones[n].matrix) @ self.inv[n] for n in names])
            out.append(np.einsum("vb,bij,vj->vi", W, M, co)[:, :3])
        return np.concatenate(out)


def bake(arm, skin):
    sc = bpy.context.scene
    sc.render.fps = FPS
    arm.animation_data_create()
    made = []
    for name, (dur, loop, fn) in ANIMS.items():
        act = bpy.data.actions.new(name)
        act.use_fake_user = True
        arm.animation_data.action = act
        frames = max(2, round(dur * FPS))
        last = {}
        for f in range(frames + 1):
            u = 0.0 if loop and f == frames else f / frames
            p = fn(u)
            apply_pose(arm, p)
            bpy.context.view_layer.update()
            low = skin.deform()[:, 2].min()
            p.l("hips", 0, 0, p.air - low)
            apply_pose(arm, p)
            for pb in arm.pose.bones:
                q = pb.rotation_quaternion.copy()
                if pb.name in last and last[pb.name].dot(q) < 0:
                    q.negate()
                    pb.rotation_quaternion = q
                last[pb.name] = q
                for ch in ("rotation_quaternion", "location", "scale"):
                    pb.keyframe_insert(ch, frame=f, group=pb.name)
        act.frame_range = (0, frames)
        act.use_frame_range = True
        act.use_cyclic = loop
        act["loop"] = loop
        made.append(act)
    arm.animation_data.action = None
    for act in made:                                   # one muted NLA track per clip: all are exported by name
        tr = arm.animation_data.nla_tracks.new()
        tr.name = act.name
        st = tr.strips.new(act.name, 0, act)
        st.name = act.name
        tr.mute = True
    apply_pose(arm, MPose())
    return made


def setup(body, feet, eyes, coll, axis):
    arm = build_armature(bone_layout(axis, {"L": eyes[0], "R": eyes[1]}), coll)
    skin = Skin(arm)
    co, w = body_weights(body)
    skin.add(co, *assign(body, w), "body")
    bind(body, arm)
    for obs, bone in ((feet, "foot."), (eyes, "eye.")):
        for ob, s in zip(obs, ("L", "R")):
            n = len(ob.data.vertices)
            c = np.empty(n * 3)
            ob.data.vertices.foreach_get("co", c)
            nm, W = assign(ob, {bone + s: np.ones(n)})
            if bone == "foot.":
                skin.add(c.reshape(-1, 3), nm, W, "foot")
            bind(ob, arm)
    bpy.context.view_layer.update()
    acts = bake(arm, skin)
    print("RIG bones %d, clips %d: %s" % (len(arm.data.bones), len(acts), " ".join(a.name for a in acts)))
    return arm
