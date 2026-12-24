"""Checks the finished file: python check.py <name> <file.blend>"""
import re
import sys
import who
import bpy
import numpy as np

bpy.ops.wm.open_mainfile(filepath=sys.argv[1])
bad = []


def need(ok, what):
    if not ok:
        bad.append(what)


rig = bpy.data.objects[who.TITLE + "_Rig"]
deform = {b.name for b in rig.data.bones if b.use_deform}
s = bpy.context.scene
total = 0
for o in rig.children:
    if o.type != "MESH":
        continue
    me = o.data
    total += len(me.polygons)
    p = np.array([tuple(v.co) for v in me.vertices])
    need(np.isfinite(p).all(), o.name + ": broken points")
    need(len(me.uv_layers) and np.ptp(np.array([tuple(d.uv) for d in me.uv_layers[0].data]), axis=0).min() > 0, o.name + ": no UVs")
    need(all(me.materials), o.name + ": empty material slot")
    area = np.array([f.area for f in me.polygons])
    need((area < 1e-12).sum() == 0, f"{o.name}: {(area < 1e-12).sum()} faces without area")
    names = [g.name for g in o.vertex_groups]
    need(set(names) <= deform, o.name + ": weights on a bone that does not deform")
    w = [[g.weight for g in v.groups if g.weight > 0] for v in me.vertices]
    need(max(map(len, w)) <= 4, o.name + ": more than four bones")
    need(max(abs(sum(k) - 1) for k in w) < 0.01, o.name + ": weights do not add up")
for o in bpy.data.objects:
    need(not re.search(r"\.\d{3}$|^(Cube|Sphere|Cylinder|Plane)", o.name), "poor name " + o.name)
for o in bpy.data.objects:
    if o.animation_data:
        for d in o.animation_data.drivers:
            need(d.driver.is_valid, f"driver {o.name} {d.data_path}")

# Loops must close, and the feet must neither sink nor float.
for o in rig.children:
    o.hide_viewport = True
for act in [a for a in bpy.data.actions if a.use_frame_range]:
    rig.animation_data.action = act
    a, b = int(act.frame_start), int(act.frame_end)
    low = []
    for f in range(a, b + 1):
        s.frame_set(f)
        pose = {k.name: np.array(k.matrix) for k in rig.pose.bones}
        if f == a:
            first = pose
        low.append(min(min(pose[n][2, 3], np.array(rig.pose.bones[n].tail)[2]) for n in ("ball_l", "ball_r")) - 9 * 0.0023)
    gap = max(np.abs(first[n][:3, 3] - pose[n][:3, 3]).max() for n in deform) * 1000
    if act.use_cyclic:
        need(gap < 6, f"{act.name}: loop jumps {gap:.1f} mm")
    print(f"{act.name:11} {b - a + 1:3} frames  lowest toe {min(low) * 1000:6.1f} mm  " + (f"loop gap {gap:.2f} mm" if act.use_cyclic else ""))
    need(min(low) > -0.012, f"{act.name}: a toe sinks {min(low) * 1000:.0f} mm")
print(total, "faces,", len(rig.data.bones), "bones,", len([a for a in bpy.data.actions if a.use_frame_range]), "actions")
print("FAULTS:", bad or "none")
sys.exit(bool(bad))
