"""Builds the Wobbler character in Blender: geometry, materials, rig, weights, animations, costumes.

Run:  blender -b --factory-startup --python tools/blender/build_wobbler.py -- <out.blend>
Units are metres, Z up, the character faces -Y (glTF / Godot +Z after export), origin between the feet.
"""
import math
import os
import sys

import bpy
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import wob_geo as G  # noqa: E402
from wob_geo import ring  # noqa: E402
import wob_rig as RIG  # noqa: E402
import wob_costume as COS  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
HEIGHT = 1.75          # top of the head, used to normalise the region UV
SPLIT = 0.40           # default upper/lower colour split (fraction of HEIGHT)
UPPER = (0.022, 0.085, 0.95)     # saturated royal blue (linear)
LOWER = (0.022, 0.085, 0.95)
ACCENT = (0.03, 0.78, 1.0)        # glowing cyan trim: cuffs, soles, emblem

# region codes stored in UV2.x  (shader: 0 body, 1 arm, 2 leg/foot, 3 lid, 4 glowing accent trim)
R_BODY, R_ARM, R_LEG, R_LID, R_ACC = 0.05, 0.15, 0.25, 0.35, 0.45

# ------------------------------------------------------------------ anatomy (rest pose landmarks)
SHOULDER_X = 0.38
SHOULDER_Z = 1.02
ARM_K = 1.28          # arm length factor (shared with the rig)
ARM_DIR_L = Vector((0.64, -0.10, -0.76)).normalized()  # relaxed A-pose
HIP_X = 0.185
HIP_Z = 0.50
ANKLE_Z = 0.12
EYE_X = 0.118
EYE_Z = 1.565
HEAD_Z, HEAD_HZ, HEAD_R, HEAD_SY, HEAD_OY = 1.545, 0.205, 0.300, 0.88, -0.03
MOUTH_Z = 1.165


def clear_scene():
    for ob in list(bpy.data.objects):
        bpy.data.objects.remove(ob, do_unlink=True)
    for coll in (bpy.data.meshes, bpy.data.materials, bpy.data.armatures, bpy.data.actions, bpy.data.images):
        for b in list(coll):
            coll.remove(b)


def collection(name, parent=None):
    c = bpy.data.collections.get(name) or bpy.data.collections.new(name)
    if c.name not in (parent or bpy.context.scene.collection).children:
        (parent or bpy.context.scene.collection).children.link(c)
    return c


# ================================================================== body parts
def body_rings():
    # (height, radius, depth scale, forward offset). A big egg-shaped torso, widest low down,
    # rounding into sloped shoulders; the head is a separate dome that sits on top.
    R = []
    for t, r, sy, oy in [
        (0.36, 0.430, 0.90, 0.000),
        (0.46, 0.522, 0.90, -0.006),
        (0.60, 0.566, 0.91, -0.012),
        (0.76, 0.560, 0.91, -0.016),
        (0.92, 0.530, 0.90, -0.018),
        (1.06, 0.480, 0.89, -0.020),
        (1.18, 0.418, 0.89, -0.022),
        (1.28, 0.340, 0.90, -0.024),
        (1.35, 0.230, 0.92, -0.026),
    ]:
        R.append(ring(t, r, 1.0, sy, 0.0, oy))
    return R


def make_body(coll):
    v, f, p = G.lathe(body_rings(), segs=16, cap0=(0.085, 0.62), cap1=(0.05, 0.60))
    me = G.build_mesh("Body", v, f, params=p)
    return G.new_object("Body", me, coll, subsurf=2)


def make_head(coll):
    """A slightly tall dome head, plus a glowing neck ring and two glowing ear pods."""
    R = []
    for i in range(11):
        ph = -1.20 + 2.66 * i / 10
        R.append(ring(HEAD_Z + HEAD_HZ * math.sin(ph), HEAD_R * math.cos(ph), 1.0, HEAD_SY, 0.0, HEAD_OY))
    v, f, p = G.lathe(R, segs=16, cap0=(0.02, 0.6), cap1=(0.008, 0.6))
    head = G.new_object("Head", G.build_mesh("Head", v, f, params=p), coll, subsurf=2)
    nr = [ring(1.365, 0.200, 1, 0.92, 0, -0.026), ring(1.382, 0.238, 1, 0.92, 0, -0.026),
          ring(1.414, 0.242, 1, 0.92, 0, -0.028), ring(1.432, 0.212, 1, 0.92, 0, -0.028)]
    v, f, p = G.lathe(nr, segs=16, cap0=(0.0, 0.7), cap1=(0.0, 0.7))
    neck = G.new_object("NeckRing", G.build_mesh("NeckRing", v, f, params=p), coll, subsurf=2)
    pods = []
    for side in (1, -1):
        x = (HEAD_R - 0.022) * side
        m = G.frame(Vector((x, HEAD_OY + 0.01, HEAD_Z - 0.01)), Vector((side, 0, 0)), Vector((0, 0, 1)))
        v, f, p = G.lathe([ring(0.0, 0.058), ring(0.022, 0.072), ring(0.044, 0.068)], segs=16,
                          cap0=(0.0, 0.7), cap1=(0.012, 0.66))
        pods.append(G.new_object("EarPod." + ("L" if side > 0 else "R"), G.build_mesh("EarPod", v, f, m, p),
                                 coll, subsurf=2))
    return head, neck, pods


def arm_rings():
    # shoulder (buried in the body) -> thick upper arm -> forearm -> wrist -> flat palm
    R = [
        (0.00, 0.118, 1.0), (0.08, 0.142, 1.0), (0.17, 0.144, 1.0), (0.26, 0.134, 1.0), (0.335, 0.124, 0.97),
        (0.350, 0.124, 0.97), (0.356, 0.138, 0.96), (0.398, 0.136, 0.92), (0.406, 0.122, 0.90),
        (0.45, 0.156, 0.76), (0.50, 0.170, 0.72), (0.545, 0.160, 0.72),
    ]
    return [ring(t * ARM_K, r, 1.0, sy) for t, r, sy in R]


def arm_frame(side):
    d = ARM_DIR_L.copy()
    d.x *= side
    origin = Vector((SHOULDER_X * side - d.x * 0.10, -0.01, SHOULDER_Z - d.z * -0.10 - 0.08))
    # palm faces the body: local Y = forward (-Y world) so the flattened mitten is vertical
    return G.frame(origin, d, Vector((0, -1, 0)))


def make_arm(side, coll):
    v, f, p = G.lathe(arm_rings(), segs=16, cap0=(0.05, 0.6), cap1=(0.035, 0.62))
    m = arm_frame(side)
    me = G.build_mesh("Arm" + ("L" if side > 0 else "R"), v, f, m, p)
    # three stubby fingers fanned across the palm, plus a thumb on the front edge
    m3 = m.to_3x3()
    hv, hf = [], []
    for i, xo in enumerate((-0.090, 0.0, 0.090)):
        ln = (0.110, 0.125, 0.105)[i]
        fv, ff, _ = G.lathe([ring(0.0, 0.058, 1, 0.84), ring(0.035, 0.064, 1, 0.84), ring(ln * 0.8, 0.062, 1, 0.84),
                             ring(ln, 0.055, 1, 0.84)], segs=8, cap0=(0.02, 0.6), cap1=(0.042, 0.6))
        base = m @ Vector((xo, 0, 0.50 * ARM_K))
        d = (m3 @ Vector((xo * 2.4, 0.0, 1.0))).normalized()
        fm = G.frame(base, d, m3 @ Vector((0, 1, 0)))
        o = len(hv)
        hv += [fm @ q for q in fv]
        hf += [tuple(k + o for k in q) for q in ff]
    tv, tf, _ = G.lathe([ring(0.0, 0.056), ring(0.05, 0.062), ring(0.10, 0.054)], segs=8,
                        cap0=(0.02, 0.6), cap1=(0.045, 0.6))
    hand_c = m @ Vector((0, 0, 0.46 * ARM_K))
    tdir = (m3 @ Vector((-0.30, 1.0, 0.85))).normalized()  # local +Y is forward (-Y world)
    tm = G.frame(hand_c + (m3 @ Vector((-0.03, 0.05, 0))), tdir)
    o = len(hv)
    hv += [tm @ q for q in tv]
    hf += [tuple(k + o for k in q) for q in tf]
    tme = G.build_mesh("Hand", hv, hf)
    G.set_cyl_uv(tme, [(0.0, 0.0)] * len(hv))
    ob = G.new_object("Arm." + ("L" if side > 0 else "R"), me, coll, subsurf=2)
    th = G.new_object("Hand." + ("L" if side > 0 else "R"), tme, coll, subsurf=2)
    return ob, th


def make_leg(side, coll):
    """Leg and foot as one continuous surface: a soft column that flares at the ground into a
    long, flat, rounded foot pointing forward. Built from the sole up; local +Y is forward."""
    R = [
        # t (height), radius, width scale, length scale, forward offset
        (0.000, 0.158, 1.06, 1.80, 0.120),
        (0.024, 0.170, 1.08, 1.78, 0.120),
        (0.050, 0.172, 1.08, 1.77, 0.120),
        (0.058, 0.164, 1.06, 1.74, 0.118),
        (0.110, 0.160, 1.04, 1.58, 0.098),
        (0.165, 0.142, 1.01, 1.30, 0.054),
        (0.212, 0.130, 1.00, 1.08, 0.014),
        (0.220, 0.140, 1.00, 1.03, 0.008),
        (0.258, 0.140, 1.00, 1.00, 0.004),
        (0.266, 0.126, 1.00, 1.00, 0.002),
        (0.370, 0.134, 1.00, 1.00, 0.0),
        (0.480, 0.140, 1.00, 1.00, 0.0),
    ]
    rings = [ring(t, r, sx, sy, 0.0, oy) for t, r, sx, sy, oy in R]
    m = G.frame(Vector((HIP_X * side, 0.02, 0.0)), Vector((0, 0, 1)), Vector((0, -1, 0)))
    v, f, p = G.lathe(rings, segs=16, cap0=(0.010, 0.74), cap1=(0.05, 0.6))
    me = G.build_mesh("Leg", v, f, m, p)
    return G.new_object("Leg." + ("L" if side > 0 else "R"), me, coll, subsurf=2)


# ================================================================== face
class Surface:
    """Ray-casts against the evaluated (subdivided) body to place facial features on it."""

    def __init__(self, ob):
        dg = bpy.context.evaluated_depsgraph_get()
        self.bvh = BVHTree.FromObject(ob, dg)

    def hit(self, x, z, inset=0.0):
        loc, nrm, _, _ = self.bvh.ray_cast(Vector((x, -2.0, z)), Vector((0, 1, 0)))
        return loc - nrm * inset, nrm


def eye_frame(surf, side):
    loc, nrm = surf.hit(EYE_X * side, EYE_Z)
    n = (nrm + Vector((0, -0.3, 0))).normalized()  # eyes look a little more forward than the surface
    return G.frame(loc - n * 0.004, n, Vector((0, 0, 1))), loc, n


EYE_A, EYE_B, EYE_C = 0.056, 0.060, 0.024   # half width, half height, bulge depth


def make_eye(surf, side, coll):
    m, _, _ = eye_frame(surf, side)
    rings = [ring(-0.03, 1.0, EYE_A, EYE_B)]
    N = 7
    for i in range(N + 1):
        th = math.pi / 2 * i / N            # 0 at the buried back rim, pi/2 at the front
        rings.append(ring(-0.02 + EYE_C * math.sin(th), max(0.32, math.cos(th)), EYE_A, EYE_B))
    v, f, _ = G.lathe(rings, segs=16, cap0=(0.01, 0.6), cap1=(0.018, 0.62))
    me = G.build_mesh("Eye", v, f, m)
    # planar UV facing out of the eye: the eye texture holds the iris, rim and highlights
    uv = me.uv_layers.new(name="UVMap")
    inv = m.inverted()
    for li, lp in enumerate(me.loops):
        lv = inv @ me.vertices[lp.vertex_index].co
        uv.data[li].uv = (0.5 + lv.x / (2 * EYE_A) * 0.98 * side, 0.5 + lv.y / (2 * EYE_B) * 0.98)
    return G.new_object("Eye." + ("L" if side > 0 else "R"), me, coll, subsurf=1), m


def lid_geometry(m, close):
    """A lens-shaped shell hugging the top of the eye. close: 0 = resting lid, 1 = shut."""
    S, P = 12, 10                     # samples across / along the lid
    out_s, in_s = 1.17, 1.02
    psi0 = math.radians(-70)
    psi1 = math.radians(-25 + (196 + 25) * close)
    verts, faces = [], []

    def pt(s, psi, k):
        w = math.sqrt(max(0.0, 1 - s * s))
        # sweep from the top (psi=0) over the front (psi=90) to the bottom (psi=180) of the eye
        return m @ Vector((EYE_A * k * s * 1.06,
                           EYE_B * k * w * math.cos(psi),
                           -0.012 + (EYE_C + 0.006) * k * w * math.sin(psi) * 1.15))

    for layer, k in enumerate((out_s, in_s)):
        for j in range(P + 1):
            psi = psi0 + (psi1 - psi0) * j / P
            for i in range(S + 1):
                s = -0.985 + 1.97 * i / S
                verts.append(pt(s, psi, k))
    row = S + 1
    lay = row * (P + 1)
    for j in range(P):
        for i in range(S):
            a = j * row + i
            faces.append((a, a + 1, a + row + 1, a + row))
            b = lay + a
            faces.append((b, b + row, b + row + 1, b + 1))
    # close the shell along its two curved edges (start and end of the sweep) and the sides
    for j in (0, P):
        for i in range(S):
            a, b = j * row + i, j * row + i + 1
            q = (a, b, lay + b, lay + a) if j == P else (a, lay + a, lay + b, b)
            faces.append(q)
    for i in (0, S):
        for j in range(P):
            a, b = j * row + i, (j + 1) * row + i
            q = (a, lay + a, lay + b, b) if i == 0 else (a, b, lay + b, lay + a)
            faces.append(q)
    return verts, faces


def mouth_points(surf, shape):
    """Centre line of the mouth on the face. shape: 'rest', 'smile', 'frown'."""
    width = {"rest": 0.060, "smile": 0.078, "frown": 0.052}[shape]
    curve = {"rest": 0.024, "smile": 0.040, "frown": -0.022}[shape]
    pts = []
    N = 14
    for i in range(N + 1):
        s = -1 + 2 * i / N
        x = s * width
        z = MOUTH_Z + curve * (s * s - 1) * -1 * -1 + (0.0 if shape != "frown" else -0.006)
        z = MOUTH_Z - curve * (1 - s * s)
        loc, nrm = surf.hit(x, z)
        pts.append((loc + nrm * 0.002, nrm))
    return pts


def tube_along(pts, radius_fn, segs=8):
    verts, faces = [], []
    n = len(pts)
    for i, (p, nrm) in enumerate(pts):
        tan = (pts[min(i + 1, n - 1)][0] - pts[max(i - 1, 0)][0]).normalized()
        side = nrm.cross(tan).normalized()
        up = tan.cross(side).normalized()
        r = radius_fn(i / (n - 1))
        for k in range(segs):
            a = 2 * math.pi * k / segs
            # flattened tube: shallow towards the surface normal
            verts.append(p + side * math.cos(a) * r + up * math.sin(a) * r * 0.55 - up * 0.0)
    for i in range(n - 1):
        for k in range(segs):
            k1 = (k + 1) % segs
            a, b = i * segs, (i + 1) * segs
            faces.append((a + k, a + k1, b + k1, b + k))
    # rounded ends: collapse to a point slightly beyond the last ring
    for end, nb in ((0, 1), (n - 1, n - 2)):
        tip = pts[end][0] + (pts[end][0] - pts[nb][0]).normalized() * radius_fn(0.0 if end == 0 else 1.0) * 0.8
        ti = len(verts)
        verts.append(tip)
        base = end * segs
        for k in range(segs):
            k1 = (k + 1) % segs
            faces.append((base + k1, base + k, ti) if end == 0 else (base + k, base + k1, ti))
    return verts, faces


def make_face(surf, eye_frames, coll):
    """Eyelids and mouth in one mesh with shape keys: Blink, Smile, Frown."""
    def build(close, mouth_shape):
        verts, faces, regions = [], [], []
        for m in eye_frames:
            v, f = lid_geometry(m, close)
            o = len(verts)
            verts += v
            faces += [tuple(i + o for i in q) for q in f]
            regions += ["lid"] * len(f)
        return verts, faces, regions

    verts, faces, regions = build(0.0, "rest")
    me = bpy.data.meshes.new("Face")
    me.from_pydata(verts, [], faces)
    me.update()
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    me.shade_smooth()
    for poly, rg in zip(me.polygons, regions):
        poly.material_index = 0 if rg == "lid" else 1
    ob = G.new_object("Face", me, coll)
    ob.shape_key_add(name="Basis", from_mix=False)
    for key, close, ms in (("Blink", 1.0, "rest"),):
        v, _, _ = build(close, ms)
        sk = ob.shape_key_add(name=key, from_mix=False)
        for i, co in enumerate(v):
            sk.data[i].co = co
    return ob


def make_emblem(surf, coll, cz=0.84, size=0.10, height=0.014):
    """Soft five-point star pillow on the chest; its edge tucks under the skin so there is no seam."""
    N, RINGS = 120, 9
    outline = []
    for i in range(N):
        a = math.pi / 2 + 2 * math.pi * i / N
        r = size * (1 + 0.42 * math.cos(5 * (a - math.pi / 2)))
        outline.append((math.cos(a) * r, cz + math.sin(a) * r))
    verts, faces = [], []
    for j in range(1, RINGS + 1):
        k = j / RINGS
        lift = height * (1 - k ** 6) - 0.005 * k ** 8
        for ox, oz in outline:
            loc, nrm = surf.hit(ox * k, cz + (oz - cz) * k)
            verts.append(loc + nrm * lift)
    c = len(verts)
    loc, nrm = surf.hit(0.0, cz)
    verts.append(loc + nrm * height)
    for j in range(RINGS - 1):
        for i in range(N):
            i1 = (i + 1) % N
            faces.append((j * N + i, j * N + i1, (j + 1) * N + i1, (j + 1) * N + i))
    faces += [(c, (i + 1) % N, i) for i in range(N)]
    me = bpy.data.meshes.new("Emblem")
    me.from_pydata(verts, [], faces)
    me.update()
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    me.shade_smooth()
    G.set_cyl_uv(me, [(0.0, 0.0)] * len(verts))
    return G.new_object("Emblem", me, coll)


# ================================================================== materials (Blender preview)
def _bsdf(mat):
    mat.use_nodes = True
    return mat.node_tree.nodes["Principled BSDF"], mat.node_tree


def skin_material():
    """Soft, slightly rubbery toy plastic. Upper/lower colours split on the region UV height,
    exactly like the Godot shader, so Blender renders match the game."""
    mat = bpy.data.materials.new("Skin")
    b, nt = _bsdf(mat)
    N, L = nt.nodes, nt.links
    uv2 = N.new("ShaderNodeUVMap")
    uv2.uv_map = "Region"
    sep = N.new("ShaderNodeSeparateXYZ")
    L.new(uv2.outputs["UV"], sep.inputs[0])
    # lower if (region == leg) or (region == body and height < SPLIT)
    is_leg = N.new("ShaderNodeMath"); is_leg.operation = "COMPARE"
    is_leg.inputs[1].default_value = R_LEG; is_leg.inputs[2].default_value = 0.04
    L.new(sep.outputs["X"], is_leg.inputs[0])
    is_body = N.new("ShaderNodeMath"); is_body.operation = "LESS_THAN"; is_body.inputs[1].default_value = 0.1
    L.new(sep.outputs["X"], is_body.inputs[0])
    low = N.new("ShaderNodeMath"); low.operation = "LESS_THAN"; low.inputs[1].default_value = SPLIT
    L.new(sep.outputs["Y"], low.inputs[0])
    body_low = N.new("ShaderNodeMath"); body_low.operation = "MULTIPLY"
    L.new(is_body.outputs[0], body_low.inputs[0]); L.new(low.outputs[0], body_low.inputs[1])
    any_low = N.new("ShaderNodeMath"); any_low.operation = "MAXIMUM"
    L.new(is_leg.outputs[0], any_low.inputs[0]); L.new(body_low.outputs[0], any_low.inputs[1])
    mix = N.new("ShaderNodeMix"); mix.data_type = "RGBA"
    mix.inputs[6].default_value = (*UPPER, 1)
    mix.inputs[7].default_value = (*LOWER, 1)
    L.new(any_low.outputs[0], mix.inputs[0])
    is_acc = N.new("ShaderNodeMath"); is_acc.operation = "GREATER_THAN"; is_acc.inputs[1].default_value = 0.40
    L.new(sep.outputs["X"], is_acc.inputs[0])
    mix2 = N.new("ShaderNodeMix"); mix2.data_type = "RGBA"
    L.new(is_acc.outputs[0], mix2.inputs[0])
    L.new(mix.outputs[2], mix2.inputs[6])
    mix2.inputs[7].default_value = (*ACCENT, 1)
    L.new(mix2.outputs[2], b.inputs["Base Color"])
    b.inputs["Emission Color"].default_value = (*ACCENT, 1)
    em = N.new("ShaderNodeMath"); em.operation = "MULTIPLY"; em.inputs[1].default_value = 1.4
    L.new(is_acc.outputs[0], em.inputs[0])
    L.new(em.outputs[0], b.inputs["Emission Strength"])
    # subtle roughness breakup so highlights read as soft rubber rather than glass
    noise = N.new("ShaderNodeTexNoise"); noise.inputs["Scale"].default_value = 60.0
    rmap = N.new("ShaderNodeMapRange")
    rmap.inputs[3].default_value = 0.34; rmap.inputs[4].default_value = 0.42
    L.new(noise.outputs["Fac"], rmap.inputs[0])
    L.new(rmap.outputs[0], b.inputs["Roughness"])
    b.inputs["Specular IOR Level"].default_value = 0.45
    b.inputs["Subsurface Weight"].default_value = 0.15
    b.inputs["Subsurface Radius"].default_value = (0.2, 0.2, 0.2)
    b.inputs["Subsurface Scale"].default_value = 0.06
    b.inputs["Sheen Weight"].default_value = 0.05
    b.inputs["Sheen Roughness"].default_value = 0.4
    b.inputs["Coat Weight"].default_value = 0.10
    b.inputs["Coat Roughness"].default_value = 0.22
    return mat


def eye_texture(path, size=256):
    """Glossy black dot eye: near-black with a faint lift at the bottom and one soft catch-light."""
    import numpy as np
    y, x = np.mgrid[0:size, 0:size].astype(np.float32)
    u = (x + 0.5) / size * 2 - 1
    v = (y + 0.5) / size * 2 - 1
    g = np.clip((-v - 0.2) / 0.8, 0, 1)[..., None] ** 2.0
    col = np.array([0.008, 0.008, 0.014]) * (1 - g) + np.array([0.06, 0.06, 0.10]) * g
    d = np.sqrt(((u + 0.30) / 0.17) ** 2 + ((v - 0.36) / 0.17) ** 2)
    h = np.clip((1 - d) / 0.3, 0, 1)[..., None] * 0.9
    col = col * (1 - h) + h
    img = np.ones((size, size, 4), np.float32)
    img[..., :3] = np.clip(col, 0, 1)
    im = bpy.data.images.new("eye_basic", size, size, alpha=False)
    im.pixels = img.ravel()
    im.filepath_raw = path
    im.file_format = "PNG"
    im.save()
    im.pack()
    return im


def eye_material(tex_path):
    mat = bpy.data.materials.new("Eye")
    b, nt = _bsdf(mat)
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = eye_texture(tex_path)
    nt.links.new(tex.outputs["Color"], b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = 0.06
    b.inputs["Specular IOR Level"].default_value = 0.6
    b.inputs["Coat Weight"].default_value = 0.6
    b.inputs["Coat Roughness"].default_value = 0.03
    return mat


def mouth_material():
    mat = bpy.data.materials.new("Mouth")
    b, _ = _bsdf(mat)
    b.inputs["Base Color"].default_value = (0.16, 0.05, 0.10, 1)
    b.inputs["Roughness"].default_value = 0.45
    return mat


# ================================================================== region data
def set_region(ob, region, fixed_height=None, face_region=None):
    """UV2 'Region': x = region code, y = height / HEIGHT (drives the upper/lower split).
    Also writes the default colours as vertex colours so any engine shows them unshaded."""
    me = ob.data
    if "Region" not in me.uv_layers:
        me.uv_layers.new(name="Region")
    if "Col" not in me.color_attributes:
        me.color_attributes.new("Col", "BYTE_COLOR", "CORNER")
    # fetch after creating both: adding a layer reallocates the loop data
    uv = me.uv_layers["Region"]
    col = me.color_attributes["Col"]
    me.uv_layers.active = me.uv_layers[0]
    for poly in me.polygons:
        rg = region
        if face_region is not None:
            rg = face_region(ob.matrix_world @ poly.center) or region
        for li in poly.loop_indices:
            co = ob.matrix_world @ me.vertices[me.loops[li].vertex_index].co
            h = (fixed_height if fixed_height is not None else co.z) / HEIGHT
            uv.data[li].uv = (rg, h)
            low = rg == R_LEG or (rg == R_BODY and h < SPLIT)
            c = ACCENT if rg == R_ACC else (LOWER if low else UPPER)
            col.data[li].color = (*c, 1.0)


def build_base():
    clear_scene()
    coll = collection("Wobbler")
    body = make_body(coll)
    parts = {"Body": body}
    for side in (1, -1):
        s = "L" if side > 0 else "R"
        parts["Arm." + s], parts["Hand." + s] = make_arm(side, coll)
        parts["Leg." + s] = make_leg(side, coll)
    head, neck, pods = make_head(coll)
    parts["Head"], parts["NeckRing"] = head, neck
    for pd in pods:
        parts[pd.name] = pd
    bpy.context.view_layer.update()
    surf = Surface(body)
    hsurf = Surface(head)
    frames = []
    for side in (1, -1):
        eye, m = make_eye(hsurf, side, coll)
        parts[eye.name] = eye
        frames.append(m)
    parts["Face"] = make_face(hsurf, frames, coll)
    parts["Emblem"] = make_emblem(surf, coll)

    skin = skin_material()
    eye_mat = eye_material(os.path.join(OUT_DIR, "eye_basic.png"))
    mouth = mouth_material()
    for name, ob in parts.items():
        if name.startswith("Eye"):
            ob.data.materials.append(eye_mat)
        elif name == "Face":
            ob.data.materials.append(skin)
            set_region(ob, R_LID, fixed_height=HEIGHT * 0.9)
        elif name in ("Emblem", "NeckRing") or name.startswith("EarPod"):
            ob.data.materials.append(skin)
            set_region(ob, R_ACC)
        else:
            ob.data.materials.append(skin)
            region = R_BODY if name == "Body" else (R_ARM if name.startswith(("Arm", "Hand")) else R_LEG)
            set_region(ob, region, face_region=trim_fn(name))
    return parts


def trim_fn(name):
    """Per-face override marking the glowing trim: wrist cuffs, boot cuffs and soles."""
    if name.startswith("Arm."):
        inv = arm_frame(1 if name.endswith("L") else -1).inverted()
        return lambda c: R_ACC if 0.352 * ARM_K < (inv @ c).z < 0.402 * ARM_K else None
    if name.startswith("Leg."):
        return lambda c: R_ACC if (c.z < 0.054 or 0.220 < c.z < 0.258) else None
    return None


def rig_base(parts):
    coll = bpy.data.collections["Wobbler"]
    L = {"arm_frame": {"L": arm_frame(1), "R": arm_frame(-1)}, "hip_x": HIP_X, "arm_k": ARM_K}
    arm = RIG.build_armature(L, coll)
    for name, ob in parts.items():
        if name.startswith(("Arm", "Hand")):
            fn = RIG.arm_fn(L, name[-1])
        elif name.startswith("Leg"):
            fn = RIG.leg_fn(name[-1])
        elif name.startswith("Foot"):
            fn = RIG.foot_fn(name[-1])
        elif name.startswith(("Head", "EarPod", "Eye", "Face")):
            fn = (lambda co: {"head": 1.0})
        else:
            fn = RIG.body_weights
        RIG.assign(ob, fn)
        RIG.bind(ob, arm)
    RIG.bake_actions(arm)
    return arm, L


def build_costumes(arm):
    COS.BODY = [(r["t"], r["r"], r["sy"], r["oy"]) for r in body_rings()]
    coll = collection("Costumes")
    fns = {"body": RIG.body_weights, "tail": RIG.tail_fn, "bone": lambda b: (lambda co: {b: 1.0})}
    made = []
    for name, fn in COS.OUTFITS.items():
        ob = COS.build(name, fn(), coll, fns)
        RIG.bind(ob, arm)
        ob.hide_render = True
        ob.hide_set(True)
        made.append(ob)
    return made


OUT_DIR = os.path.join(HERE, "..", "..", "assets", "characters", "wobbler")

if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    os.makedirs(OUT_DIR, exist_ok=True)
    parts = build_base()
    arm, _ = rig_base(parts)
    if os.environ.get("WOB_COSTUMES", "0") == "1":   # costumes still fit the previous head; rework pending
        build_costumes(arm)
    out = argv[0] if argv else os.path.join(OUT_DIR, "wobbler.blend")
    bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(out))
    print("SAVED", out)
