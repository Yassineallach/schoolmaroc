"""Models and renders the game's icon in Blender: the red player climbing out of a box in a box in a box.

    pip install bpy
    python3 tools/icon/icon.py OUT.png [SIZE] [SAMPLES] [WIDTH]

WIDTH is how much of the scene is seen. 1 is the store icon, 1.5 the wider picture an Android launcher crops.
"""
import math
import sys

import bpy
from mathutils import Vector

OUT = sys.argv[1]
SIZE = int(sys.argv[2]) if len(sys.argv) > 2 else 512
SAMPLES = int(sys.argv[3]) if len(sys.argv) > 3 else 48
WIDTH = float(sys.argv[4]) if len(sys.argv) > 4 else 1.0
FACE = sys.argv[5] if len(sys.argv) > 5 else "sly"

RED, BLUE, DEEP = "f01f10", "0a7cff", "0a3796"
FLOOR, GOLDS = "d9560a", ["ffb800", "ff9600", "f96a02", "de4a04"]
CREAM, INK = "fff6e4", "1d0f12"


def linear(code):
    def one(c):
        return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
    return tuple(one(int(code[i:i + 2], 16) / 255) for i in (0, 2, 4)) + (1.0,)


def paint(name, code, rough=0.34, grain=1.0, glow=0.0):
    """Gloss paint on wood, with the grain showing through it."""
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    n, link = m.node_tree.nodes, m.node_tree.links
    b = n["Principled BSDF"]
    b.inputs["Roughness"].default_value = rough
    b.inputs["Coat Weight"].default_value = 0.22
    b.inputs["Coat Roughness"].default_value = 0.12
    base = linear(code)
    if glow:
        b.inputs["Emission Color"].default_value = base
        b.inputs["Emission Strength"].default_value = glow
    if grain == 0:
        b.inputs["Base Color"].default_value = base
        return m
    place = n.new("ShaderNodeTexCoord")
    stretch = n.new("ShaderNodeMapping")
    stretch.inputs["Scale"].default_value = (0.9, 7.0, 3.0)
    noise = n.new("ShaderNodeTexNoise")
    noise.inputs["Scale"].default_value = 1.6
    noise.inputs["Detail"].default_value = 5.0
    noise.inputs["Distortion"].default_value = 0.5
    link.new(place.outputs["Object"], stretch.inputs[0])
    link.new(stretch.outputs[0], noise.inputs["Vector"])
    ramp = n.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position, ramp.color_ramp.elements[1].position = 0.36, 0.66
    k = 1.0 - 0.13 * grain
    ramp.color_ramp.elements[0].color = (base[0] * k, base[1] * k, base[2] * k, 1)
    ramp.color_ramp.elements[1].color = base
    link.new(noise.outputs[0], ramp.inputs[0])
    link.new(ramp.outputs[0], b.inputs["Base Color"])
    bump = n.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.07 * grain
    bump.inputs["Distance"].default_value = 0.03
    link.new(noise.outputs[0], bump.inputs["Height"])
    link.new(bump.outputs[0], b.inputs["Normal"])
    return m


def solid(name, verts, faces, material, bevel=0.0, turn=0.0, steps=16):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts, [], faces)
    mesh.update()
    o = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(o)
    mesh.materials.append(material)
    for p in mesh.polygons:
        p.use_smooth = True
    if bevel:
        mod = o.modifiers.new("round", "BEVEL")
        mod.width, mod.segments = bevel, steps
        mod.limit_method, mod.angle_limit = "ANGLE", math.radians(40)
        mod.harden_normals = True
    o.rotation_euler.z = math.radians(turn)
    return o


def rounded(half_w, half_h, r, n=14):
    """A rounded rectangle, anticlockwise."""
    points = []
    for cx, cy, start in ((1, 1, 0), (-1, 1, 90), (-1, -1, 180), (1, -1, 270)):
        for i in range(n + 1):
            a = math.radians(start + 90 * i / n)
            points.append((cx * (half_w - r) + r * math.cos(a), cy * (half_h - r) + r * math.sin(a)))
    return points


def slab(name, half_w, half_h, r, low, high, material, bevel, turn=0.0):
    ring = rounded(half_w, half_h, r)
    n = len(ring)
    verts = [(x, y, low) for x, y in ring] + [(x, y, high) for x, y in ring]
    faces = [tuple(range(n - 1, -1, -1)), tuple(range(n, 2 * n))]
    faces += [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
    return solid(name, verts, faces, material, bevel, turn)


def wall(name, outer, inner, r_out, r_in, low, high, material, bevel, turn=0.0):
    a, b = rounded(outer, outer, r_out), rounded(inner, inner, r_in)
    n = len(a)
    verts = [(x, y, z) for ring, z in ((a, low), (a, high), (b, high), (b, low)) for x, y in ring]
    faces = [(s * n + i, s * n + (i + 1) % n, (s + 1) % 4 * n + (i + 1) % n, (s + 1) % 4 * n + i)
             for s in range(4) for i in range(n)]
    return solid(name, verts, faces, material, bevel, turn)


def egg(name, where, size, material, parent):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=64, ring_count=32, location=where)
    o = bpy.context.object
    o.name, o.scale = name, size
    o.data.materials.append(material)
    bpy.ops.object.shade_smooth()
    o.parent = parent
    return o


def lamp(where, at, size, power, colour):
    light = bpy.data.lights.new("lamp", "AREA")
    light.size, light.energy, light.color = size, power, colour
    o = bpy.data.objects.new("lamp", light)
    o.location = where
    o.rotation_euler = (Vector(at) - Vector(where)).to_track_quat("-Z", "Y").to_euler()
    bpy.context.collection.objects.link(o)


bpy.ops.wm.read_factory_settings(use_empty=True)

# The boxes outside the blue one, each bigger, higher and turned a little further.
inner, top, turn = 1.5, 0.2, 6.0
slab("floor", 1.7, 1.7, 0.3, -0.9, -0.6, paint("floor", FLOOR, grain=0.6), 0.02, 6)
for i, code in enumerate(GOLDS):
    wall("gold%d" % i, inner * 1.4 if i < len(GOLDS) - 1 else 12, inner, 0.46, 0.38, -0.6, top,
         paint("gold%d" % i, code, grain=0.8), 0.07, turn)
    inner, top, turn = inner * 1.27, top + 0.34, turn + 7.0

blue = paint("blue", BLUE)
wall("blue", 1.34, 1.04, 0.4, 0.24, -0.6, 0.85, blue, 0.1, -6)
slab("blue floor", 1.2, 1.2, 0.2, -0.6, -0.45, paint("deep", DEEP), 0.02, -6)

# The player.
red = paint("red", RED, rough=0.28)
body = slab("body", 0.96, 0.96, 0.3, -0.72, 0.72, red, 0.17)
white, black = paint("white", CREAM, 0.18, 0), paint("black", INK, 0.08, 0)
black.node_tree.nodes["Principled BSDF"].inputs["Specular IOR Level"].default_value = 0.2
black.node_tree.nodes["Principled BSDF"].inputs["Coat Weight"].default_value = 0.08
shine = paint("shine", "ffffff", 0.3, 0, glow=1.6)
for side in (-1, 1):
    x = side * 0.385
    egg("eye", (x, 0.16, 0.71), (0.33, 0.43, 0.13), white, body)
    egg("pupil", (x + 0.05, 0.17, 0.79), (0.2, 0.26, 0.075), black, body)
    if FACE == "sly" and side < 0:  # below the lid
        egg("shine", (x - 0.03, 0.17, 0.862), (0.062, 0.07, 0.016), shine, body)
    else:
        egg("shine", (x - 0.03, 0.29, 0.857), (0.07, 0.085, 0.016), shine, body)
if FACE == "sly":
    # One lid half down and a crooked grin: it knows something about these boxes.
    lid = egg("lid", (-0.385, 0.165, 0.712), (0.355, 0.455, 0.19), red, body)
    cut = solid("cut", [(x, y, z) for z in (-1, 1) for x, y in ((-2, -2), (2, -2), (1.2, 0.16), (-2, 0.46))],
                [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], red)
    cut.hide_render, cut.parent = True, body
    slice_ = lid.modifiers.new("cut", "BOOLEAN")
    slice_.operation, slice_.object, slice_.solver = "DIFFERENCE", cut, "EXACT"
ring = []
for i in range(64):
    a = 2 * math.pi * i / 64
    x, y = math.cos(a), math.sin(a)
    if FACE == "sly":  # higher and wider on one side
        ring.append((0.04 + 0.27 * x, -0.43 + 0.1 * x + (0.21 * (1 + 0.35 * x) if y < 0 else 0.02) * y, 0.7215))
    else:
        ring.append((0.24 * x, -0.43 + (0.24 if y < 0 else 0.03) * y, 0.7215))
inside = paint("mouth", "3a0508", 0.9, 0)
inside.node_tree.nodes["Principled BSDF"].inputs["Coat Weight"].default_value = 0
inside.node_tree.nodes["Principled BSDF"].inputs["Specular IOR Level"].default_value = 0.1
solid("mouth", ring, [tuple(range(64))], inside).parent = body
body.location = (0.0, 0.06, 1.05)
body.rotation_euler = [math.radians(a) for a in (4, -7, 9)]

lamp((-4.5, 4.0, 8.0), (0, 0, 0.5), 3.4, 560, (1.0, 0.96, 0.9))
lamp((5.0, -3.5, 6.0), (0, 0, 0.5), 5.0, 150, (1.0, 0.92, 0.88))
lamp((0.5, 6.0, 3.2), (0, 0, 1.2), 2.0, 150, (1.0, 0.8, 0.55))

scene = bpy.context.scene
scene.world = bpy.data.worlds.new("sky")
scene.world.use_nodes = True
scene.world.node_tree.nodes["Background"].inputs[0].default_value = (1.0, 0.9, 0.8, 1)
scene.world.node_tree.nodes["Background"].inputs[1].default_value = 0.5

eye, look = Vector((0, -3.6, 10.5)), Vector((0, 0.02, 0.9))
cam = bpy.data.objects.new("camera", bpy.data.cameras.new("camera"))
cam.location = eye
cam.rotation_euler = (look - eye).to_track_quat("-Z", "Y").to_euler()
cam.data.angle = 2 * math.atan(1.92 * WIDTH / (look - eye).length)
bpy.context.collection.objects.link(cam)
scene.camera = cam

scene.render.engine = "CYCLES"
scene.cycles.device, scene.cycles.samples = "CPU", SAMPLES
scene.cycles.use_denoising = True
scene.cycles.max_bounces = 6
scene.render.resolution_x = scene.render.resolution_y = SIZE
scene.view_settings.view_transform = "Standard"
scene.view_settings.exposure = 0.12
scene.render.image_settings.file_format = "PNG"
scene.render.image_settings.color_mode = "RGB"
scene.render.filepath = OUT
bpy.ops.render.render(write_still=True)
