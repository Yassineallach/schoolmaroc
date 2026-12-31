"""Builds the file of a character. Run with Blender's Python: python build.py <name> <out.blend> [static]"""
import os
import sys
os.environ.setdefault("OMP_NUM_THREADS", "1")  # the cloth runs one process for each core
import who
import bpy
import bmesh  # only there once bpy is loaded
import mats
import skeleton
import parts
import studio
from scene import collection, mesh_object


def put(m, table):
    ob = mesh_object(m["name"], m["shape"], m["where"], [table[k] for k in m["mats"]], m["sub"], m["keys"])
    if "uv" in m:  # its place on a sheet that is painted already
        ob.data.uv_layers[0].uv.foreach_set("vector", m["uv"].ravel().astype("f"))
        ob.data.polygons.foreach_set("use_smooth", [False] * len(ob.data.polygons))
        return ob
    shade, tint = m["paint"](m["shape"])
    for name, v in (("shade", shade), ("tint", tint)):
        ob.data.attributes.new(name, "FLOAT", "POINT").data.foreach_set("value", v.astype("f"))
    return ob


def swatches(table):
    """A ball for each material beside the character, by family. They never render."""
    for row, (family, names) in enumerate(mats.TABLE.items()):
        for i, name in enumerate(names):
            me = bpy.data.meshes.new("Swatch_" + name)
            b = bmesh.new()
            bmesh.ops.create_uvsphere(b, u_segments=24, v_segments=16, radius=0.05, calc_uvs=True)
            b.to_mesh(me)
            b.free()
            me.materials.append(table[name])
            me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
            ob = bpy.data.objects.new(me.name, me)
            ob.location = (0.9 + 0.13 * i, 0, 1.1 - 0.14 * row)
            ob.hide_render = True
            collection("MATERIALS/MAT_" + family).objects.link(ob)


NOTES = """THE {NAME}

Size      1.3 m, faces -Y, feet at the origin.
Actions   Idle, Walk, Run, Jump, Land, Turn_Left, Crouch, Climb, Reach, Pick_Up, Push, Pull_Lever, Inspect.
          Pick one in the Action editor with {Name}_Rig selected.
Rest pose Armature data > Rest Position.
Face      The box beside the head (ctrl_face) has a slider for each expression: Custom Properties.
Eyes      Move ctrl_eyes. Eyes_Follow on ctrl_face turns that off.
Legs      ctrl_foot_l/r move the feet, ctrl_knee_l/r aim the knees. IK_Leg on the foot control: 1 or 0.
Arms      Turn the arm bones. For IK set IK_Arm to 1 on ctrl_hand_l/r.
Cloth     Bone collection Secondary: {loose}. The actions have the motion of these keyed. The
          skirts also follow the thighs by drivers.
Materials The balls beside the character show each material, by family. They do not render.
Detail    The Subdivision modifiers are off in the viewport and on in renders.
"""


def notes():
    bpy.data.texts.new("READ_ME").write(NOTES.format(NAME=who.NAME.upper(), Name=who.TITLE, loose=skeleton.LOOSE))


def make(rigged=True):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = bpy.context.scene
    s.name, s.render.fps = "THE_" + who.NAME.upper(), 30
    s.unit_settings.system = "METRIC"
    all_parts = parts.parts()
    table = mats.make(all_parts)
    obs = {m["name"]: put(m, table) for m in all_parts}
    swatches(table)
    studio.make()
    if rigged:
        import rig
        import anim
        anim.make(rig.make(all_parts, obs), all_parts)
        notes()
    return all_parts, obs


if __name__ == "__main__":
    make(len(sys.argv) < 3)
    bpy.ops.wm.save_as_mainfile(filepath=sys.argv[1], compress=True)
