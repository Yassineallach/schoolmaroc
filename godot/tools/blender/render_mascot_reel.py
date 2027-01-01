"""Renders the frames of the animation preview.

blender -b assets/characters/mascot/orange_mascot.blend --python tools/blender/render_mascot_reel.py -- <out_dir> [clip ...]

Works for the skins too. "Turntable" is the Idle clip with the camera going once round the character.
"""
import math
import os
import sys

import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import orange_mascot as om

argv = sys.argv[sys.argv.index("--") + 1:]
out, clips = argv[0], argv[1:] or [a.name for a in bpy.data.actions]
sc = om.render_setup(int(os.environ.get("RES", "540")), int(os.environ.get("SAMPLES", "14")))
sc.cycles.max_bounces = 2
sc.cycles.denoising_quality = "FAST"
for m in bpy.data.materials:                                    # preview speed
    b = m.node_tree.nodes.get("Principled BSDF") if m.use_nodes else None
    if b:
        b.inputs["Subsurface Weight"].default_value = 0
    for n in m.node_tree.nodes if m.use_nodes else ():
        if n.type == "AMBIENT_OCCLUSION":
            n.samples = 3
tall = max((ob.matrix_world @ Vector(c)).z for ob in bpy.data.objects if ob.type == "MESH" and ob.parent and ob.parent.type == "ARMATURE"
           for c in ob.bound_box)
sc.render.use_persistent_data = True
arm, cam = bpy.data.objects["MascotRig"], bpy.data.objects["CAM_Presentation"]
for ob in bpy.data.objects:
    for m in ob.modifiers:
        if m.type == "SUBSURF":
            m.render_levels = 2
sc.camera = cam
view = Vector((0.42, -1.0, 0.12))
om.orient_studio(view)
aim = dict(dist=8.2 * max(1.0, tall * 0.93), target=(0, 0, 0.70 * max(1.0, tall * 0.93)))
om.aim(cam, view, **aim)
for c in clips:
    act = bpy.data.actions["Idle" if c == "Turntable" else c]
    arm.animation_data.action = act
    if act.slots:
        arm.animation_data.action_slot = act.slots[0]
    f0, f1 = (int(x) for x in act.frame_range)
    for f in range(f0, f1 + (0 if act["loop"] else 1)):
        path = os.path.join(out, "%s_%03d.png" % (c, f))
        if not os.path.exists(path):
            sc.frame_set(f)
            if c == "Turntable":
                v = Matrix.Rotation(2 * math.pi * (f - f0) / (f1 - f0), 3, "Z") @ view
                om.orient_studio(v)
                om.aim(cam, v, **aim)
            sc.render.filepath = path
            bpy.ops.render.render(write_still=True)
