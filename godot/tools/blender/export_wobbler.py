"""Exports the Wobbler to glTF binary in two levels of detail.

blender -b assets/characters/wobbler/wobbler.blend --python tools/blender/export_wobbler.py -- <out_dir>

  wobbler_hq.glb      subdivision level 2 (menus, podium, close-ups)
  wobbler_mobile.glb  subdivision level 1 (gameplay with 32 on screen)
"""
import os
import sys

import bpy

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT = os.path.abspath(argv[0] if argv else os.path.join(os.path.dirname(bpy.data.filepath)))
# subdivision level per part and LOD: the body silhouette gets the most, small or
# fast-moving parts the least. Mobile ~6-8k triangles per character with an outfit.
LODS = {
    "hq": {"Body": 2, "Arm": 2, "Hand": 1, "Leg": 1, "Eye": 1, "*": 1},
    "mobile": {"Body": 1, "Arm": 1, "Hand": 0, "Leg": 0, "Eye": 0, "*": 0},
}


def level_for(name, table):
    for k, v in table.items():
        if k != "*" and name.startswith(k):
            return v
    return table["*"]


for lod, table in LODS.items():
    for ob in bpy.data.objects:
        for m in ob.modifiers:
            if m.type == "SUBSURF":
                lv = level_for(ob.name, table)
                m.levels = lv
                m.render_levels = lv
                m.show_viewport = lv > 0
    path = os.path.join(OUT, "wobbler_%s.glb" % lod)
    bpy.ops.export_scene.gltf(
        filepath=path,
        export_format="GLB",
        export_apply=True,
        export_yup=True,
        export_texcoords=True,
        export_normals=True,
        export_tangents=False,
        export_materials="EXPORT",
        export_image_format="AUTO",
        export_vertex_color="ACTIVE",
        export_skins=True,
        export_all_influences=False,
        export_morph=True,
        export_morph_normal=True,
        export_animations=True,
        export_animation_mode="ACTIONS",
        export_force_sampling=True,
        export_frame_step=1,
        export_optimize_animation_size=True,
        export_def_bones=True,
        export_extras=True,
        use_visible=False,
        use_renderable=False,
    )
    print("EXPORTED", path, os.path.getsize(path))
