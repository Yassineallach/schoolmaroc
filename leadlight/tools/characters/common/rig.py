"""The armature: bones, weights, controls and drivers."""
import who
import bpy
import numpy as np
from mathutils import Vector
from lib import SCALE
from scene import collection
import skeleton as S

FACE = ["Blink", "Blink_L", "Blink_R", "Eyes_Wide", "Eyes_Squint", "Jaw_Open", "Smile", "Pout", "Cheeks_Puff", "Brows_Up", "Brows_Down", "Brows_Angry", "Brows_Sad"]
COLOURS = {"Body": "THEME09", "Fingers": "THEME04", "Face": "THEME03", "Secondary": "THEME05", "Controls": "THEME01"}
V = lambda p: Vector([float(c) * SCALE for c in p])


def widget(name, loops):
    """A wire shape for a control."""
    v, e = [], []
    for q in loops:
        k = len(v)
        v += [tuple(p) for p in q]
        e += [(k + i, k + (i + 1) % len(q)) for i in range(len(q))]
    me = bpy.data.meshes.new(name)
    me.from_pydata(v, e, [])
    ob = bpy.data.objects.new(name, me)
    collection("RIG/CONTROLS").objects.link(ob)
    ob.hide_render = True
    return ob


def widgets():
    a = np.linspace(0, 2 * np.pi, 32, endpoint=False)
    c, s, o = np.cos(a), np.sin(a), 0 * a
    ring = widget("Widget_Ring", [np.stack([c, o, s], -1)])
    ball = widget("Widget_Ball", [np.stack(k, -1) for k in ((c, s, o), (c, o, s), (o, c, s))])
    q = np.array([[-1, -1, -1], [1, -1, -1], [1, 1, -1], [-1, 1, -1]], float)
    box = widget("Widget_Box", [q, q + [0, 0, 2], q[[0, 1]] * [1, 1, 1], *[np.stack([p, p + [0, 0, 2]]) for p in q]])
    arrow = widget("Widget_Root", [np.array([[.7, .7, 0], [.7, -.5, 0], [1.1, -.5, 0], [0, -1.6, 0], [-1.1, -.5, 0], [-.7, -.5, 0], [-.7, .7, 0]])])
    return ring, ball, box, arrow



def drive(at, path, expression, variables, index=-1):
    """variables: name -> (object, data path) or (object, bone, channel) for a bone's local turn."""
    d = at.driver_add(path, index).driver
    d.type = "SCRIPTED"
    for n, v in variables.items():
        x = d.variables.new()
        x.name = n
        if len(v) == 2:
            x.targets[0].id, x.targets[0].data_path = v
        else:
            x.type = "TRANSFORMS"
            k = x.targets[0]
            k.id, k.bone_target, k.transform_type, k.transform_space, k.rotation_mode = v[0], v[1], v[2], "LOCAL_SPACE", "SWING_TWIST_Y"
    d.expression = expression


def armature():
    data = bpy.data.armatures.new(who.TITLE + "_Armature")
    ob = bpy.data.objects.new(who.TITLE + "_Rig", data)
    collection("RIG/ARMATURE").objects.link(ob)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.mode_set(mode="EDIT")
    table = S.bones()
    groups = {g: data.collections.new(g) for g in COLOURS}

    def bone(name, head, tail, parent, z, group, deform=True):
        b = data.edit_bones.new(name)
        b.head, b.tail = V(head), V(tail)
        b.align_roll(Vector([float(c) for c in z]))
        if parent:
            p = data.edit_bones[parent]
            b.parent = p
            b.use_connect = bool((p.tail - b.head).length < 1e-6) and group in ("Body", "Fingers", "Secondary") and name != "pelvis" and not name.startswith("cape")
        b.use_deform = deform and not name.startswith(("skirt_drive", "tail_drive")) and name != "root"
        groups[group].assign(b)
    for n, (h, t, p, z, g) in table.items():
        bone(n, h, t, p, z, g)
    B = S.B
    for s, e in ((1, "_l"), (-1, "_r")):
        m = np.array([s, 1, 1.0])
        bone("ctrl_foot" + e, B.ANKLE * m, B.BALL * m, "root", (0, 0, 1), "Controls", False)
        bone("ctrl_knee" + e, (B.KNEE + [0, -95, 0]) * m, (B.KNEE + [0, -107, 0]) * m, "root", (0, 0, 1), "Controls", False)
        bone("ctrl_hand" + e, B.WRIST * m, (B.WRIST + B.HAND * 18) * m, "root", table["hand" + e][3], "Controls", False)
        bone("ctrl_elbow" + e, (B.ELBOW + [0, 85, 0]) * m, (B.ELBOW + [0, 97, 0]) * m, "root", (0, 0, 1), "Controls", False)
    x, _, z = B.BALL_EYE
    bone("ctrl_eyes", (0, -260, z), (0, -275, z), "head", (0, 0, 1), "Controls", False)
    for s, e in ((1, "_l"), (-1, "_r")):
        bone("ctrl_eye" + e, (x * s, -260, z), (x * s, -270, z), "ctrl_eyes", (0, 0, 1), "Controls", False)
    bone("ctrl_face", (62, -40, 560), (62, -40, 578), "head", (0, -1, 0), "Controls", False)
    bpy.ops.object.mode_set(mode="OBJECT")
    return ob, table


def controls(ob):
    ring, ball, box, arrow = widgets()
    pb = ob.pose.bones
    for b in pb:
        b.rotation_mode = "XYZ" if not b.name.startswith("ctrl_") else "QUATERNION"
        b.color.palette = COLOURS[ob.data.bones[b.name].collections[0].name]

    def shape(name, w, size, wire=2.0):
        pb[name].custom_shape = w
        pb[name].use_custom_shape_bone_size = False
        pb[name].custom_shape_scale_xyz = [size * SCALE] * 3 if not isinstance(size, tuple) else [k * SCALE for k in size]
        pb[name].custom_shape_wire_width = wire
        ob.data.bones[name].show_wire = True
    shape("root", arrow, 70)
    for n, r in (("pelvis", 78), ("spine_01", 62), ("spine_02", 60), ("spine_03", 62), ("neck_01", 30), ("head", 78)):
        shape(n, ring, r)
    face = pb["ctrl_face"]
    solved = []
    shape("ctrl_face", box, 7)
    for k in FACE:
        face[k] = 0.0
        face.id_properties_ui(k).update(min=0.0, max=1.0, soft_min=0.0, soft_max=1.0, description="Expression: " + k.replace("_", " "))
    face["Eyes_Follow"] = 1.0
    face.id_properties_ui("Eyes_Follow").update(min=0.0, max=1.0, description="How far the eyes follow their target")
    shape("ctrl_eyes", ring, (26, 1, 9))
    for e in ("_l", "_r"):
        shape("ctrl_foot" + e, box, (19, 34, 9))
        shape("ctrl_knee" + e, ball, 5)
        shape("ctrl_elbow" + e, ball, 5)
        shape("ctrl_hand" + e, box, (12, 14, 9))
        shape("ctrl_eye" + e, ring, 6)
        for n, r in (("upperarm", 26), ("lowerarm", 28), ("hand", 17), ("thigh", 50), ("calf", 42), ("clavicle", 16)):
            shape(n + e, ring, r)
        for limb, prop, start in (("foot", "IK_Leg", 1.0), ("hand", "IK_Arm", 0.0)):
            c = pb["ctrl_" + limb + e]
            c[prop] = start
            c.id_properties_ui(prop).update(min=0.0, max=1.0, description="1 follows this control, 0 follows the bones")
        for low, up, ctrl, pole, prop in (("calf", "thigh", "ctrl_foot", "ctrl_knee", "IK_Leg"), ("lowerarm", "upperarm", "ctrl_hand", "ctrl_elbow", "IK_Arm")):
            k = pb[low + e].constraints.new("IK")
            k.name, k.target, k.subtarget, k.pole_target, k.pole_subtarget = "IK", ob, ctrl + e, ob, pole + e
            k.chain_count, k.use_stretch = 2, False
            bones = ob.data.bones
            solved.append((k, up + e, ctrl + e, prop, pole_angle_of(bones, up + e, low + e, pole + e)))
            at = 'pose.bones["%s"]["%s"]' % (ctrl + e, prop)
            drive(k, "influence", "a", {"a": (ob, at)})
            end = {"ctrl_foot": "foot", "ctrl_hand": "hand"}[ctrl] + e
            r = pb[end].constraints.new("COPY_ROTATION")
            r.name, r.target, r.subtarget = "Follow control", ob, ctrl + e
            drive(r, "influence", "a", {"a": (ob, at)})
        k = pb["eye" + e].constraints.new("DAMPED_TRACK")
        k.name, k.target, k.subtarget, k.track_axis = "Look", ob, "ctrl_eye" + e, "TRACK_Y"
        drive(k, "influence", "a", {"a": (ob, 'pose.bones["ctrl_face"]["Eyes_Follow"]')})
        k = pb["eye" + e].constraints.new("LIMIT_ROTATION")
        k.name, k.owner_space = "Stay in the lids", "LOCAL"
        for axis, lim in (("x", 0.16), ("z", 0.24)):
            setattr(k, "use_limit_" + axis, True)
            setattr(k, "min_" + axis, -lim)
            setattr(k, "max_" + axis, lim)
        drive(pb["skirt_drive" + e], "rotation_euler", "max(a, 0) * 0.92", {"a": (ob, "thigh" + e, "ROT_X")}, 0)
        drive(pb["tail_drive" + e], "rotation_euler", "max(-a, 0) * 0.9", {"a": (ob, "thigh" + e, "ROT_X")}, 0)
    # The sign of a pole angle depends on the roll of the bone, so keep the one that leaves it at rest.
    for k, up, ctrl, prop, ang in solved:
        was, pb[ctrl][prop] = pb[ctrl][prop], 1.0
        off = {}
        for a in (ang, -ang):
            k.pole_angle = a
            ob.update_tag()
            bpy.context.view_layer.update()
            off[a] = (pb[up].tail - ob.data.bones[up].tail_local).length
        k.pole_angle = min(off, key=off.get)
        pb[ctrl][prop] = was
    if "skirt_drive" in pb:
        drive(pb["skirt_drive"], "rotation_euler", "max(a, b, 0) * 0.92", {"a": (ob, "thigh_l", "ROT_X"), "b": (ob, "thigh_r", "ROT_X")}, 0)


def pole_angle_of(bones, base, end, pole):
    a, b, p = bones[base], bones[end], bones[pole].head_local
    d = a.tail_local - a.head_local
    n = (b.tail_local - a.head_local).cross(p - a.head_local)
    axis = n.cross(d)
    x = a.matrix_local.to_3x3().col[0]
    ang = x.angle(axis)
    return -ang if x.cross(axis).angle(d) > 1.5708 else ang


def bind(ob, part, mesh):
    names, w = S.weights(part["move"], part["shape"].all(), part["shape"].tags())
    for k, n in enumerate(names):
        on = np.nonzero(w[:, k])[0]
        if not len(on):
            continue
        g = mesh.vertex_groups.new(name=n)
        vals = np.round(w[on, k], 3)
        for v in np.unique(vals):
            g.add(on[vals == v].tolist(), float(v), "REPLACE")
    mesh.parent = ob
    a = mesh.modifiers.new("Armature", "ARMATURE")
    a.object = ob
    if len(mesh.modifiers) > 1:
        mesh.modifiers.move(len(mesh.modifiers) - 1, 0)
    keys = mesh.data.shape_keys
    if keys:
        for k in keys.key_blocks[1:]:
            v = {"a": (ob, 'pose.bones["ctrl_face"]["%s"]' % k.name)}
            if k.name.startswith("Blink_"):
                v["b"] = (ob, 'pose.bones["ctrl_face"]["Blink"]')
            drive(k, "value", "min(a + b, 1)" if len(v) == 2 else "a", v)


def make(parts, objects):
    ob, table = armature()
    controls(ob)
    for p in parts:
        bind(ob, p, objects[p["name"]])
    return ob
