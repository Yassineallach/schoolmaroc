#!/usr/bin/env python3
"""Builds the rocks and trees of the storybook islands with Blender's Python module.

Vertex colour: red is the shade between the parts, green how much of an edge a corner is.
Usage: story.py out.glb
"""
import math
import random
import sys

import bpy
import bmesh  # only there once bpy is loaded
from mathutils import Vector, noise

bpy.ops.wm.read_factory_settings(use_empty=True)
rng = random.Random(5)
MATS = {n: bpy.data.materials.new(n) for n in ("Story_Rock", "Story_Bark", "Story_Leaf", "Story_Fir")}


def emit(name, bm, mats, normals=None):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for m in mats:
        me.materials.append(MATS[m])
    me.color_attributes.active_color_index = 0
    me.color_attributes.render_color_index = 0
    if normals:
        me.normals_split_custom_set([normals(l.vertex_index, l.index) for l in me.loops])
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    return me


def clouded(p, scale, seed):
    return noise.noise(p * scale + Vector((seed * 7.3, seed * 3.1, seed * 5.7)))


def rock(name, size, seed, cuts, rough, taper=0.12, bevel=0.07, chips=5):
    """A block with planes cut off it, worn at its edges. It stands on the ground and is one unit high."""
    r = random.Random(seed)
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co = Vector((v.co.x * size[0], v.co.y * size[1], v.co.z + 0.5))
        k = 1 - taper * v.co.z
        v.co.x *= k
        v.co.y *= k
        v.co += Vector((r.uniform(-1, 1), r.uniform(-1, 1), r.uniform(-0.6, 0.6) if v.co.z > 0.5 else 0)) * 0.07 * min(size[0], size[1])
    for _ in range(chips):
        a = r.uniform(0, math.tau)
        n = Vector((math.cos(a), math.sin(a), r.choice((-0.15, 0.25, 0.9, 1.4)))).normalized()
        reach = max(n.dot(v.co) for v in bm.verts)
        at = n * (reach - r.uniform(0.03, 0.12) * min(size))
        g = bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=at, plane_no=n, clear_outer=True)
        rim = [e for e in g["geom_cut"] if isinstance(e, bmesh.types.BMEdge)]
        if len(rim) > 2:
            bmesh.ops.contextual_create(bm, geom=rim)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.02)
    bmesh.ops.dissolve_limit(bm, angle_limit=0.05, verts=bm.verts, edges=bm.edges)
    sharp = [e for e in bm.edges if len(e.link_faces) == 2 and e.calc_face_angle() > 0.3 and max(v.co.z for v in e.verts) > 0.02]
    before = set(bm.faces)
    done = bmesh.ops.bevel(bm, geom=sharp, offset=bevel * min(size), segments=1, profile=0.6, affect="EDGES", clamp_overlap=True)
    worn = {f for f in done["faces"]}
    if cuts:
        bmesh.ops.triangulate(bm, faces=bm.faces)
        long = [e for e in bm.edges if e.calc_length() > 0.34]
        bmesh.ops.subdivide_edges(bm, edges=long, cuts=cuts, use_grid_fill=False)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bm.normal_update()
    for v in bm.verts:
        v.co += v.normal * rough * clouded(v.co, 3.1, seed)
    layer = bm.loops.layers.float_color.new("Color")
    bm.normal_update()
    for f in bm.faces:
        f.smooth = False
        for l in f.loops:
            angles = [e.calc_face_angle(0) for e in l.vert.link_edges if len(e.link_faces) == 2]
            edge = min(1.0, sum(angles) / 1.7)
            l[layer] = (min(1.0, 0.35 + l.vert.co.z * 2.2), edge, 0, 1)
    bm.faces.ensure_lookup_table()
    down = [f for f in bm.faces if f.normal.z < -0.9 and f.calc_center_median().z < 0.03]
    bmesh.ops.delete(bm, geom=down, context="FACES")
    emit(name, bm, ["Story_Rock"])


def crag(name, seed, cols):
    """Columns of broken rock that lean on each other, to clad a cliff. One unit high, its back is open."""
    r = random.Random(seed)
    bm = bmesh.new()
    layer = bm.loops.layers.float_color.new("Color")
    for c in range(cols):
        x = (c + 0.5) / cols - 0.5 + r.uniform(-0.05, 0.05)
        wide = r.uniform(0.5, 0.8) / cols * 1.6
        out = r.uniform(0.12, 0.3)
        tops = [r.uniform(0.86, 1.0) if c != cols // 2 else 1.0]
        while tops[-1] > 0.42:
            tops.append(tops[-1] - r.uniform(0.26, 0.4))
        for t, z in enumerate(tops):
            o = out + 0.09 * t + r.uniform(-0.03, 0.05)
            w = wide * r.uniform(0.9, 1.2)
            sides = r.randint(5, 6)
            low, high = [], []
            foot = z - r.uniform(0.42, 0.55)
            for k in range(sides):
                a = math.pi * (k / (sides - 1))
                k1 = r.uniform(0.85, 1.12)
                px, py = math.cos(a) * w * k1, -math.sin(a) * o * k1
                high.append(Vector((x + px * 0.86, py * 0.84, z + r.uniform(-0.03, 0.03))))
                low.append(Vector((x + px, py, foot)))
            ring = [[bm.verts.new(p) for p in row] for row in (low, high)]
            lip = [bm.verts.new(v.co + Vector(((x - v.co.x) * 0.16, -v.co.y * 0.2, 0.03))) for v in ring[1]]
            back = bm.verts.new((x, 0.12, z + 0.03))
            for k in range(sides - 1):
                for lo, hi, dark, edge in ((ring[0], ring[1], 0.5, 0.0), (ring[1], lip, 1.0, 1.0)):
                    f = bm.faces.new((lo[k + 1], lo[k], hi[k], hi[k + 1]))
                    for l in f.loops:
                        top = l.vert in hi
                        l[layer] = (1.0 if top else dark, 1.0 if top and edge or (top and hi is ring[1]) else edge, 0, 1)
                f = bm.faces.new((lip[k + 1], lip[k], back))
                for l in f.loops:
                    l[layer] = (1.0, 0.2, 0, 1)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bm.normal_update()
    emit(name, bm, ["Story_Rock"])


def ball(bm, at, r, layer, uv, seed, mat, tone, squash=0.9, detail=1):
    g = bmesh.ops.create_icosphere(bm, subdivisions=detail, radius=1.0)
    for v in g["verts"]:
        k = 1 + 0.22 * clouded(v.co, 1.7, seed)
        v.co = at + Vector((v.co.x, v.co.y, v.co.z * squash)) * r * k
    for f in {f for v in g["verts"] for f in v.link_faces}:
        f.material_index = mat
        f.smooth = True
        for l in f.loops:
            l[layer] = (tone, 0, 0, 1)
            l[uv].uv = (0.5, 0.5)


def card(bm, at, size, layer, uv, tone, mat, turn):
    """A speck that the shader blows up to face the camera: blue is its size, alpha its turn."""
    vs = [bm.verts.new(at + Vector((x, 0, y)) * 0.01) for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    f = bm.faces.new(vs)
    f.material_index = mat
    for l, c in zip(f.loops, ((0, 0), (1, 0), (1, 1), (0, 1))):
        l[layer] = (tone, 1, size, turn)
        l[uv].uv = c
    return vs


def limb(bm, way, layer, uv, sides=6):
    """A bent limb through points of (x, y, z, radius)."""
    rows = [[bm.verts.new((x + math.cos(a) * r, y + math.sin(a) * r, z)) for a in (math.tau * j / sides for j in range(sides))] for x, y, z, r in way]
    for n, (a, b) in enumerate(zip(rows, rows[1:])):
        for j in range(sides):
            f = bm.faces.new((a[j], a[(j + 1) % sides], b[(j + 1) % sides], b[j]))
            f.smooth = True
            for l in f.loops:
                l[layer] = (0.5 if n == len(rows) - 2 and l.vert in b else 1.0, 0, 0, 1)
                l[uv].uv = (l.vert.co.x + l.vert.co.y, l.vert.co.z)


def crown(name, lobes, cards, trunk=None, size=0.42, limbs=()):
    """A crown of leafy lobes. Each leaf is lit as a part of its lobe, and darker between the lobes."""
    bm = bmesh.new()
    layer = bm.loops.layers.float_color.new("Color")
    uv = bm.loops.layers.uv.new("UVMap")
    if trunk:
        tall, r0 = trunk
        rows = []
        for k, (z, r, dx) in enumerate(((0, 1.75, 0), (0.1, 1.05, 0), (0.55, 0.8, 0.1), (1.0, 0.6, 0.02))):
            rows.append([bm.verts.new((math.cos(a) * r * r0 + dx, math.sin(a) * r * r0, z * tall)) for a in (math.tau * j / 7 for j in range(7))])
        for a, b in zip(rows, rows[1:]):
            for j in range(7):
                f = bm.faces.new((a[j], a[(j + 1) % 7], b[(j + 1) % 7], b[j]))
                f.smooth = True
                for l in f.loops:
                    l[layer] = (0.45 if l.vert in b and b is rows[-1] else 1.0, 0, 0, 1)
                    l[uv].uv = (l.vert.co.x + l.vert.co.y, l.vert.co.z)
    for way in limbs:
        limb(bm, way, layer, uv)
    middle = sum((Vector(l[:3]) for l in lobes), Vector()) / len(lobes)
    lo = min(l[2] - l[3] for l in lobes)
    hi = max(l[2] + l[3] for l in lobes)
    owner = {}
    for k, (x, y, z, r) in enumerate(lobes):
        c = Vector((x, y, z))
        old = set(bm.verts)
        ball(bm, c, r * 0.8, layer, uv, k, 1, 0.22, detail=1)
        for v in set(bm.verts) - old:
            owner[v] = c
        n = max(9, int(cards * r))
        for j in range(n):
            h = 1 - 2 * (j + 0.5) / n
            a = j * 2.39996 + k
            d = Vector((math.cos(a) * math.sqrt(1 - h * h), math.sin(a) * math.sqrt(1 - h * h), h))
            at = c + d * r * rng.uniform(0.84, 0.98)
            deep = min(((at - Vector(o[:3])).length / o[3] for i, o in enumerate(lobes) if i != k), default=2)
            if deep < 0.8 or (h < -0.55 and z - r > lo + 0.1):
                continue
            tone = min(1.0, 0.3 + 0.55 * max(0.0, min(1.0, (deep - 0.8) / 0.55)) + 0.3 * (at.z - lo) / (hi - lo)) * rng.uniform(0.86, 1.0)
            for v in card(bm, at, min(1.0, size * r ** 0.5 * rng.uniform(0.85, 1.15)), layer, uv, tone, 1, rng.random()):
                owner[v] = c
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bm.verts.index_update()
    bm.normal_update()
    lit = {}
    for v in bm.verts:
        c = owner.get(v)
        lit[v.index] = tuple(((v.co - c).normalized() * 0.75 + (v.co - middle).normalized() * 0.35).normalized()) if c else tuple(v.normal)
    emit(name, bm, ["Story_Bark", "Story_Leaf"], lambda v, l: lit[v])


def oak(name, seed, tall, wide):
    r = random.Random(seed)
    lobes = [(0, 0, tall * 0.62, wide * 0.78)]
    for ring, (z, out, n, size) in enumerate(((0.4, 0.62, 5, 0.52), (0.62, 0.6, 5, 0.5), (0.84, 0.3, 3, 0.48))):
        for k in range(n):
            a = math.tau * (k + 0.5 * (ring % 2)) / n + r.uniform(-0.25, 0.25)
            lobes.append((math.cos(a) * wide * out, math.sin(a) * wide * out, tall * (z + r.uniform(-0.04, 0.05)), wide * size * r.uniform(0.85, 1.12)))
    lobes.append((r.uniform(-.1, .1), 0, tall * 0.96, wide * 0.36))
    crown(name, lobes, 44.0, (tall * 0.42, 0.17), 0.36)


def twist(name, seed, tall, wide):
    """A bent old tree: a trunk that sways, and a few arms that each hold up a flat cloud of leaves."""
    r = random.Random(seed)
    lean = r.uniform(0.14, 0.2) * tall
    fork = (lean, 0, tall * 0.4)
    limbs = [[(0, 0, -0.05, 0.4), (-0.1, 0, tall * 0.08, 0.25), (-0.16, 0.06, tall * 0.2, 0.2), (lean * 0.6, 0.02, tall * 0.31, 0.18), (*fork, 0.17)]]
    lobes = []
    for k in range(4):
        a = math.tau * k / 4 + r.uniform(-0.3, 0.3) + 0.5
        out = wide * r.uniform(0.55, 0.8)
        x, y, z = fork[0] * 0.5 + math.cos(a) * out, math.sin(a) * out, tall * (0.62 + 0.09 * k)
        limbs.append([(*fork, 0.13), (fork[0] + (x - fork[0]) * 0.55, y * 0.5, fork[2] + (z - fork[2]) * 0.35, 0.09), (x, y, z - 0.1, 0.05)])
        size = wide * r.uniform(0.4, 0.5)
        lobes.append((x, y, z, size))
        for j in range(3):
            b = a + math.tau * j / 3
            lobes.append((x + math.cos(b) * size * 0.8, y + math.sin(b) * size * 0.8, z - size * r.uniform(0.0, 0.3), size * r.uniform(0.55, 0.75)))
    lobes.append((fork[0] * 0.6, 0, tall * 0.9, wide * 0.42))
    crown(name, lobes, 40.0, None, 0.34, limbs)


def fir(name, seed, tall, wide):
    """Tiers of hanging branches round a stem."""
    r = random.Random(seed)
    bm = bmesh.new()
    layer = bm.loops.layers.float_color.new("Color")
    uv = bm.loops.layers.uv.new("UVMap")
    stem = [[bm.verts.new((math.cos(a) * q, math.sin(a) * q, z)) for a in (math.tau * j / 6 for j in range(6))] for z, q in ((0, 0.16), (tall * 0.55, 0.09), (tall * 0.97, 0.015))]
    for a, b in zip(stem, stem[1:]):
        for j in range(6):
            f = bm.faces.new((a[j], a[(j + 1) % 6], b[(j + 1) % 6], b[j]))
            for l in f.loops:
                l[layer] = (0.8, 0, 0, 1)
                l[uv].uv = (l.vert.co.x, l.vert.co.z)
    rows = 10
    for t in range(rows):
        f0 = t / (rows - 1)
        z = tall * (0.16 + 0.78 * f0)
        long = wide * (1 - f0) ** 0.85 + 0.16
        n = max(5, int(11 - 6 * f0))
        for k in range(n):
            a = math.tau * (k + 0.5 * (t % 2)) / n + r.uniform(-0.18, 0.18)
            d, s = Vector((math.cos(a), math.sin(a), 0)), Vector((-math.sin(a), math.cos(a), 0))
            reach, half = long * r.uniform(0.82, 1.14), long * 0.5
            pts = [(0.0, 0.1), (0.55, 0.0 - 0.06 * reach), (1.0, -0.3 * reach)]
            for (u0, z0), (u1, z1) in zip(pts, pts[1:]):
                vs = [bm.verts.new(d * reach * u + s * half * w + Vector((0, 0, z + q - abs(w) * 0.12 * reach))) for u, q, w in ((u0, z0, -1), (u1, z1, -1), (u1, z1, 1), (u0, z0, 1))]
                f = bm.faces.new(vs)
                f.material_index = 1
                f.smooth = True
                for l, c in zip(f.loops, ((u0, 0), (u1, 0), (u1, 1), (u0, 1))):
                    l[layer] = (0.3 + 0.6 * c[0] + 0.1 * f0, 1, 0, 1)
                    l[uv].uv = c
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bm.verts.index_update()
    lit = {v.index: tuple((Vector((v.co.x, v.co.y, 0)).normalized() * 0.8 + Vector((0, 0, 0.6))).normalized() if (v.co.x or v.co.y) else (0, 0, 1)) for v in bm.verts}
    emit(name, bm, ["Story_Bark", "Story_Fir"], lambda v, l: lit[v])


rock("Story_Block_1", (0.56, 0.52), 3, 1, 0.012)
rock("Story_Block_2", (0.6, 0.5), 11, 1, 0.012, chips=6)
rock("Story_Block_3", (0.5, 0.56), 21, 1, 0.012, taper=0.2)
rock("Story_Stone_1", (1.5, 0.95), 31, 0, 0.02, taper=0.2, bevel=0.12)
rock("Story_Stone_2", (1.1, 0.9), 44, 0, 0.02, taper=0.25, bevel=0.12, chips=7)
for n, (seed, cols) in enumerate(((2, 3), (9, 3), (17, 4))):
    crag(f"Story_Crag_{n + 1}", seed, cols)
oak("Story_Oak_1", 1, 5.4, 1.75)
oak("Story_Oak_2", 6, 6.6, 1.7)
twist("Story_Twist_1", 4, 4.6, 1.9)
twist("Story_Twist_2", 12, 5.0, 1.7)
fir("Story_Fir_1", 3, 6.0, 1.5)
fir("Story_Fir_2", 8, 4.6, 1.3)
crown("Story_Bush_1", [(0, 0, 0.42, 0.62), (0.55, 0.15, 0.3, 0.42), (-0.4, 0.4, 0.3, 0.45), (-0.25, -0.5, 0.28, 0.4)], 60.0, None, 0.26)
crown("Story_Bush_2", [(0, 0, 0.36, 0.6), (0.62, -0.2, 0.26, 0.4)], 60.0, None, 0.26)
for ob in bpy.data.objects:
    print(ob.name, len(ob.data.polygons))
bpy.ops.export_scene.gltf(filepath=sys.argv[-1], export_format="GLB", export_yup=True, export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_materials="EXPORT")
