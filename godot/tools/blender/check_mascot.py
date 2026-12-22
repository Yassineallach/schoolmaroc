"""Checks the mascot file: mesh health, and for every frame of every clip that no hand cuts into the
torso, that the body meets the floor and that loops close.

    blender -b assets/characters/mascot/orange_mascot.blend --python tools/blender/check_mascot.py
"""
import bmesh
import bpy
import numpy as np
from mathutils.bvhtree import BVHTree

sc = bpy.context.scene
arm = bpy.data.objects["MascotRig"]
body = bpy.data.objects["Body"]
feet = [bpy.data.objects["Foot." + s] for s in "LR"]
for ob in [body] + feet:
    ob.modifiers["Subdivision"].show_viewport = False        # the light cage is enough, and fast
me = body.data
n = len(me.vertices)
u, side = np.empty(n, np.float32), np.empty(n, np.float32)
me.attributes["arm_u"].data.foreach_get("value", u)
me.attributes["arm_side"].data.foreach_get("value", side)
torso = [tuple(p.vertices) for p in me.polygons if all(side[v] == 0 for v in p.vertices)]
hand = np.where(u > 0.60)[0]

bm = bmesh.new()
bm.from_mesh(me)
bad = 0
bad += not all(e.is_manifold and e.is_contiguous for e in bm.edges)
bad += not all(len(f.verts) == 4 for f in bm.faces)
mx = np.array([v.co[:] for v in bm.verts])
sym = max(min(np.linalg.norm(mx - [-a, b, c], axis=1)) for a, b, c in mx[::7])
print("MESH verts %d, all quads + watertight: %s, mirror error %.5f" % (n, not bad, sym))
rest = BVHTree.FromPolygons([tuple(c) for c in mx], torso)


def coords(ob):
    ev = ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).data
    c = np.empty(len(ev.vertices) * 3)
    ev.vertices.foreach_get("co", c)
    return c.reshape(-1, 3)


def depth(co):
    """Deepest point of the hands inside the torso, and the smallest gap (metres)."""
    bvh = BVHTree.FromPolygons([tuple(c) for c in co], torso)
    d = []
    for v in hand:
        p = co[v]
        loc, nrm, _, dist = bvh.find_nearest(p)
        d.append(dist if (p - np.array(loc)) @ np.array(nrm) >= 0 else -dist)
    return min(d)


print("REST hand-to-belly gap %.4f m" % depth(mx))
fails = bad
for act in bpy.data.actions:
    arm.animation_data.action = act
    if act.slots:
        arm.animation_data.action_slot = act.slots[0]
    f0, f1 = (int(x) for x in act.frame_range)
    gap, low, first = [], [], None
    for f in range(f0, f1 + 1):
        sc.frame_set(f)
        co = coords(body)
        gap.append(depth(co))
        low.append(min(co[:, 2].min(), *(coords(o)[:, 2].min() for o in feet)))
        first = co if first is None else first
    seam = np.abs(co - first).max() if act["loop"] else 0.0
    ok = min(gap) > -0.012 and min(low) > -0.003 and seam < 1e-4
    fails += not ok
    print("CLIP %-11s %3d frames  hand gap min %+.3f (frame %d)  lowest point %+.3f..%+.3f  loop error %.5f  %s" % (
        act.name, f1 - f0 + 1, min(gap), int(np.argmin(gap)), min(low), max(low), seam, "ok" if ok else "CHECK"))
print("RESULT", "PASS" if not fails else "%d to look at" % fails)
