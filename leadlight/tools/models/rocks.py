#!/usr/bin/env python3
"""Builds the rocks of the islands with Blender's Python module: large chiselled blocks with worn edges.

Every rock is put together from stacked blocks, melted into one body, and thinned out twice: "_Rich" is for a close look.
Vertex colour: red is how open a spot lies, green how much of an edge it is, blue how close below a ledge, where turf hangs over.
Usage: rocks.py out.glb
"""
import math
import random
import sys

import bpy
import bmesh  # only there once bpy is loaded
from mathutils import Vector, noise
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree

bpy.ops.wm.read_factory_settings(use_empty=True)
ROCK = bpy.data.materials.new("Story_Rock")
SLAB = bpy.data.materials.new("Story_Slab")
SKY = [Vector((math.sqrt(1 - z * z) * math.cos(a), math.sqrt(1 - z * z) * math.sin(a), z)) for z, a in ((1 - 1.5 * (k + 0.5) / 48, k * 2.39996) for k in range(48))]


def cut(bm, n, reach):
    """Slices off what lies past a plane, "reach" below the farthest corner."""
    n = n.normalized()
    at = n * (max(n.dot(v.co) for v in bm.verts) - reach)
    g = bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=at, plane_no=n, clear_outer=True)
    rim = [e for e in g["geom_cut"] if isinstance(e, bmesh.types.BMEdge)]
    if len(rim) > 2:
        bmesh.ops.contextual_create(bm, geom=rim)


def block(r, at, size, foot=0.96, lean=(0, 0), chips=3, tilt=0.16):
    """One block with uneven sides. "at" is the middle of its foot, "foot" how wide that is next to its top."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    slant = Vector((r.uniform(-tilt, tilt), r.uniform(-tilt, tilt)))
    for v in bm.verts:
        up = v.co.z + 0.5
        k = foot + (1 - foot) * up
        x, y = v.co.x * size[0] * k, v.co.y * size[1] * k
        v.co = Vector((x + r.uniform(-1, 1) * 0.05 * size[0] - lean[0] * (1 - up), y + r.uniform(-1, 1) * 0.05 * size[1] - lean[1] * (1 - up), up * size[2]))
        if up > 0.5:
            v.co.z += x * slant.x + y * slant.y
    # Two or three corners are gone from top to bottom, and a few more at the top.
    small = min(size[0], size[1])
    for a in r.sample((45, 135, 225, 315), 3):
        a = math.radians(a + r.uniform(-14, 14))
        cut(bm, Vector((math.cos(a), math.sin(a), r.uniform(-0.12, 0.12))), r.uniform(0.1, 0.24) * small)
    for _ in range(chips):
        a = r.uniform(0, math.tau)
        cut(bm, Vector((math.cos(a), math.sin(a), r.uniform(0.5, 1.3))), r.uniform(0.06, 0.16) * small)
    for v in bm.verts:
        v.co += Vector(at)
    return bm


def column(r, x, y, wide, deep, top, foot, parts, wedge=0.42):
    """Blocks on top of each other. Each stands back a little from the one below or above, and the last one narrows to a wedge."""
    out = []
    ends = [top]
    for k in range(1, parts):
        ends.append(top + (foot - top) * (k / parts + r.uniform(-0.09, 0.09)))
    ends.append(foot)
    size = 1.0
    for k in range(parts):
        hi, lo = ends[k], ends[k + 1]
        last = k == parts - 1
        out.append(block(r, (x + r.uniform(-0.07, 0.07) * wide, y + r.uniform(-0.05, 0.05) * deep, lo - 0.05), (wide * size, deep * size, hi - lo + 0.1),
                wedge if last and parts > 1 else 0.93, (r.uniform(-0.12, 0.12) * wide, -0.16 * deep if last and wedge < 0.9 else 0), 2 if k else 3))
        size *= r.uniform(0.84, 1.0) if wedge < 0.9 else r.uniform(0.97, 1.07)
    return out


def melt(name, blocks, near, scale, back=False, turf=False, voxel=0.05, edge=1, standing=True):
    """Joins the blocks, wears their edges round and saves the body at two sizes, in units of "scale" and one unit high."""
    bm = bmesh.new()
    for b in blocks:
        me = bpy.data.meshes.new("part")
        b.to_mesh(me)
        b.free()
        bm.from_mesh(me)
    me = bpy.data.meshes.new("body")
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new("body", me)
    bpy.context.collection.objects.link(ob)
    bpy.context.view_layer.objects.active = ob
    me.remesh_voxel_size = voxel
    bpy.ops.object.voxel_remesh()
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    for _ in range(edge):
        bmesh.ops.smooth_vert(bm, verts=bm.verts, factor=0.5, use_axis_x=True, use_axis_y=True, use_axis_z=True)
    bm.normal_update()
    # Broad dents and a few shallow steps, as a chisel leaves them.
    moves = []
    for v in bm.verts:
        p = v.co * 0.9 + Vector((len(name) * 3.1, sum(map(ord, name)) * 0.37, 0))
        near_, spots = noise.voronoi(p)
        cell = noise.cell_vector(spots[0] * 17.0)
        step = min(1.0, (near_[1] - near_[0]) / 0.08)
        moves.append(v.normal * (0.03 * noise.noise(p) + (cell.x - 0.5) * 0.11 * step))
    for v, by in zip(bm.verts, moves):
        v.co += by
    bmesh.ops.smooth_vert(bm, verts=bm.verts, factor=0.5, use_axis_x=True, use_axis_y=True, use_axis_z=True)
    bm.normal_update()
    tree = KDTree(len(bm.verts))
    bvh = BVHTree.FromBMesh(bm)
    low = min(v.co.z for v in bm.verts)
    tall = max(v.co.z for v in bm.verts) * 0.99
    dense = []
    for k, v in enumerate(bm.verts):
        ring = [e.other_vert(v).co for e in v.link_edges]
        bulge = v.normal.dot(v.co - sum(ring, Vector()) / len(ring)) / voxel
        dense.append((v.normal.copy(), bulge))
        tree.insert(v.co, k)
    tree.balance()
    ledges = [v.co.copy() for v in bm.verts if v.normal.z > 0.72] if turf else []
    ledge = KDTree(len(ledges))
    for k, p in enumerate(ledges):
        ledge.insert((p.x, p.y, 0), k)
    ledge.balance()
    bm.to_mesh(ob.data)
    bm.free()
    for suffix, tris in (("_Rich", near), ("", near // 4)):
        thin = ob.modifiers.new("thin", "DECIMATE")
        thin.ratio = tris * (1.3 if back else 1.0) / (len(ob.data.polygons) * 2)
        bpy.context.view_layer.update()
        done = bmesh.new()
        done.from_mesh(ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh())
        ob.modifiers.clear()
        bmesh.ops.triangulate(done, faces=done.faces)
        done.normal_update()
        if back:
            deepest = max(v.co.y for v in done.verts)
            bmesh.ops.delete(done, geom=[f for f in done.faces if f.normal.y > 0.7 and f.calc_center_median().y > deepest - 0.6], context="FACES")
        if standing:
            bmesh.ops.delete(done, geom=[f for f in done.faces if f.normal.z < -0.8 and f.calc_center_median().z < low + 0.15], context="FACES")
        done.verts.index_update()
        layer = done.loops.layers.float_color.new("Color")
        lit, tone = {}, {}
        for v in done.verts:
            by = [(dense[k], 1.0 / (d + 0.02)) for _, k, d in tree.find_n(v.co, 5)]
            n = sum((n * w for (n, _), w in by), Vector()).normalized()
            seen = [w for w in SKY if w.dot(n) > 0.05]
            free = sum(bvh.ray_cast(v.co + n * 0.06, w, 1.6)[0] is None for w in seen) / max(1, len(seen))
            facing = 0.72 + 0.28 * min(1.0, max(0.0, n.z + 0.6))
            worn = max(d[1] for d, _ in by)
            drops = [ledges[k].z - v.co.z for _, k, _ in ledge.find_range((v.co.x, v.co.y, 0), 0.24) if ledges[k].z > v.co.z - 0.06] if ledges else []
            hang = max(0.0, 1.0 - max(0.0, min(drops)) / 0.55) if drops else 0.0
            tone[v.index] = (min(1.0, (0.25 + 0.75 * free) * facing), max(0.0, min(1.0, (worn - 0.05) / 0.22)), hang * (0.45 + 0.55 * v.co.z / tall))
            lit[v.index] = Vector((n.x * scale[0], n.y * scale[1], n.z * tall)).normalized()
        for f in done.faces:
            f.smooth = True
            for l in f.loops:
                l[layer] = (*tone[l.vert.index], 1)
        for v in done.verts:
            v.co = Vector((v.co.x / scale[0], v.co.y / scale[1], v.co.z / tall))
        out = bpy.data.meshes.new(name + suffix)
        done.to_mesh(out)
        done.free()
        out.validate()
        out.materials.append(ROCK)
        out.color_attributes.active_color_index = 0
        out.color_attributes.render_color_index = 0
        out.normals_split_custom_set([tuple(lit[l.vertex_index]) for l in out.loops])
        bpy.context.collection.objects.link(bpy.data.objects.new(name + suffix, out))
        print(name + suffix, len(out.polygons), ["%.2f..%.2f" % (min(v.co[i] for v in out.vertices), max(v.co[i] for v in out.vertices)) for i in range(3)])
    bpy.data.objects.remove(ob)


def hew(name, bm, worn, mat):
    """A small stone in a few flat faces with worn edges."""
    bmesh.ops.bevel(bm, geom=bm.edges[:], offset=worn, segments=1, affect="EDGES", clamp_overlap=True)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bm.normal_update()
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.normal.z < -0.3], context="FACES")
    layer = bm.loops.layers.float_color.new("Color")
    tall = max(v.co.z for v in bm.verts)
    for f in bm.faces:
        edge = 0.1 < f.normal.z < 0.93 and f.calc_area() < worn * 1.2
        for l in f.loops:
            l[layer] = (0.55 + 0.45 * min(1.0, max(0.0, l.vert.co.z / tall)), 0.9 if edge else 0.1, 0, 1)
    out = bpy.data.meshes.new(name)
    bm.to_mesh(out)
    bm.free()
    out.validate()
    out.materials.append(mat)
    out.color_attributes.active_color_index = 0
    out.color_attributes.render_color_index = 0
    bpy.context.collection.objects.link(bpy.data.objects.new(name, out))
    print(name, len(out.polygons))


# Columns that hang from a rim or lean on a wall: place, width, depth, top, foot, number of blocks. In metres, 3.2 wide and 4.4 high.
CRAGS = {
    "Story_Crag_1": (2, [(-0.55, -0.1, 1.9, 2.0, 4.4, 0.2, 3), (0.85, 0.1, 1.5, 1.7, 3.9, 1.3, 2)]),
    "Story_Crag_2": (9, [(0.5, -0.15, 1.8, 2.1, 4.4, 0.0, 3), (-0.85, 0.15, 1.5, 1.6, 4.0, 1.7, 2)]),
    "Story_Crag_3": (17, [(-0.95, 0.1, 1.3, 1.7, 4.2, 1.0, 2), (0.15, -0.25, 1.4, 2.0, 4.4, 0.0, 3), (1.1, 0.15, 1.1, 1.5, 3.7, 1.9, 2)]),
    "Story_Crag_4": (23, [(0.0, 0.0, 2.9, 2.0, 4.4, 1.3, 2)]),
    "Story_Crag_5": (31, [(-0.4, 0.0, 2.2, 1.8, 4.4, 0.9, 2), (0.9, -0.2, 1.3, 1.9, 3.5, 0.0, 3)]),
    "Story_Crag_6": (47, [(0.7, 0.1, 1.7, 1.7, 4.4, 0.7, 3), (-0.6, -0.1, 1.9, 1.9, 4.1, 0.4, 2)]),
}
# The same for walls: they reach the ground without narrowing, and leave no gaps.
WALLS = {
    "Story_Wall_1": (3, [(-0.75, 0.0, 1.9, 1.8, 4.4, -0.1, 3), (0.8, 0.15, 1.8, 1.8, 4.25, -0.1, 2)]),
    "Story_Wall_2": (14, [(-1.1, 0.15, 1.3, 1.8, 4.2, -0.1, 2), (0.0, -0.05, 1.4, 1.9, 4.4, -0.1, 3), (1.1, 0.1, 1.3, 1.8, 4.3, -0.1, 3)]),
    "Story_Wall_3": (27, [(-0.35, 0.0, 2.6, 1.8, 4.4, -0.1, 3), (1.1, 0.2, 1.2, 1.8, 4.1, -0.1, 2)]),
}
for name, (seed, parts) in WALLS.items():
    r = random.Random(seed)
    melt(name, [b for x, y, w, d, top, foot, n in parts for b in column(r, x, y, w, d, top, foot, n, 0.98)], 440, (3.2, 2.2), True, True, 0.06, standing=False)
for name, (seed, parts) in CRAGS.items():
    r = random.Random(seed)
    # The front lies at about -0.5 and the back a little behind the wall.
    melt(name, [b for x, y, w, d, top, foot, n in parts for b in column(r, x, y, w, d, top, foot, n)], 440, (3.2, 2.2), True, True, 0.06, standing=False)
for name, seed, size, tall in (("Story_Block_1", 3, (0.6, 0.54), 3.4), ("Story_Block_2", 11, (0.62, 0.5), 3.4), ("Story_Block_3", 21, (0.54, 0.58), 3.4)):
    r = random.Random(seed)
    w, d = size[0] * 3.6, size[1] * 3.6
    parts = [block(r, (0, 0, 0), (w, d, tall * (0.86 if seed == 11 else 1.0)), 1.08, chips=4)]
    if seed == 11:
        parts.append(block(r, (0.12, -0.05, tall * 0.8), (w * 0.8, d * 0.82, tall * 0.2), 1.0, chips=3))
    melt(name, parts, 420, (3.6, 3.6), voxel=0.06, edge=2)
for name, seed, size, more in (("Story_Stone_1", 31, (1.6, 1.0), None), ("Story_Stone_2", 44, (1.15, 0.9), None), ("Story_Stone_3", 52, (1.5, 1.15), (0.75, 0.2, 0.75, 0.8, 0.62))):
    r = random.Random(seed)
    parts = [block(r, (0, 0, 0), (size[0] * 1.6, size[1] * 1.6, 1.6), 1.12, chips=4, tilt=0.12)]
    if more:
        parts.append(block(r, (more[0] * 1.6, more[1] * 1.6, 0), (more[2] * 1.6, more[3] * 1.6, more[4] * 1.6), 1.1, chips=3))
    melt(name, parts, 260, (1.6, 1.6), voxel=0.05, edge=2)
# Slabs that lie in the paths, one metre long, and the small stones beside them.
for k, (seed, w, d) in enumerate(((5, 1.0, 0.66), (12, 0.86, 0.72), (28, 1.0, 0.5))):
    r = random.Random(seed)
    hew("Story_Slab_%d" % (k + 1), block(r, (0, 0, 0), (w, d, 0.13), 1.06, chips=0, tilt=0.03), 0.026, SLAB)
for k, (seed, w, d, t) in enumerate(((7, 1.0, 0.7, 0.62), (19, 0.9, 0.8, 0.5), (33, 1.0, 0.56, 0.78))):
    r = random.Random(seed)
    hew("Story_Chip_%d" % (k + 1), block(r, (0, 0, 0), (w, d, t), 1.12, chips=2, tilt=0.3), 0.06, ROCK)
bpy.ops.export_scene.gltf(filepath=sys.argv[-1], export_format="GLB", export_yup=True, export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_materials="EXPORT")
