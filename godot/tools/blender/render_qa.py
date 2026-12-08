"""Turntable / pose QA renders of the Wobbler.

blender -b <file.blend> --python tools/blender/render_qa.py -- <out_dir> [views] [action:frame ...]
views: comma list of front,back,left,right,top,threequarter (default all)
"""
import math
import os
import sys

import bpy
from mathutils import Vector

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT = argv[0] if argv else "/tmp/qa"
VIEWS = (argv[1] if len(argv) > 1 else "front,back,left,right,top,threequarter").split(",")
POSES = argv[2:]
RES = int(os.environ.get("QA_RES", "700"))
SAMPLES = int(os.environ.get("QA_SAMPLES", "48"))
os.makedirs(OUT, exist_ok=True)

sc = bpy.context.scene
sc.render.engine = "CYCLES"
sc.cycles.device = "CPU"
sc.cycles.samples = SAMPLES
sc.cycles.use_denoising = True
sc.render.resolution_x = RES
sc.render.resolution_y = RES
sc.render.film_transparent = False
sc.view_settings.view_transform = "Standard"
sc.view_settings.look = "Medium High Contrast"

# soft pastel studio
world = bpy.data.worlds.new("QAWorld")
sc.world = world
world.use_nodes = True
bg = world.node_tree.nodes["Background"]
bg.inputs[0].default_value = (0.75, 0.85, 1.0, 1)
bg.inputs[1].default_value = 0.2


def light(name, kind, loc, energy, size, color=(1, 1, 1)):
    ld = bpy.data.lights.new(name, kind)
    ld.energy = energy
    ld.color = color
    if kind == "AREA":
        ld.size = size
    ob = bpy.data.objects.new(name, ld)
    sc.collection.objects.link(ob)
    ob.location = loc
    d = Vector((0, 0, 0.9)) - Vector(loc)
    ob.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
    return ob


light("Key", "AREA", (-2.2, -3.0, 3.2), 130, 2.5, (1.0, 0.95, 0.9))
light("Fill", "AREA", (3.0, -2.0, 1.6), 45, 3.0, (0.85, 0.9, 1.0))
light("Rim", "AREA", (1.6, 3.0, 2.8), 140, 2.0, (1.0, 0.85, 1.0))
light("Rim2", "AREA", (-1.8, 2.6, 2.2), 80, 2.0, (0.8, 0.95, 1.0))

# seamless curved backdrop (floor sweeping up into a wall) in a saturated pastel
BG_HEX = os.environ.get("QA_BG", "8fd3ff")
verts, faces = [], []
W, NS = 14, 24
prof = []
for i in range(NS + 1):              # floor from y=-6 to y=2, then a quarter circle up to a wall
    t = i / NS
    if t < 0.5:
        prof.append((-6 + 16 * t, 0.0))
    else:
        a_ = (t - 0.5) / 0.5 * math.pi / 2
        prof.append((2 + 3 * math.sin(a_), 3 - 3 * math.cos(a_)))
prof.append((5, 10))
for y_, z_ in prof:
    verts += [(-W, y_, z_), (W, y_, z_)]
for i in range(len(prof) - 1):
    a_ = 2 * i
    faces.append((a_, a_ + 1, a_ + 3, a_ + 2))
floor_me = bpy.data.meshes.new("QAFloor")
floor_me.from_pydata(verts, [], faces)
floor_me.shade_smooth()
floor = bpy.data.objects.new("QAFloor", floor_me)
sc.collection.objects.link(floor)
fm = bpy.data.materials.new("QAFloorMat")
fm.use_nodes = True
_c = [int(BG_HEX[i:i + 2], 16) / 255 for i in (0, 2, 4)]
_c = [(x / 12.92) if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in _c]
fm.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*_c, 1)
fm.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.9
floor_me.materials.append(fm)

cam_d = bpy.data.cameras.new("QACam")
cam_d.lens = 70
cam = bpy.data.objects.new("QACam", cam_d)
sc.collection.objects.link(cam)
sc.camera = cam

TARGET = Vector((0, 0, 0.86))
DIST = 5.4
VIEW_DIRS = {
    "front": (0, -1, 0.12),
    "back": (0, 1, 0.12),
    "left": (1, 0, 0.12),
    "right": (-1, 0, 0.12),
    "top": (0.0, -0.35, 1.0),
    "threequarter": (0.75, -1.0, 0.35),
    "threequarter_r": (-0.75, -1.0, 0.35),
    "face": (0.25, -1, 0.1),
}


def shoot(view, name):
    d = Vector(VIEW_DIRS[view]).normalized()
    dist = DIST * (0.42 if view == "face" else 1.0)
    target = Vector((0, 0, 1.45)) if view == "face" else TARGET
    cam.location = target + d * dist
    cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
    sc.render.filepath = os.path.join(OUT, name + ".png")
    bpy.ops.render.render(write_still=True)
    print("RENDERED", sc.render.filepath)


arm = next((o for o in bpy.data.objects if o.type == "ARMATURE"), None)
SHOW = [x for x in os.environ.get("QA_SHOW", "").split(",") if x]
for o in bpy.data.objects:
    if o.name.startswith(("Costume_", "Hat_", "Acc_")):
        o.hide_render = o.name not in SHOW
COLORS = os.environ.get("QA_COLORS")
if COLORS:
    up, lo = COLORS.split(",")
    def lin(h):
        c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
        return [(x / 12.92) if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c] + [1]
    mix = next(n for n in bpy.data.materials["Skin"].node_tree.nodes if n.bl_idname == "ShaderNodeMix")
    mix.inputs[6].default_value = lin(up)
    mix.inputs[7].default_value = lin(lo)
if POSES and arm:
    for spec in POSES:
        act, fr = spec.split(":")
        arm.animation_data.action = bpy.data.actions[act]
        sc.frame_set(int(fr))
        for v in VIEWS:
            shoot(v, "%s_%s_%s" % (act, fr, v))
else:
    if arm and arm.animation_data:
        arm.animation_data.action = None
        for pb in arm.pose.bones:
            pb.location = (0, 0, 0)
            pb.rotation_quaternion = (1, 0, 0, 0)
            pb.rotation_euler = (0, 0, 0)
            pb.scale = (1, 1, 1)
    for v in VIEWS:
        shoot(v, v)
