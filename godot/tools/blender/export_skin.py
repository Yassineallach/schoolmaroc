"""Exports a costume skin to glTF binary in two levels of detail: one skinned mesh, one baked 2k picture, two materials.

blender -b <skin.blend> --python tools/blender/export_skin.py -- <out_dir> <name>

  <name>_hq.glb      menus, podium, close-ups
  <name>_mobile.glb  gameplay with many players on screen

Every part is unwrapped into one atlas. The painted colours and the contact shading (ambient occlusion) are baked into
it, so the game shows the same seams and soft shadows as the Blender render without any extra cost.
"""
import os
import sys

import bmesh
import bpy
import numpy as np
from mathutils.bvhtree import BVHTree

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import dino_skin as ds

argv = sys.argv[sys.argv.index("--") + 1:]
OUT, NAME = os.path.abspath(argv[0]), argv[1]
sc = bpy.context.scene
arm = bpy.data.objects["MascotRig"]
parts = sorted((o for o in bpy.data.objects if o.type == "MESH" and o.parent == arm), key=lambda o: o.name)
arm["loops"] = ",".join(a.name for a in bpy.data.actions if a.get("loop"))
arm.data.pose_position = "REST"
SMOOTH = ("Belly", "Foot.", "Face", "Eye.", "Tail", "DinoPupil", "DinoSocket", "Hood")       # HQ: one subdivision level
LIGHT = {"Toe.": 0.34, "Claw.": 0.26, "Tooth.": 0.20, "Spike.": 0.28, "Foot.": 0.55, "Arm.": 0.34, "Eye.": 0.60, "Face": 0.50,
         "DinoSocket": 0.45, "DinoEye": 0.45, "DinoGlint": 0.5, "Hood": 0.42}   # mobile: share of the cage kept
GLOSSY = {"MAT_EyeBlack", "MAT_DinoWhite", "MAT_DinoIvory"}


# ------------------------------------------------------------------ atlas
def twin(o):
    return bpy.data.objects.get(o.name[:-1] + "R") if o.name.endswith(".L") else None


ROUND = ("Arm.", "Claw.", "Toe.", "Tooth.", "Spike.", "DinoEye", "Foot.")


def peel(o, layer):
    """Unwraps a ball-like part like an orange opened from its buried side: one round piece, no seam you can see."""
    px = np.array([(v.co.x, -v.co.y, v.co.z) for v in o.data.vertices]) / ds.S
    c = (px.max(0) + px.min(0)) / 2
    n = o.name
    if n.startswith("Arm."):
        c = ds.ARM_C
        hidden = np.array([-54.0, -33.0, 32.0])
    elif n.startswith("Claw."):
        hidden = -ds.grad(ds.arm_f, c[None])[0]
    elif n.startswith("Toe."):
        hidden = np.array([77.0, -7.0, 24.0]) - c
    elif n.startswith(("Tooth.", "Foot.")):
        hidden = np.array([0.0, -0.3, 1.0])
    else:
        hidden = -ds.grad(ds.hood, c[None])[0]
    B = ds.basis(-hidden)
    d = (px - c) @ B
    d /= np.linalg.norm(d, axis=1)[:, None]
    th, az = np.arccos(np.clip(d[:, 2], -1, 1)) / np.pi, np.arctan2(d[:, 1], d[:, 0])
    uv = 0.5 + 0.5 * th[:, None] * np.stack([np.cos(az), np.sin(az)], 1)
    for p in o.data.polygons:
        q = uv[list(p.vertices)]
        if np.ptp(q, axis=0).max() > 0.45:                           # the face over the hidden pole
            q = np.repeat(q[:1], len(q), 0)
        for li, x in zip(p.loop_indices, q):
            layer.data[li].uv = x


def unwrap():
    """One atlas for all parts. Left and right parts share their space, the hood and tail keep their own layout."""
    bpy.ops.object.select_all(action="DESELECT")
    mine = [o for o in parts if not o.name.endswith(".R")]
    fresh = [o for o in mine if "UVMap" not in o.data.uv_layers and o.name != "Belly" and not o.name.startswith(ROUND)]
    for o in parts:
        src = o.data.uv_layers.get("UVMap")
        if not src:
            src = o.data.uv_layers.new(name="UVMap")
            nm = [m.name for m in o.data.materials]
            for p in o.data.polygons:                                # plain colour: a point in its swatch
                for li in p.loop_indices:
                    src.data[li].uv = ((ds.SWATCH[nm[p.material_index]] + 0.5) / ds.N_SWATCH, 0.1)
        o.data.uv_layers.new(name="Atlas", do_init=False)
        a, b = o.data.uv_layers["UVMap"], o.data.uv_layers["Atlas"]
        for i in range(len(o.data.loops)):
            b.data[i].uv = a.data[i].uv
        if o.name == "Belly":                                        # one flat piece, seen from the front
            for lp in o.data.loops:
                c = o.data.vertices[lp.vertex_index].co
                b.data[lp.index].uv = (c.x + 0.5, c.z)
        if o in mine and o.name.startswith(ROUND):
            peel(o, b)
        if "lip" in o:                                               # the inner lip lies behind the outside: own strip
            first, n = o["lip"]
            for p in o.data.polygons:
                row = [0 if v < n else (v - first) // n + 1 for v in p.vertices]
                if all(v < n or first <= v < first + 3 * n for v in p.vertices) and max(row) > 0:
                    i = [v % n if v < n else (v - first) % n for v in p.vertices]
                    if max(i) - min(i) > 1:
                        i = [n if k == 0 else k for k in i]
                    for li, a_, b_ in zip(p.loop_indices, i, row):
                        b.data[li].uv = (0.9 * a_ / n, 1.2 + 0.025 * b_)
        o.data.uv_layers.active = b
        o.modifiers["Subdivision"].uv_smooth = "NONE"
    for group, op in ((fresh, "smart"), (mine, "pack")):
        bpy.ops.object.select_all(action="DESELECT")
        for o in group:
            o.select_set(True)
        bpy.context.view_layer.objects.active = group[0]
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.uv.select_all(action="SELECT")
        if op == "smart":
            bpy.ops.uv.smart_project(angle_limit=1.25, island_margin=0.01)
        else:
            bpy.ops.uv.average_islands_scale()
            bpy.ops.object.mode_set(mode="OBJECT")
            lay = bpy.data.objects["Belly"].data.uv_layers["Atlas"].data
            for d in lay:                                            # thin grooves and edges: more pixels
                d.uv = d.uv * 1.8
            bpy.ops.object.mode_set(mode="EDIT")
            bpy.ops.uv.pack_islands(rotate=True, rotate_method="CARDINAL", margin_method="FRACTION", margin=0.006)
        bpy.ops.object.mode_set(mode="OBJECT")
    for o in mine:
        t = twin(o)
        if t:
            a, b = o.data.uv_layers["Atlas"], t.data.uv_layers["Atlas"]
            co = np.array([v.co[:] for v in o.data.vertices]) * [-1, 1, 1]
            same = [int(np.argmin(((co - np.array(v.co)) ** 2).sum(1))) for v in t.data.vertices]        # R vertex -> L vertex
            face = {frozenset(p.vertices): p for p in o.data.polygons}
            for q in t.data.polygons:
                p = face[frozenset(same[v] for v in q.vertices)]
                uv = {o.data.loops[li].vertex_index: a.data[li].uv.copy() for li in p.loop_indices}
                for li in q.loop_indices:
                    b.data[li].uv = uv[same[t.data.loops[li].vertex_index]]
    return mine


def bake(objs, size, samples, what):
    """what: 'colour' = painted base colour, 'shade' = the gamma of the contact shading."""
    img = bpy.data.images.new("bake_" + what, size, size, alpha=False, float_buffer=True)
    img.colorspace_settings.name = "Non-Color"
    undo = []
    for m in {s.material for o in objs for s in o.material_slots}:
        nt = m.node_tree
        out = next(n for n in nt.nodes if n.type == "OUTPUT_MATERIAL")
        g = next((n for n in nt.nodes if n.type == "GAMMA"), None)
        em, tx = nt.nodes.new("ShaderNodeEmission"), nt.nodes.new("ShaderNodeTexImage")
        tx.image = img
        nt.nodes.active = tx
        old = out.inputs["Surface"].links[0].from_socket
        inp = g.inputs["Color" if what == "colour" else "Gamma"] if g else nt.nodes["Principled BSDF"].inputs["Base Color"]
        if g is None and what == "shade":
            em.inputs["Color"].default_value = (1, 1, 1, 1)
        elif inp.is_linked:
            nt.links.new(inp.links[0].from_socket, em.inputs["Color"])
        else:
            em.inputs["Color"].default_value = inp.default_value
        for n in nt.nodes:
            if n.type == "TEX_IMAGE" and n != tx:
                u = nt.nodes.new("ShaderNodeUVMap")
                u.uv_map = "UVMap"
                nt.links.new(u.outputs[0], n.inputs[0])
                undo.append((nt, u))
        nt.links.new(em.outputs[0], out.inputs["Surface"])
        undo += [(nt, em), (nt, tx), (nt, (old, out.inputs["Surface"]))]
    sc.render.engine, sc.cycles.samples, sc.cycles.use_denoising = "CYCLES", samples, False
    limbs = ("Arm.", "Claw.", "Eye.")
    dg = bpy.context.evaluated_depsgraph_get()
    for limb in (True, False):                          # moving arms and blinking eyes must not leave a shadow
        group = [o for o in objs if o.name.startswith(limbs) == limb]
        made = []
        for o in group:                                 # one joined copy bakes many times faster than single parts
            c = bpy.data.objects.new("bake", bpy.data.meshes.new_from_object(o.evaluated_get(dg), preserve_all_data_layers=True, depsgraph=dg))
            sc.collection.objects.link(c)
            made.append(c)
        for o in bpy.data.objects:
            if o.type == "MESH":
                o.hide_render = o not in made and (o not in parts or o in objs or o.name.startswith(limbs) != limb)
        bpy.ops.object.select_all(action="DESELECT")
        for c in made:
            c.select_set(True)
        bpy.context.view_layer.objects.active = made[0]
        bpy.ops.object.join()
        made[0].data.uv_layers.active = made[0].data.uv_layers["Atlas"]
        bpy.ops.object.bake(type="EMIT", margin=max(4, size // 128), margin_type="EXTEND", use_clear=False)
        bpy.data.objects.remove(made[0], do_unlink=True)
    for nt, x in undo:
        if isinstance(x, tuple):
            nt.links.new(*x)
        else:
            nt.nodes.remove(x)
    px = np.empty(size * size * 4, np.float32)
    img.pixels.foreach_get(px)
    return px.reshape(size, size, 4)[..., :3]


def atlas_image():
    mine = unwrap()
    col = bake(mine, 2048, 1, "colour")
    sh = bake(mine, 1024, int(os.environ.get("BAKE", "20")), "shade")[..., 0]
    sh = np.where(sh < 0.5, 1.0, sh)                                 # empty space
    bare = col.max(2) <= 0.0                                         # the face over the hidden pole of a round part
    for _ in range(40):
        if not bare.any():
            break
        n = sum(np.roll(~bare, d, a).astype(np.float32) for d in (1, -1) for a in (0, 1))
        s = sum(np.roll(np.where(bare[..., None], 0, col), d, a) for d in (1, -1) for a in (0, 1))
        new = bare & (n > 0)
        col[new] = s[new] / n[new][:, None]
        bare &= ~new
    col[bare] = np.median(col[~bare], axis=0)                        # that face can reach far: the suit's own green
    k = np.array([1, 4, 6, 4, 1]) / 16.0
    for ax in (0, 1):                                                # take the grain out
        sh = sum(w * np.roll(sh, i - 2, ax) for i, w in enumerate(k))
    c = (np.arange(2048) + 0.5) / 2 - 0.5
    i0 = np.clip(np.floor(c).astype(int), 0, 1022)
    f = np.clip(c - i0, 0, 1)
    sh = sh[i0] * (1 - f)[:, None] + sh[i0 + 1] * f[:, None]
    sh = sh[:, i0] * (1 - f) + sh[:, i0 + 1] * f
    rgb = ds.srgb(np.clip(col, 0, 1) ** sh[..., None])
    out = {}
    half = ds.srgb((np.clip(col, 0, 1) ** sh[..., None]).reshape(1024, 2, 1024, 2, 3).mean((1, 3)))
    for lod, px3 in (("hq", rgb), ("mobile", half)):
        n = len(px3)
        img = bpy.data.images.new("atlas_" + lod, n, n, alpha=False)
        px = np.ones((n, n, 4), np.float32)
        px[..., :3] = px3
        img.pixels.foreach_set(px.ravel())
        img.update()
        img.pack()
        out[lod] = img
    return out


# ------------------------------------------------------------------ light parts
# How far a light part stands outside the smooth surface (0 = its points lie on it, 1 = the raw cage). Flat faces cut
# corners, so covers stand a little proud and what they cover lies exactly on or inside the surface.
PROUD = {"Tooth.": 0.0, "DinoEye": 0.0, "DinoPupil": 0.3, "DinoGlint": 0.5, "DinoSocket": 0.5, "Hood": 0.30, "Belly": 0.35}


def fitted(src):
    """The points of the light cage, moved to the smooth surface."""
    m = src.modifiers["Subdivision"]
    keep = m.levels, m.show_viewport
    m.levels, m.show_viewport = 3, True
    fine = src.evaluated_get(bpy.context.evaluated_depsgraph_get()).data
    co = np.empty(len(fine.vertices) * 3)
    fine.vertices.foreach_get("co", co)
    m.levels, m.show_viewport = keep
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


def drop_hidden(name, me):
    """Removes faces that can never be seen: under the belly panel, and ball or spike parts buried in the hood."""
    co = np.empty(len(me.vertices) * 3)
    me.vertices.foreach_get("co", co)
    co = co.reshape(-1, 3)
    if name == "Hood":
        bvh, rim = belly
        under = np.array([bvh.ray_cast(v.co, v.normal, 14 * ds.S)[0] is not None for v in me.vertices])
        gone = under & (np.linalg.norm(co[:, None] - rim[None], axis=2).min(1) > 15 * ds.S)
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

images = atlas_image()
mats, nodes = [], []
for name, rough, spec in (("SkinAtlas", 0.60, 0.25), ("SkinAtlasGloss", 0.32, 0.5)):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b, t = m.node_tree.nodes["Principled BSDF"], m.node_tree.nodes.new("ShaderNodeTexImage")
    nodes.append(t)
    m.node_tree.links.new(t.outputs["Color"], b.inputs["Base Color"])
    b.inputs["Roughness"].default_value, b.inputs["Specular IOR Level"].default_value = rough, spec
    mats.append(m)

for lod in ("hq", "mobile"):
    for t in nodes:
        t.image = images[lod]
    made = []
    for src in parts:
        src.modifiers["Armature"].show_viewport = False
        m = src.modifiers["Subdivision"]
        lv = int(lod == "hq" and src.name.startswith(SMOOTH))
        m.show_viewport, m.levels = lv > 0, 1
        dg = bpy.context.evaluated_depsgraph_get()
        me = bpy.data.meshes.new_from_object(src.evaluated_get(dg), preserve_all_data_layers=True, depsgraph=dg)
        if lv == 0:
            me.vertices.foreach_set("co", fitted(src))
        drop_hidden(src.name, me)
        ob = bpy.data.objects.new("tmp_" + src.name, me)
        sc.collection.objects.link(ob)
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
        me.uv_layers.remove(me.uv_layers["UVMap"])
        idx = [int(names[min(p.material_index, len(names) - 1)] in GLOSSY) for p in me.polygons]
        me.materials.clear()
        for x in mats:
            me.materials.append(x)
        me.polygons.foreach_set("material_index", np.array(idx, np.int32))
        me.shade_smooth()
        if os.environ.get("COUNT"):
            me.calc_loop_triangles()
            print("COUNT", lod, src.name, len(me.loop_triangles))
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
    arm.data.pose_position = "POSE"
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
    arm.data.pose_position = "REST"
if os.environ.get("ATLAS"):
    image = images["hq"]
    image.filepath_raw, image.file_format = os.environ["ATLAS"], "PNG"
    image.save()
