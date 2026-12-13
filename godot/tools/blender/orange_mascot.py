"""Orange blob mascot: procedural Blender model, materials, studio, cameras and preview renders.

Run (headless):
    blender -b --factory-startup --python orange_mascot.py -- [--out file.blend] [--render out_dir]
Or open Blender, paste into the Text Editor and press Run Script (it builds into a fresh scene).

Every shape is driven by silhouette measurements taken from the front and side reference images
(pixel coordinates of the front reference: x from the body centre line, y down from the image top,
d = depth, positive towards the viewer). Units are metres; the mascot is 1 m tall, faces -Y.

Construction: each part is a cube-sphere (all quads, no poles) whose latitude is mapped onto a
measured profile curve, so the topology stays clean and every part keeps a live Subdivision
Surface modifier for editing.
"""
import math
import os
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

# ------------------------------------------------------------------ reference space -> metres
HEIGHT = 1.0
PX_TOP, PX_GROUND = 45.0, 1220.0           # top of the head / bottom of the feet in the front image
S = HEIGHT / (PX_GROUND - PX_TOP)


def P(x, y, d=0.0):
    """Front-reference pixel coordinates -> world (x lateral, y down the image, d towards the viewer)."""
    return Vector((x * S, -d * S, (PX_GROUND - y) * S))


def interp(table, y):
    if y <= table[0][0]:
        return table[0][1]
    for (y0, v0), (y1, v1) in zip(table, table[1:]):
        if y <= y1:
            t = (y - y0) / (y1 - y0)
            return v0 + (v1 - v0) * t
    return table[-1][1]


# ------------------------------------------------------------------ measured body profile
def _dome(y, r):                    # crown: hw^2 = 2 R (y - top)
    return math.sqrt(max(0.0, 2 * r * (y - PX_TOP)))


# half width seen from the front (arms masked out where they overlap the silhouette)
BODY_HW = ([(PX_TOP, 0.0)] + [(y, _dome(y, 335)) for y in (45.5, 46.5, 48, 51, 55, 60)] + [
    (65, 117), (75, 141), (85, 161), (105, 193), (125, 219), (145, 240), (165, 258), (185, 274),
    (205, 288), (225, 300), (245, 310), (265, 320), (285, 328), (305, 336), (345, 349), (385, 361),
    (425, 373), (465, 384), (505, 398), (545, 409), (600, 416), (700, 420), (800, 420), (900, 417),
    (965, 414), (1005, 406), (1045, 387), (1085, 349), (1105, 318), (1120, 278), (1130, 222),
    (1136, 160), (1139.2, 95), (1140, 0)])
# half depth seen from the side (side image rescaled to the front image's height)
BODY_HD = ([(PX_TOP, 0.0)] + [(y, _dome(y, 265)) for y in (45.5, 46.5, 48, 51, 55, 60)] + [
    (65, 103), (82, 140), (120, 188), (157, 222), (194, 245), (231, 265), (269, 279), (343, 295),
    (418, 317), (492, 331), (567, 345), (641, 360), (716, 374), (790, 382), (828, 382), (902, 371),
    (977, 345), (1014, 326), (1051, 295), (1088, 254), (1105, 232), (1120, 200), (1130, 160),
    (1136, 114), (1139.2, 66), (1140, 0)])
# the back bulges a little more than the front low down (centre of depth moves back)
BODY_DC = [(PX_TOP, 0.0), (500, -4), (850, -14), (1140, -10)]

# eyes: centres and half sizes in the front image
EYE_X, EYE_Y, EYE_HW, EYE_HH = 98.0, 376.5, 59.0, 80.5
# arms: centre line from the buried shoulder to the rounded tip, radius along it
ARM_PATH = [(-300, 652, 0), (-416, 704, 40), (-452, 784, 135), (-392, 826, 230)]
# shoulder web: a soft wedge (hidden, fused into the skin) carrying the long curve from head to arm
WEB_PATH = [(-300, 500, -12), (-372, 568, -6), (-440, 640, 0)]
WEB_R = [(0.0, 48), (1.0, 64)]
ARM_R = [(0.0, 92), (0.35, 108), (0.72, 108), (1.0, 96)]
# feet: centre, half width, half length, upper / lower half height
FOOT_C = (203.0, 1168.0, 16.0)
FOOT_HW, FOOT_HL, FOOT_UP, FOOT_LO = 131.0, 185.0, 62.0, 52.0

ORANGE = (0.930, 0.190, 0.0005)     # linear; reference sRGB (252, 121, 4)
EYE_BLACK = (0.010, 0.010, 0.011)
BACKDROP = (0.58, 0.58, 0.60)       # reference background sRGB ~ (203, 203, 205)


# ------------------------------------------------------------------ geometry core
def cube_sphere(n):
    """Unit sphere made of 6 * n * n quads (no poles), outward normals."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=2.0)
    bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=n - 1, use_grid_fill=True)
    for v in bm.verts:
        x, y, z = v.co
        # equal-area style spherify: much more even quads than plain normalisation
        v.co = Vector((x * math.sqrt(max(0, 1 - y * y / 2 - z * z / 2 + y * y * z * z / 3)),
                       y * math.sqrt(max(0, 1 - z * z / 2 - x * x / 2 + z * z * x * x / 3)),
                       z * math.sqrt(max(0, 1 - x * x / 2 - y * y / 2 + x * x * y * y / 3))))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    return bm


class Profile:
    """A half-profile from pole to pole: samples (axial, rx, ry, offset) with arc-length lookup."""

    def __init__(self, samples):
        self.s = samples
        self.arc = [0.0]
        for a, b in zip(samples, samples[1:]):
            self.arc.append(self.arc[-1] + math.hypot(b[0] - a[0], b[1] - a[1]))

    def at(self, f):
        L = f * self.arc[-1]
        for i in range(1, len(self.arc)):
            if L <= self.arc[i] or i == len(self.arc) - 1:
                a0, a1 = self.arc[i - 1], self.arc[i]
                t = 0.0 if a1 == a0 else min(1.0, max(0.0, (L - a0) / (a1 - a0)))
                p, q = self.s[i - 1], self.s[i]
                return tuple(p[k] + (q[k] - p[k]) * t for k in range(4))


def revolve(name, profile, place, n, coll, subsurf=2):
    """Map a cube-sphere onto `profile`; place(axial, rx*cos, ry*sin, offset) -> world point."""
    bm = cube_sphere(n)
    for v in bm.verts:
        x, y, z = v.co.normalized()
        f = (math.asin(max(-1.0, min(1.0, z))) + math.pi / 2) / math.pi
        rho = math.hypot(x, y)
        cx, cy = (x / rho, y / rho) if rho > 1e-9 else (1.0, 0.0)
        ax, rx, ry, off = profile.at(f)
        v.co = place(ax, rx * cx, ry * cy, off)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    me.shade_smooth()
    ob = bpy.data.objects.new(name, me)
    coll.objects.link(ob)
    if subsurf:
        m = ob.modifiers.new("Subdivision", "SUBSURF")
        m.levels = subsurf
        m.render_levels = subsurf + 1
        m.quality = 3
    return ob


def dense(table_y, step=2.0):
    ys, y = [], PX_TOP
    while y < 1140:
        ys.append(y)
        y += step if y > 70 else 0.5
    ys.append(1140.0)
    return ys


def smooth(vals, k=2):
    out = []
    for i in range(len(vals)):
        lo, hi = max(0, i - k), min(len(vals), i + k + 1)
        out.append(sum(vals[lo:hi]) / (hi - lo))
    out[0], out[-1] = vals[0], vals[-1]
    return out


# ------------------------------------------------------------------ parts
def make_body(coll):
    ys = dense(BODY_HW)
    hw = smooth([interp(BODY_HW, y) for y in ys])
    hd = smooth([interp(BODY_HD, y) for y in ys])
    dc = [interp(BODY_DC, y) for y in ys]
    # bottom pole first (sphere latitude runs bottom -> top); profile in (height, radius) space
    samples = [((PX_GROUND - y) * S, w * S, d * S, c * S) for y, w, d, c in zip(ys, hw, hd, dc)][::-1]
    prof = Profile(samples)
    return revolve("Body", prof, lambda ax, x, y, off: Vector((x, y - off, ax)), 28, coll)


def catmull(pts, n=200):
    """Dense samples of a centripetal Catmull-Rom curve through pts (end tangents extrapolated)."""
    pts = [Vector(p) for p in pts]
    ext = [pts[0] * 2 - pts[1]] + pts + [pts[-1] * 2 - pts[-2]]
    out = []
    segs = len(pts) - 1
    for i in range(segs):
        p0, p1, p2, p3 = ext[i], ext[i + 1], ext[i + 2], ext[i + 3]
        for k in range(n // segs + (1 if i == segs - 1 else 0)):
            t = k / (n // segs)
            t2, t3 = t * t, t * t * t
            out.append(0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t2
                              + (-p0 + 3 * p1 - 3 * p2 + p3) * t3))
    return out


class Spine:
    """Arc-length parametrised centre line with a parallel-transport frame (extrapolates linearly)."""

    def __init__(self, pts):
        self.p = pts
        self.l = [0.0]
        for a, b in zip(pts, pts[1:]):
            self.l.append(self.l[-1] + (b - a).length)
        self.L = self.l[-1]
        self.t = []
        for i in range(len(pts)):
            a, b = pts[max(0, i - 1)], pts[min(len(pts) - 1, i + 1)]
            self.t.append((b - a).normalized())
        ref = Vector((0, -1, 0))                      # start the frame pointing forward
        n = (ref - self.t[0] * ref.dot(self.t[0])).normalized()
        self.n = [n]
        for i in range(1, len(pts)):
            n = self.n[-1] - self.t[i] * self.n[-1].dot(self.t[i])
            self.n.append(n.normalized())

    def frame(self, s):
        if s <= 0:
            return self.p[0] + self.t[0] * s, self.t[0], self.n[0]
        if s >= self.L:
            return self.p[-1] + self.t[-1] * (s - self.L), self.t[-1], self.n[-1]
        for i in range(1, len(self.l)):
            if s <= self.l[i]:
                u = (s - self.l[i - 1]) / (self.l[i] - self.l[i - 1])
                p = self.p[i - 1].lerp(self.p[i], u)
                t = self.t[i - 1].lerp(self.t[i], u).normalized()
                n = self.n[i - 1].lerp(self.n[i], u)
                n = (n - t * n.dot(t)).normalized()
                return p, t, n


def make_arm(side, coll, path=None, radii=None, name="Arm", track=True):
    path, radii = path or ARM_PATH, radii or ARM_R
    pts = [P(x * side, y, d) for x, y, d in path]
    sp = Spine(catmull(pts))
    r0, r1 = interp(radii, 0.0) * S, interp(radii, 1.0) * S
    samples = []
    for i in range(24):                                   # rounded root cap
        th = math.pi / 2 * i / 24
        samples.append((-r0 * math.cos(th), r0 * math.sin(th), r0 * math.sin(th), 0.0))
    for i in range(61):
        u = i / 60
        r = interp(radii, u) * S
        samples.append((u * sp.L, r, r, 0.0))
    for i in range(1, 25):                                # rounded tip cap
        ph = math.pi / 2 * i / 24
        samples.append((sp.L + r1 * math.sin(ph), r1 * math.cos(ph), r1 * math.cos(ph), 0.0))
    prof = Profile(samples)

    def place(ax, x, y, off):
        p, t, n = sp.frame(ax)
        b = t.cross(n)
        return p + n * y + b * x

    ob = revolve(name + "." + ("L" if side > 0 else "R"), prof, place, 16, coll)
    if track:
        SPINES[ob.name] = [p.copy() for p in sp.p]
    return ob


SPINES = {}
FILLET_TOP_PX = 120.0     # long sweep from the head down into the top of the arm (reference silhouette)
CREASE_PX = 34.0          # radius of the groove between hand and belly
FILLET_ROUND_PX = 110.0   # blend all round the shoulder; fades to a crease at the hand


def _smoothstep(e0, e1, x):
    t = min(1.0, max(0.0, (x - e0) / (e1 - e0)))
    return t * t * (3 - 2 * t)


def fuse(body, arms, coll, voxel=0.0032, extra=()):
    """One continuous skin for torso + arms: voxel union, then a weighted smooth that rounds the
    shoulder junction into a soft fillet. The fillet fades out along the arm, so the hand keeps a
    crisp crease where it rests on the belly, as in the reference."""
    import numpy as np
    dg = bpy.context.evaluated_depsgraph_get()
    bm = bmesh.new()
    for ob in [body] + arms + list(extra):
        me = bpy.data.meshes.new_from_object(ob.evaluated_get(dg))
        me.transform(ob.matrix_world)
        bm.from_mesh(me)
        bpy.data.meshes.remove(me)
    union = bpy.data.meshes.new("Union")
    bm.to_mesh(union)
    bm.free()
    tmp = bpy.data.objects.new("Union", union)
    coll.objects.link(tmp)
    rm = tmp.modifiers.new("Remesh", "REMESH")
    rm.mode = "VOXEL"
    rm.voxel_size = voxel
    rm.adaptivity = 0.0
    bpy.context.view_layer.update()
    me = bpy.data.meshes.new_from_object(tmp.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    bpy.data.objects.remove(tmp, do_unlink=True)
    bpy.data.meshes.remove(union)
    me.name = "Body"

    nv = len(me.vertices)
    V = np.empty(nv * 3)
    me.vertices.foreach_get("co", V)
    V = V.reshape(-1, 3)
    E = np.empty(len(me.edges) * 2, dtype=np.int64)
    me.edges.foreach_get("vertices", E)
    E = E.reshape(-1, 2)
    deg = np.bincount(E.ravel(), minlength=nv).astype(float)

    dg = bpy.context.evaluated_depsgraph_get()
    bvh_b = BVHTree.FromObject(body, dg)
    bvh_a = [BVHTree.FromObject(a, dg) for a in arms]
    spines = [np.array([p[:] for p in SPINES[a.name]]) for a in arms]
    def sdist(bvh, p):
        loc, nrm, _, dist = bvh.find_nearest(p)
        v = p - loc
        sgn = 1.0 if v.dot(nrm) >= 0 else -1.0
        g = v / dist * sgn if dist > 1e-7 else nrm.normalized()
        return sgn * dist, g

    def laplace(V, lam, w):
        acc = np.zeros_like(V)
        np.add.at(acc, E[:, 0], V[E[:, 1]])
        np.add.at(acc, E[:, 1], V[E[:, 0]])
        avg = acc / deg[:, None]
        return V + (lam * w)[:, None] * (avg - V)

    # Blend radius per vertex: wide everywhere round the shoulder (a little wider on top), fading to
    # zero towards the hand so the hand keeps its crease against the belly.
    K0 = (FILLET_TOP_PX + CREASE_PX) * S * 1.1      # select every vertex the blend can reach (no seam at the band edge)
    K = np.zeros(nv)
    ARM = np.zeros(nv, dtype=np.int64)
    for i in range(nv):
        p = Vector(V[i])
        db = abs(sdist(bvh_b, p)[0])
        best, k = 1e9, 0
        for j, bv in enumerate(bvh_a):
            d = abs(sdist(bv, p)[0])
            if d < best:
                best, k = d, j
        if abs(db - best) >= K0:
            continue
        sp = spines[k]
        jn = int(np.argmin(((sp - V[i]) ** 2).sum(1)))
        u = jn / (len(sp) - 1)
        off = V[i] - sp[jn]
        up = off[2] / (np.linalg.norm(off) + 1e-9)
        r_dir = FILLET_ROUND_PX + (FILLET_TOP_PX - FILLET_ROUND_PX) * _smoothstep(0.0, 0.8, up)
        # wide blend at the shoulder; a tight rounded groove (no sharp cut) where the hand meets the belly
        K[i] = r_dir * S * (1.0 - _smoothstep(0.25, 0.62, u)) + CREASE_PX * S
        ARM[i] = k
    # diffuse the blend radius over the surface so it never jumps between neighbouring vertices
    # (a jump shows up as a pinch where the arm meets the chest)
    for _ in range(int(os.environ.get("K_DIFFUSE", "160"))):
        acc = np.zeros(nv)
        np.add.at(acc, E[:, 0], K[E[:, 1]])
        np.add.at(acc, E[:, 1], K[E[:, 0]])
        K = np.maximum(0.5 * K + 0.5 * acc / deg, 0.0) * (K > 0)
    band = np.where(K > 1e-5)[0]
    W = (K > 1e-5).astype(float)

    def project():
        for i in band:
            p = Vector(V[i])
            a, ga = sdist(bvh_b, p)
            b, gb = sdist(bvh_a[ARM[i]], p)
            k = K[i]
            h = max(k - abs(a - b), 0.0) / k
            f = min(a, b) - h * h * k / 4.0                  # polynomial smooth union
            t = min(1.0, max(0.0, 0.5 + 0.5 * (b - a) / k))  # gradient blend
            g = (ga * t + gb * (1.0 - t))
            if g.length > 1e-9:
                V[i] = p - g.normalized() * f

    for it in range(int(os.environ.get("FILLET_ITERS", "10"))):
        project()
        V[:] = laplace(V, 0.5, W)                           # even out spacing on the new surface
    project()
    ones = np.ones(nv)
    for _ in range(4):                         # remove voxel stair-stepping everywhere (Taubin, no shrink)
        V = laplace(V, 0.5, ones)
        V = laplace(V, -0.53, ones)
    me.vertices.foreach_set("co", V.ravel())
    me.update()
    carve_eye_grooves(me)
    me.shade_smooth()
    ob = bpy.data.objects.new("Body", me)
    coll.objects.link(ob)
    return ob


def carve_eye_grooves(me, depth_px=3.5, width=0.055):
    """A soft groove round each eye socket (the thin shadowed line in the reference)."""
    import numpy as np
    nv = len(me.vertices)
    V = np.empty(nv * 3); me.vertices.foreach_get("co", V); V = V.reshape(-1, 3)
    N = np.empty(nv * 3); me.vertices.foreach_get("normal", N); N = N.reshape(-1, 3)
    for side in (1, -1):
        ex, ez = EYE_X * side * S, (PX_GROUND - EYE_Y) * S
        rho = np.sqrt(((V[:, 0] - ex) / (EYE_HW * S)) ** 2 + ((V[:, 2] - ez) / (EYE_HH * S)) ** 2)
        g = depth_px * S * np.exp(-((rho - 1.0) / width) ** 2) * (V[:, 1] < 0)
        V -= N * g[:, None]
    me.vertices.foreach_set("co", V.ravel())
    me.update()


def make_foot(side, coll):
    cx, cy, cd = FOOT_C
    c = P(cx * side, cy, cd)
    samples = []
    N = 48
    for i in range(N + 1):                          # bottom pole -> top pole, flatter sole
        th = -math.pi / 2 + math.pi * i / N
        if th < 0:
            k = math.sin(-th)
            z = -FOOT_LO * (k ** 1.0)
            w = math.cos(th) ** 0.72                # squarer lower half: a flat, soft sole
        else:
            z = FOOT_UP * math.sin(th)
            w = math.cos(th)
        samples.append((z * S, FOOT_HW * w * S, FOOT_HL * w * S, 0.0))
    prof = Profile(samples)
    return revolve("Foot." + ("L" if side > 0 else "R"), prof,
                   lambda ax, x, y, off: c + Vector((x, y, ax)), 14, coll)


def make_eye(side, body, coll, n=24, bulge_px=14.0):
    """Eye shaped exactly like the reference from the front: an upright oval projected onto the
    face, domed outward, its rim dipping under the skin into the groove."""
    dg = bpy.context.evaluated_depsgraph_get()
    bvh = BVHTree.FromObject(body, dg)
    ex, ez = EYE_X * side * S, (PX_GROUND - EYE_Y) * S
    hw, hh = EYE_HW * S, EYE_HH * S

    def onface(u, v, h_px):
        x, z = ex + u * hw, ez + v * hh
        loc, nrm, _, _ = bvh.ray_cast(Vector((x, -3.0, z)), Vector((0, 1, 0)))
        return loc + nrm * h_px * S

    verts, faces = [], []
    row = n + 1
    for j in range(row):
        b = -1 + 2 * j / n
        for i in range(row):
            a = -1 + 2 * i / n
            u, v = a * math.sqrt(1 - b * b / 2), b * math.sqrt(1 - a * a / 2)   # square -> disc
            r = min(1.0, math.hypot(u, v))
            verts.append(onface(u, v, bulge_px * (1 - r ** 2.4) ** 0.5 - 1.5))
    for j in range(n):
        for i in range(n):
            q = j * row + i
            faces.append((q, q + 1, q + row + 1, q + row))
    # skirt: the boundary loop continued down into the body so no edge is ever visible
    loop = [(i, 0) for i in range(n)] + [(n, j) for j in range(n)] + \
           [(i, n) for i in range(n, 0, -1)] + [(0, j) for j in range(n, 0, -1)]
    base = len(verts)
    for (i, j) in loop:
        a, b = -1 + 2 * i / n, -1 + 2 * j / n
        u, v = a * math.sqrt(1 - b * b / 2), b * math.sqrt(1 - a * a / 2)
        verts.append(onface(u * 0.995, v * 0.995, -14.0))
    L = len(loop)
    for k in range(L):
        a0, a1 = loop[k], loop[(k + 1) % L]
        b0, b1 = a0[1] * row + a0[0], a1[1] * row + a1[0]
        faces.append((b1, b0, base + k, base + (k + 1) % L))
    me = bpy.data.meshes.new("Eye")
    me.from_pydata(verts, [], faces)
    me.update()
    if me.polygons[n // 2 * n + n // 2].normal.y > 0:          # make the dome face the viewer
        me.flip_normals()
    me.shade_smooth()
    ob = bpy.data.objects.new("Eye." + ("L" if side > 0 else "R"), me)
    coll.objects.link(ob)
    return ob


# ------------------------------------------------------------------ materials
def material_orange():
    m = bpy.data.materials.new("MAT_Orange")
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*ORANGE, 1)
    b.inputs["Roughness"].default_value = 0.58
    b.inputs["Specular IOR Level"].default_value = 0.32
    b.inputs["Subsurface Weight"].default_value = 0.05
    b.inputs["Subsurface Radius"].default_value = (1.0, 0.35, 0.12)
    b.inputs["Subsurface Scale"].default_value = 0.03
    b.inputs["Sheen Weight"].default_value = 0.06
    b.inputs["Sheen Roughness"].default_value = 0.6
    b.inputs["Sheen Tint"].default_value = (1.0, 0.35, 0.05, 1)
    m.diffuse_color = (*ORANGE, 1)
    return m


def material_eye():
    m = bpy.data.materials.new("MAT_EyeBlack")
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*EYE_BLACK, 1)
    b.inputs["Roughness"].default_value = 0.28
    b.inputs["Specular IOR Level"].default_value = 0.22
    b.inputs["Coat Weight"].default_value = 0.18
    b.inputs["Coat Roughness"].default_value = 0.2
    m.diffuse_color = (*EYE_BLACK, 1)
    return m


# ------------------------------------------------------------------ studio
def area(name, coll, loc, energy, size, target=(0, 0, 0.5), color=(1, 1, 1), size_y=None):
    ld = bpy.data.lights.new(name, "AREA")
    ld.energy = energy
    ld.color = color
    ld.shape = "RECTANGLE" if size_y else "DISK"
    ld.size = size
    if size_y:
        ld.size_y = size_y
    ob = bpy.data.objects.new(name, ld)
    coll.objects.link(ob)
    ob.location = loc
    ob.rotation_euler = (Vector(target) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
    return ob


def build_studio(colls):
    sc = bpy.context.scene
    world = bpy.data.worlds.new("World_Studio")
    sc.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes["Background"]
    bg.inputs[0].default_value = (*BACKDROP, 1)
    bg.inputs[1].default_value = 0.38

    # seamless backdrop: floor curving up into a wall behind the mascot
    verts, faces = [], []
    prof = []
    for i in range(41):
        t = i / 40
        if t < 0.55:
            prof.append((-6 + 8.5 * t / 0.55, 0.0))
        else:
            a = (t - 0.55) / 0.45 * math.pi / 2
            prof.append((2.5 + 2.5 * math.sin(a), 2.5 - 2.5 * math.cos(a)))
    prof.append((5.0, 9.0))
    for yv, zv in prof:
        verts += [(-8, yv, zv), (8, yv, zv)]
    for i in range(len(prof) - 1):
        a = 2 * i
        faces.append((a, a + 1, a + 3, a + 2))
    me = bpy.data.meshes.new("Backdrop")
    me.from_pydata(verts, [], faces)
    me.shade_smooth()
    bd = bpy.data.objects.new("Backdrop", me)
    colls["LIGHTING"].objects.link(bd)
    mat = bpy.data.materials.new("MAT_Backdrop")
    mat.use_nodes = True
    b = mat.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*BACKDROP, 1)
    b.inputs["Roughness"].default_value = 0.9
    b.inputs["Specular IOR Level"].default_value = 0.2
    me.materials.append(mat)

    L = colls["LIGHTING"]
    area("Light_Key", L, (-1.6, -2.4, 2.6), 150, 1.3, (0, 0, 0.55), (1.0, 0.97, 0.94))
    area("Light_Fill", L, (2.4, -2.0, 1.2), 28, 3.0, (0, 0, 0.45), (0.95, 0.97, 1.0))
    area("Light_Top", L, (0.0, -0.3, 3.2), 80, 2.0, (0, 0, 0.5))
    area("Light_Rim", L, (0.9, 2.2, 1.9), 70, 1.6, (0, 0, 0.6))

    C = colls["CAMERAS"]
    cd = bpy.data.cameras.new("CAM_Front_Ortho")
    cd.type = "ORTHO"
    cd.ortho_scale = 1.22
    cam_o = bpy.data.objects.new("CAM_Front_Ortho", cd)
    C.objects.link(cam_o)
    cam_o.location = (0, -6, 0.6)
    cam_o.rotation_euler = (math.radians(90), 0, 0)
    cp = bpy.data.cameras.new("CAM_Presentation")
    cp.lens = 85
    cam_p = bpy.data.objects.new("CAM_Presentation", cp)
    C.objects.link(cam_p)
    aim(cam_p, "threequarter")
    sc.camera = cam_p
    return cam_o, cam_p


VIEWS = {   # direction from the target to the camera
    "front": (0.0, -1.0, 0.10),
    "threequarter": (0.80, -1.0, 0.22),
    "side": (1.0, 0.0, 0.10),
    "back": (0.0, 1.0, 0.10),
}


def aim(cam, view, dist=3.3, target=(0, 0, 0.5)):
    d = Vector(VIEWS[view]).normalized()
    cam.location = Vector(target) + d * dist
    cam.rotation_euler = (Vector(target) - cam.location).to_track_quat("-Z", "Y").to_euler()


def render_views(out_dir, cam_o, cam_p, res=1100, samples=128):
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = samples
    sc.cycles.use_denoising = True
    sc.render.resolution_x = res
    sc.render.resolution_y = res
    sc.view_settings.view_transform = "Standard"
    sc.view_settings.look = "None"
    sc.view_settings.exposure = float(os.environ.get("EXPOSURE", "-0.7"))   # keep the orange below clipping
    os.makedirs(out_dir, exist_ok=True)
    sc.camera = cam_o
    sc.render.filepath = os.path.join(out_dir, "ortho_front.png")
    bpy.ops.render.render(write_still=True)
    rig = [o for o in bpy.data.collections["LIGHTING"].objects]
    base = {o: (o.matrix_world.copy()) for o in rig}
    for v in ("front", "threequarter", "side", "back"):
        d = Vector(VIEWS[v])
        ang = math.atan2(d.x, -d.y)              # yaw from the front view
        rz = Matrix.Rotation(ang, 4, "Z")
        for o in rig:
            o.matrix_world = rz @ base[o]
        aim(cam_p, v)
        sc.camera = cam_p
        sc.render.filepath = os.path.join(out_dir, v + ".png")
        bpy.ops.render.render(write_still=True)
    for o in rig:
        o.matrix_world = base[o]
    aim(cam_p, "threequarter")


# ------------------------------------------------------------------ build
def build():
    for ob in list(bpy.data.objects):
        bpy.data.objects.remove(ob, do_unlink=True)
    for c in list(bpy.data.collections):
        bpy.data.collections.remove(c)
    root = bpy.context.scene.collection
    colls = {}
    for name in ("BODY", "ARMS", "FEET", "EYES", "MATERIALS", "CAMERAS", "LIGHTING"):
        c = bpy.data.collections.new(name)
        root.children.link(c)
        colls[name] = c

    orange, eye_mat = material_orange(), material_eye()
    src = make_body(colls["BODY"])
    src.name = "Body_Source"
    arms = [make_arm(side, colls["ARMS"]) for side in (1, -1)]
    webs = []
    feet = [make_foot(side, colls["FEET"]) for side in (1, -1)]
    bpy.context.view_layer.update()
    body = fuse(src, arms, colls["BODY"], extra=webs)
    # the procedural source shapes stay in the file for editing; the fused skin is what renders
    for ob in [src] + arms + webs:
        ob.hide_render = True
        ob.hide_set(True)
    for ob in [src, body] + arms + feet:
        ob.data.materials.append(orange)
    bpy.context.view_layer.update()
    for side in (1, -1):
        e = make_eye(side, body, colls["EYES"])
        e.data.materials.append(eye_mat)

    # material swatches so the MATERIALS collection holds the shared materials (hidden from render)
    for i, m in enumerate((orange, eye_mat)):
        me = bpy.data.meshes.new("Swatch_" + m.name)
        bm = cube_sphere(4)
        bm.to_mesh(me)
        bm.free()
        me.materials.append(m)
        sw = bpy.data.objects.new("Swatch_" + m.name, me)
        colls["MATERIALS"].objects.link(sw)
        sw.location = (1.2 + 0.25 * i, 0.8, 0.1)
        sw.scale = (0.08, 0.08, 0.08)
        sw.hide_render = True
    colls["MATERIALS"].hide_viewport = False
    colls["MATERIALS"].hide_render = True

    cam_o, cam_p = build_studio(colls)
    return cam_o, cam_p


if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    out = argv[argv.index("--out") + 1] if "--out" in argv else None
    rdir = argv[argv.index("--render") + 1] if "--render" in argv else None
    cams = build()
    if rdir:
        render_views(rdir, *cams, res=int(os.environ.get("RES", "1100")), samples=int(os.environ.get("SAMPLES", "128")))
    if out:
        bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(out))
        print("SAVED", out)
