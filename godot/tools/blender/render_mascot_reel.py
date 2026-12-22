"""Renders the frames of the animation preview.

blender -b assets/characters/mascot/orange_mascot.blend --python tools/blender/render_mascot_reel.py -- <out_dir> [clip ...]
"""
import os
import sys

import bpy
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import orange_mascot as om

argv = sys.argv[sys.argv.index("--") + 1:]
out, clips = argv[0], argv[1:] or [a.name for a in bpy.data.actions]
sc = om.render_setup(int(os.environ.get("RES", "540")), int(os.environ.get("SAMPLES", "14")))
sc.cycles.max_bounces = 2
sc.cycles.denoising_quality = "FAST"
bpy.data.materials["MAT_Orange"].node_tree.nodes["Principled BSDF"].inputs["Subsurface Weight"].default_value = 0  # preview speed
sc.render.use_persistent_data = True
arm, cam = bpy.data.objects["MascotRig"], bpy.data.objects["CAM_Presentation"]
for ob in bpy.data.objects:
    for m in ob.modifiers:
        if m.type == "SUBSURF":
            m.render_levels = 2
sc.camera = cam
view = Vector((0.42, -1.0, 0.12))
om.orient_studio(view)
om.aim(cam, view, dist=8.2, target=(0, 0, 0.70))
for c in clips:
    act = bpy.data.actions[c]
    arm.animation_data.action = act
    if act.slots:
        arm.animation_data.action_slot = act.slots[0]
    f0, f1 = (int(x) for x in act.frame_range)
    for f in range(f0, f1 + (0 if act["loop"] else 1)):
        path = os.path.join(out, "%s_%03d.png" % (c, f))
        if not os.path.exists(path):
            sc.frame_set(f)
            sc.render.filepath = path
            bpy.ops.render.render(write_still=True)
