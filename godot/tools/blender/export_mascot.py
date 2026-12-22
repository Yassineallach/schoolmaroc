"""Exports the mascot to glTF binary in two levels of detail: one skinned mesh, two materials.

blender -b assets/characters/mascot/orange_mascot.blend --python tools/blender/export_mascot.py -- <out_dir>

  mascot_hq.glb      one subdivision level (menus, podium, close-ups)
  mascot_mobile.glb  the light cage itself (gameplay with many players on screen)
"""
import os
import sys

import bpy

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT = os.path.abspath(argv[0] if argv else os.path.dirname(bpy.data.filepath))
arm = bpy.data.objects["MascotRig"]
PARTS = ["Body", "Foot.L", "Foot.R", "Eye.L", "Eye.R"]

# clip lengths and loop flags travel with the file as custom data on the rig
arm["loops"] = ",".join(a.name for a in bpy.data.actions if a.get("loop"))

for lod, level in (("hq", 1), ("mobile", 0)):
    made = []
    for name in PARTS:
        src = bpy.data.objects[name]
        src.modifiers["Armature"].show_viewport = False
        m = src.modifiers["Subdivision"]
        m.show_viewport, m.levels = level > 0, max(1, level)
        dg = bpy.context.evaluated_depsgraph_get()
        me = bpy.data.meshes.new_from_object(src.evaluated_get(dg), preserve_all_data_layers=True, depsgraph=dg)
        for at in ("arm_u", "arm_side"):
            if at in me.attributes:
                me.attributes.remove(me.attributes[at])
        ob = bpy.data.objects.new("tmp_" + name, me)
        bpy.context.scene.collection.objects.link(ob)
        for g in src.vertex_groups:
            ob.vertex_groups.new(name=g.name)
        made.append(ob)
    bpy.ops.object.select_all(action="DESELECT")
    for ob in made:
        ob.select_set(True)
    bpy.context.view_layer.objects.active = made[0]
    bpy.ops.object.join()
    ob = made[0]
    ob.name = ob.data.name = "Mascot"
    ob.parent = arm
    ob.modifiers.new("Armature", "ARMATURE").object = arm
    arm.select_set(True)
    path = os.path.join(OUT, "mascot_%s.glb" % lod)
    bpy.ops.export_scene.gltf(
        filepath=path, export_format="GLB", use_selection=True, export_yup=True, export_apply=False,
        export_texcoords=False, export_normals=True, export_materials="EXPORT", export_skins=True,
        export_all_influences=False, export_morph=False, export_animations=True,
        export_animation_mode="ACTIONS", export_force_sampling=True, export_frame_step=1,
        export_optimize_animation_size=True, export_def_bones=False, export_extras=True)
    ob.data.calc_loop_triangles()
    print("EXPORTED %s  %d triangles  %.2f MB" % (path, len(ob.data.loop_triangles), os.path.getsize(path) / 1e6))
    bpy.data.objects.remove(ob, do_unlink=True)
