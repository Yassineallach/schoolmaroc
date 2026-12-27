#!/usr/bin/env python3
"""Builds the clouds round the islands with Blender's Python module.

Each is a heap of round lumps with a flat foot, two units wide. Vertex colour red is how open it lies to the sky.
Usage: clouds.py out.glb
"""
import math
import random
import sys

import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree

bpy.ops.wm.read_factory_settings(use_empty=True)
WHITE = bpy.data.materials.new("Cloud")


def heap(name, seed, wide, tall, deep, count, faces):
    """Large lumps in the middle, smaller ones towards the ends and on top."""
    rng = random.Random(seed)
    lumps = []
    for i in range(count):
        t = (i + 0.5) / count * 2 - 1
        full = 1 - t * t
        r = (0.16 + 0.24 * full) * rng.uniform(0.85, 1.15)
        lumps.append((Vector((t * wide * 0.84, rng.uniform(-0.4, 0.4) * deep * full, r * 0.55)), r))
        if full > 0.35:
            lumps.append((Vector((t * wide * 0.72 + rng.uniform(-0.1, 0.1), rng.uniform(-0.5, 0.5) * deep, tall * full * rng.uniform(0.45, 0.8))), r * rng.uniform(0.7, 0.95)))
    for c, r in list(lumps):
        for _ in range(7):
            way = Vector((rng.gauss(0, 1), rng.gauss(0, 1), abs(rng.gauss(0.3, 1)))).normalized()
            lumps.append((c + way * r * 0.88, r * rng.uniform(0.26, 0.46)))
    for c, r in lumps:
        bpy.ops.mesh.primitive_uv_sphere_add(segments=20, ring_count=12, radius=r, location=c)
        bpy.context.object.select_set(True)
        bpy.context.object["lump"] = True
    parts = [o for o in bpy.data.objects if o.get("lump")]
    for o in parts:
        o.select_set(True)
    bpy.ops.object.join()
    ob = bpy.context.object
    ob.name = ob.data.name = name
    del ob["lump"]
    bpy.ops.object.transform_apply()
    ob.data.remesh_voxel_size = 0.022
    bpy.ops.object.voxel_remesh()
    soft = ob.modifiers.new("soft", "SMOOTH")
    soft.factor, soft.iterations = 0.5, 3
    bpy.ops.object.modifier_apply(modifier="soft")
    for v in ob.data.vertices:
        if v.co.z < 0.05:
            v.co.z = 0.05 + (v.co.z - 0.05) * 0.3
    less = ob.modifiers.new("less", "DECIMATE")
    less.ratio = faces / (len(ob.data.polygons) * 2)
    bpy.ops.object.modifier_apply(modifier="less")
    me = ob.data
    me.update()
    tree = BVHTree.FromPolygons([v.co for v in me.vertices], [p.vertices for p in me.polygons])
    ways = [Vector((math.sqrt(1 - z * z) * math.cos(a), math.sqrt(1 - z * z) * math.sin(a), z)) for z, a in (((i + 0.5) / 40 * 1.3 - 0.3, i * 2.4) for i in range(40))]
    open_ = []
    for v in me.vertices:
        seen = [w for w in ways if w.dot(v.normal) > 0]
        free = sum(tree.ray_cast(v.co + v.normal * 0.01, w, 0.8)[0] is None for w in seen)
        open_.append(free / max(1, len(ways) * 0.62))
    layer = me.color_attributes.new("Color", "FLOAT_COLOR", "CORNER")
    for l in me.loops:
        k = min(1.0, open_[l.vertex_index])
        layer.data[l.index].color = (k, k, k, 1)
    for p in me.polygons:
        p.use_smooth = True
    me.materials.clear()
    me.materials.append(WHITE)
    for o in bpy.data.objects:
        o.select_set(False)
    print(name, len(me.polygons))


heap("Cloud_1", 3, 1.0, 0.85, 0.5, 5, 1200)
heap("Cloud_2", 8, 1.0, 0.55, 0.45, 6, 1100)
heap("Cloud_3", 21, 1.0, 1.15, 0.6, 5, 1300)
heap("Cloud_4", 34, 1.0, 0.36, 0.4, 7, 1000)
bpy.ops.export_scene.gltf(filepath=sys.argv[-1], export_format="GLB", export_yup=True, export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_materials="EXPORT", export_texcoords=False)
