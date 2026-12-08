"""Five original face concepts for the Wobbler, built as real geometry on the current body.

blender -b assets/characters/wobbler/wobbler.blend --python tools/blender/face_variants.py -- <variant> <out.blend>
variant: visor | heart | socket | goggle | dots

Each concept replaces the default eyes and face with its own separate, rigged objects. Raised and
inset shapes are surface patches that follow the subdivided body and blend into it with rounded
edges (the patch edges sink just under the skin, so there is no visible seam).
"""
import math
import os
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_wobbler as W  # noqa: E402
import wob_geo as G  # noqa: E402
import wob_rig as RIG  # noqa: E402
from wob_geo import ring  # noqa: E402

argv = sys.argv[sys.argv.index("--") + 1:]
VARIANT = argv[0]
OUT = argv[1]

body = bpy.data.objects["Body"]
arm = bpy.data.objects["WobblerRig"]
coll = bpy.data.collections["Wobbler"]
skin = bpy.data.materials["Skin"]

# rest pose for building
arm.data.pose_position = "REST"
bpy.context.view_layer.update()
dg = bpy.context.evaluated_depsgraph_get()
BVH = BVHTree.FromObject(body, dg)
AXIS_Y = -0.016


def surf_at_angle(ang, z):
    """Body surface point and normal at angle (radians, -pi/2 = straight ahead) and height z."""
    o = Vector((math.cos(ang) * 2.0, AXIS_Y + math.sin(ang) * 2.0, z))
    d = (Vector((0, AXIS_Y, z)) - o).normalized()
    loc, nrm, _, _ = BVH.ray_cast(o, d)
    return loc, nrm


def surf_front(x, z):
    loc, nrm, _, _ = BVH.ray_cast(Vector((x, -2.0, z)), Vector((0, 1, 0)))
    return loc, nrm


# ------------------------------------------------------------------ materials
def pbr(name, color, rough, metal=0.0, coat=0.0, coat_rough=0.05, spec=0.5, emit=None, emit_k=0.0, sss=0.0):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*color, 1)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    b.inputs["Coat Weight"].default_value = coat
    b.inputs["Coat Roughness"].default_value = coat_rough
    b.inputs["Specular IOR Level"].default_value = spec
    if sss:
        b.inputs["Subsurface Weight"].default_value = sss
        b.inputs["Subsurface Radius"].default_value = (0.3, 0.15, 0.1)
        b.inputs["Subsurface Scale"].default_value = 0.03
    if emit:
        b.inputs["Emission Color"].default_value = (*emit, 1)
        b.inputs["Emission Strength"].default_value = emit_k
    return m


def lin(h):
    c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple((x / 12.92) if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c)


GLOSS_BLACK = lambda: pbr("EyeGloss", lin("0b0b12"), 0.04, coat=1.0, coat_rough=0.02, spec=0.7)  # noqa: E731


# ------------------------------------------------------------------ helpers
def finish(name, verts, faces, mats, face_mat, weights=RIG.body_weights, smooth=True, region=None):
    me = bpy.data.meshes.new(name)
    me.from_pydata(verts, [], faces)
    me.update()
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    if smooth:
        me.shade_smooth()
    for m in mats:
        me.materials.append(m)
    for p, mi in zip(me.polygons, face_mat):
        p.material_index = mi
    ob = G.new_object(name, me, coll)
    if region is not None:
        W.set_region(ob, region)
    RIG.assign(ob, weights)
    RIG.bind(ob, arm)
    return ob


def relief_patch(name, a0, a1, z0, z1, na, nz, height, matsel, mats):
    """Grid over the body front; height(p_xz) -> offset along the normal; matsel(p_xz) -> material."""
    verts, faces, fm = [], [], []
    pts = []
    for j in range(nz + 1):
        z = z0 + (z1 - z0) * j / nz
        for i in range(na + 1):
            a = a0 + (a1 - a0) * i / na
            loc, nrm = surf_at_angle(a, z)
            pts.append((loc, nrm))
            verts.append(loc + nrm * height(loc.x, loc.z))
    row = na + 1
    for j in range(nz):
        for i in range(na):
            a = j * row + i
            q = (a, a + 1, a + row + 1, a + row)
            faces.append(q)
            c = sum((pts[k][0] for k in q), Vector()) / 4
            fm.append(matsel(c.x, c.z))
    return finish(name, verts, faces, mats, fm, region=W.R_BODY)


def smoothstep(e0, e1, x):
    t = min(1.0, max(0.0, (x - e0) / (e1 - e0)))
    return t * t * (3 - 2 * t)


def rim_profile(d, inner_h, rim_h, wall, slope, sink=-0.006):
    """Height across a boundary at signed distance d (negative inside the shape)."""
    if d < -wall:
        return inner_h
    if d < 0:
        return inner_h + (rim_h - inner_h) * smoothstep(-wall, 0.0, d)
    return rim_h + (sink - rim_h) * smoothstep(0.0, slope, d)


def polygon_sdf(poly):
    """Signed distance to a closed 2D polygon (list of (x, z)), negative inside."""
    def f(x, z):
        best = 1e9
        inside = False
        n = len(poly)
        for i in range(n):
            ax, az = poly[i]
            bx, bz = poly[(i + 1) % n]
            dx, dz = bx - ax, bz - az
            t = max(0.0, min(1.0, ((x - ax) * dx + (z - az) * dz) / (dx * dx + dz * dz)))
            px, pz = ax + dx * t, az + dz * t
            best = min(best, math.hypot(x - px, z - pz))
            if (az > z) != (bz > z) and x < ax + (z - az) * dx / dz:
                inside = not inside
        return -best if inside else best
    return f


def dome_eye(name, center_x, center_z, rx, rz, depth, mat, out=0.0, tilt=0.0, segs=16, look=(0.0, 0.0)):
    """A glossy domed eye sitting on the surface (separate object)."""
    loc, nrm = surf_front(center_x, center_z)
    n = (nrm + Vector((0, -0.25, 0))).normalized()
    m = G.frame(loc + n * (out - 0.012), n, Vector((0, 0, 1)))
    m = m @ Matrix.Rotation(tilt, 4, "Z") @ Matrix.Translation((look[0], look[1], 0))
    R = []
    N = 6
    for i in range(N + 1):
        th = math.pi / 2 * i / N
        R.append(ring(depth * math.sin(th), max(0.3, math.cos(th)), rx, rz))
    v, f, _ = G.lathe(R, segs, (0.006, 0.6), (depth * 0.25, 0.62))
    ob = finish(name, [m @ p for p in v], f, [mat], [0] * len(f))
    sub = ob.modifiers.new("Subdivision", "SUBSURF")
    sub.levels = sub.render_levels = 1
    ob.modifiers.move(len(ob.modifiers) - 1, 0)
    return ob


def small_mouth(name, width, z, curve, radius=0.0095):
    pts = []
    for i in range(13):
        s = -1 + 2 * i / 12
        loc, nrm = surf_front(s * width, z - curve * (1 - s * s))
        pts.append((loc + nrm * 0.002, nrm))
    v, f = W.tube_along(pts, lambda u: radius * (0.55 + 0.45 * math.sin(math.pi * u)))
    return finish(name, v, f, [W.mouth_material()], [0] * len(f))


def blush(name, x, z, rx=0.06, rz=0.035):
    """Soft cheek blush: a very low, slightly translucent-looking raised disc."""
    mat = pbr("Blush", lin("ff7a9c"), 0.6, sss=0.2)
    verts, faces = [], []
    N, M = 16, 4
    loc0, n0 = surf_front(x, z)
    for j in range(M + 1):
        r = j / M
        for i in range(N):
            a = 2 * math.pi * i / N
            px, pz = x + math.cos(a) * rx * r, z + math.sin(a) * rz * r
            loc, nrm = surf_front(px, pz)
            verts.append(loc + nrm * (0.0035 * (1 - r * r) - 0.0008))
    for j in range(M):
        for i in range(N):
            i1 = (i + 1) % N
            faces.append((j * N + i, j * N + i1, (j + 1) * N + i1, (j + 1) * N + i))
    c = len(verts)
    verts.append(loc0 + n0 * 0.0035)
    faces += [(c, i, (i + 1) % N) for i in range(N)]
    return finish(name, verts, faces, [mat], [0] * len(faces))


def inset_panel(name, outline, center, height, mat, rings_n=10, grow=0.012):
    """A smooth panel filling a closed outline (front-projected x, z), floating at `height` over the
    skin. The edge is pushed slightly outward so it tucks under the surrounding rim wall."""
    cx, cz = center
    N = len(outline)
    verts, faces = [], []
    for j in range(1, rings_n + 1):
        k = j / rings_n
        for (ox, oz) in outline:
            dx, dz = ox - cx, oz - cz
            ln = math.hypot(dx, dz)
            gx, gz = (dx / ln * grow, dz / ln * grow) if ln > 0 else (0, 0)
            x, z = cx + (dx + gx) * k, cz + (dz + gz) * k
            loc, nrm = surf_front(x, z)
            edge = smoothstep(0.85, 1.0, k)
            verts.append(loc + nrm * (height - 0.01 * edge))
    c = len(verts)
    loc, nrm = surf_front(cx, cz)
    verts.append(loc + nrm * height)
    for j in range(rings_n - 1):
        for i in range(N):
            i1 = (i + 1) % N
            faces.append((j * N + i, j * N + i1, (j + 1) * N + i1, (j + 1) * N + i))
    faces += [(c, i1, i) for i, i1 in ((i, (i + 1) % N) for i in range(N))]
    return finish(name, verts, faces, [mat], [0] * len(faces))


def rounded_rect(cx, cz, hw, hh, r, bend=0.0, n=96):
    """Outline of a rounded rectangle whose centre line bows upward by bend * x^2."""
    pts = []
    per = n // 4
    corners = [(hw - r, hh - r, 0.0), (-(hw - r), hh - r, 90.0), (-(hw - r), -(hh - r), 180.0), (hw - r, -(hh - r), 270.0)]
    for (ox, oz, a0) in corners:
        for i in range(per):
            a = math.radians(a0 + 90.0 * i / (per - 1))
            x, z = ox + math.cos(a) * r, oz + math.sin(a) * r
            pts.append((cx + x, cz + z + bend * x * x))
    return pts


def hide_default_face():
    for n in ("Eye.L", "Eye.R", "Face"):
        ob = bpy.data.objects.get(n)
        if ob:
            bpy.data.objects.remove(ob, do_unlink=True)


# ------------------------------------------------------------------ concepts
def visor():
    """A wraparound smoky visor set into a soft raised rim; two round lights glow behind the glass."""
    hide_default_face()
    cz, bend = 1.30, 0.55
    outline = rounded_rect(0.0, cz, 0.355, 0.085, 0.075, bend)
    sdf = polygon_sdf(outline)
    glass = pbr("VisorGlass", lin("141a33"), 0.03, coat=1.0, coat_rough=0.01, spec=0.9)

    def h(x, z):
        return rim_profile(sdf(x, z), 0.002, 0.026, 0.016, 0.03)

    relief_patch("Face_Visor", math.radians(-90 - 70), math.radians(-90 + 70), cz - 0.17, cz + 0.22, 90, 44,
                 h, lambda x, z: 0, [skin])
    inset_panel("Visor", outline, (0.0, cz), 0.012, glass, rings_n=8)
    eye_mat = pbr("VisorEyeLight", lin("e8fbff"), 0.2, emit=lin("bff6ff"), emit_k=3.0)
    for k, s_ in ((1, "L"), (-1, "R")):
        x = 0.13 * k
        dome_eye("Eye." + s_, x, cz + bend * x * x, 0.045, 0.045, 0.008, eye_mat, out=0.016)


def heart():
    """A soft heart-shaped inset face in a pale mint tint, round eyes and a tiny smile."""
    hide_default_face()
    poly = []
    for i in range(72):
        t = 2 * math.pi * i / 72
        x = 16 * math.sin(t) ** 3
        y = 13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)
        poly.append((x * 0.0145, 1.27 + y * 0.0135))
    sdf = polygon_sdf(poly)
    panel = pbr("FacePanelMint", lin("b9eed6"), 0.38, sss=0.08, coat=0.15)

    def h(x, z):
        return rim_profile(sdf(x, z), 0.0, 0.022, 0.016, 0.026)

    relief_patch("Face_Heart", math.radians(-90 - 52), math.radians(-90 + 52), 1.04, 1.50, 72, 60, h, lambda x, z: 0, [skin])
    inset_panel("Panel", poly, (0.0, 1.29), 0.006, panel)
    for k, s in ((1, "L"), (-1, "R")):
        dome_eye("Eye." + s, 0.095 * k, 1.30, 0.050, 0.054, 0.016, GLOSS_BLACK(), out=0.008)
    small_mouth("Mouth", 0.028, 1.205, 0.012, 0.008)


def socket():
    """Big glossy eyes in soft sculpted sockets straight in the coloured head, cheek blush, smile."""
    hide_default_face()
    ex, ez, er = 0.142, 1.29, 0.082

    def d(x, z):
        return min(math.hypot(x - ex, (z - ez) * 0.92), math.hypot(x + ex, (z - ez) * 0.92)) - er - 0.008

    def h(x, z):
        return rim_profile(d(x, z), -0.002, 0.018, 0.012, 0.03)

    relief_patch("Face_Sockets", math.radians(-90 - 45), math.radians(-90 + 45), 1.12, 1.46, 60, 40, h, lambda x, z: 0, [skin])
    for k, s in ((1, "L"), (-1, "R")):
        dome_eye("Eye." + s, ex * k, ez, er * 0.98, er * 1.06, 0.03, GLOSS_BLACK(), out=0.0)
        blush("Blush." + s, 0.215 * k, 1.17)
    small_mouth("Mouth", 0.045, 1.16, 0.018)


def goggle():
    """Two raised round lenses with white domes and dark pupils that can look around."""
    hide_default_face()
    rim_mat = pbr("GoggleRim", lin("ffd23f"), 0.3, metal=0.0, coat=0.4)
    white = pbr("EyeWhite", lin("fbfbff"), 0.12, coat=0.8, coat_rough=0.03, sss=0.05)
    for k, s in ((1, "L"), (-1, "R")):
        loc, nrm = surf_front(0.112 * k, 1.33)
        n = (nrm + Vector((0.12 * k, -0.4, 0))).normalized()
        m = G.frame(loc - n * 0.02, n, Vector((0, 0, 1)))
        # rim: a short rounded tube standing out of the head
        R = [ring(0.0, 0.098), ring(0.035, 0.106), ring(0.055, 0.108), ring(0.068, 0.100), ring(0.066, 0.088)]
        v, f, _ = G.lathe(R, 16)
        ob = finish("Rim." + s, [m @ p for p in v], f, [rim_mat], [0] * len(f))
        sub = ob.modifiers.new("Subdivision", "SUBSURF")
        sub.levels = sub.render_levels = 1
        ob.modifiers.move(len(ob.modifiers) - 1, 0)
        # white dome inside the rim
        R = []
        for i in range(7):
            th = math.pi / 2 * i / 6
            R.append(ring(0.045 + 0.03 * math.sin(th), max(0.3, math.cos(th)), 0.09, 0.09))
        v, f, _ = G.lathe(R, 16, (0.006, 0.6), (0.008, 0.62))
        ob = finish("Eye." + s, [m @ p for p in v], f, [white], [0] * len(f))
        sub = ob.modifiers.new("Subdivision", "SUBSURF")
        sub.levels = sub.render_levels = 1
        ob.modifiers.move(len(ob.modifiers) - 1, 0)
        # pupil sitting on the dome, glancing slightly inward and up
        pm = m @ Matrix.Translation((-0.012 * k, 0.012, 0.072))
        R = []
        for i in range(5):
            th = math.pi / 2 * i / 4
            R.append(ring(0.008 * math.sin(th), max(0.3, math.cos(th)), 0.042, 0.046))
        v, f, _ = G.lathe(R, 16, (0.004, 0.6), (0.004, 0.62))
        ob = finish("Pupil." + s, [pm @ p for p in v], f, [GLOSS_BLACK()], [0] * len(f))


def dots():
    """The current Wobbler face, refined: slightly larger glossy dots, soft blush, small smile."""
    for n in ("Eye.L", "Eye.R"):
        ob = bpy.data.objects[n]
        ob.data.materials.clear()
        ob.data.materials.append(GLOSS_BLACK())
        ob.scale = (1.0, 1.0, 1.0)
    for k, s in ((1, "L"), (-1, "R")):
        blush("Blush." + s, 0.22 * k, 1.18, 0.055, 0.032)


{"visor": visor, "heart": heart, "socket": socket, "goggle": goggle, "dots": dots}[VARIANT]()
arm.data.pose_position = "POSE"
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(OUT))
print("SAVED", OUT)
