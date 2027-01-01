"""Builds a blonde hairstyle of folded paper: big angular locks, layer over layer, as real closed meshes.

Blender 4.2 or newer. Open it in the Text Editor and press Run Script, or run
    blender --background --python origami_hair.py -- hair.blend
Running it again replaces only what it made before.

Axes: the face looks toward -Y, his left is +X, up is +Z. The middle of the head is the origin of "Hair_Root".
Lengths in the tables are units of the model sheet; SCALE turns them into Blender units.
"""
import math
import random
import sys

import bpy
from mathutils import Vector

SCALE = 0.01            # the hair is about 2.4 Blender units wide
SEED = 7                # another number gives other small irregularities, never another hairstyle
MESS = 1.0              # 0 is tidy, 1 is tousled
FOLD_EDGES = True       # thin cream edges along the folds, as a Bevel modifier that can be switched off
STUDIO = True           # camera and soft lights, in a collection of their own

ROOT = "Origami_Hair"
WHORL = Vector((-6, 12, 76))             # the point on the crown where the folds meet
RADII = Vector((80, 82, 78))            # of the head under the hair
NAPE = 104                              # the same for the height below the middle

# name: base colour, linear light is worked out below
PALETTE = {
    "Hair_Cream_Highlight": "F9E2B6",
    "Hair_Pale_Golden": "EFCB92",
    "Hair_Warm_Honey": "DCAB6A",
    "Hair_Muted_Ochre": "B98245",
    "Hair_Golden_Brown": "936132",
    "Hair_Fold_Edge": "FFF1D2",
}
CREAM, PALE, HONEY, OCHRE, BROWN, EDGE = range(6)

# Every lock: name, root, tip, width, height of its ridge, where the ridge lies across it (-0.5 to 0.5), how far it bends sideways.
LOCKS = {
    "Crown": [
        ("Front_Left_Wing", None, (82, -27, 74), 60, 13, 0.09, 4),
        ("Left_Wing", None, (115, 4, 42), 55, 12, -0.18, 5),
        ("Left_Back", None, (99, 67, 21), 61, 16, 0.1, -11),
        ("Back_Left", None, (57, 97, 58), 53, 13, -0.25, 8),
        ("Back", None, (18, 121, 15), 60, 17, 0.15, -12),
        ("Back_Right", None, (-38, 98, 25), 59, 13, -0.11, -14),
        ("Right_Back", None, (-79, 68, 40), 57, 8, 0.05, 1),
        ("Right_Wing", None, (-116, 1, 31), 69, 11, -0.02, -10),
        ("Right_Front", None, (-115, -41, 13), 61, 9, 0.1, 5),
        ("Front_Right", None, (-79, -93, 26), 59, 13, -0.13, -6),
        ("Front", None, (58, -85, 47), 62, 14, 0.04, 24),
        ("Front_Left", None, (117, -66, 33), 73, 17, -0.07, 18),
    ],
    "Fringe": [
        ("Parting_Curl", (-42, -57, 61), (4, -113, 45), 31, 11, 0.22, 7),
        ("Sweep_1", (-41, -60, 53), (11, -98, 5), 44, 12, -0.16, 12),
        ("Sweep_2", (-17, -48, 57), (56, -100, -11), 60, 14, 0.08, 13),
        ("Sweep_3", (-8, -48, 66), (93, -60, -35), 63, 17, -0.09, 15),
        ("Sweep_4", (32, -29, 57), (110, -30, -18), 61, 15, 0.13, 2),
        ("Right_1", (-32, -60, 50), (-64, -92, -14), 42, 13, 0.14, -9),
        ("Right_2", (-53, -45, 55), (-94, -67, -17), 53, 16, -0.13, -9),
        ("Right_3", (-56, -27, 61), (-102, -17, -10), 66, 14, 0.15, -14),
    ],
    "Side_Left": [
        ("Sideburn", (72, -37, -1), (85, -37, -47), 25, 9, 0.08, 3),
        ("Over_Ear", (74, 14, 60), (121, 18, -16), 57, 17, -0.14, 11),
        ("Behind_Ear_1", (61, 41, 62), (98, 54, -11), 52, 17, 0.03, -13),
        ("Behind_Ear_2", (64, 39, 22), (98, 69, -60), 53, 14, -0.14, 8),
        ("Low", (55, 55, -9), (52, 71, -75), 35, 10, 0.1, -8),
    ],
    "Side_Right": [
        ("Sideburn", (-75, -46, 6), (-71, -55, -48), 27, 7, -0.05, -3),
        ("Over_Ear", (-64, 8, 56), (-111, 12, -16), 56, 17, 0.14, -9),
        ("Behind_Ear_1", (-64, 38, 49), (-106, 54, -17), 66, 17, -0.12, 5),
        ("Behind_Ear_2", (-65, 39, 16), (-85, 62, -59), 47, 16, 0.11, -6),
        ("Low", (-52, 67, -23), (-45, 71, -67), 37, 14, -0.24, 6),
    ],
    "Back": [
        ("Upper_1", (40, 55, 61), (85, 91, -11), 64, 17, 0.22, -12),
        ("Upper_2", (24, 59, 62), (34, 121, -26), 54, 17, -0.11, -12),
        ("Upper_3", (3, 56, 62), (-25, 113, -19), 61, 18, 0.08, -12),
        ("Upper_4", (-42, 37, 67), (-77, 105, -29), 66, 17, -0.12, -4),
        ("Middle_1", (54, 69, 25), (66, 80, -66), 68, 15, -0.09, 6),
        ("Middle_2", (17, 78, 15), (5, 104, -72), 54, 17, 0.09, -12),
        ("Middle_3", (-7, 69, 20), (-34, 103, -52), 51, 14, -0.06, -10),
        ("Middle_4", (-46, 70, 7), (-70, 88, -62), 50, 15, 0.03, -13),
    ],
    "Nape": [
        ("Nape_1", (50, 69, -29), (48, 59, -85), 42, 11, 0.19, 2),
        ("Nape_2", (20, 71, -12), (19, 83, -86), 51, 13, -0.24, -9),
        ("Nape_3", (-10, 82, -26), (-20, 73, -90), 43, 11, 0.24, 7),
        ("Nape_4", (-24, 51, -39), (-42, 70, -71), 44, 14, -0.23, 2),
    ],
}

# Smaller points that split off a lock: where along it, to which side, and how long.
SPLITS = {
    "Crown_Front": (0.50, 1, 0.52), "Crown_Back_Right": (0.50, 1, 0.50),
    "Fringe_Sweep_2": (0.46, -1, 0.50), "Fringe_Sweep_3": (0.50, 1, 0.50), "Fringe_Right_3": (0.50, -1, 0.50),
    "Side_Left_Over_Ear": (0.45, 1, 0.52), "Side_Right_Behind_Ear_1": (0.48, 1, 0.50), "Back_Upper_2": (0.50, -1, 0.50), "Back_Middle_3": (0.48, 1, 0.50),
}

# Lower edge of the main mass: turn from the front in degrees, height.
HAIRLINE = [(0, 40), (38, 34), (60, 10), (80, -8), (100, -6), (118, -34), (134, -58), (180, -66)]


def linear(hex_colour):
    def one(c):
        return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
    return tuple(one(int(hex_colour[i:i + 2], 16) / 255) for i in (0, 2, 4))


def curve(x, table):
    for (x0, y0), (x1, y1) in zip(table, table[1:]):
        if x <= x1:
            return y0 + (y1 - y0) * (x - x0) / (x1 - x0)
    return table[-1][1]


def radii(d):
    return Vector((RADII.x, RADII.y, RADII.z if d.z >= 0 else NAPE))


def on_head(p):
    """The point of the head under p, the way out of it there, and how far p stands off."""
    r = radii(p)
    k = math.sqrt(sum((p[i] / r[i]) ** 2 for i in range(3)))
    q = p / k
    return q, Vector([q[i] / r[i] ** 2 for i in range(3)]).normalized(), (p - q).length * (1 if k > 1 else -1)


def tone(centre, normal, under, rng):
    """Chooses the paper of a face by how it is turned against the head round it."""
    way = on_head(centre)[1]
    left = Vector((way.y, -way.x, 0))
    light = (normal - way).dot(left * 0.30 + Vector((0, 0, 0.95))) + 0.22 * way.z + rng.uniform(-0.16, 0.16)
    if under:
        return OCHRE if light > -0.9 else BROWN
    return CREAM if light > 0.34 else PALE if light > -0.06 else HONEY if light > -0.50 else OCHRE


def mesh_object(name, points, faces, under, parent, folder, materials, rng, edges=True):
    """A closed mesh with flat faces. Each face takes one of the papers and a shade of its own."""
    me = bpy.data.meshes.new(name)
    me.from_pydata([p * SCALE for p in points], [], faces)
    for m in materials:
        me.materials.append(m)
    shade = me.color_attributes.new("Fold_Shade", "FLOAT_COLOR", "CORNER")
    for f in me.polygons:
        f.use_smooth = False
        f.material_index = tone(f.center / SCALE, f.normal, under(f.index), rng)
        v = rng.uniform(0.91, 1.04)
        for i in f.loop_indices:
            shade.data[i].color = (v, v * rng.uniform(0.985, 1.0), v * 0.985, 1)
    me.validate()
    o = bpy.data.objects.new(name, me)
    folder.objects.link(o)
    o.parent = parent
    if FOLD_EDGES and edges:
        b = o.modifiers.new("Fold_Edges", "BEVEL")
        b.width, b.segments, b.limit_method, b.angle_limit = 0.55 * SCALE, 1, "ANGLE", math.radians(9)
        b.material = EDGE
    return o


def outward(points, faces):
    """Turns a closed shape the right way out."""
    volume = sum(points[a].dot(points[b].cross(points[c])) for a, b, c in faces)
    return faces if volume > 0 else [f[::-1] for f in faces]


def lock_shape(root, tip, width, height, lean, bend, rng, crown=False):
    """Corners and triangles of one lock: a folded wedge that grows out of the head and ends in one sharp point.

    Three rings of four corners: left edge, ridge, right edge and keel. The keel stays on the head while the ridge
    climbs, so the lock gets thicker toward its point and shows a deep underside. Locks of the crown start in the
    whorl, where all ridges meet. The others start below the surface and grow out of it."""
    stand = on_head(tip)[2]
    layer = (2 if tip.z > 40 else -2) if crown else 0  # high locks lie over low ones
    rows = []
    first = (0.0, 0.05, 21 / height, 1.0) if crown else (0.0, 0.12, -4 / height, 7.0)
    for t, wide, high, keel in (first, (0.34, 1.0, 1.2, 1.5), (0.67, 0.80, 1.15, 1.0)):
        q, n, _ = on_head(root.lerp(tip, t))
        rise = stand * t ** 1.5
        along = (tip - root).normalized()
        side = along.cross(n).normalized()
        q = q + side * bend * math.sin(math.pi * t)
        j = [rng.uniform(-1, 1) * MESS for _ in range(6)]
        w = width * wide
        edge = 3 + layer * (t > 0) if t or crown else -6
        fold = lean + (0.15 * (-1) ** len(rows) + 0.05 * j[0]) * MESS * (t > 0)
        rows += [[q - side * w * (0.5 + 0.06 * j[1]) + n * (rise * 0.42 + edge + 2.0 * j[2] * t) + along * 5 * j[3] * t,
                  q + side * w * fold + n * (rise + height * high + layer * (t > 0)),
                  q + side * w * (0.5 + 0.06 * j[4]) + n * (rise * 0.42 + edge + 2.0 * j[5] * t) - along * 5 * j[3] * t,
                  q - n * keel + n * rise * 0.06]]
    points = [p for r in rows for p in r] + [tip]
    faces, below = [(0, 2, 1), (0, 3, 2)], {1}
    for r in range(2):
        for k in range(4):
            a, b = r * 4 + k, r * 4 + (k + 1) % 4
            c, d = b + 4, a + 4
            # The fold of each panel runs the way that lets the paper bulge out.
            middle = sum((points[i] for i in (a, b, c, d)), Vector()) / 4
            core = sum(points[r * 4:r * 4 + 8], Vector()) / 8
            if ((points[a] + points[c]) / 2 - (points[b] + points[d]) / 2).dot(middle - core) > 0:
                new = [(a, b, c), (a, c, d)]
            else:
                new = [(a, b, d), (b, c, d)]
            if k > 1:
                below |= {len(faces), len(faces) + 1}
            faces += new
    for k in range(4):
        if k > 1:
            below.add(len(faces))
        faces.append((8 + k, 8 + (k + 1) % 4, 12))
    return points, outward_from(points, faces), below


def outward_from(points, faces):
    """The same for a shape that lies away from the origin."""
    c = sum(points, Vector()) / len(points)
    return outward([p - c for p in points], faces)


def main_mass(rng):
    """A faceted shell under the locks, so that no gap shows the head. It is closed and has its own thickness."""
    turns, rows = 18, 8
    points, faces = [], []
    for thick in (4.0, -7.0):
        points.append(WHORL.normalized() * (on_head(WHORL)[0].length + thick))
        for r in range(1, rows):
            for k in range(turns):
                a = 360 * (k + 0.5 * (r % 2)) / turns
                low = curve(min(a % 360, 360 - a % 360), HAIRLINE)
                z = 70 + (low - 70) * (r / (rows - 1)) ** 1.25
                flat = math.sqrt(max(1 - (z / (RADII.z if z >= 0 else NAPE)) ** 2, 0.02))
                p = Vector((math.sin(math.radians(a)) * RADII.x * flat, -math.cos(math.radians(a)) * RADII.y * flat, z))
                q, n, _ = on_head(p)
                points.append(q + n * (thick + (rng.uniform(-1.5, 1.5) if thick > 0 else 0)))
    size = 1 + turns * (rows - 1)
    for s in (0, size):
        new = [(s, s + 1 + k, s + 1 + (k + 1) % turns) for k in range(turns)]
        for r in range(rows - 2):
            for k in range(turns):
                a, b = s + 1 + r * turns + k, s + 1 + r * turns + (k + 1) % turns
                c, d = b + turns, a + turns
                new += [(a, d, b), (b, d, c)] if r % 2 == 0 else [(a, d, c), (a, c, b)]
        faces += new if s == 0 else [f[::-1] for f in new]
    last = 1 + turns * (rows - 2)
    for k in range(turns):
        a, b = last + k, last + (k + 1) % turns
        faces += [(a, a + size, b), (b, a + size, b + size)]
    return points, outward(points, faces)


def split_shape(at, side, length, root, tip, width, height, rng):
    """A smaller point beside the main one, grown out of the same lock."""
    start = root.lerp(tip, at * 0.55)
    q, n, _ = on_head(root.lerp(tip, at))
    across = (tip - root).cross(n).normalized() * side
    q, n, _ = on_head(root.lerp(tip, min(at + length, 0.97)) + across * width * 0.74)
    end = q + n * max(on_head(tip)[2] * 0.72, 8)
    return lock_shape(start + across * width * 0.16, end, width * 0.66, height * 0.8, 0.1 * side, 3 * side, rng)


def paper(name, hex_colour):
    """Matte paper. The colour attribute gives each face its own slight shade."""
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True
    t = m.node_tree
    t.nodes.clear()
    out, b = t.nodes.new("ShaderNodeOutputMaterial"), t.nodes.new("ShaderNodeBsdfPrincipled")
    mix, own = t.nodes.new("ShaderNodeMix"), t.nodes.new("ShaderNodeVertexColor")
    colour = (*linear(hex_colour), 1)
    own.layer_name = "Fold_Shade"
    mix.data_type, mix.blend_type = "RGBA", "MULTIPLY"
    mix.inputs[0].default_value, mix.inputs[6].default_value = 1, colour
    t.links.new(own.outputs[0], mix.inputs[7])
    t.links.new(mix.outputs[2], b.inputs["Base Color"])
    t.links.new(b.outputs[0], out.inputs[0])
    b.inputs["Roughness"].default_value, b.inputs["Metallic"].default_value = 0.92, 0
    b.inputs["Specular IOR Level"].default_value = 0.12
    for k, n in enumerate((own, mix, b, out)):
        n.location = (k * 240 - 480, 0)
    m.diffuse_color, m.roughness, m.metallic = colour, 0.92, 0
    return m


def clear():
    top = bpy.data.collections.get(ROOT)
    if not top:
        return
    for o in list(top.all_objects):
        store = {"MESH": bpy.data.meshes, "CAMERA": bpy.data.cameras, "LIGHT": bpy.data.lights}.get(o.type)
        data = o.data
        bpy.data.objects.remove(o)
        if store and data.users == 0:
            store.remove(data)
    for c in list(top.children_recursive) + [top]:
        bpy.data.collections.remove(c)


def folder(name, parent):
    c = bpy.data.collections.new(name)
    parent.children.link(c)
    return c


def studio(parent):
    """A camera and three soft lights, to look at the hair at once."""
    c = folder("Hair_Studio", parent)

    def aim(name, data, eye):
        o = bpy.data.objects.new(name, data)
        o.location = eye
        o.rotation_euler = (-Vector(eye)).to_track_quat("-Z", "Y").to_euler()
        c.objects.link(o)
        return o
    for name, eye, size, watts, colour in (("Hair_Key_Light", (-3.2, -4.2, 4.2), 2.6, 215, (1, 0.96, 0.90)), ("Hair_Fill_Light", (4.5, -3, 1.2), 4, 60, (0.92, 0.95, 1)), ("Hair_Rim_Light", (1.5, 4.5, 3.4), 2.6, 150, (1, 0.97, 0.92))):
        d = bpy.data.lights.new(name, "AREA")
        d.shape, d.size, d.energy, d.color = "DISK", size, watts, colour
        aim(name, d, eye)
    d = bpy.data.cameras.new("Hair_Camera")
    d.lens = 85
    bpy.context.scene.camera = aim("Hair_Camera", d, (-2.6, -7.2, 2.2))


def build():
    clear()
    rng = random.Random(SEED)
    top = bpy.data.collections.new(ROOT)
    bpy.context.scene.collection.children.link(top)
    materials = [paper(n, c) for n, c in PALETTE.items()]
    root = bpy.data.objects.new("Hair_Root", None)
    root.empty_display_size = 20 * SCALE
    top.objects.link(root)

    points, faces = main_mass(rng)
    half = (len(faces) - 36) // 2  # the outer side comes first
    mass = mesh_object("Hair_Main_Mass", points, faces, lambda i: i >= half, root, folder("Hair_Main_Mass", top), materials, rng, edges=False)
    made = [mass]
    for group, locks in LOCKS.items():
        c = folder("Hair_" + group, top)
        for name, start, tip, width, height, lean, bend in locks:
            full = f"{group}_{name}"
            tip = Vector(tip)
            crown = start is None
            start = WHORL.copy() if crown else Vector(start)
            points, faces, below = lock_shape(start, tip, width, height, lean, bend, rng, crown)
            made.append(mesh_object("Hair_" + full, points, faces, below.__contains__, root, c, materials, rng))
            if full in SPLITS:
                points, faces, below = split_shape(*SPLITS[full], start, tip, width, height, rng)
                made.append(mesh_object("Hair_" + full + "_Split", points, faces, below.__contains__, root, c, materials, rng))
    if STUDIO:
        studio(top)
    print("Origami hair: %d objects, %d triangles" % (len(made), sum(len(o.data.polygons) for o in made)))
    return made


if __name__ == "__main__":
    build()
    if "--" in sys.argv and len(sys.argv) > sys.argv.index("--") + 1:
        bpy.ops.wm.save_as_mainfile(filepath=sys.argv[sys.argv.index("--") + 1])
