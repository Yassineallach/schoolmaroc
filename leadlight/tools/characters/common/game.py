"""The version for a game engine: python game.py <name> <file.blend> <folder> [keep]
"keep" uses the textures already in the folder. Fewer triangles, two meshes, one material with a baked atlas, a clean skeleton with every action
baked to it. Writes a GLB, an FBX, a lighter GLB and the textures."""
import os
import sys
import time
import who
import bpy
import numpy as np
import budget
from budget import HIDDEN, KEEP, LINED, ORNAMENTS, ROOM
from mathutils import Matrix, Quaternion

SIZE = 2048
FOLDED = getattr(budget, "FOLDED", False)  # flat paper: painted on one sheet already, and low in triangles
FACE = getattr(budget, "FACE", {"Head", "Brows", "Eyelashes"})  # these keep their expressions


def only(objects, active=None):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objects:
        o.select_set(True)
    bpy.context.view_layer.objects.active = active or objects[0]


def tris(o):
    return sum(len(p.vertices) - 2 for p in o.data.polygons)


def share(name):
    best = [k for k in KEEP if name.startswith(k)]
    return KEEP[max(best, key=len)] if best else ORNAMENTS


def reduce(o, ratio):
    if ratio >= 1:
        return
    m = o.modifiers.new("Decimate", "DECIMATE")
    m.ratio, m.use_collapse_triangulate = ratio, True
    only([o])
    while o.modifiers[0] != m:
        bpy.ops.object.modifier_move_up(modifier=m.name)
    bpy.ops.object.modifier_apply(modifier=m.name)


def part_lining(o, by=0.0035):
    """Moves the lining away from the outer side, which it would cut through once simplified."""
    me = o.data
    outer = {v for p in me.polygons if p.material_index == 0 for v in p.vertices}
    inner = {v for p in me.polygons if p.material_index == 1 for v in p.vertices} - outer
    n = {v: me.vertices[v].normal.copy() for v in inner}
    for v in inner:
        me.vertices[v].co += n[v] * by


def meshes(rig):
    out = []
    for o in [c for c in rig.children if c.type == "MESH"]:
        if o.name in HIDDEN:
            bpy.data.objects.remove(o)
            continue
        for m in [m for m in o.modifiers if m.type == "SUBSURF"]:
            o.modifiers.remove(m)
        if o.name == LINED:
            part_lining(o)
        if o.name not in FACE and o.name not in ("Hands", "Fingernails", "Hair_Cap"):
            reduce(o, 1 if FOLDED else share(o.name))
        out.append(o)
    return out


def atlas(obs):
    """A second set of UVs: the cloth lengths of the first, scaled by room and packed together."""
    if FOLDED:
        for o in obs:
            o.data.uv_layers[0].name = "Atlas"
        return
    for o in obs:
        uv = o.data.uv_layers
        new = uv.new(name="Atlas")
        a = np.empty(len(o.data.loops) * 2, "f")
        uv["UVMap"].uv.foreach_get("vector", a)
        a *= ROOM.get(o.name, 1.0)
        a = a.reshape(-1, 2)
        dark = {i for i, m in enumerate(o.data.materials) if m.name in ("Fabric_Cape_Lining", "Fabric_Red_Dark", "Sole_Tread", "Leather_Sole", "Mouth_Inside")}
        for p in o.data.polygons:
            if p.material_index in dark and o.name != "Teeth_And_Tongue":
                a[p.loop_start:p.loop_start + p.loop_total] *= 0.45
        new.uv.foreach_set("vector", a.ravel())
        uv.active = new
    only(obs)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.uv.pack_islands(rotate=True, rotate_method="CARDINAL", scale=True, margin_method="FRACTION", margin=0.0015, shape_method="AABB")
    bpy.ops.object.mode_set(mode="OBJECT")


def bake(obs):
    """Colour, occlusion, roughness and metal into numpy arrays."""
    s = bpy.context.scene
    s.render.engine = "CYCLES"
    s.cycles.use_denoising = False
    mats = {m for o in obs for m in o.data.materials}
    img = bpy.data.images.new("bake", SIZE, SIZE, float_buffer=True)
    img.colorspace_settings.name = "Non-Color"
    out = {}

    def run(kind, samples):
        s.cycles.samples = samples
        only(obs)
        bpy.ops.object.bake(type=kind, margin=6, use_clear=True)
        a = np.empty(SIZE * SIZE * 4, "f")
        img.pixels.foreach_get(a)
        return a.reshape(SIZE, SIZE, 4).copy()
    wires = {}
    for m in mats:
        t = m.node_tree
        n = t.nodes.new("ShaderNodeTexImage")
        n.image = img
        uv = t.nodes.new("ShaderNodeUVMap")
        uv.uv_map = "Atlas"
        t.links.new(uv.outputs[0], n.inputs[0])
        t.nodes.active = n
        b = t.nodes["Principled BSDF"]
        e = t.nodes.new("ShaderNodeEmission")
        end = t.nodes["Material Output"].inputs[0]
        wires[m] = (t, b, e, end)
        src = b.inputs["Base Color"]
        t.links.new(src.links[0].from_socket, e.inputs[0]) if src.links else None
        t.links.new(e.outputs[0], end)
    out["colour"] = run("EMIT", 4)
    for m, (t, b, e, end) in wires.items():
        c = t.nodes.new("ShaderNodeCombineColor")
        r = b.inputs["Roughness"]
        t.links.new(r.links[0].from_socket, c.inputs[1]) if r.links else setattr(c.inputs[1], "default_value", r.default_value)
        c.inputs[2].default_value = b.inputs["Metallic"].default_value
        c.inputs[0].default_value = m.name == "Eye_Iris"
        t.links.new(c.outputs[0], e.inputs[0])
    out["surface"] = run("EMIT", 4)
    for m, (t, b, e, end) in wires.items():
        t.links.new(b.outputs[0], end)
    s.world.light_settings.distance = 0.12
    out["ao"] = run("AO", 16)
    return out


def soften(a, mask):
    """Takes the grain out of the occlusion inside the islands."""
    from scipy.ndimage import gaussian_filter
    w = gaussian_filter(mask, 1.6)
    return np.where(w > 1e-3, gaussian_filter(a * mask, 1.6) / np.maximum(w, 1e-3), 1)


def save(a, path, srgb):
    from PIL import Image
    a = np.clip(a[::-1, :, :3], 0, 1)
    if srgb:
        a = np.where(a <= 0.0031308, a * 12.92, 1.055 * a ** (1 / 2.4) - 0.055)
    Image.fromarray((a * 255 + 0.5).astype("u1")).save(path, optimize=True)


def material(folder):
    m = bpy.data.materials.new(who.TITLE)
    m.use_nodes = True
    t, b = m.node_tree, m.node_tree.nodes["Principled BSDF"]
    uv = t.nodes.new("ShaderNodeUVMap")
    uv.uv_map = "Atlas"
    c, r = t.nodes.new("ShaderNodeTexImage"), t.nodes.new("ShaderNodeTexImage")
    c.image = bpy.data.images.load(f"{folder}/{who.NAME}_colour.png")
    r.image = bpy.data.images.load(f"{folder}/{who.NAME}_orm.png")
    r.image.colorspace_settings.name = "Non-Color"
    s = t.nodes.new("ShaderNodeSeparateColor")
    for n in (c, r):
        t.links.new(uv.outputs[0], n.inputs[0])
    t.links.new(c.outputs[0], b.inputs["Base Color"])
    t.links.new(r.outputs[0], s.inputs[0])
    t.links.new(s.outputs[1], b.inputs["Roughness"])
    t.links.new(s.outputs[2], b.inputs["Metallic"])
    return m


def join(obs, name):
    only(obs)
    bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active
    o.name = o.data.name = name
    return o


def dress(o, mat):
    """Swaps the many materials for the baked one."""
    o.data.materials.clear()
    o.data.materials.append(mat)
    o.data.polygons.foreach_set("material_index", [0] * len(o.data.polygons))
    for l in [l for l in o.data.uv_layers if l.name != "Atlas"]:
        o.data.uv_layers.remove(l)
    for a in ("shade", "tint", "tag"):
        if a in o.data.attributes:
            o.data.attributes.remove(o.data.attributes[a])


def skeleton(rig):
    """A copy of the armature without controls, constraints and drivers."""
    data = rig.data.copy()
    data.name = who.TITLE + "_Skeleton"
    new = bpy.data.objects.new(who.TITLE, data)
    bpy.context.scene.collection.objects.link(new)
    only([new])
    bpy.ops.object.mode_set(mode="EDIT")
    e = data.edit_bones
    for b in e:
        if b.parent and b.parent.name.startswith(("skirt_drive", "tail_drive")):
            b.use_connect = False
            b.parent = e["pelvis"]
    for n in [b.name for b in e if b.name.startswith(("ctrl_", "skirt_drive", "tail_drive"))]:
        e.remove(e[n])
    bpy.ops.object.mode_set(mode="OBJECT")
    for b in new.pose.bones:
        b.rotation_mode = "QUATERNION"
        b.custom_shape = None
    return new


def actions(rig, new):
    """Reads every action from the rig and writes plain keys for the new skeleton."""
    s = bpy.context.scene
    names = [b.name for b in new.pose.bones]
    par = {b.name: b.parent.name if b.parent else None for b in new.data.bones}
    rest = {b.name: b.matrix_local.copy() for b in new.data.bones}
    rel = {n: (rest[par[n]].inverted() @ rest[n] if par[n] else rest[n]).inverted() for n in names}
    done = []
    rig.data.pose_position = "POSE"
    for act in [a for a in bpy.data.actions if a.use_frame_range]:
        rig.animation_data.action = act
        a, b = int(act.frame_start), int(act.frame_end)
        keys = {n: [] for n in names}
        for f in range(a, b + 1):
            s.frame_set(f)
            pose = {n: rig.pose.bones[n].matrix.copy() for n in names}
            for n in names:
                m = rel[n] @ ((pose[par[n]].inverted() if par[n] else Matrix()) @ pose[n])
                q = m.to_quaternion()
                if keys[n] and keys[n][-1][1].dot(q) < 0:
                    q.negate()
                keys[n].append((m.to_translation(), q))
        # Godot loops an imported clip when its name ends in -loop.
        name = act.name + ("-loop" if act.use_cyclic else "")
        act.name = "rig_" + act.name
        out = bpy.data.actions.new(name)
        out.use_fake_user = True
        new.animation_data_create()
        new.animation_data.action = out
        slot = out.slots.new(id_type="OBJECT", name=who.TITLE)
        new.animation_data.action_slot = slot
        bag = out.layers.new("Layer").strips.new(type="KEYFRAME").channelbag(slot, ensure=True)
        t = np.arange(b - a + 1, dtype="f")

        def curve(path, i, v):
            c = bag.fcurves.new(path, index=i)
            c.keyframe_points.add(len(t))
            c.keyframe_points.foreach_set("co", np.stack([t, v], 1).ravel().astype("f"))
            c.keyframe_points.foreach_set("interpolation", [1] * len(t))
            c.update()
        for n in names:
            at = 'pose.bones["%s"].' % n
            q = np.array([tuple(k[1]) for k in keys[n]])
            for i in range(4):
                curve(at + "rotation_quaternion", i, q[:, i])
            p = np.array([tuple(k[0]) for k in keys[n]])
            # Loose cloth is fitted with shifts as well as turns.
            if n == "pelvis" or np.abs(p).max() > 3e-4:
                for i in range(3):
                    curve(at + "location", i, p[:, i])
        out.use_frame_range, out.frame_start, out.frame_end = True, 0, len(t) - 1
        done.append(out)
    return done


def export(new, obs, path, anim=True):
    only([new, *obs], new)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_apply=False, export_animations=anim, export_animation_mode="ACTIONS", export_force_sampling=False,
                              export_morph=True, export_morph_normal=True, export_image_format="AUTO", export_yup=True, export_influence_nb=4, export_all_influences=False)


def sheets(folder):
    """Writes out the painted sheets the file carries."""
    for name, end in (("Paper", "colour"), ("Surface", "orm"), ("Bold", "phone")):  # wider lines for small screens
        im = bpy.data.images["%s_%s" % (who.TITLE, name)]
        a = np.empty(im.size[0] * im.size[1] * 4, "f")
        im.pixels.foreach_get(a)
        save(a.reshape(im.size[1], im.size[0], 4), f"{folder}/{who.NAME}_{end}.png", False)


def textures(obs, folder):
    from scipy.ndimage import binary_erosion, distance_transform_edt
    maps = bake(obs)
    on = maps["surface"][..., 1] > 0.01
    ao = soften(maps["ao"][..., 0], on.astype("f"))
    ao[maps["surface"][..., 0] > 0.5] = 1  # the pupil floats in front and would darken the iris
    # A light, warm shade: the cape uncovers places that lie in its shadow at rest.
    k = np.clip(ao * 1.25, 0, 1)[..., None]
    colour = maps["colour"][..., :3] * (k + (1 - k) * np.array([0.84, 0.76, 0.74]))
    # Phones show no reflections, and full metal turns brown without them.
    orm = np.stack([ao, maps["surface"][..., 1], maps["surface"][..., 2] * 0.45], -1)
    # The nearest colour runs on into the empty parts, so that no edge goes dark from afar.
    near = distance_transform_edt(~binary_erosion(on), return_distances=False, return_indices=True)
    save(colour[tuple(near)], f"{folder}/{who.NAME}_colour.png", True)
    save(orm[tuple(near)], f"{folder}/{who.NAME}_orm.png", False)


def main(blend, folder, keep=False):
    t0 = time.time()
    say = lambda *a: print("[%5.1f]" % (time.time() - t0), *a, flush=True)
    os.makedirs(folder, exist_ok=True)
    bpy.ops.wm.open_mainfile(filepath=blend)
    rig = bpy.data.objects[who.TITLE + "_Rig"]
    bpy.data.objects.remove(bpy.data.objects["Studio_Backdrop"])
    rig.data.pose_position = "REST"
    full = sum(tris(o) for o in rig.children if o.type == "MESH")
    obs = meshes(rig)
    say("triangles", full, "->", sum(tris(o) for o in obs))
    print(sorted(((tris(o), o.name) for o in obs), reverse=True))
    atlas(obs)
    # The drivers of the expressions belong to the rig, not to the game.
    for o in obs:
        if o.data.shape_keys:
            o.data.shape_keys.animation_data_clear()
    names = [o.name for o in obs]
    face = join([bpy.data.objects[n] for n in names if n in FACE], who.TITLE + "_Face")
    body = join([bpy.data.objects[n] for n in names if n not in FACE], who.TITLE + "_Body")
    if not keep:
        sheets(folder) if FOLDED else textures([face, body], folder)
        say("baked")
    mat = material(folder)
    dress(face, mat)
    dress(body, mat)
    new = skeleton(rig)
    acts = actions(rig, new)
    say(len(acts), "actions")
    for o in (face, body):
        o.parent = new
        for m in o.modifiers:
            m.object = new
    for o in [o for o in bpy.data.objects if o not in (new, face, body)]:
        bpy.data.objects.remove(o)
    for a in [a for a in bpy.data.actions if a.name.startswith("rig_")]:
        bpy.data.actions.remove(a)
    new.data.pose_position = "POSE"
    new.animation_data.action = bpy.data.actions["Idle-loop"]
    say("face", tris(face), "body", tris(body), "bones", len(new.data.bones), "keys", len(face.data.shape_keys.key_blocks) - 1)
    export(new, [face, body], f"{folder}/{who.NAME}.glb")
    only([new, face, body], new)
    bpy.ops.export_scene.fbx(filepath=f"{folder}/{who.NAME}.fbx", use_selection=True, object_types={"ARMATURE", "MESH"}, add_leaf_bones=False, bake_anim=True, bake_anim_use_all_actions=True,
                             bake_anim_use_nla_strips=False, bake_anim_simplify_factor=0.5, path_mode="COPY", embed_textures=True, mesh_smooth_type="FACE", use_tspace=False)
    say("exported")
    bpy.ops.wm.save_as_mainfile(filepath=f"{folder}/{who.NAME}_game.blend", compress=True)
    if not FOLDED:
        reduce(body, 0.36)
    export(new, [face, body], f"{folder}/{who.NAME}_light.glb", anim=False)
    say("light", tris(face) + tris(body))


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2], "keep" in sys.argv[3:])
