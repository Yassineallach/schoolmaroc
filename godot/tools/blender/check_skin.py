"""Checks a costume skin: mesh health, then every frame of every clip for hands cutting into the body,
anything sinking below the floor, floor contact and closed loops.

    blender -b <skin.blend> --python tools/blender/check_skin.py [-- clip ...]
"""
import os
import sys

import bmesh
import bpy
import numpy as np
from mathutils.bvhtree import BVHTree

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from dino_skin import on_edge

sc = bpy.context.scene
arm = bpy.data.objects["MascotRig"]
parts = [o for o in bpy.data.objects if o.type == "MESH" and o.parent == arm]
only = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
fails = 0
for ob in parts:
    ob.modifiers["Subdivision"].show_viewport = False        # the light cage is enough, and fast
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    quads = all(len(f.verts) == 4 for f in bm.faces)
    good = all(len(e.link_faces) in (1, 2) and (len(e.link_faces) == 1 or e.is_contiguous) for e in bm.edges)
    loose = any(not v.link_faces for v in bm.verts)
    c = np.array([v.co[:] for v in bm.verts])
    nan = not np.isfinite(c).all()
    groups = np.array([sum(g.weight for g in v.groups) for v in ob.data.vertices])
    most = max(len([g for g in v.groups if g.weight > 0]) for v in ob.data.vertices)
    if not quads or not good or loose or nan or abs(groups - 1).max() > 1e-3 or most > 4:
        print("MESH", ob.name, "quads", quads, "clean edges", good, "loose", loose, "weights", groups.min(), groups.max(), most)
        fails += 1
print("MESH %d parts, %d vertices, %d quads, problems: %d" % (
    len(parts), sum(len(o.data.vertices) for o in parts), sum(len(o.data.polygons) for o in parts), fails))

shell = [bpy.data.objects[n] for n in ("Hood", "Belly")]
hands = [o for o in parts if o.name.startswith(("Arm.", "Claw."))]
sel = {}
for o in hands:
    ix = {g.index for g in o.vertex_groups if g.name.startswith("hand.")}
    sel[o.name] = np.array([v.index for v in o.data.vertices if sum(g.weight for g in v.groups if g.group in ix) > 0.5])
polys, n0 = [], 0                                             # hood and belly panel together form the body
for o in shell:
    polys += [tuple(v + n0 for v in p.vertices) for p in o.data.polygons if not on_edge(o, p)]
    n0 += len(o.data.vertices)


def coords():
    dg = bpy.context.evaluated_depsgraph_get()
    out = {}
    for o in parts:
        ev = o.evaluated_get(dg).data
        c = np.empty(len(ev.vertices) * 3)
        ev.vertices.foreach_get("co", c)
        out[o.name] = c.reshape(-1, 3)
    return out


def depth(co):
    worst = 9.0
    bvh = BVHTree.FromPolygons([tuple(c) for o in shell for c in co[o.name]], polys)
    for o in hands:
        for p in co[o.name][sel[o.name]]:
            loc, nrm, _, dist = bvh.find_nearest(p, 0.15)
            if loc is not None:
                worst = min(worst, dist if (p - np.array(loc)) @ np.array(nrm) >= 0 else -dist)
    return worst


print("REST hand gap %.3f m, height %.3f m" % (depth(coords()), max(c[:, 2].max() for c in coords().values())))
for act in bpy.data.actions:
    if only and act.name not in only:
        continue
    arm.animation_data.action = act
    if act.slots:
        arm.animation_data.action_slot = act.slots[0]
    f0, f1 = (int(x) for x in act.frame_range)
    gap, low, who, first = [], [], [], None
    for f in range(f0, f1 + 1):
        sc.frame_set(f)
        co = coords()
        gap.append(depth(co))
        k = min(co, key=lambda n: co[n][:, 2].min())
        low.append(co[k][:, 2].min())
        who.append(k)
        allc = np.concatenate(list(co.values()))
        first = allc if first is None else first
    seam = np.abs(allc - first).max() if act["loop"] else 0.0
    ok = min(gap) > -0.010 and min(low) > -0.003 and seam < 1e-4
    fails += not ok
    print("CLIP %-11s %3d frames  hand gap %+.3f (frame %d)  lowest %+.3f..%+.3f touching %s  loop error %.5f  %s" % (
        act.name, f1 - f0 + 1, min(gap), int(np.argmin(gap)), min(low), max(low), ",".join(sorted(set(who))[:5]), seam, "ok" if ok else "CHECK"))
print("RESULT", "PASS" if not fails else "%d to look at" % fails)
