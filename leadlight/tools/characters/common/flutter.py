"""Measures how much the loose cloth trembles: python flutter.py <name> <file.blend> [Action...]
For each action: the strongest jerk between frames in mm, its frame, and the gap where a loop closes."""
import sys
import who
import bpy
import numpy as np

LIMIT = 40  # more than this shows as a pop

bpy.ops.wm.open_mainfile(filepath=sys.argv[1])
s, rig = bpy.context.scene, bpy.data.objects[who.TITLE + "_Rig"]
loose = [o for o in rig.children if o.type == "MESH" and any(g.name.startswith(("cape", "skirt", "tail")) for g in o.vertex_groups)]
for o in bpy.data.objects:
    if o.type == "MESH":
        o.hide_viewport = o not in loose
        for m in o.modifiers:
            if m.type == "SUBSURF":
                m.show_viewport = False


def points(dg):
    m = np.array(rig.pose.bones["pelvis"].matrix.inverted())
    out = []
    for o in loose:
        e = o.evaluated_get(dg)
        me = e.to_mesh()
        c = np.empty(len(me.vertices) * 3, "f")
        me.vertices.foreach_get("co", c)
        e.to_mesh_clear()
        out.append(c.reshape(-1, 3)[::7] @ m[:3, :3].T + m[:3, 3])
    return out


bad = 0
for act in sorted((a for a in bpy.data.actions if a.use_frame_range), key=lambda a: a.name):
    if sys.argv[2:] and act.name not in sys.argv[2:]:
        continue
    rig.animation_data.action = act
    frames = []
    for f in range(int(act.frame_start), int(act.frame_end) + 1):
        s.frame_set(f)
        frames.append(points(bpy.context.evaluated_depsgraph_get()))
    worst, gap = (0, "", 0), 0
    for o, x in zip(loose, zip(*frames)):
        x = np.array(x) * 1000
        if act.use_cyclic:
            gap = max(gap, np.linalg.norm(x[0] - x[-1], axis=1).max())
            x = np.concatenate([x, x[1:3]])
        jerk = np.percentile(np.linalg.norm(x[2:] - 2 * x[1:-1] + x[:-2], axis=-1), 95, axis=1)
        worst = max(worst, (jerk.max(), o.name, int(jerk.argmax()) + 2))
    bad += worst[0] > LIMIT or gap > 6
    print("%-11s %5.1f mm %s at frame %d" % (act.name, *worst) + (", loop gap %.1f mm" % gap if act.use_cyclic else ""), flush=True)
print("FAULTS: %d" % bad)
sys.exit(bad > 0)
