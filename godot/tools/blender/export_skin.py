"""Exports a costume skin to glTF binary in two levels of detail: one skinned mesh, one 2k picture, two materials.

blender -b <skin.blend> --python tools/blender/export_skin.py -- <out_dir> <name>

  <name>_hq.glb      one subdivision level (menus, podium, close-ups)
  <name>_mobile.glb  light cage, small round parts simplified (gameplay with many players on screen)
"""
import os
import sys

import bmesh
import bpy
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from mathutils.bvhtree import BVHTree

import dino_skin as ds
from dino_skin import SWATCH

argv = sys.argv[sys.argv.index("--") + 1:]
OUT, NAME = os.path.abspath(argv[0]), argv[1]
arm = bpy.data.objects["MascotRig"]
parts = sorted((o for o in bpy.data.objects if o.type == "MESH" and o.parent == arm), key=lambda o: o.name)
arm["loops"] = ",".join(a.name for a in bpy.data.actions if a.get("loop"))
LIGHT = {"Toe.": 0.36, "Claw.": 0.40, "Tooth.": 0.36, "Spike.": 0.45, "Foot.": 0.55, "Arm.": 0.70,
         "Eye.": 0.60, "Face": 0.50}                                # mobile: share of the cage kept, the rest stay whole
GLOSSY = {"MAT_EyeBlack"}

atlas = bpy.data.materials["MAT_DinoGreen"].copy()
atlas.name = "SkinAtlas"
gloss = atlas.copy()
gloss.name = "SkinAtlasGloss"
for m, rough, spec in ((atlas, 0.62, 0.25), (gloss, 0.30, 0.5)):
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Roughness"].default_value, b.inputs["Specular IOR Level"].default_value = rough, spec
    b.inputs["Subsurface Weight"].default_value = 0.0


# How far a light part stands outside the smooth surface (0 = its points lie on it, 1 = the raw cage). Flat faces cut
# corners, so covers stand a little proud and what they cover lies exactly on or inside the surface.
PROUD = {"Tooth.": 0.0, "DinoEye": 0.0, "DinoPupil": 0.3, "DinoGlint": 0.5, "DinoSocket": 0.6, "Hood": 0.30, "Belly": 0.35}


def fitted(src):
    """The points of the light cage, moved to the smooth surface."""
    m = src.modifiers["Subdivision"]
    keep, m.levels, m.show_viewport = m.levels, 3, True
    fine = src.evaluated_get(bpy.context.evaluated_depsgraph_get()).data
    co = np.empty(len(fine.vertices) * 3)
    fine.vertices.foreach_get("co", co)
    m.levels = keep
    n = len(src.data.vertices) * 3
    cage = np.empty(n)
    src.data.vertices.foreach_get("co", cage)
    k = next((v for p, v in PROUD.items() if src.name.startswith(p)), 0.30)
    co = co[:n] * (1 - k) + cage * k                                # subdivision keeps the cage points first
    if src.name == "Hood":                                          # tuck the hood under the belly panel
        co = co.reshape(-1, 3)
        bvh, rim = belly
        for i, v in enumerate(src.data.vertices):
            p = bvh.find_nearest(v.co)
            if p[3] is not None and p[3] < 12 * ds.S and np.linalg.norm(rim - np.array(p[0]), axis=1).min() > 3 * ds.S:
                co[i] -= np.array(v.normal) * 3.5 * ds.S
    return co.ravel()


def drop_hidden(name, me, belly):
    """Removes faces that can never be seen: under the belly panel, and ball or spike parts buried in the hood."""
    co = np.empty(len(me.vertices) * 3)
    me.vertices.foreach_get("co", co)
    co = co.reshape(-1, 3)
    if name == "Hood":
        bvh, rim = belly
        near = np.array([(bvh.find_nearest(c)[3] or 9) < 12 * ds.S for c in co])
        gone = near & (np.linalg.norm(co[:, None] - rim[None], axis=2).min(1) > 9 * ds.S)
    elif name.startswith(("DinoEye", "DinoSocket", "Spike.")):
        gone = ds.hood(np.stack([co[:, 0], -co[:, 1], co[:, 2]], 1) / ds.S) < -4
    else:
        return
    bm = bmesh.new()
    bm.from_mesh(me)
    bm.verts.ensure_lookup_table()
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if all(gone[v.index] for v in f.verts)], context="FACES")
    bm.to_mesh(me)
    bm.free()


panel = bpy.data.objects["Belly"]
bm = bmesh.new()
bm.from_mesh(panel.data)
belly = (BVHTree.FromBMesh(bm), np.array([v.co[:] for v in bm.verts if v.is_boundary]))
bm.free()
for lod, level in (("hq", 1), ("mobile", 0)):
    made = []
    for src in parts:
        src.modifiers["Armature"].show_viewport = False
        m = src.modifiers["Subdivision"]
        lv = level - (1 if level and src.name.startswith(("DinoGlint", "Tooth.", "Toe.", "Claw.")) else 0)
        m.show_viewport, m.levels = lv > 0, max(1, lv)
        dg = bpy.context.evaluated_depsgraph_get()
        me = bpy.data.meshes.new_from_object(src.evaluated_get(dg), preserve_all_data_layers=True, depsgraph=dg)
        if lv == 0:
            me.vertices.foreach_set("co", fitted(src))
        if lod == "mobile":
            drop_hidden(src.name, me, belly)
        ob = bpy.data.objects.new("tmp_" + src.name, me)
        bpy.context.scene.collection.objects.link(ob)
        for g in src.vertex_groups:
            ob.vertex_groups.new(name=g.name)
        names = [s.material.name for s in src.material_slots]
        keep = next((v for k, v in LIGHT.items() if src.name.startswith(k)), 1.0)
        if lod == "mobile" and keep < 1:
            dm = ob.modifiers.new("d", "DECIMATE")
            dm.decimate_type, dm.ratio = "COLLAPSE", keep
            dg = bpy.context.evaluated_depsgraph_get()
            me = bpy.data.meshes.new_from_object(ob.evaluated_get(dg), preserve_all_data_layers=True, depsgraph=dg)
            ob.modifiers.clear()
            ob.data = me
        no_uv = "UVMap" not in me.uv_layers
        if no_uv:
            me.uv_layers.new(name="UVMap")
        uv = me.uv_layers["UVMap"].data
        mats = [p.material_index for p in me.polygons]
        for p, k in zip(me.polygons, mats):
            nm = names[min(k, len(names) - 1)]
            if nm != "MAT_DinoGreen" or no_uv:                               # plain colour: point at its swatch
                c = ((SWATCH[nm] + 0.5) / 8, 0.12)
                for li in p.loop_indices:
                    uv[li].uv = c
        me.materials.clear()
        me.materials.append(atlas)
        me.materials.append(gloss)
        for p, k in zip(me.polygons, mats):
            p.material_index = int(names[min(k, len(names) - 1)] in GLOSSY)
        me.shade_smooth()
        if lod == "mobile" and os.environ.get("COUNT"):
            me.calc_loop_triangles()
            print("COUNT", src.name, len(me.loop_triangles))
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
    path = os.path.join(OUT, "%s_%s.glb" % (NAME, lod))
    bpy.ops.export_scene.gltf(
        filepath=path, export_format="GLB", use_selection=True, export_yup=True, export_apply=False,
        export_texcoords=True, export_normals=True, export_materials="EXPORT", export_image_format="AUTO",
        export_skins=True, export_all_influences=False, export_morph=False, export_animations=True,
        export_animation_mode="ACTIONS", export_force_sampling=True, export_frame_step=1,
        export_optimize_animation_size=True, export_def_bones=False, export_extras=True)
    ob.data.calc_loop_triangles()
    print("EXPORTED %s  %d triangles  %.2f MB" % (path, len(ob.data.loop_triangles), os.path.getsize(path) / 1e6))
    bpy.data.objects.remove(ob, do_unlink=True)
