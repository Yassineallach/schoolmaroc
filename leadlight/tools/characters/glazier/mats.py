"""One material for each paper, all with the same painted sheet."""
import os
import tempfile
import bpy
import numpy as np
from creases import openness
from hair import settle
from palette import PAPERS, FAMILIES
from skin import Skin

TABLE = {}


def sheet(name, a, space="sRGB"):
    """A picture that stays inside the file."""
    n = len(a)
    img = bpy.data.images.new(name, n, n)
    img.colorspace_settings.name = space
    px = np.ones((n, n, 4), "f")
    px[..., :3] = a
    img.pixels.foreach_set(px.ravel())
    img.filepath_raw, img.file_format = os.path.join(tempfile.gettempdir(), name + ".png"), "PNG"
    img.save()
    img.pack()
    img.use_fake_user = True
    return img


def paint(parts):
    """The sheets: colour and surface. The game takes the colour under a name of its own."""
    s = Skin(parts)
    s.raster()
    shade = openness(s)
    for m in parts:
        m["uv"] = m["uv"] / s.size
    rough = np.array([PAPERS[m][5] for m in s.mat])[np.maximum(s.face, 0)]
    gold = np.array([0.15 * (m == "Gold") for m in s.mat])[np.maximum(s.face, 0)]
    sheet("Glazier_Surface", np.stack([shade, rough, gold], -1), "Non-Color")
    colour = s.paint(shade)
    sheet("Glazier_Bold", colour)
    return sheet("Glazier_Paper", colour)


def make(parts):
    img = paint(parts)
    settle(next(m["shape"] for m in parts if m["name"] == "Hair"))  # the sheet is drawn for the hair as it was traced
    out = {}
    for name, row in PAPERS.items():
        m = bpy.data.materials.new(name)
        m.use_nodes = True
        m.use_fake_user = True
        m["family"] = next((f for f, k in FAMILIES.items() if name.startswith(k)), "FABRICS")
        t = m.node_tree
        b = t.nodes["Principled BSDF"]
        i = t.nodes.new("ShaderNodeTexImage")
        i.image, i.location = img, (-400, 200)
        t.links.new(i.outputs[0], b.inputs["Base Color"])
        b.inputs["Roughness"].default_value = row[5]
        b.inputs["Specular IOR Level"].default_value = 0.3
        b.inputs["Metallic"].default_value = 0.35 if name == "Gold" else 0.0
        out[name] = m
    return out
