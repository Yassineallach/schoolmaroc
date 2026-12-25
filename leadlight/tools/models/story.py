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
from mathutils.kdtree import KDTree

bpy.ops.wm.read_factory_settings(use_empty=True)
rng = random.Random(5)
MATS = {n: bpy.data.materials.new(n) for n in ("Story_Rock", "Story_Bark", "Story_Leaf", "Story_Fir")}


def emit(name, bm, mats, normals=None):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for m in mats:
        me.materials.append(MATS[m])
    me.validate()
    me.color_attributes.active_color_index = 0
    me.color_attributes.render_color_index = 0
    if normals:
        me.normals_split_custom_set([normals(l.vertex_index, l.index) for l in me.loops])
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    return me


def clouded(p, scale, seed):
    return noise.noise(p * scale + Vector((seed * 7.3, seed * 3.1, seed * 5.7)))


def worn(bm, name, bevel, shade):
    """Bevels every sharp edge. Light rolls over the bevels, while the large faces stay flat."""
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.03)
    bmesh.ops.dissolve_limit(bm, angle_limit=0.16, verts=bm.verts, edges=bm.edges)
    bm.normal_update()
    sharp = [e for e in bm.edges if len(e.link_faces) == 2 and e.calc_face_angle() > 0.25]
    edge = set(bmesh.ops.bevel(bm, geom=sharp, offset=bevel, segments=1, profile=0.6, affect="EDGES", clamp_overlap=True)["faces"])
    mark = bm.faces.layers.int.new("edge")
    for f in bm.faces:
        f[mark] = int(f in edge)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bm.normal_update()
    layer = bm.loops.layers.float_color.new("Color")
    for f in bm.faces:
        f.smooth = True
        for l in f.loops:
            l[layer] = (shade(l.vert.co), float(f[mark]), 0, 1)
    bm.verts.index_update()
    lit = {}
    for v in bm.verts:
        n = sum((f.normal * f.calc_area() * (0.02 if f[mark] else 1.0) for f in v.link_faces), Vector())
        lit[v.index] = tuple(n.normalized()) if n.length > 0 else (0, 0, 1)
    emit(name, bm, ["Story_Rock"], lambda v, l: lit[v])


def cut(bm, n, reach):
    """Slices off what lies past a plane, "reach" below the farthest corner."""
    n = n.normalized()
    at = n * (max(n.dot(v.co) for v in bm.verts) - reach)
    g = bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=at, plane_no=n, clear_outer=True)
    rim = [e for e in g["geom_cut"] if isinstance(e, bmesh.types.BMEdge)]
    if len(rim) > 2:
        bmesh.ops.contextual_create(bm, geom=rim)


def carve(bm, name, bevel, shade, tris, seed, back=False):
    """The same rock for a close look: rounded and chipped in many small faces, whose light a mesh of "tris" takes over."""
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.03)
    bmesh.ops.dissolve_limit(bm, angle_limit=0.16, verts=bm.verts, edges=bm.edges)
    bm.normal_update()
    sharp = [e for e in bm.edges if len(e.link_faces) == 2 and e.calc_face_angle() > 0.25]
    bmesh.ops.bevel(bm, geom=sharp, offset=bevel * 1.3, segments=3, profile=0.5, affect="EDGES", clamp_overlap=True)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    for _ in range(9):
        far = [e for e in bm.edges if e.calc_length() > 0.05]
        if not far:
            break
        bmesh.ops.subdivide_edges(bm, edges=far, cuts=1)
        bmesh.ops.triangulate(bm, faces=bm.faces)
    bm.normal_update()
    moves = []
    for v in bm.verts:
        p = v.co * 1.5 + Vector((clouded(v.co, 2.0, seed), clouded(v.co, 2.0, seed + 5), clouded(v.co, 2.0, seed + 9))) * 0.3 + Vector((seed, 0, 0))
        near, spots = noise.voronoi(p)
        cell = noise.cell_vector(spots[0] * 17.0)
        step = min(1.0, (near[1] - near[0]) / 0.12)
        moves.append(v.normal * ((cell.x - 0.7) * 0.09 * step - 0.05 * (1 - step) + 0.02 * clouded(v.co, 4.0, seed)))
    for v, by in zip(bm.verts, moves):
        v.co += by
    for _ in range(3):
        bmesh.ops.smooth_vert(bm, verts=bm.verts, factor=0.5, use_axis_x=True, use_axis_y=True, use_axis_z=True)
    bm.normal_update()
    tree = KDTree(len(bm.verts))
    dense = []
    for k, v in enumerate(bm.verts):
        out = [e.calc_face_angle_signed() for e in v.link_edges if len(e.link_faces) == 2]
        dense.append((v.normal.copy(), sum(out) / max(1, len(out))))
        tree.insert(v.co, k)
    tree.balance()
    if back:
        bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.normal.y > 0.8 and f.calc_center_median().y > 0.08], context="FACES")
    bmesh.ops.dissolve_degenerate(bm, dist=0.004, edges=bm.edges)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    me = bpy.data.meshes.new("rough")
    bm.to_mesh(me)
    bm.free()
    me.validate()
    ob = bpy.data.objects.new("rough", me)
    bpy.context.collection.objects.link(ob)
    thin = ob.modifiers.new("thin", "DECIMATE")
    thin.ratio = tris / len(me.polygons)
    bpy.context.view_layer.update()
    done = bmesh.new()
    done.from_mesh(ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh())
    bpy.data.objects.remove(ob)
    # Thinning can leave two faces back to back.
    seen = set()
    twins = [f for f in done.faces if (k := frozenset(v.co.to_tuple(4) for v in f.verts)) in seen or len(k) < 3 or seen.add(k)]
    bmesh.ops.delete(done, geom=twins, context="FACES")
    done.verts.index_update()
    layer = done.loops.layers.float_color.new("Color")
    lit = {}
    worn_ = {}
    for v in done.verts:
        by = [(dense[k], 1.0 / (d + 0.01)) for _, k, d in tree.find_n(v.co, 7)]
        lit[v.index] = tuple(sum((n * w for (n, _), w in by), Vector()).normalized())
        worn_[v.index] = max(0.0, min(1.0, (sum(c * w for (_, c), w in by) / sum(w for _, w in by) - 0.05) / 0.16))
    for f in done.faces:
        f.smooth = True
        for l in f.loops:
            l[layer] = (shade(l.vert.co), worn_[l.vert.index], 0, 1)
    emit(name, done, ["Story_Rock"], lambda v, l: lit[v])


def rock(name, size, seed, taper=0.12, bevel=0.07, chips=5, tris=240):
    """A block with corners broken off, worn at its edges. It stands on the ground and is one unit high."""
    r = random.Random(seed)
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        k = 1 - taper * (v.co.z + 0.5)
        v.co = Vector((v.co.x * size[0] * k, v.co.y * size[1] * k, v.co.z + 0.5))
        v.co += Vector((r.uniform(-1, 1), r.uniform(-1, 1), r.uniform(-0.6, 0.6) if v.co.z > 0.5 else 0)) * 0.09 * min(size)
    for _ in range(chips):
        a = r.uniform(0, math.tau)
        cut(bm, Vector((math.cos(a), math.sin(a), r.choice((-0.15, 0.25, 0.9, 1.4)))), r.uniform(0.05, 0.15) * min(size))
    rich = bm.copy()
    worn(bm, name, bevel * min(size), lambda p: min(1.0, 0.45 + p.z * 1.3))
    carve(rich, name + "_Rich", bevel * min(size), lambda p: min(1.0, 0.45 + p.z * 1.3), tris, seed)


def crag(name, seed, parts):
    """Broken blocks that hang from the edge of an island, one unit high and wide, narrow at the foot."""
    r = random.Random(seed)
    bm = bmesh.new()
    for x, wide, top, foot, out in parts:
        one = bmesh.new()
        bmesh.ops.create_cube(one, size=1.0)
        lean = r.uniform(-0.12, 0.12)
        for v in one.verts:
            up = v.co.z + 0.5
            k = 0.42 + 0.58 * up ** 0.7
            v.co = Vector((x + lean * (1 - up) + v.co.x * wide * k, 0.18 + (v.co.y - 0.5) * out * (0.45 + 0.55 * up), foot + (top - foot) * up))
            v.co += Vector((r.uniform(-1, 1), r.uniform(-1, 1), r.uniform(-1, 1))) * 0.05
        for _ in range(4):
            a = r.uniform(math.pi * 1.05, math.pi * 1.95)
            cut(one, Vector((math.cos(a), math.sin(a), r.choice((-0.9, -0.5, -0.2, 0.4)))), r.uniform(0.05, 0.13))
        me = bpy.data.meshes.new("part")
        one.to_mesh(me)
        one.free()
        bm.from_mesh(me)
    rich = bm.copy()
    # Nobody sees the back.
    bm.normal_update()
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.normal.y > 0.9], context="FACES")
    worn(bm, name, 0.05, lambda p: 0.2 + 0.8 * max(0.0, min(1.0, p.z)) ** 1.2)
    carve(rich, name + "_Rich", 0.05, lambda p: 0.2 + 0.8 * max(0.0, min(1.0, p.z)) ** 1.2, 300, seed, True)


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


def oak(name, seed, tall, wide, cards=44.0, size=0.36, young=False):
    r = random.Random(seed)
    lobes = [(0, 0, tall * 0.62, wide * 0.78)]
    for ring, (z, out, n, size) in enumerate(((0.42, 0.56, 3, 0.62), (0.72, 0.42, 3, 0.58)) if young else ((0.4, 0.62, 5, 0.52), (0.62, 0.6, 5, 0.5), (0.84, 0.3, 3, 0.48))):
        for k in range(n):
            a = math.tau * (k + 0.5 * (ring % 2)) / n + r.uniform(-0.25, 0.25)
            lobes.append((math.cos(a) * wide * out, math.sin(a) * wide * out, tall * (z + r.uniform(-0.04, 0.05)), wide * size * r.uniform(0.85, 1.12)))
    lobes.append((r.uniform(-.1, .1), 0, tall * 0.96, wide * 0.36))
    crown(name, lobes, cards, (tall * 0.42, 0.17), size)


def twist(name, seed, tall, wide, cards=40.0, size=0.34, arms=4):
    """A bent old tree: a trunk that sways, and a few arms that each hold up a flat cloud of leaves."""
    r = random.Random(seed)
    lean = r.uniform(0.14, 0.2) * tall
    fork = (lean, 0, tall * 0.4)
    limbs = [[(0, 0, -0.05, 0.4), (-0.1, 0, tall * 0.08, 0.25), (-0.16, 0.06, tall * 0.2, 0.2), (lean * 0.6, 0.02, tall * 0.31, 0.18), (*fork, 0.17)]]
    lobes = []
    for k in range(arms):
        a = math.tau * k / arms + r.uniform(-0.3, 0.3) + 0.5
        out = wide * r.uniform(0.55, 0.8)
        x, y, z = fork[0] * 0.5 + math.cos(a) * out, math.sin(a) * out, tall * (0.62 + 0.09 * k)
        limbs.append([(*fork, 0.13), (fork[0] + (x - fork[0]) * 0.55, y * 0.5, fork[2] + (z - fork[2]) * 0.35, 0.09), (x, y, z - 0.1, 0.05)])
        size = wide * r.uniform(0.4, 0.5)
        lobes.append((x, y, z, size))
        for j in range(3):
            b = a + math.tau * j / 3
            lobes.append((x + math.cos(b) * size * 0.8, y + math.sin(b) * size * 0.8, z - size * r.uniform(0.0, 0.3), size * r.uniform(0.55, 0.75)))
    lobes.append((fork[0] * 0.6, 0, tall * 0.9, wide * 0.42))
    crown(name, lobes, cards, None, size, limbs)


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


rock("Story_Block_1", (0.56, 0.52), 3, tris=520)
rock("Story_Block_2", (0.6, 0.5), 11, chips=6, tris=520)
rock("Story_Block_3", (0.5, 0.56), 21, taper=0.2, tris=520)
rock("Story_Stone_1", (1.5, 0.95), 31, taper=0.2, bevel=0.1)
rock("Story_Stone_2", (1.1, 0.9), 44, taper=0.25, bevel=0.1, chips=7)
rock("Story_Stone_3", (1.9, 1.2), 52, taper=0.15, bevel=0.09, chips=6)
crag("Story_Crag_1", 2, [(-0.18, 0.72, 1.0, 0.1, 0.62), (0.3, 0.52, 0.9, 0.36, 0.5)])
crag("Story_Crag_2", 9, [(0.16, 0.7, 1.0, 0.0, 0.7), (-0.32, 0.46, 0.94, 0.42, 0.52)])
crag("Story_Crag_3", 17, [(-0.3, 0.5, 0.96, 0.22, 0.55), (0.05, 0.5, 1.0, 0.0, 0.72), (0.36, 0.42, 0.9, 0.44, 0.5)])
crag("Story_Crag_4", 23, [(0.0, 1.0, 1.0, 0.3, 0.66)])
oak("Story_Oak_1", 1, 5.4, 1.75)
oak("Story_Oak_2", 6, 6.6, 1.7)
twist("Story_Twist_1", 4, 4.6, 1.9)
twist("Story_Twist_2", 12, 5.0, 1.7)
# Young trees are small, so they get by with fewer and larger leaves.
oak("Story_Oak_3", 13, 5.6, 1.75, 22.0, 0.52, True)
twist("Story_Twist_3", 7, 4.7, 1.8, 20.0, 0.5, 3)
fir("Story_Fir_1", 3, 6.0, 1.5)
fir("Story_Fir_2", 8, 4.6, 1.3)
crown("Story_Bush_1", [(0, 0, 0.42, 0.62), (0.55, 0.15, 0.3, 0.42), (-0.4, 0.4, 0.3, 0.45), (-0.25, -0.5, 0.28, 0.4)], 60.0, None, 0.26)
crown("Story_Bush_2", [(0, 0, 0.36, 0.6), (0.62, -0.2, 0.26, 0.4)], 60.0, None, 0.26)
crown("Story_Bush_3", [(0, 0, 0.2, 0.5), (0.5, 0.3, 0.14, 0.4), (-0.5, 0.15, 0.16, 0.42), (0.1, -0.5, 0.14, 0.42)], 52.0, None, 0.24)
for ob in bpy.data.objects:
    print(ob.name, len(ob.data.polygons))
bpy.ops.export_scene.gltf(filepath=sys.argv[-1], export_format="GLB", export_yup=True, export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_materials="EXPORT")
