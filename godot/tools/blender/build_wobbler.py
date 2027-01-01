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
UPPER = (1.0, 0.36, 0.10)
LOWER = (1.0, 0.36, 0.10)

# region codes stored in UV2.x  (shader: 0 body, 1 arm, 2 leg/foot, 3 lid)
R_BODY, R_ARM, R_LEG, R_LID = 0.05, 0.15, 0.25, 0.35

# ------------------------------------------------------------------ anatomy (rest pose landmarks)
SHOULDER_X = 0.37
SHOULDER_Z = 1.10
ARM_K = 1.28          # arm length factor (shared with the rig)
ARM_DIR_L = Vector((0.64, -0.10, -0.76)).normalized()  # relaxed A-pose
HIP_X = 0.165
HIP_Z = 0.50
ANKLE_Z = 0.12
EYE_X = 0.150
EYE_Z = 1.27
MOUTH_Z = 1.14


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
    # (height, radius, depth scale, forward offset). Widest just below the middle, gently
    # narrowing to a rounded crown that leans a touch forward: a jellybean, not a capsule.
    R = []
    for t, r, sy, oy in [
        (0.36, 0.400, 0.90, -0.004),
        (0.46, 0.478, 0.90, -0.012),
        (0.60, 0.515, 0.91, -0.022),
        (0.78, 0.520, 0.91, -0.026),
        (0.96, 0.505, 0.905, -0.022),
        (1.14, 0.476, 0.90, -0.016),
        (1.32, 0.438, 0.90, -0.016),
        (1.48, 0.392, 0.91, -0.022),
        (1.60, 0.318, 0.92, -0.028),
    ]:
        R.append(ring(t, r, 1.0, sy, 0.0, oy))
    return R


def make_body(coll):
    v, f, p = G.lathe(body_rings(), segs=16, cap0=(0.085, 0.62), cap1=(0.14, 0.60))
    me = G.build_mesh("Body", v, f, params=p)
    return G.new_object("Body", me, coll, subsurf=2)


def arm_rings():
    # shoulder (buried in the body) -> thick upper arm -> forearm -> wrist -> flat palm
    R = [
        (0.00, 0.098, 1.0), (0.08, 0.120, 1.0), (0.17, 0.122, 1.0), (0.26, 0.112, 1.0), (0.34, 0.100, 0.96),
        (0.39, 0.094, 0.86), (0.44, 0.112, 0.66), (0.50, 0.118, 0.62), (0.545, 0.106, 0.60),
    ]
    return [ring(t * ARM_K, r, 1.0, sy) for t, r, sy in R]


def arm_frame(side):
    d = ARM_DIR_L.copy()
    d.x *= side
    origin = Vector((SHOULDER_X * side - d.x * 0.10, -0.01, SHOULDER_Z - d.z * -0.10 - 0.08))
    # palm faces the body: local Y = forward (-Y world) so the flattened mitten is vertical
    return G.frame(origin, d, Vector((0, -1, 0)))


def make_arm(side, coll):
    v, f, p = G.lathe(arm_rings(), segs=8, cap0=(0.05, 0.6), cap1=(0.055, 0.62))
    m = arm_frame(side)
    me = G.build_mesh("Arm" + ("L" if side > 0 else "R"), v, f, m, p)
    # three stubby fingers fanned across the palm, plus a thumb on the front edge
    m3 = m.to_3x3()
    hv, hf = [], []
    for i, xo in enumerate((-0.062, 0.0, 0.062)):
        ln = (0.085, 0.10, 0.085)[i]
        fv, ff, _ = G.lathe([ring(0.0, 0.040, 1, 0.86), ring(0.03, 0.044, 1, 0.86), ring(ln * 0.75, 0.041, 1, 0.86),
                             ring(ln, 0.036, 1, 0.86)], segs=8, cap0=(0.02, 0.6), cap1=(0.032, 0.6))
        base = m @ Vector((xo, 0, 0.52 * ARM_K))
        d = (m3 @ Vector((xo * 2.2, 0.0, 1.0))).normalized()
        fm = G.frame(base, d, m3 @ Vector((0, 1, 0)))
        o = len(hv)
        hv += [fm @ q for q in fv]
        hf += [tuple(k + o for k in q) for q in ff]
    tv, tf, _ = G.lathe([ring(0.0, 0.044), ring(0.05, 0.047), ring(0.09, 0.040)], segs=8,
                        cap0=(0.02, 0.6), cap1=(0.034, 0.6))
    hand_c = m @ Vector((0, 0, 0.45 * ARM_K))
    tdir = (m3 @ Vector((-0.35, 1.0, 0.75))).normalized()  # local +Y is forward (-Y world)
    tm = G.frame(hand_c + (m3 @ Vector((-0.03, 0.04, 0))), tdir)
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
        (0.000, 0.138, 1.02, 1.95, 0.125),
        (0.032, 0.150, 1.05, 1.92, 0.128),
        (0.072, 0.134, 1.02, 1.62, 0.092),
        (0.125, 0.108, 0.98, 1.20, 0.040),
        (0.190, 0.094, 1.00, 1.02, 0.010),
        (0.280, 0.100, 1.00, 1.00, 0.004),
        (0.390, 0.114, 1.00, 1.00, 0.0),
        (0.480, 0.118, 1.00, 1.00, 0.0),
    ]
    rings = [ring(t, r, sx, sy, 0.0, oy) for t, r, sx, sy, oy in R]
    m = G.frame(Vector((HIP_X * side, 0.02, 0.0)), Vector((0, 0, 1)), Vector((0, -1, 0)))
    v, f, p = G.lathe(rings, segs=16, cap0=(0.012, 0.72), cap1=(0.05, 0.6))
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
    n = (nrm + Vector((0, -0.35, 0))).normalized()  # eyes look a little more forward than the surface
    return G.frame(loc - n * 0.004, n, Vector((0, 0, 1))), loc, n


EYE_A, EYE_B, EYE_C = 0.064, 0.072, 0.034   # half width, half height, bulge depth


def make_eye(surf, side, coll):
    m, _, _ = eye_frame(surf, side)
    rings = []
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
    width = {"rest": 0.052, "smile": 0.068, "frown": 0.048}[shape]
    curve = {"rest": 0.020, "smile": 0.034, "frown": -0.020}[shape]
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
        mv, mf = tube_along(mouth_points(surf, mouth_shape),
                            lambda u: 0.0105 * (0.55 + 0.45 * math.sin(math.pi * u)))
        o = len(verts)
        verts += mv
        faces += [tuple(i + o for i in q) for q in mf]
        regions += ["mouth"] * len(mf)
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
    for key, close, ms in (("Blink", 1.0, "rest"), ("Smile", 0.0, "smile"), ("Frown", 0.0, "frown")):
        v, _, _ = build(close, ms)
        sk = ob.shape_key_add(name=key, from_mix=False)
        for i, co in enumerate(v):
            sk.data[i].co = co
    return ob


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
    L.new(mix.outputs[2], b.inputs["Base Color"])
    # subtle roughness breakup so highlights read as soft rubber rather than glass
    noise = N.new("ShaderNodeTexNoise"); noise.inputs["Scale"].default_value = 60.0
    rmap = N.new("ShaderNodeMapRange")
    rmap.inputs[3].default_value = 0.50; rmap.inputs[4].default_value = 0.60
    L.new(noise.outputs["Fac"], rmap.inputs[0])
    L.new(rmap.outputs[0], b.inputs["Roughness"])
    b.inputs["Specular IOR Level"].default_value = 0.35
    b.inputs["Subsurface Weight"].default_value = 0.06
    b.inputs["Subsurface Radius"].default_value = (0.25, 0.12, 0.10)
    b.inputs["Subsurface Scale"].default_value = 0.05
    b.inputs["Sheen Weight"].default_value = 0.12
    b.inputs["Sheen Roughness"].default_value = 0.4
    b.inputs["Coat Weight"].default_value = 0.04
    b.inputs["Coat Roughness"].default_value = 0.35
    return mat


def eye_texture(path, size=256):
    """Glossy dark eye: deep navy core with a soft lighter base, thin white rim, two highlights."""
    import numpy as np
    y, x = np.mgrid[0:size, 0:size].astype(np.float32)
    u = (x + 0.5) / size * 2 - 1
    v = (y + 0.5) / size * 2 - 1          # image rows go bottom -> top in Blender pixels
    r = np.sqrt(u * u + v * v)
    img = np.zeros((size, size, 4), np.float32)
    core = np.array([0.012, 0.012, 0.02])
    base = np.array([0.07, 0.07, 0.11])
    g = np.clip((-v - 0.2) / 0.8, 0, 1)[..., None] ** 2.0
    col = core * (1 - g) + base * g

    def spot(cx, cy, rx, ry, soft):
        d = np.sqrt(((u - cx) / rx) ** 2 + ((v - cy) / ry) ** 2)
        return np.clip((1 - d) / soft, 0, 1)[..., None]

    hl = spot(-0.32, 0.38, 0.16, 0.16, 0.25) * 0.9
    col = col * (1 - hl) + hl * np.array([1.0, 1.0, 1.0])
    img[..., :3] = np.clip(col, 0, 1)
    img[..., 3] = 1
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
def set_region(ob, region, fixed_height=None):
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
        for li in poly.loop_indices:
            co = ob.matrix_world @ me.vertices[me.loops[li].vertex_index].co
            h = (fixed_height if fixed_height is not None else co.z) / HEIGHT
            uv.data[li].uv = (region, h)
            low = region == R_LEG or (region == R_BODY and h < SPLIT)
            c = LOWER if low else UPPER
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
    bpy.context.view_layer.update()
    surf = Surface(body)
    frames = []
    for side in (1, -1):
        eye, m = make_eye(surf, side, coll)
        parts[eye.name] = eye
        frames.append(m)
    parts["Face"] = make_face(surf, frames, coll)

    skin = skin_material()
    eye_mat = eye_material(os.path.join(OUT_DIR, "eye_basic.png"))
    mouth = mouth_material()
    for name, ob in parts.items():
        if name.startswith("Eye"):
            ob.data.materials.append(eye_mat)
        elif name == "Face":
            ob.data.materials.append(skin)
            ob.data.materials.append(mouth)
            set_region(ob, R_LID, fixed_height=HEIGHT * 0.9)
        else:
            ob.data.materials.append(skin)
            region = R_BODY if name == "Body" else (R_ARM if name.startswith(("Arm", "Hand")) else R_LEG)
            set_region(ob, region)
    return parts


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
    build_costumes(arm)
    out = argv[0] if argv else os.path.join(OUT_DIR, "wobbler.blend")
    bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(out))
    print("SAVED", out)
