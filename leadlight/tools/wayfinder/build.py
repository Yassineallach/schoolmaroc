"""Builds THE_WAYFINDER.blend. Run with Blender's Python: python build.py <out.blend> [static]"""
import sys
import bpy
import mats
import parts
import studio
from scene import mesh_object


def put(m, table):
    ob = mesh_object(m["name"], m["shape"], m["where"], [table[k] for k in m["mats"]], m["sub"], m["keys"])
    shade, tint = m["paint"](m["shape"])
    for name, v in (("shade", shade), ("tint", tint)):
        ob.data.attributes.new(name, "FLOAT", "POINT").data.foreach_set("value", v.astype("f"))
    return ob


NOTES = """THE WAYFINDER

Size      1.3 m, faces -Y, feet at the origin.
Actions   Idle, Walk, Run, Jump, Land, Turn_Left, Crouch, Climb, Reach, Pick_Up, Push, Pull_Lever, Inspect.
          Pick one in the Action editor with Wayfinder_Rig selected.
Rest pose Armature data > Rest Position.
Face      The box beside the head (ctrl_face) has a slider for each expression: Custom Properties.
Eyes      Move ctrl_eyes. Eyes_Follow on ctrl_face turns that off.
Legs      ctrl_foot_l/r move the feet, ctrl_knee_l/r aim the knees. IK_Leg on the foot control: 1 or 0.
Arms      Turn the arm bones. For IK set IK_Arm to 1 on ctrl_hand_l/r.
Cloth     Bone collection Secondary: cape, skirts, tail, tassels, ribbons, hair. The actions have the
          motion of these keyed. The front skirts and the tail also follow the thighs by drivers.
Detail    The Subdivision modifiers are off in the viewport and on in renders.
"""


def notes():
    bpy.data.texts.new("READ_ME").write(NOTES)


def make(rigged=True):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = bpy.context.scene
    s.name, s.render.fps = "THE_WAYFINDER", 30
    s.unit_settings.system = "METRIC"
    table = mats.make()
    all_parts = parts.parts()
    obs = {m["name"]: put(m, table) for m in all_parts}
    studio.make()
    if rigged:
        import rig
        import anim
        anim.make(rig.make(all_parts, obs))
        notes()
    return all_parts, obs


if __name__ == "__main__":
    make(len(sys.argv) < 3)
    bpy.ops.wm.save_as_mainfile(filepath=sys.argv[1], compress=True)
