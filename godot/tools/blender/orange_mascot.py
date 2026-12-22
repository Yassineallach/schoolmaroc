"""Orange blob mascot: procedural Blender model, materials, studio, cameras, rig and preview renders.

Run (headless):
    blender -b --factory-startup --python orange_mascot.py -- [--out file.blend] [--render out_dir]
Or open Blender, load this file in the Text Editor and press Run Script.

Every shape is driven by measurements of the reference images, in the pixel space of the front
image: x from the body centre line, y down from the image top, d = depth towards the viewer.
Units are metres; the mascot is 1 m tall, stands on z = 0 and faces -Y (its left side is +X).

Construction
  * Body + arms are ONE all-quad cage. The torso is a cube-sphere mapped onto the measured
    profile; each arm is extruded from a 6 x 5 patch at the shoulder, so the arm touches the torso
    at the shoulder only. Forearm and mitten are free and keep a real gap to the belly.
  * The shoulder is a thin-plate (biharmonic) patch between torso and arm: a smooth curve all round.
  * The cage is corrected so its Subdivision Surface limit lies exactly on the measured shape.
"""
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)) if "__file__" in globals() else os.getcwd())

# ------------------------------------------------------------------ reference space -> metres
PX_TOP, PX_GROUND = 45.0, 1220.0           # top of the head / bottom of the feet in the front image
S = 1.0 / (PX_GROUND - PX_TOP)


def to_world(q):
    """(x, y, d) reference pixels -> world metres. Works on any (..., 3) array."""
    q = np.asarray(q, float)
    return np.stack([q[..., 0] * S, -q[..., 2] * S, (PX_GROUND - q[..., 1]) * S], -1)


def P(x, y, d=0.0):
    return Vector(to_world((x, y, d)))


def interp(table, y):
    return np.interp(y, [a for a, _ in table], [b for _, b in table])


# ------------------------------------------------------------------ measurements
def _dome(y, r):                    # crown: hw^2 = 2 R (y - top)
    return math.sqrt(max(0.0, 2 * r * (y - PX_TOP)))


# half width from the front; from y = 425 to 880 the outline belongs to the shoulder curve and the arms,
# so the torso underneath sits a little further in
BODY_HW = ([(PX_TOP, 0.0)] + [(y, _dome(y, 335)) for y in (45.5, 46.5, 48, 51, 55, 60)] + [
    (65, 117), (75, 141), (85, 161), (105, 196), (125, 223), (145, 245), (165, 263), (185, 279),
    (205, 292), (225, 303), (245, 313), (265, 322), (285, 330), (305, 336), (345, 349), (385, 361),
    (425, 368), (465, 371), (505, 377), (560, 383), (620, 389), (700, 396), (800, 404), (880, 414),
    (930, 421), (965, 421), (1005, 413), (1045, 392), (1085, 351), (1105, 318), (1120, 278),
    (1130, 222), (1136, 160), (1139.2, 95), (1140, 0)])
# half depth from the side (side image rescaled to the front image's height)
BODY_HD = ([(PX_TOP, 0.0)] + [(y, _dome(y, 265)) for y in (45.5, 46.5, 48, 51, 55, 60)] + [
    (65, 103), (82, 140), (120, 188), (157, 222), (194, 245), (231, 265), (269, 279), (343, 295),
    (418, 317), (492, 331), (567, 345), (641, 360), (716, 374), (790, 382), (828, 382), (902, 371),
    (977, 345), (1014, 326), (1051, 295), (1088, 254), (1105, 232), (1120, 200), (1130, 160),
    (1136, 114), (1139.2, 66), (1140, 0)])
BODY_DC = [(PX_TOP, 0.0), (500, -4), (850, -14), (1140, -10)]   # the back bulges more low down

# Arm: an egg-shaped mitten wrapped round the belly, fitted to the front AND side outlines.
# Centre line in unwrapped belly space (arc px from the side towards the front, height px).
BELLY_R = 391.0
ARM_LINE = [(-10.0, 560.0), (49.8, 715.8), (156.1, 802.3), (294.0, 876.4)]
ARM_TILT = (-43.1, -46.8)                  # direction of the ring's width axis, root -> tip (degrees)
ARM_W = (103.4, 123.6, 124.7, 130.0)        # half width along the line
ARM_H = (88.7, 84.5, 76.0, 76.0)           # half thickness (away from the belly)
ARM_GAP = (-205.3, 8.0)                    # clearance to the belly: buried root -> free hand
ARM_CAP, ARM_CAP_EXP = 0.44, 2.15     # rounded end

EYE_X, EYE_Y, EYE_HW, EYE_HH, EYE_TILT = 98.0, 376.5, 62.5, 85.0, 3.0
# feet: centre, half width / length, dome / sole height
FOOT_C = (203.0, 1165.0, 30.0)
FOOT_HW, FOOT_HL, FOOT_UP, FOOT_LO, FOOT_YAW = 130.0, 172.0, 74.0, 55.0, 6.0

ORANGE = (0.960, 0.190, 0.001)      # linear
EYE_BLACK = (0.006, 0.006, 0.006)
AMBIENT, KEY, TOP, FILL = 0.50, 100.0, 95.0, 20.0
BACKDROP = (0.597, 0.597, 0.611)    # reference background, sRGB (203, 203, 205)

N_BODY = 16                         # cube-sphere resolution of the torso cage
PATCH_W, PATCH_H = 6, 5             # the arm is extruded from this block of faces
SHOULDER_ROW = 8                    # row (of N_BODY, from the bottom) the shoulder patch is centred on
SHOULDER_FWD = 1                    # ... and columns it sits forward of the side line
ARM_RINGS = 13
ARM_START = 0.18                    # where along the arm its first ring sits
FAIR_ARM = 1                        # rings of arm vertices, and
FAIR_BODY = 0                       # rings of torso vertices relaxed into the shoulder curve
FAIR_C, FAIR_R = (405.0, 620.0, 40.0), 125.0   # ... inside this ball round the shoulder (px)
FAIR_SOFT = 120.0                   # and fade out over this distance
HOLD_MIN = 0.20
FAIR_DEPTH, FAIR_U = 90.0, 0.50     # arm vertices still inside the torso relax as well


# ------------------------------------------------------------------ quad grids
def cube_sphere(n):
    """Unit cube-sphere: (points, quads, {(i, j, k): index}) with outward faces and no poles."""
    ids, pts, quads = {}, [], []

    def vid(c):
        if c not in ids:
            x, y, z = (2 * t / n - 1 for t in c)
            p = (x * math.sqrt(max(0, 1 - y * y / 2 - z * z / 2 + y * y * z * z / 3)),
                 y * math.sqrt(max(0, 1 - z * z / 2 - x * x / 2 + z * z * x * x / 3)),
                 z * math.sqrt(max(0, 1 - x * x / 2 - y * y / 2 + x * x * y * y / 3)))
            ids[c] = len(pts)
            pts.append(p)
        return ids[c]

    for ax in range(3):
        a, b = (ax + 1) % 3, (ax + 2) % 3
        for end in (0, n):
            for i in range(n):
                for j in range(n):
                    q = []
                    for di, dj in ((0, 0), (1, 0), (1, 1), (0, 1)):
                        c = [0, 0, 0]
                        c[ax], c[a], c[b] = end, i + di, j + dj
                        q.append(vid(tuple(c)))
                    quads.append(q if end else q[::-1])
    return np.array(pts), quads, ids


def latitude(pts):
    p = pts / np.linalg.norm(pts, axis=1)[:, None]
    f = np.arcsin(np.clip(p[:, 2], -1, 1)) / math.pi + 0.5
    rho = np.hypot(p[:, 0], p[:, 1])
    ok = rho > 1e-9
    cx = np.where(ok, p[:, 0] / np.where(ok, rho, 1), 1.0)
    cy = np.where(ok, p[:, 1] / np.where(ok, rho, 1), 0.0)
    return f, cx, cy


def mesh_object(name, verts, faces, coll, subsurf=2):
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(v) for v in verts], [], faces)
    me.update()
    me.shade_smooth()
    ob = bpy.data.objects.new(name, me)
    coll.objects.link(ob)
    if subsurf:
        m = ob.modifiers.new("Subdivision", "SUBSURF")
        m.levels, m.render_levels = subsurf, subsurf + 1
        m.boundary_smooth = "PRESERVE_CORNERS"
    return ob


def fit_limit(ob, target, fixed, steps=8):
    """Move the cage so the Catmull-Clark limit of the `fixed` vertices lands on `target`."""
    me = ob.data
    n = len(me.vertices)
    m = ob.modifiers["Subdivision"]
    keep = (m.levels, m.use_limit_surface)
    m.levels, m.use_limit_surface = 1, True
    co = target.copy()
    for _ in range(steps):
        me.vertices.foreach_set("co", co.ravel())
        me.update()
        ev = ob.evaluated_get(bpy.context.evaluated_depsgraph_get())
        lim = np.empty(len(ev.data.vertices) * 3)
        ev.data.vertices.foreach_get("co", lim)
        err = target - lim.reshape(-1, 3)[:n]
        co = co + np.where(fixed[:, None], err, 0.0)
        yield co, err
    m.levels, m.use_limit_surface = keep
    me.vertices.foreach_set("co", co.ravel())
    me.update()


# ------------------------------------------------------------------ torso
def body_points(pts):
    """Cube-sphere points -> measured torso, reference pixels."""
    ys = np.r_[np.arange(PX_TOP, 70, 0.5), np.arange(70, 1100, 2.0), np.arange(1100, 1140, 0.25), 1140.0]
    k = np.ones(5) / 5

    def sm(v):
        out = np.convolve(np.pad(v, 2, mode="edge"), k, "valid")
        out[0], out[-1] = v[0], v[-1]
        return out

    def even(table):                              # Gaussian over the flanks; crown and base stay exact
        v = interp(table, ys)
        g = np.arange(90, 1060, 2.0)
        p = np.interp(g, ys, v)
        w = np.exp(-0.5 * (np.arange(-60, 61) / 20.0) ** 2)
        q = np.convolve(np.pad(p, 60, mode="reflect", reflect_type="odd"), w / w.sum(), "valid")
        t = np.clip(np.minimum(ys - 100, 1050 - ys) / 60, 0, 1)
        return sm(v + (np.interp(ys, g, q) - v) * t)
    hw, hd = even(BODY_HW), even(BODY_HD)
    arc = np.r_[0, np.cumsum(np.hypot(np.diff(ys), np.diff(hw)))]
    f, cx, cy = latitude(pts)
    a = (1 - f) * arc[-1]                       # latitude runs bottom -> top, the table top -> bottom
    y = np.interp(a, arc, ys)
    return np.stack([cx * np.interp(a, arc, hw), y,
                     -cy * np.interp(a, arc, hd) + interp(BODY_DC, y)], 1)


def torso_spread(co):
    """How far outside the torso a point (reference px) is, measured horizontally."""
    r = np.hypot(co[:, 0] / np.maximum(interp(BODY_HW, co[:, 1]), 1),
                 (co[:, 2] - interp(BODY_DC, co[:, 1])) / np.maximum(interp(BODY_HD, co[:, 1]), 1))
    return (r - 1) * BELLY_R


# ------------------------------------------------------------------ arm
def natural_spline(t, v):
    """Natural cubic spline through 4 evenly spaced values; returns f(u)."""
    v = np.asarray(v, float)
    h = t[1] - t[0]
    A = np.array([[4.0, 1.0], [1.0, 4.0]])
    rhs = 6 / h ** 2 * (v[2:] - 2 * v[1:-1] + v[:-2])
    M = np.zeros_like(v)
    M[1:-1] = np.linalg.solve(A, rhs)

    def f(u):
        u = np.asarray(u, float)
        i = np.clip((u / h).astype(int), 0, 2)
        x = u - t[i]
        s = lambda q: q.reshape(q.shape + (1,) * (v.ndim - 1))  # noqa: E731
        x, w = s(x), s(h - x)
        return (M[i] * w ** 3 + M[i + 1] * x ** 3) / (6 * h) + \
            (v[i] / h - M[i] * h / 6) * w + (v[i + 1] / h - M[i + 1] * h / 6) * x
    return f


_T = np.linspace(0, 1, 4)
_line, _w, _h = (natural_spline(_T, v) for v in (ARM_LINE, ARM_W, ARM_H))


def belly_space(arc, y, n):
    """Unwrapped belly coordinates (arc, height, distance off the skin) -> (x, y, d)."""
    th = arc / BELLY_R
    a, b = interp(BODY_HW, y), interp(BODY_HD, y)
    c, s = np.cos(th), np.sin(th)
    nx, nd = c / a, s / b
    ln = np.hypot(nx, nd)
    return np.stack([a * c + n * nx / ln, y, b * s + interp(BODY_DC, y) + n * nd / ln], -1)


def arm_surface(u, rho, ang):
    """Point on the arm: u along it (0 root .. 1 tip), rho the ring's scale, ang round the ring
    (0 = towards the face, 90 deg = away from the belly)."""
    u, rho, ang = np.broadcast_arrays(u, rho, ang)
    f = np.radians(ARM_TILT[0] + (ARM_TILT[1] - ARM_TILT[0]) * u)
    x = np.clip(u / 0.5, 0, 1)                  # the root is buried in the torso, the hand is clear of it
    gap = ARM_GAP[0] + (ARM_GAP[1] - ARM_GAP[0]) * x * (2 - x)
    c, w, h = _line(u), _w(u) * rho, _h(u)
    return belly_space(c[..., 0] + np.cos(f) * w * np.cos(ang), c[..., 1] + np.sin(f) * w * np.cos(ang),
                       gap + h + h * rho * np.sin(ang))


def arm_axis(u, side=1):
    """World position of the arm's centre line, for placing bones."""
    q = arm_surface(np.float64(u), 0.0, 0.0)
    return Vector(to_world(q * [side, 1, 1]))


def cap_u(rho):
    return 1 - ARM_CAP + ARM_CAP * np.maximum(0.0, 1 - rho ** ARM_CAP_EXP) ** (1 / ARM_CAP_EXP)


def cap_rho(u):
    s = np.clip((u - (1 - ARM_CAP)) / ARM_CAP, 0, 1)
    return np.maximum(0.0, 1 - s ** ARM_CAP_EXP) ** (1 / ARM_CAP_EXP)


# ------------------------------------------------------------------ one cage: torso + arms
def make_body(coll):
    n, kw, kh = N_BODY, PATCH_W, PATCH_H
    pts, quads, ids = cube_sphere(n)
    co = [tuple(p) for p in body_points(pts)]
    arm_u = [-1.0] * len(co)                      # position along the arm, -1 on the torso
    arm_side = [0] * len(co)
    free = set()
    ring_of = {}                                  # vertex -> arm ring number
    c0, r0 = n // 2 - SHOULDER_FWD, SHOULDER_ROW
    # patch grid coordinates (front, up), counter-clockwise from the front edge
    loop = ([(kw, j) for j in range(kh // 2, kh)] + [(i, kh) for i in range(kw, 0, -1)]
            + [(0, j) for j in range(kh, 0, -1)] + [(i, 0) for i in range(kw)]
            + [(kw, j) for j in range(kh // 2)])
    m = len(loop)
    ang = (np.arange(m) - 0.5 * (kh % 2)) * 2 * math.pi / m
    # ring stations: dense where the arm leaves the shoulder and round the cap
    us = np.r_[np.linspace(ARM_START, 0.70, ARM_RINGS - 4), cap_u(np.array([0.93, 0.84, 0.72, 0.55]))]
    for side in (1, -1):
        end = n if side > 0 else 0

        def body_id(i, j):
            return ids[(end, c0 + kw // 2 - i, r0 - kh // 2 + j)]          # i towards the front (-Y), j up
        hole = {body_id(i, j) for i in range(1, kw) for j in range(1, kh)}
        quads = [q for q in quads if not hole & set(q)]
        prev = [body_id(i, j) for i, j in loop]
        root = list(prev)

        def add(q, u):
            co.append((q[0] * side, q[1], q[2]))
            arm_u.append(float(u))
            arm_side.append(side)
            return len(co) - 1

        def face(*q):
            quads.append(list(q)[::-1] if side > 0 else list(q))
        for r, u in enumerate(us):
            ring = [add(q, u) for q in arm_surface(u, cap_rho(u), ang)]
            for v in ring:
                ring_of[v] = r
            for i in range(m):
                j = (i + 1) % m
                face(prev[i], prev[j], ring[j], ring[i])
            prev = ring
        # tip: the patch's own grid closes the end without a pole
        rho_e = float(cap_rho(us[-1]))
        grid = {}
        for v, (i, j) in zip(prev, loop):
            grid[(i, j)] = v
        for i in range(1, kw):
            for j in range(1, kh):
                a, b = 2 * i / kw - 1, 2 * j / kh - 1
                x, y = a * math.sqrt(1 - b * b / 2), b * math.sqrt(1 - a * a / 2)
                rho = rho_e * math.hypot(x, y)
                grid[(i, j)] = add(arm_surface(cap_u(np.float64(rho)), rho, math.atan2(y, x)), cap_u(rho))
                ring_of[grid[(i, j)]] = len(us)
        for i in range(kw):
            for j in range(kh):
                face(grid[(i, j)], grid[(i + 1, j)], grid[(i + 1, j + 1)], grid[(i, j + 1)])
        free |= set(root)

    away = torso_spread(np.array(co))
    ball = np.linalg.norm(np.abs(np.array(co)) * [1, 1, 0] + np.array(co) * [0, 0, 1] - FAIR_C, axis=1)
    free |= {v for v in range(len(co)) if ball[v] < FAIR_R
             or (v in ring_of and (ring_of[v] < FAIR_ARM or (arm_u[v] < FAIR_U and away[v] < FAIR_DEPTH)))}

    used = sorted({v for q in quads for v in q})
    new = {v: i for i, v in enumerate(used)}
    quads = [[new[v] for v in q] for q in quads]
    co = to_world(np.array(co)[used])
    arm_u, arm_side = np.array(arm_u)[used], np.array(arm_side)[used]
    nv = len(used)
    nbr = [set() for _ in range(nv)]
    for q in quads:
        for a, b in zip(q, q[1:] + q[:1]):
            nbr[a].add(b)
            nbr[b].add(a)
    fr = {new[v] for v in free if v in new}
    for _ in range(FAIR_BODY):                    # let the torso round the shoulder flow as well
        fr |= {b for a in fr if arm_u[a] < 0 for b in nbr[a] if arm_u[b] < 0}
    fixed = np.ones(nv, bool)
    fixed[list(fr)] = False
    # a band of torso round the ball follows softly, less and less with distance
    bd = ball[used]
    hold = np.zeros(nv)
    soft = fixed & (arm_u < 0) & (bd < FAIR_R + FAIR_SOFT)
    hold[soft] = HOLD_MIN + 0.9 * ((bd[soft] - FAIR_R).clip(0) / FAIR_SOFT) ** 2
    fixed &= ~soft

    ob = mesh_object("Body", co, quads, coll)
    target = fair(co, nbr, fixed, hold)
    for cage, err in fit_limit(ob, target, fixed):
        cage[:] = fair(cage, nbr, fixed, hold)
    print("BODY verts %d quads %d, limit error max %.4f px" % (nv, len(quads), np.abs(err[fixed]).max() / S))
    for name, val in (("arm_u", arm_u), ("arm_side", arm_side.astype(float))):
        at = ob.data.attributes.new(name, "FLOAT", "POINT")
        at.data.foreach_set("value", val.astype(np.float32))
    return ob


def fair(co, nbr, fixed, hold):
    """Thin-plate patch: free vertices minimise the squared Laplacian given the fixed ones. `hold` in
    0..1 pulls a vertex back to where it was, so the patch fades out instead of ending at a line."""
    fr = np.where(~fixed)[0]
    band = sorted(set(fr) | {b for a in fr for b in nbr[a]})
    near = sorted(set(band) | {b for a in band for b in nbr[a]})
    ix = {v: i for i, v in enumerate(near)}
    L = np.zeros((len(band), len(near)))
    for r, a in enumerate(band):
        L[r, ix[a]] = -1.0
        for b in nbr[a]:
            L[r, ix[b]] += 1.0 / len(nbr[a])
    fi = np.array([ix[v] for v in fr])
    fx = np.setdiff1d(np.arange(len(near)), fi)
    out = co.copy()
    keep = np.diag(hold[fr])
    out[fr] = np.linalg.lstsq(np.r_[L[:, fi], keep], np.r_[-L[:, fx] @ co[np.array(near)[fx]], keep @ co[fr]],
                              rcond=None)[0]
    return out


# ------------------------------------------------------------------ feet, eyes
def make_foot(side, coll):
    """A plump rounded pad with a soft flat sole."""
    pts, quads, _ = cube_sphere(6)
    p = pts / np.linalg.norm(pts, axis=1)[:, None]

    def sup(v, e):                                  # superellipsoid: fuller than an ellipsoid
        return np.sign(v) * np.abs(v) ** e
    f, cx, cy = latitude(pts)
    lat = (f - 0.5) * math.pi
    up = lat >= 0
    rad = np.where(up, np.cos(lat) ** 0.84, np.cos(lat) ** 0.62)
    z = np.where(up, FOOT_UP * sup(np.sin(lat), 0.95), FOOT_LO * sup(np.sin(lat), 0.80))
    r = (np.abs(cx) ** 2.2 + np.abs(cy) ** 2.2) ** (-1 / 2.2)
    x, d = FOOT_HW * rad * r * cx, -FOOT_HL * rad * r * cy
    z = z + 6.0 * (d / FOOT_HL) * (z > 0) * -1.0      # the top slopes gently down to the toe
    yaw = math.radians(FOOT_YAW) * side
    X = x * math.cos(yaw) + d * math.sin(yaw)
    D = -x * math.sin(yaw) + d * math.cos(yaw)
    co = to_world(np.stack([FOOT_C[0] * side + X, FOOT_C[1] - z, FOOT_C[2] + D], 1))
    ob = mesh_object("Foot." + ("L" if side > 0 else "R"), co, quads, coll)
    for _ in fit_limit(ob, co, np.ones(len(co), bool)):
        pass
    return ob


def make_eye(side, body, coll, n=8, bulge=21.0):
    """Upright glossy oval seated on the face: the outline from the front is the measured ellipse."""
    m = body.modifiers["Subdivision"]
    keep = m.levels
    m.levels = 3
    bvh = BVHTree.FromObject(body, bpy.context.evaluated_depsgraph_get())
    ex, ez = EYE_X * side * S, (PX_GROUND - EYE_Y) * S
    tl = math.radians(EYE_TILT) * side
    centre = bvh.ray_cast(Vector((ex, -3, ez)), Vector((0, 1, 0)))
    normal = centre[1]

    def on_face(u, v, h):
        a, b = u * EYE_HW, v * EYE_HH
        x = ex + (a * math.cos(tl) - b * math.sin(tl)) * S
        z = ez + (a * math.sin(tl) + b * math.cos(tl)) * S
        loc = bvh.ray_cast(Vector((x, -3, z)), Vector((0, 1, 0)))[0]
        return loc + normal * h * S
    verts, faces = [], []
    ids = {}

    def disc(i, j):
        a, b = 2 * i / n - 1, 2 * j / n - 1
        return a * math.sqrt(1 - b * b / 2), b * math.sqrt(1 - a * a / 2)
    for j in range(n + 1):
        for i in range(n + 1):
            u, v = disc(i, j)
            r = min(1.0, math.hypot(u, v))
            ids[(i, j)] = len(verts)
            verts.append(on_face(u, v, bulge * (1 - r * r) ** 0.62 + 1.0))
    for j in range(n):
        for i in range(n):
            faces.append([ids[(i, j)], ids[(i + 1, j)], ids[(i + 1, j + 1)], ids[(i, j + 1)]])
    rim = [(i, 0) for i in range(n)] + [(n, j) for j in range(n)] + \
          [(i, n) for i in range(n, 0, -1)] + [(0, j) for j in range(n, 0, -1)]
    prev = [ids[c] for c in rim]
    for scale, h in ((1.0, -5.0), (0.97, -16.0)):       # wall continuing under the skin
        ring = []
        for c in rim:
            u, v = disc(*c)
            ring.append(len(verts))
            verts.append(on_face(u * scale, v * scale, h))
        for a in range(len(rim)):
            b = (a + 1) % len(rim)
            faces.append([prev[b], prev[a], ring[a], ring[b]])
        prev = ring
    m.levels = keep
    co = np.array([v[:] for v in verts])
    ob = mesh_object("Eye." + ("L" if side > 0 else "R"), co, faces, coll)
    face_n = (n + 1) ** 2
    fixed = np.arange(len(co)) < face_n
    for _ in fit_limit(ob, co, fixed):
        pass
    ob["centre"] = centre[0][:]
    ob["normal"] = normal[:]
    return ob


# ------------------------------------------------------------------ materials
def material_orange():
    m = bpy.data.materials.new("MAT_Orange")
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    for k, v in {"Base Color": (*ORANGE, 1), "Roughness": 0.60, "Specular IOR Level": 0.10,
                 "Subsurface Weight": 0.08, "Subsurface Radius": (1.0, 0.35, 0.10), "Subsurface Scale": 0.02,
                 "Sheen Weight": 0.0, "Sheen Roughness": 0.6, "Sheen Tint": (1.0, 0.45, 0.1, 1)}.items():
        b.inputs[k].default_value = v
    m.diffuse_color = (*ORANGE, 1)
    return m


def material_eye():
    m = bpy.data.materials.new("MAT_EyeBlack")
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    for k, v in {"Base Color": (*EYE_BLACK, 1), "Roughness": 0.50, "Specular IOR Level": 0.36}.items():
        b.inputs[k].default_value = v
    m.diffuse_color = (*EYE_BLACK, 1)
    return m


# ------------------------------------------------------------------ studio
def area(name, coll, loc, energy, size, target=(0, 0, 0.5), color=(1, 1, 1)):
    ld = bpy.data.lights.new(name, "AREA")
    ld.energy, ld.color, ld.shape, ld.size = energy, color, "DISK", size
    ob = bpy.data.objects.new(name, ld)
    coll.objects.link(ob)
    ob.location = loc
    ob.rotation_euler = (Vector(target) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
    return ob


def build_studio(colls):
    """Seamless light-grey studio: soft ambient light, big soft boxes, and a shadow-catching floor
    composited over a flat backdrop so there is no horizon line in any view."""
    sc = bpy.context.scene
    world = bpy.data.worlds.new("World_Studio")
    sc.world = world
    world.use_nodes = True
    wt = world.node_tree
    bg = wt.nodes["Background"]
    # soft ambient for shading, but only a faint reflection of it: keeps the orange saturated and the eyes black
    lp, mr = wt.nodes.new("ShaderNodeLightPath"), wt.nodes.new("ShaderNodeMapRange")
    mr.inputs["To Min"].default_value, mr.inputs["To Max"].default_value = AMBIENT, AMBIENT * 0.02
    wt.links.new(lp.outputs["Is Glossy Ray"], mr.inputs["Value"])
    wt.links.new(mr.outputs["Result"], bg.inputs["Strength"])
    bg.inputs["Color"].default_value = (1.0, 0.98, 0.96, 1)

    L = colls["LIGHTING"]
    me = bpy.data.meshes.new("Floor_ShadowCatcher")
    me.from_pydata([(-6, -6, 0), (6, -6, 0), (6, 6, 0), (-6, 6, 0)], [], [(0, 1, 2, 3)])
    fl = bpy.data.objects.new("Floor_ShadowCatcher", me)
    L.objects.link(fl)
    fl.is_shadow_catcher = True
    mat = bpy.data.materials.new("MAT_Backdrop")
    mat.use_nodes = True
    b = mat.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*BACKDROP, 1)
    b.inputs["Roughness"].default_value = 0.9
    me.materials.append(mat)

    area("Light_Key", L, (0.35, -2.3, 3.3), KEY, 2.2, (0, 0, 0.65))
    area("Light_Top", L, (0.1, 0.4, 3.6), TOP, 2.8, (0, 0, 0.5))
    area("Light_Fill", L, (-2.8, -1.8, 1.2), FILL, 2.6, (0, 0, 0.4))

    sc.render.film_transparent = True
    sc.use_nodes = True
    nt = sc.node_tree
    nt.nodes.clear()
    rl = nt.nodes.new("CompositorNodeRLayers")
    ov = nt.nodes.new("CompositorNodeAlphaOver")
    out = nt.nodes.new("CompositorNodeComposite")
    ov.inputs[1].default_value = (*BACKDROP, 1)
    nt.links.new(rl.outputs["Image"], ov.inputs[2])
    nt.links.new(ov.outputs["Image"], out.inputs["Image"])
    sc.view_settings.view_transform = "Standard"
    sc.view_settings.look = "None"

    C = colls["CAMERAS"]
    cams = []
    for name, ortho in (("CAM_Front_Ortho", True), ("CAM_Presentation", False)):
        cd = bpy.data.cameras.new(name)
        if ortho:
            cd.type, cd.ortho_scale = "ORTHO", 1.16
        else:
            cd.lens = 135
        cam = bpy.data.objects.new(name, cd)
        C.objects.link(cam)
        cams.append(cam)
    cams[0].location = (0, -6, 0.5)
    cams[0].rotation_euler = (math.radians(90), 0, 0)
    aim(cams[1], "threequarter")
    sc.camera = cams[1]
    return cams


VIEWS = {   # direction from the target to the camera, in the order of the reference sheet
    "front": (0.0, -1.0, 0.06),
    "threequarter": (-0.42, -1.0, 0.06),
    "side": (1.0, 0.0, 0.06),
    "side_right": (-1.0, 0.0, 0.06),
    "back": (0.0, 1.0, 0.06),
    "back_threequarter": (-0.80, 0.62, 0.06),
    "top": (0.0, -0.001, 1.0),
}


def aim(cam, view, dist=5.4, target=(0, 0, 0.5)):
    d = Vector(VIEWS[view] if isinstance(view, str) else view).normalized()
    cam.location = Vector(target) + d * dist
    cam.rotation_euler = (Vector(target) - cam.location).to_track_quat("-Z", "Y").to_euler()


def render_setup(res, samples):
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = samples
    sc.cycles.use_denoising = True
    sc.cycles.max_bounces = 6
    sc.render.resolution_x = sc.render.resolution_y = res
    sc.render.image_settings.file_format = "PNG"
    sc.render.image_settings.color_mode = "RGB"
    return sc


def orient_studio(view):
    """Turn the lights with the camera, as if the mascot stood on a turntable."""
    d = Vector(VIEWS[view] if isinstance(view, str) else view)
    ang = 0.0 if math.hypot(d.x, d.y) < 0.01 else math.atan2(d.x, -d.y)
    rz = Matrix.Rotation(ang, 4, "Z")
    bpy.context.view_layer.update()
    for o in bpy.data.collections["LIGHTING"].objects:
        if "base" not in o:
            o["base"] = [x for r in o.matrix_world for x in r]
        b = list(o["base"])
        o.matrix_world = rz @ Matrix([b[i:i + 4] for i in range(0, 16, 4)])


def render_views(out_dir, cam_o, cam_p, res=1100, samples=128, views=None):
    sc = render_setup(res, samples)
    os.makedirs(out_dir, exist_ok=True)
    for v in views or ["ortho_front"] + list(VIEWS):
        orient_studio("front" if v == "ortho_front" else v)
        if v != "ortho_front":
            aim(cam_p, v)
        sc.camera = cam_o if v == "ortho_front" else cam_p
        sc.render.filepath = os.path.join(out_dir, v + ".png")
        bpy.ops.render.render(write_still=True)
    orient_studio("front")
    aim(cam_p, "threequarter")


# ------------------------------------------------------------------ build
def build():
    for ob in list(bpy.data.objects):
        bpy.data.objects.remove(ob, do_unlink=True)
    for c in list(bpy.data.collections):
        bpy.data.collections.remove(c)
    root = bpy.context.scene.collection
    colls = {}
    for name in ("BODY", "ARMS", "FEET", "EYES", "RIG", "MATERIALS", "CAMERAS", "LIGHTING"):
        colls[name] = bpy.data.collections.new(name)
        root.children.link(colls[name])

    orange, eye_mat = material_orange(), material_eye()
    body = make_body(colls["BODY"])
    feet = [make_foot(side, colls["FEET"]) for side in (1, -1)]
    bpy.context.view_layer.update()
    eyes = [make_eye(side, body, colls["EYES"]) for side in (1, -1)]
    for ob in [body] + feet:
        ob.data.materials.append(orange)
    for ob in eyes:
        ob.data.materials.append(eye_mat)

    for i, m in enumerate((orange, eye_mat)):       # material swatches, hidden from render
        pts, quads, _ = cube_sphere(4)
        sw = mesh_object("Swatch_" + m.name, pts * 0.08 + np.array([1.2 + 0.25 * i, 0.8, 0.1]), quads,
                         colls["MATERIALS"])
        sw.data.materials.append(m)
    colls["MATERIALS"].hide_render = True
    cams = build_studio(colls)

    import mascot_rig                               # skeleton, skin weights and the animation set
    mascot_rig.setup(body, feet, eyes, colls["RIG"], arm_axis)
    return cams


if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    out = argv[argv.index("--out") + 1] if "--out" in argv else None
    rdir = argv[argv.index("--render") + 1] if "--render" in argv else None
    cams = build()
    if rdir:
        render_views(rdir, *cams, res=int(os.environ.get("RES", "1100")),
                     samples=int(os.environ.get("SAMPLES", "128")),
                     views=os.environ.get("VIEWS", "").split() or None)
    if out:
        bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(out))
        print("SAVED", out)
