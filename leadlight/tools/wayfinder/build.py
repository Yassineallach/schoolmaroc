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
        rig.make(all_parts, obs)
    return all_parts, obs


if __name__ == "__main__":
    make(len(sys.argv) < 3)
    bpy.ops.wm.save_as_mainfile(filepath=sys.argv[1], compress=True)
