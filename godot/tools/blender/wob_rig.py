"""Skeleton, skin weights and the animation set for the Wobbler.

Bones use Godot-friendly names. Poses are authored as rotations about *armature* axes
(X = character's left/right axis, Y = back, Z = up; the character faces -Y), converted to each
bone's local frame when keyed. That keeps every animation readable:
    spine rx > 0      lean forward          thigh rx < 0      leg swings forward
    arm  rx < 0       arm swings forward    arm "raise"       arm lifts out to the side
"""
import math

import bpy
from mathutils import Euler, Matrix, Quaternion, Vector

FPS = 30

# ------------------------------------------------------------------ skeleton
def bone_layout(L):
    """L: landmark dict from the model builder. Returns [(name, head, tail, parent)]."""
    bones = [
        ("root", (0, 0, 0), (0, 0, 0.25), None),
        ("hips", (0, 0, 0.50), (0, 0, 0.80), "root"),
        ("spine", (0, 0, 0.80), (0, 0, 1.06), "hips"),
        ("chest", (0, 0, 1.06), (0, 0, 1.32), "spine"),
        ("head", (0, 0, 1.32), (0, 0, 1.66), "chest"),
        ("tail_1", (0, 0.40, 0.56), (0, 0.60, 0.47), "hips"),
        ("tail_2", (0, 0.60, 0.47), (0, 0.78, 0.40), "tail_1"),
        ("tail_3", (0, 0.78, 0.40), (0, 0.94, 0.37), "tail_2"),
    ]
    for side, s in ((1, "L"), (-1, "R")):
        m = L["arm_frame"][s]
        k = L.get("arm_k", 1.0)
        p = lambda t: tuple(m @ Vector((0, 0, t * k)))  # noqa: E731
        bones += [
            ("upper_arm." + s, p(0.07), p(0.29), "spine"),
            ("forearm." + s, p(0.29), p(0.41), "upper_arm." + s),
            ("hand." + s, p(0.41), p(0.62), "forearm." + s),
        ]
        x = L["hip_x"] * side
        bones += [
            ("thigh." + s, (x, 0.01, 0.50), (x, 0.01, 0.31), "hips"),
            ("shin." + s, (x, 0.01, 0.31), (x, 0.01, 0.11), "thigh." + s),
            ("foot." + s, (x, 0.01, 0.11), (x, -0.20, 0.04), "shin." + s),
        ]
    return bones


def build_armature(L, coll):
    ad = bpy.data.armatures.new("WobblerRig")
    ad.display_type = "OCTAHEDRAL"
    arm = bpy.data.objects.new("WobblerRig", ad)
    coll.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    arm.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    eb = {}
    for name, h, t, parent in bone_layout(L):
        b = ad.edit_bones.new(name)
        b.head, b.tail = Vector(h), Vector(t)
        # consistent rolls: local X stays aligned with the character's left-right axis
        b.align_roll(Vector((0, -1, 0)) if abs((b.tail - b.head).normalized().z) > 0.7 else Vector((0, 0, 1)))
        if parent:
            b.parent = eb[parent]
            b.use_connect = False
        b.use_deform = name != "root"
        eb[name] = b
    bpy.ops.object.mode_set(mode="OBJECT")
    for pb in arm.pose.bones:
        pb.rotation_mode = "QUATERNION"
    return arm


# ------------------------------------------------------------------ weights
def _smooth(e0, e1, x):
    t = min(1.0, max(0.0, (x - e0) / (e1 - e0)))
    return t * t * (3 - 2 * t)


BODY_CENTRES = [("hips", 0.60), ("spine", 0.93), ("chest", 1.20), ("head", 1.50)]


def body_weights(co):
    """Torso skinning as a smooth function of height: the bean bends like a soft column,
    keeps its volume and never pinches. Facial features and costumes reuse it so they stay
    glued to the surface."""
    z = co.z
    w = {}
    for i, (name, c) in enumerate(BODY_CENTRES):
        lo = BODY_CENTRES[i - 1][1] if i > 0 else None
        hi = BODY_CENTRES[i + 1][1] if i + 1 < len(BODY_CENTRES) else None
        a = 1.0 if lo is None else _smooth(lo, c, z)
        b = 1.0 if hi is None else 1.0 - _smooth(c, hi, z)
        if lo is None and z < c:
            a = 1.0
        if hi is None and z > c:
            b = 1.0
        val = min(a, b)
        if val > 1e-4:
            w[name] = val
    tot = sum(w.values())
    return {k: v / tot for k, v in w.items()}


def chain_weights(t, segments):
    """segments: [(bone, start_t), ...] with soft blends of width 0.05 around each joint."""
    w = {}
    for i, (bone, t0) in enumerate(segments):
        t1 = segments[i + 1][1] if i + 1 < len(segments) else 1e9
        a = 1.0 if i == 0 else _smooth(t0 - 0.035, t0 + 0.035, t)
        b = 1.0 if t1 > 1e8 else 1.0 - _smooth(t1 - 0.035, t1 + 0.035, t)
        v = min(a, b)
        if v > 1e-4:
            w[bone] = v
    tot = sum(w.values())
    return {k: v / tot for k, v in w.items()}


def assign(ob, fn):
    """fn(world_co) -> {bone: weight}"""
    groups = {}
    for v in ob.data.vertices:
        co = ob.matrix_world @ v.co
        for bone, wt in fn(co).items():
            g = groups.get(bone) or ob.vertex_groups.get(bone) or ob.vertex_groups.new(name=bone)
            groups[bone] = g
            g.add([v.index], wt, "REPLACE")


def arm_fn(L, s):
    inv = L["arm_frame"][s].inverted()
    k = L.get("arm_k", 1.0)
    segs = [("upper_arm." + s, 0.0), ("forearm." + s, 0.29 * k), ("hand." + s, 0.41 * k)]
    return lambda co: chain_weights((inv @ co).z, segs)


def leg_fn(s):
    segs = [("foot." + s, -1e9), ("shin." + s, 0.11), ("thigh." + s, 0.31)]

    def f(co):
        return chain_weights(co.z, segs)
    return f


def foot_fn(s):
    def f(co):
        k = _smooth(0.10, 0.16, co.z) * 0.5
        return {"foot." + s: 1 - k, "shin." + s: k} if k > 1e-4 else {"foot." + s: 1.0}
    return f


def tail_fn(co):
    d = co.y
    return chain_weights(d, [("tail_1", -1e9), ("tail_2", 0.60), ("tail_3", 0.78)])


def bind(ob, arm):
    ob.parent = arm
    ob.matrix_parent_inverse = arm.matrix_world.inverted()
    mod = ob.modifiers.new("Armature", "ARMATURE")
    mod.object = arm


# ------------------------------------------------------------------ posing
class Pose:
    """One frame of a pose, in armature-space terms."""

    def __init__(self):
        self.rot = {}
        self.loc = {}
        self.scl = {}

    def r(self, bone, rx=0.0, ry=0.0, rz=0.0):
        a = self.rot.get(bone, (0.0, 0.0, 0.0))
        self.rot[bone] = (a[0] + rx, a[1] + ry, a[2] + rz)
        return self

    def sym(self, bone, rx=0.0, ry=0.0, rz=0.0, side=None):
        """Mirrored pair: values are given for the left side."""
        for s, k in (("L", 1), ("R", -1)):
            if side and s != side:
                continue
            self.r(bone + "." + s, rx, ry * k, rz * k)
        return self

    def arm(self, s, raise_=0.0, swing=0.0, bend=0.0, twist=0.0, wrist=0.0):
        k = 1 if s == "L" else -1
        self.r("upper_arm." + s, swing, -raise_ * k, twist * k)
        self.r("forearm." + s, -bend, 0, 0)
        self.r("hand." + s, -wrist, 0, 0)
        return self

    def leg(self, s, swing=0.0, knee=0.0, ankle=0.0, spread=0.0):
        k = 1 if s == "L" else -1
        self.r("thigh." + s, -swing, -spread * k, 0)
        self.r("shin." + s, knee, 0, 0)
        self.r("foot." + s, ankle, 0, 0)
        return self

    def l(self, bone, x=0.0, y=0.0, z=0.0):
        a = self.loc.get(bone, (0.0, 0.0, 0.0))
        self.loc[bone] = (a[0] + x, a[1] + y, a[2] + z)
        return self

    def s(self, bone, x=1.0, y=1.0, z=1.0):
        a = self.scl.get(bone, (1.0, 1.0, 1.0))
        self.scl[bone] = (a[0] * x, a[1] * y, a[2] * z)
        return self

    def squash(self, k):
        """Volume-preserving squash (k < 1) / stretch (k > 1) of the whole bean."""
        side = 1.0 / math.sqrt(max(0.3, k))
        return self.s("hips", side, side, k)


def apply_pose(arm, pose):
    for pb in arm.pose.bones:
        R = pb.bone.matrix_local.to_3x3()
        Ri = R.inverted()
        rx, ry, rz = pose.rot.get(pb.name, (0, 0, 0))
        Q = Euler((math.radians(rx), math.radians(ry), math.radians(rz)), "XYZ").to_matrix()
        q = (Ri @ Q @ R).to_quaternion()
        pb.rotation_quaternion = q
        lx, ly, lz = pose.loc.get(pb.name, (0, 0, 0))
        pb.location = Ri @ Vector((lx, ly, lz))
        sx, sy, sz = pose.scl.get(pb.name, (1, 1, 1))
        world = (sx, sy, sz)
        local = [1.0, 1.0, 1.0]
        for i in range(3):
            col = R.col[i]
            j = max(range(3), key=lambda a: abs(col[a]))
            local[i] = world[j]
        pb.scale = local


# ------------------------------------------------------------------ easing / motion helpers
def S(x):
    return math.sin(2 * math.pi * x)


def C(x):
    return math.cos(2 * math.pi * x)


def ease(x):
    x = min(1.0, max(0.0, x))
    return x * x * (3 - 2 * x)


def ease_out(x):
    x = min(1.0, max(0.0, x))
    return 1 - (1 - x) ** 3


def ease_in(x):
    x = min(1.0, max(0.0, x))
    return x ** 3


def back_out(x, s=1.7):
    x = min(1.0, max(0.0, x)) - 1
    return 1 + x * x * ((s + 1) * x + s)


def spring(x, freq=3.0, damp=6.0):
    """Damped oscillation from 1 to 0: follow-through and settling."""
    x = max(0.0, x)
    return math.exp(-damp * x) * math.cos(2 * math.pi * freq * x)


def lerp(a, b, t):
    return a + (b - a) * t


def seg(u, a, b):
    """0..1 progress of u through [a, b]."""
    return min(1.0, max(0.0, (u - a) / (b - a)))


def tail_sway(p, u, amp=1.0, speed=1.0, base=0.0):
    for i, b in enumerate(("tail_1", "tail_2", "tail_3")):
        p.r(b, base * (i + 1) * 0.6, 0, amp * 9 * (1 + i * 0.4) * S(u * speed - 0.12 * i))


def rest_arms(p, k=1.0):
    for s in ("L", "R"):
        p.arm(s, raise_=-2 * k, bend=12 * k)


# ------------------------------------------------------------------ the animation set
# Each entry: name -> (duration seconds, loops, fn(u) -> Pose). u runs 0..1 over the clip.
ANIMS = {}


def anim(name, dur, loop):
    def deco(fn):
        ANIMS[name] = (dur, loop, fn)
        return fn
    return deco


@anim("Idle", 2.4, True)
def _idle(u):
    p = Pose()
    b = S(u)
    p.squash(1 + 0.018 * b).l("hips", 0, 0, -0.004 + 0.004 * b)
    p.r("spine", 1.5 + 1.2 * S(u + 0.12), 0, 1.2 * S(u * 1 + 0.3))
    p.r("chest", 1.0 * S(u + 0.2), 0.8 * S(u + 0.4), 0)
    p.r("head", -1.0 + 1.5 * S(u + 0.3), 2.5 * S(u + 0.55), 3.0 * S(u + 0.1))
    for s, ph in (("L", 0.0), ("R", 0.18)):
        p.arm(s, raise_=-4 + 4 * S(u + 0.2 + ph), swing=3 * S(u + 0.35 + ph), bend=14 + 5 * S(u + 0.3 + ph),
              wrist=4 * S(u + 0.45 + ph))
        p.leg(s, swing=0, knee=3 + 2 * b, ankle=-1.5 - 1 * b)
    p.r("thigh.L", -1.5 - 1 * b).r("thigh.R", -1.5 - 1 * b)
    tail_sway(p, u, 0.8)
    return p


@anim("Walk", 1.0, True)
def _walk(u):
    p = Pose()
    for s, ph in (("L", 0.0), ("R", 0.5)):
        f = S(u + ph)
        p.leg(s, swing=26 * f, knee=8 + 38 * max(0.0, C(u + ph)), ankle=-8 * max(0.0, C(u + ph)) + 6 * max(0.0, -f))
        p.arm(s, raise_=6 + 2 * abs(f), swing=24 * f, bend=20 + 10 * max(0.0, -f), wrist=6 * S(u + ph + 0.1))
    bob = abs(S(u))
    p.l("hips", 0, 0, -0.02 + 0.035 * bob)
    p.squash(1.0 - 0.025 * (1 - bob))
    p.r("hips", 0, 3.5 * S(u + 0.25), 5 * S(u))
    p.r("spine", 4, 0, -3.5 * S(u))
    p.r("chest", 1, -1.5 * S(u + 0.25), -2 * S(u - 0.05))
    p.r("head", -3 + 2.5 * S(2 * u + 0.2), 1.5 * S(u + 0.4), 2 * S(u + 0.1))
    tail_sway(p, u, 1.2)
    return p


@anim("Run", 0.56, True)
def _run(u):
    p = Pose()
    for s, ph in (("L", 0.0), ("R", 0.5)):
        f = S(u + ph)
        p.leg(s, swing=52 * f, knee=18 + 78 * max(0.0, C(u + ph)), ankle=-14 * max(0.0, C(u + ph)) + 18 * max(0.0, -f))
        p.arm(s, raise_=14, swing=58 * f, bend=62 + 18 * S(u + ph + 0.15), wrist=-8)
    bob = abs(S(u - 0.08))
    p.l("hips", 0, 0, -0.035 + 0.075 * bob)
    p.squash(0.95 + 0.08 * bob)
    p.r("hips", 4, 4 * S(u + 0.25), 10 * S(u))
    p.r("spine", 12, 0, -7 * S(u + 0.05))
    p.r("chest", 6, -2.5 * S(u + 0.3), -4 * S(u - 0.05))
    p.r("head", -10 + 4 * S(2 * u + 0.25), 2 * S(u + 0.4), 3 * S(u + 0.1))
    tail_sway(p, u, 1.6, 1, base=10)
    return p


def _crouch(p, k):
    p.l("hips", 0, 0.02 * k, -0.085 * k)
    p.squash(1 - 0.16 * k)
    p.r("spine", 14 * k).r("chest", 6 * k).r("head", -10 * k)
    for s in ("L", "R"):
        p.leg(s, swing=32 * k, knee=64 * k, ankle=-30 * k)
        p.arm(s, raise_=8 * k, swing=40 * k, bend=24 * k)


@anim("JumpStart", 0.2, False)
def _jump_start(u):
    p = Pose()
    _crouch(p, ease_out(seg(u, 0, 0.8)))
    tail_sway(p, u, 0.3, 0.5, base=-10 * u)
    return p


@anim("Jump", 0.6, False)
def _jump(u):
    """Launch out of the crouch into a stretched pose, arms thrown up, legs tucking."""
    p = Pose()
    out = ease_out(seg(u, 0, 0.35))
    _crouch(p, 1 - out)
    st = math.sin(math.pi * seg(u, 0.0, 0.55))
    p.squash(1 + 0.14 * st - 0.04 * seg(u, 0.55, 1))
    tuck = ease(seg(u, 0.2, 0.7))
    for s, ph in (("L", 0.0), ("R", 0.2)):
        p.arm(s, raise_=lerp(10, 118, ease_out(seg(u, 0.05, 0.4))) + 8 * S(u * 1.5 + ph),
              swing=-12 * out, bend=lerp(20, 32, tuck), wrist=10 * S(u + ph))
        p.leg(s, swing=lerp(0, 30, tuck) + (6 if s == "L" else -4) * tuck, knee=lerp(0, 62, tuck), ankle=18 * tuck)
    p.r("spine", -6 * out).r("head", -8 * out)
    tail_sway(p, u, 0.6, 1, base=-14)
    return p


@anim("Fall", 0.7, True)
def _fall(u):
    p = Pose()
    p.squash(1.03 + 0.02 * S(u))
    for s, ph in (("L", 0.0), ("R", 0.5)):
        p.arm(s, raise_=112 + 16 * S(u + ph), swing=-14 * S(u + ph + 0.25), bend=20 + 14 * S(u + ph + 0.1),
              wrist=18 * S(u + ph + 0.2))
        p.leg(s, swing=18 * S(u + ph), knee=38 + 22 * S(u + ph + 0.25), ankle=10 * S(u + ph))
    p.r("spine", -6, 3 * S(u + 0.1), 3 * S(u + 0.3)).r("head", -12 + 4 * S(u * 2), 0, 4 * S(u + 0.2))
    tail_sway(p, u, 2.0, 2, base=-25)
    return p


def _dive_pose(p, k, flail=0.0, u=0.0):
    p.r("hips", 80 * k).l("hips", 0, -0.08 * k, -0.06 * k)
    p.squash(1 + 0.06 * k)
    p.r("spine", -5 * k).r("chest", -5 * k).r("head", -8 * k)
    for s, ph in (("L", 0.0), ("R", 0.5)):
        p.arm(s, raise_=lerp(0, 52, k) + 6 * flail * S(u + ph), swing=lerp(0, -128, k), bend=8 * k)
        p.leg(s, swing=lerp(0, -28, k) + 8 * flail * S(u + ph), knee=12 * k, ankle=38 * k, spread=8 * k)


@anim("Dive", 0.45, False)
def _dive(u):
    p = Pose()
    k = back_out(seg(u, 0, 0.55), 1.2)
    _dive_pose(p, k, seg(u, 0.5, 1), u * 2)
    tail_sway(p, u, 0.5, 1, base=20 * k)
    return p


@anim("Land", 0.45, False)
def _land(u):
    p = Pose()
    hit = ease_out(seg(u, 0, 0.18))
    rel = 1 - hit if u < 0.18 else 0.0
    k = hit if u < 0.18 else spring(seg(u, 0.18, 1), 1.6, 5.5)
    p.l("hips", 0, 0, -0.09 * k)
    p.squash(1 - 0.2 * k)
    p.r("spine", 10 * k).r("head", -8 * k)
    for s in ("L", "R"):
        p.leg(s, swing=26 * k, knee=52 * k, ankle=-26 * k, spread=3 * k)
        p.arm(s, raise_=lerp(40, 10, ease(u * 2)) * (1 - seg(u, 0.4, 1)) + 26 * rel, swing=-8 * k, bend=18 + 10 * k)
    tail_sway(p, u, 0.6, 1, base=12 * k)
    return p


@anim("Stumble", 0.85, False)
def _stumble(u):
    p = Pose()
    trip = math.sin(math.pi * seg(u, 0.0, 0.75)) ** 0.8
    rec = spring(seg(u, 0.6, 1), 1.2, 4)
    lean = 34 * trip + 6 * rec * (u > 0.6)
    p.r("hips", 10 * trip).r("spine", lean * 0.7, 6 * S(u * 1.2), 10 * S(u * 0.9 + 0.1)).r("head", -16 * trip)
    p.l("hips", 0, -0.05 * trip, -0.05 * trip)
    for s, ph in (("L", 0.0), ("R", 0.5)):
        w = trip
        p.arm(s, raise_=50 * w + 30 * w * S(u * 2.2 + ph), swing=-70 * w * C(u * 2.2 + ph) - 20 * w,
              bend=20 + 20 * w, wrist=15 * w * S(u * 3 + ph))
    step = ease(seg(u, 0.15, 0.45)) * (1 - ease(seg(u, 0.65, 1)))
    p.leg("R", swing=46 * step, knee=30 * step, ankle=-10 * step)
    p.leg("L", swing=-18 * step, knee=24 * step, ankle=20 * step)
    tail_sway(p, u, 1.5, 2)
    return p


@anim("GetUp", 1.0, False)
def _getup(u):
    """From lying face down (end of a dive or tumble) back onto the feet with a little shake."""
    p = Pose()
    lie = 1 - ease(seg(u, 0.25, 0.7))
    push = math.sin(math.pi * seg(u, 0.05, 0.55))
    _dive_pose(p, lie)
    for s in ("L", "R"):
        p.arm(s, swing=40 * push, raise_=-20 * push, bend=-30 * push)
        p.leg(s, swing=50 * push * (1 - lie), knee=80 * push * (1 - lie))
    settle = spring(seg(u, 0.7, 1), 1.8, 5) * (u > 0.7)
    p.squash(1 - 0.12 * settle).r("head", 0, 0, 12 * S(u * 3) * seg(u, 0.7, 1) * (1 - seg(u, 0.9, 1)))
    p.r("spine", -8 * settle)
    tail_sway(p, u, 1.0, 1.5)
    return p


def _reach(p, k):
    p.r("spine", 12 * k).r("chest", 6 * k).r("head", -6 * k)
    for s in ("L", "R"):
        p.arm(s, raise_=lerp(0, 18, k), swing=lerp(0, -82, k), bend=lerp(12, 6, k), twist=-12 * k, wrist=-10 * k)


@anim("Grab", 0.3, False)
def _grab(u):
    p = Pose()
    _reach(p, back_out(seg(u, 0, 0.8), 2.2))
    p.leg("L", swing=-10 * ease(u), knee=10 * ease(u)).leg("R", swing=14 * ease(u), knee=16 * ease(u))
    tail_sway(p, u, 0.6)
    return p


@anim("Hold", 0.7, True)
def _hold(u):
    p = Pose()
    _reach(p, 1.0)
    tug = S(u)
    p.r("spine", -20 + 5 * tug, 3 * S(u + 0.2), 4 * S(u + 0.1)).r("chest", -4 * tug).r("head", 6 + 3 * tug)
    p.l("hips", 0, 0.05 + 0.02 * tug, -0.03)
    for s, ph in (("L", 0.0), ("R", 0.15)):
        p.arm(s, swing=8 * S(u + ph), bend=10 + 8 * S(u + ph + 0.2))
    p.leg("L", swing=-28 + 6 * tug, knee=26, ankle=8).leg("R", swing=14 - 4 * tug, knee=30, ankle=-12)
    tail_sway(p, u, 1.0, 1)
    return p


@anim("Victory", 1.0, True)
def _victory(u):
    p = Pose()
    air = seg(u, 0.12, 0.62)
    hop = math.sin(math.pi * air)
    ground = 1 - min(1.0, abs(u - 0.06) / 0.1) if u < 0.2 else max(0.0, 1 - abs(u - 0.75) / 0.15)
    p.l("hips", 0, 0, 0.22 * hop - 0.07 * ground)
    p.squash(1 - 0.14 * ground + 0.08 * hop)
    p.r("spine", -6 * hop, 6 * S(u + 0.2), 10 * S(u)).r("head", -10 * hop, 6 * S(u + 0.4), 8 * S(u + 0.1))
    for s, ph in (("L", 0.0), ("R", 0.5)):
        p.arm(s, raise_=140 + 18 * S(u * 2 + ph), swing=-10 + 14 * S(u * 2 + ph + 0.25), bend=22 + 18 * S(u * 2 + ph),
              wrist=25 * S(u * 2 + ph + 0.1))
        p.leg(s, swing=22 * hop * (1 if s == "L" else 0.6), knee=24 * ground + 60 * hop * (0.6 if s == "L" else 1),
              ankle=20 * hop)
    tail_sway(p, u, 2.0, 2, base=-15 * hop)
    return p


@anim("Eliminated", 1.8, False)
def _eliminated(u):
    """Shock, a wobble, then a defeated flop onto the bottom with drooping arms."""
    p = Pose()
    shock = math.sin(math.pi * seg(u, 0.0, 0.25))
    sit = back_out(seg(u, 0.35, 0.62), 1.4)
    slump = ease(seg(u, 0.55, 0.95))
    p.squash(1 + 0.08 * shock - 0.1 * spring(seg(u, 0.6, 1), 1.5, 5) * (u > 0.6))
    p.r("spine", -10 * shock + 18 * slump, 4 * S(u * 2) * (1 - slump), 0).r("chest", 10 * slump).r("head", -14 * shock + 16 * slump, 0, 8 * slump)
    p.l("hips", 0, 0.06 * sit, -0.30 * sit)
    for s, ph in (("L", 0.0), ("R", 0.12)):
        p.arm(s, raise_=lerp(60 * shock, -6, slump) + 10 * shock, swing=lerp(-10 * shock, 8, slump),
              bend=lerp(30 * shock, 4, slump), wrist=8 * slump)
        p.leg(s, swing=lerp(0, 82, sit), knee=lerp(10 * shock, 6, sit), ankle=lerp(0, 22, sit), spread=12 * sit)
    tail_sway(p, u, 0.8 * (1 - slump), 1.5, base=-20 * slump)
    return p


@anim("KnockBack", 0.75, False)
def _knockback(u):
    """Hit from the front: thrown backwards, arms fly forward, then wobble back upright."""
    p = Pose()
    hit = ease_out(seg(u, 0, 0.14))
    rec = spring(seg(u, 0.14, 1), 1.4, 4.2) if u > 0.14 else hit
    p.r("hips", -14 * rec).r("spine", -24 * rec).r("chest", -10 * rec).r("head", -16 * rec + 10 * hit * (u < 0.14))
    p.l("hips", 0, 0.10 * rec, -0.03 * abs(rec))
    p.squash(1 - 0.12 * hit * (1 - seg(u, 0.14, 0.4)) + 0.05 * rec)
    for s, ph in (("L", 0.0), ("R", 0.1)):
        p.arm(s, raise_=48 * rec + 8 * S(u * 3 + ph) * abs(rec), swing=-62 * rec, bend=18 + 20 * abs(rec), wrist=20 * rec)
        p.leg(s, swing=-26 * rec * (1 if s == "L" else 0.6), knee=24 * abs(rec), ankle=18 * rec)
    tail_sway(p, u, 1.5, 2, base=-20 * rec)
    return p


@anim("Tumble", 0.6, True)
def _tumble(u):
    """Curled up and flailing while physics spins the body."""
    p = Pose()
    p.squash(0.92 + 0.04 * S(u))
    p.r("spine", 22 + 6 * S(u), 0, 6 * S(u + 0.3)).r("chest", 10).r("head", 12, 0, 6 * S(u + 0.1))
    for s, ph in (("L", 0.0), ("R", 0.5)):
        p.arm(s, raise_=96 + 30 * S(u + ph), swing=-40 + 30 * S(u + ph + 0.25), bend=40 + 20 * S(u + ph),
              wrist=25 * S(u * 2 + ph))
        p.leg(s, swing=40 + 18 * S(u + ph), knee=70 + 20 * S(u + ph + 0.2), ankle=20)
    tail_sway(p, u, 2.5, 2)
    return p


def bake_actions(arm):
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
            u = f / frames
            if loop and f == frames:
                u = 0.0  # exact loop closure
            apply_pose(arm, fn(u))
            for pb in arm.pose.bones:
                q = pb.rotation_quaternion.copy()
                if pb.name in last and last[pb.name].dot(q) < 0:
                    q.negate()
                    pb.rotation_quaternion = q
                last[pb.name] = q
                pb.keyframe_insert("rotation_quaternion", frame=f + 1)
                pb.keyframe_insert("location", frame=f + 1)
                pb.keyframe_insert("scale", frame=f + 1)
        act.frame_range = (1, frames + 1)
        act.use_frame_range = True
        act.use_cyclic = loop
        act["loop"] = loop
        made.append(act)
    # every action on its own NLA track so the glTF exporter writes all of them by name
    arm.animation_data.action = None
    for act in made:
        tr = arm.animation_data.nla_tracks.new()
        tr.name = act.name
        st = tr.strips.new(act.name, 1, act)
        st.name = act.name
        tr.mute = True
    return made
