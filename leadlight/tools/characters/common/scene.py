"""Turns shapes into Blender objects."""
import bpy
import numpy as np
from lib import SCALE


def collection(path):
    """A collection by its path, such as CHARACTER/HEAD. Made if it is not there."""
    at = bpy.context.scene.collection
    for name in path.split("/"):
        nxt = next((c for c in at.children if c.name.split(".")[0] == name.split(".")[0]), None)
        if nxt is None:
            nxt = bpy.data.collections.new(name)
            at.children.link(nxt)
        at = nxt
    return at


def mesh_object(name, shape, where, materials, subdivide=1, keys=None):
    me = bpy.data.meshes.new(name)
    v = shape.all()
    me.from_pydata((v * SCALE).tolist(), [], shape.f)
    me.update()
    uv = me.uv_layers.new(name="UVMap")
    uv.data.foreach_set("uv", (np.concatenate(shape.uv) / 100.0).ravel())
    for mat in materials:
        me.materials.append(mat)
    me.polygons.foreach_set("material_index", shape.m)
    me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    at = me.attributes.new("tag", "FLOAT", "POINT")
    at.data.foreach_set("value", shape.tags())
    ob = bpy.data.objects.new(name, me)
    collection(where).objects.link(ob)
    if keys:
        ob.shape_key_add(name="Basis", from_mix=False)
        for key, other in keys.items():
            w = other.all()
            assert len(w) == len(v), (name, key)
            k = ob.shape_key_add(name=key, from_mix=False)
            k.value = 0.0
            k.data.foreach_set("co", (w * SCALE).ravel())
    if subdivide:
        s = ob.modifiers.new("Subdivision", "SUBSURF")
        s.levels = 0
        s.render_levels = subdivide
        s.uv_smooth = "PRESERVE_BOUNDARIES"
    return ob


def look_at(ob, at):
    from mathutils import Vector
    ob.rotation_euler = (Vector(at) - ob.location).to_track_quat("-Z", "Y").to_euler()


def camera(name, eye, at, ortho=None, lens=85, where="CAMERAS"):
    """eye and at are in reference pixels, ortho is the height of the view in pixels."""
    cam = bpy.data.cameras.new(name)
    ob = bpy.data.objects.new(name, cam)
    ob.location = [c * SCALE for c in eye]
    look_at(ob, [c * SCALE for c in at])
    if ortho:
        cam.type, cam.ortho_scale = "ORTHO", ortho * SCALE
    cam.lens = lens
    cam.clip_start, cam.clip_end = 0.01, 50
    collection(where).objects.link(ob)
    return ob
