"""The neutral studio: backdrop, three soft lights and the cameras."""
import bpy
import numpy as np
from lib import SCALE
from scene import collection, look_at, camera

VIEWS = {  # eye, at, height of the view in pixels, or a lens
    "Camera_Front": ((0, -1400, 290), (0, 0, 290), 622, None),
    "Camera_Left": ((1400, 25, 290), (0, 25, 290), 622, None),
    "Camera_Right": ((-1400, 25, 290), (0, 25, 290), 622, None),
    "Camera_Back": ((0, 1400, 290), (0, 0, 290), 622, None),
    "Camera_Three_Quarter": ((830, -1250, 420), (4, 6, 283), None, 85),
    "Camera_Face": ((150, -640, 500), (2, -10, 486), None, 110),
    "Camera_Full_Body": ((-420, -1480, 330), (0, 8, 283), None, 85),
}


def light(name, eye, at, size, watts, colour):
    d = bpy.data.lights.new(name, "AREA")
    d.shape, d.size, d.energy, d.color = "DISK", size, watts, colour
    o = bpy.data.objects.new(name, d)
    o.location = eye
    look_at(o, at)
    collection("LIGHTING").objects.link(o)


def make():
    light("Light_Key", (-1.7, -2.6, 2.4), (0, 0, 0.7), 1.6, 80, (1.0, 0.955, 0.90))
    light("Light_Fill", (2.5, -2.0, 1.2), (0, 0, 0.7), 2.4, 34, (0.90, 0.94, 1.0))
    light("Light_Rim", (1.2, 2.5, 2.3), (0, 0, 0.8), 1.4, 75, (1.0, 0.97, 0.93))
    s = bpy.context.scene
    w = bpy.data.worlds.new("Studio_World")
    s.world = w
    w.use_nodes = True
    bg = w.node_tree.nodes["Background"]
    bg.inputs[0].default_value, bg.inputs[1].default_value = (0.80, 0.81, 0.84, 1), 0.52
    # Level cameras look past the edge of the floor, so there the world shows the grey of the floor.
    t = w.node_tree
    seen, way, mix = t.nodes.new("ShaderNodeBackground"), t.nodes.new("ShaderNodeLightPath"), t.nodes.new("ShaderNodeMixShader")
    seen.inputs[0].default_value = (0.295, 0.293, 0.30, 1)
    t.links.new(way.outputs["Is Camera Ray"], mix.inputs[0])
    t.links.new(bg.outputs[0], mix.inputs[1])
    t.links.new(seen.outputs[0], mix.inputs[2])
    t.links.new(mix.outputs[0], t.nodes["World Output"].inputs[0])
    # A round floor that turns up into a wall all the way round, so each camera sees the same grey.
    n = 64
    a = np.linspace(0, 2 * np.pi, n, endpoint=False)
    prof = [(0.4, 0), (3.6, 0), (4.3, 0.08), (4.8, 0.35), (5.05, 0.9), (5.1, 5.0)]
    v = [(r * np.cos(k), r * np.sin(k), z) for r, z in prof for k in a] + [(0, 0, 0)]
    f = [(i * n + k, i * n + (k + 1) % n, (i + 1) * n + (k + 1) % n, (i + 1) * n + k) for i in range(len(prof) - 1) for k in range(n)]
    f += [(len(v) - 1, (k + 1) % n, k) for k in range(n)]
    me = bpy.data.meshes.new("Studio_Backdrop")
    me.from_pydata(v, [], [q[::-1] for q in f])
    me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    m = bpy.data.materials.new("Studio_Gray")
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value, b.inputs["Roughness"].default_value = (0.50, 0.50, 0.515, 1), 0.95
    me.materials.append(m)
    collection("PRESENTATION").objects.link(bpy.data.objects.new("Studio_Backdrop", me))
    for name, (eye, at, ortho, lens) in VIEWS.items():
        camera(name, eye, at, ortho, lens or 85)
    s.camera = bpy.data.objects["Camera_Three_Quarter"]
    s.render.engine = "CYCLES"
    s.cycles.samples, s.cycles.use_denoising, s.cycles.max_bounces = 64, True, 5
    s.render.resolution_x, s.render.resolution_y = 1200, 1500
    s.view_settings.view_transform = "Standard"


def shoot(name, out, w=1200, h=1500, spp=32):
    """Renders one camera. The wall of the backdrop is out of the way of far cameras."""
    s = bpy.context.scene
    s.camera = bpy.data.objects[name]
    s.render.resolution_x, s.render.resolution_y, s.cycles.samples = w, h, spp
    s.render.filepath = out
    bpy.ops.render.render(write_still=True)
