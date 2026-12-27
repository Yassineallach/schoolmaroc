#!/usr/bin/env python3
"""Builds the trees and bushes of the storybook islands with Blender's Python module.

Vertex colour: red is the shade between the parts, green 1 on leaves, blue the size and alpha the turn of a leaf.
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
MATS = {n: bpy.data.materials.new(n) for n in ("Story_Bark", "Story_Leaf", "Story_Fir", "Story_Posy", "Story_Bed")}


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


def crown(name, lobes, cards, trunk=None, size=0.42, limbs=(), core=(0.8, 0.22), whole=0.35):
    """A crown of leafy lobes. Each leaf is lit as a part of its lobe, by "whole" also as one of the crown, and darker between the lobes."""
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
        ball(bm, c, r * core[0], layer, uv, k, 1, core[1], detail=1)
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
        lit[v.index] = tuple(((v.co - c).normalized() * 0.75 + (v.co - middle).normalized() * whole).normalized()) if c else tuple(v.normal)
    emit(name, bm, ["Story_Bark", "Story_Leaf"], lambda v, l: lit[v])


def oak(name, seed, tall, wide, cards=44.0, size=0.36, young=False):
    r = random.Random(seed)
    lobes = [(0, 0, tall * 0.6, wide * 0.9)]
    for ring, (z, out, n, size) in enumerate(((0.42, 0.56, 3, 0.62), (0.72, 0.42, 3, 0.58)) if young else ((0.4, 0.55, 5, 0.54), (0.61, 0.56, 5, 0.54), (0.82, 0.32, 3, 0.52))):
        for k in range(n):
            a = math.tau * (k + 0.5 * (ring % 2)) / n + r.uniform(-0.25, 0.25)
            lobes.append((math.cos(a) * wide * out, math.sin(a) * wide * out, tall * (z + r.uniform(-0.04, 0.05)), wide * size * r.uniform(0.85, 1.12)))
    lobes.append((r.uniform(-.1, .1), 0, tall * 0.96, wide * 0.36))
    crown(name, lobes, cards, (tall * 0.42, 0.17), size, (), (0.76, 0.5), 0.8)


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
    crown(name, lobes, cards, None, size, limbs, (0.76, 0.5), 0.5)


def fir(name, seed, tall, wide, rows=11):
    """Shaggy hanging branches round a stem, up to the tip, over a dark core."""
    r = random.Random(seed)
    bm = bmesh.new()
    layer = bm.loops.layers.float_color.new("Color")
    uv = bm.loops.layers.uv.new("UVMap")
    lit = {}

    def skirt(ring, mat, tones, up):
        rings = [[bm.verts.new((math.cos(a) * q, math.sin(a) * q, z)) for a in (math.tau * j / 7 for j in range(7))] for z, q in ring]
        for (a, b), (ta, tb) in zip(zip(rings, rings[1:]), zip(tones, tones[1:])):
            for j in range(7):
                f = bm.faces.new((a[j], a[(j + 1) % 7], b[(j + 1) % 7], b[j]))
                f.material_index = mat
                f.smooth = True
                for l in f.loops:
                    l[layer] = (tb if l.vert in b else ta, 0, 0, 1)
                    l[uv].uv = (l.vert.co.x, l.vert.co.z)
        for ring_ in rings:
            for v in ring_:
                lit[v] = (Vector((v.co.x, v.co.y, 0)).normalized() + Vector((0, 0, up))).normalized()

    skirt(((0, 0.17), (tall * 0.3, 0.12)), 0, (0.8, 0.5), 0)
    skirt(((tall * 0.17, wide * 0.2), (tall * 0.22, wide * 0.34), (tall * 0.6, wide * 0.17), (tall * 0.88, 0.01)), 1, (0.22, 0.3, 0.34, 0.5), 0.3)
    turn = 0.0
    for t in range(rows):
        f0 = t / (rows - 1)
        long = wide * ((1 - f0) ** 0.9 * 0.92 + 0.2)
        n = max(3, round(8 - 5 * f0))
        turn += 0.6 + r.uniform(0, 0.5)
        for k in range(n):
            a = math.tau * k / n + turn + r.uniform(-0.2, 0.2)
            z = tall * (0.16 + 0.76 * f0 ** 0.96) + r.uniform(-0.05, 0.05) * tall * (1 - f0)
            # The last ones rise round the tip.
            z -= 0.07 * tall * (t == rows - 1)
            d, s = Vector((math.cos(a), math.sin(a), 0)), Vector((-math.sin(a), math.cos(a), 0))
            reach = long * r.uniform(0.8, 1.2)
            half = reach * r.uniform(0.52, 0.64)
            drop = r.uniform(0.4, 0.62) + 0.35 * f0 if t < rows - 1 else r.uniform(-1.3, -0.9)
            # Out, down and up again at the tip, and folded along the stem of the branch.
            spine = [Vector((0, 0, z + 0.1 * reach)), d * reach * 0.52 + Vector((0, 0, z - 0.4 * drop * reach)), d * reach + Vector((0, 0, z - 0.82 * drop * reach))]
            tilt = r.uniform(-0.16, 0.16)
            sides = [[bm.verts.new(p + s * half * w + Vector((0, 0, half * (tilt * w - 0.42 * abs(w))))) for w in (-1, 0, 1)] for p in spine]
            tone = r.uniform(0.86, 1.0)
            for i in range(2):
                for j in range(2):
                    f = bm.faces.new((sides[i][j], sides[i + 1][j], sides[i + 1][j + 1], sides[i][j + 1]))
                    f.material_index = 1
                    f.smooth = True
                    for l, (u, v) in zip(f.loops, ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1))):
                        l[layer] = ((0.34 + 0.3 * u + 0.08 * f0) * tone, 1, 0, 1)
                        l[uv].uv = (u / 2, v / 2)
            for row in sides:
                for v, w in zip(row, (-1, 0, 1)):
                    lit[v] = (d * 0.75 + s * w * 0.3 + Vector((0, 0, 0.62))).normalized()
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bm.verts.index_update()
    lit = {v.index: tuple(n) for v, n in lit.items()}
    emit(name, bm, ["Story_Bark", "Story_Fir"], lambda v, l: lit[v])


oak("Story_Oak_1", 1, 5.4, 1.75)
oak("Story_Oak_2", 6, 6.6, 1.7)
twist("Story_Twist_1", 4, 4.6, 1.9)
twist("Story_Twist_2", 12, 5.0, 1.7)
# Young trees are small, so they get by with fewer and larger leaves.
oak("Story_Oak_3", 13, 5.6, 1.75, 22.0, 0.52, True)
twist("Story_Twist_3", 7, 4.7, 1.8, 20.0, 0.5, 3)
fir("Story_Fir_1", 3, 6.0, 1.5)
fir("Story_Fir_2", 8, 4.6, 1.3)
# Bushes are heaps of round lobes that one can count, each under tufts of small leaves.
crown("Story_Bush_1", [(0, 0, 0.5, 0.56), (0.62, 0.12, 0.32, 0.44), (-0.5, 0.42, 0.34, 0.46), (-0.32, -0.55, 0.3, 0.42), (0.34, -0.56, 0.22, 0.34), (0.2, 0.66, 0.24, 0.34)], 44.0, None, 0.36, (), (0.78, 0.55))
crown("Story_Bush_2", [(0, 0, 0.42, 0.54), (0.66, -0.16, 0.26, 0.4), (-0.12, 0.6, 0.24, 0.36)], 44.0, None, 0.36, (), (0.78, 0.55))
crown("Story_Bush_3", [(0, 0, 0.24, 0.48), (0.56, 0.3, 0.18, 0.4), (-0.56, 0.18, 0.2, 0.42), (0.08, -0.56, 0.18, 0.4)], 44.0, None, 0.34, (), (0.78, 0.55))
for ob in bpy.data.objects:
    print(ob.name, len(ob.data.polygons))


def herb(name, mat, seed, size, leaves, flowers, tall, head, spike=1):
    """Low leaves with small flowers above them. Vertex colour: red is the light, green 1 on petals, blue 1 in their middle."""
    r = random.Random(seed)
    bm = bmesh.new()
    layer = bm.loops.layers.float_color.new("Color")
    up = {}

    def spot(k, n):
        a, d = k * 2.39996 + r.uniform(-0.3, 0.3), math.sqrt((k + 0.5) / n) * r.uniform(0.9, 1.08)
        return Vector((math.cos(a) * d * size[0], math.sin(a) * d * size[1], 0)), min(1.0, d)

    def face(points, tones, n):
        vs = [bm.verts.new(p) for p in points]
        for v in vs:
            up[v] = n
        for l, t in zip(bm.faces.new(vs).loops, tones):
            l[layer] = (*t, 1)

    for k in range(leaves):
        at, out = spot(k, leaves)
        a = math.atan2(at.y, at.x) + r.uniform(-1.3, 1.3)
        way, side = Vector((math.cos(a), math.sin(a), 0)), Vector((-math.sin(a), math.cos(a), 0))
        long, h = r.uniform(0.09, 0.15), tall * (1 - 0.72 * out * out) * r.uniform(0.55, 1.0)
        t = 0.35 + 0.6 * h / tall
        foot, mid, tip = at + Vector((0, 0, h * 0.55)), at + way * long * 0.5 + Vector((0, 0, h)), at + way * long + Vector((0, 0, h * 0.72))
        n = (way * 0.45 + Vector((0, 0, 1))).normalized()
        face((foot, mid + side * long * 0.3, tip, mid - side * long * 0.3), ((t * 0.55, 0, 0), (t, 0, 0), (min(1, t * 1.15), 0, 0), (t, 0, 0)), n)
    for k in range(flowers):
        at, out = spot(k, flowers)
        h = tall * (1 - 0.6 * out * out) + r.uniform(0.01, 0.04)
        for j in range(spike):
            q = at * 0.92 + Vector((r.uniform(-1, 1) * 0.02 * j, r.uniform(-1, 1) * 0.02 * j, h + 0.05 * j))
            wide, turn = head * r.uniform(0.8, 1.2) * (1 - 0.2 * j), r.uniform(0, math.tau)
            lean = Vector((r.uniform(-0.5, 0.5), r.uniform(-0.5, 0.5), 1)).normalized()
            east = lean.cross(Vector((0, 1, 0))).normalized()
            north = lean.cross(east)
            t = r.uniform(0.7, 1.0) * (0.8 + 0.2 * (j + 1) / spike)
            for p in range(5):
                b = turn + math.tau * p / 5
                rim = [q + (east * math.cos(b + s) + north * math.sin(b + s)) * wide * f + lean * 0.012 for s, f in (((-0.5, 0.72), (0, 1.0), (0.5, 0.72)) if spike == 1 else ((-0.42, 0.95), (0.42, 0.95)))]
                face((q, *rim), ((t, 1, 1), *((t, 1, 0),) * len(rim)), lean)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bm.verts.index_update()
    lit = {v.index: tuple(up[v]) for v in bm.verts}
    print(name, len(emit(name, bm, [mat], lambda v, l: lit[v]).polygons))


herb("Story_Mat_1", "Story_Posy", 3, (0.52, 0.4), 62, 0, 0.13, 0)
herb("Story_Mat_2", "Story_Posy", 8, (0.34, 0.3), 34, 0, 0.11, 0)
herb("Story_Posy_1", "Story_Posy", 15, (0.42, 0.36), 34, 14, 0.12, 0.065)
herb("Story_Posy_2", "Story_Posy", 21, (0.3, 0.26), 20, 9, 0.1, 0.065)
herb("Story_Bed_1", "Story_Bed", 34, (0.62, 0.46), 40, 36, 0.24, 0.085, 2)
herb("Story_Bed_2", "Story_Bed", 47, (0.5, 0.4), 30, 27, 0.21, 0.085, 2)
bpy.ops.export_scene.gltf(filepath=sys.argv[-1], export_format="GLB", export_yup=True, export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_materials="EXPORT")
