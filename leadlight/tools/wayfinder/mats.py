"""Materials. Each blends from its colour to a shade colour in the folds, and to a second tint
where the paint asks for it."""
import bpy
import numpy as np


def rgb(h):
    c = np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)])
    return tuple(np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)) + (1.0,)


# colour, shade, tint, roughness, metal, weave (threads for each pixel), sheen, subsurface
TABLE = {
    "FABRICS": {
        "Fabric_Ivory": ("f4e7cb", "c6a67c", "fdf3dc", 0.86, 0, 0.8, 0.25, 0),
        "Fabric_Cape_Lining": ("c3a57f", "866a4c", "d9bf98", 0.9, 0, 0.8, 0.2, 0),
        "Fabric_White": ("f3ede6", "b7aca8", "fffaf4", 0.84, 0, 0.9, 0.25, 0),
        "Fabric_Gray": ("aba7a8", "6f6b74", "c0bcbc", 0.88, 0, 0.7, 0.3, 0),
        "Fabric_Undershirt": ("b9b7bb", "7c7a86", "cbc9cc", 0.86, 0, 0.9, 0.2, 0),
        "Fabric_Navy": ("2f3446", "171a27", "4a5168", 0.78, 0, 0.8, 0.08, 0),
        "Fabric_Gold": ("d2a146", "8a5a1e", "ecc777", 0.5, 0.3, 1.1, 0.1, 0),
        "Leather_White": ("f1ebe4", "b3a6a0", "fffaf2", 0.52, 0, 0, 0, 0),
        "Sole_Rubber": ("b08146", "6b4824", "c89a5c", 0.75, 0, 0, 0, 0),
        "Sole_Tread": ("8f6636", "573a1c", "a87b46", 0.8, 0, 0, 0, 0),
    },
    "METALS": {
        "Gold_Polished": ("e3ad48", "8c5719", "f7d58a", 0.33, 0.8, 0, 0, 0),
    },
    "SKIN": {
        "Skin": ("f9d3b8", "dc9a80", "f0977f", 0.55, 0, 0, 0, 0.10),
        "Mouth_Inside": ("8c3b3b", "4a1a1e", "b85a56", 0.5, 0, 0, 0, 0),
        "Nail": ("fbd9ca", "e6a894", "fff0e8", 0.3, 0, 0, 0, 0.05),
        "Teeth": ("fbf6ee", "d9cfc4", "ffffff", 0.35, 0, 0, 0, 0),
    },
    "HAIR": {
        "Hair_Silver": ("e2dcda", "857d87", "a79fa5", 0.5, 0, 0, 0.1, 0),
        "Hair_Under": ("a9a2a6", "857d84", "a9a2a6", 0.7, 0, 0, 0, 0),
        "Brow": ("938b8b", "6d6568", "a8a0a0", 0.7, 0, 0, 0, 0),
        "Lash": ("2e1e1d", "1a100f", "4a3230", 0.6, 0, 0, 0, 0),
    },
    "EYES": {
        "Eye_White": ("f7f2ee", "c9bcc0", "ffffff", 0.25, 0, 0, 0, 0),
        "Eye_Iris": ("c48216", "4a2208", "f8c94a", 0.25, 0, 0, 0, 0),
        "Eye_Pupil": ("241008", "120803", "3a1c0c", 0.2, 0, 0, 0, 0),
        "Eye_Highlight": ("ffffff", "ffffff", "ffffff", 0.2, 0, 0, 0, 0),
    },
}


def build(name, row):
    colour, shade, tint, rough, metal, weave, sheen, sss = row
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    m.use_backface_culling = False
    m.diffuse_color = rgb(colour)
    t = m.node_tree
    b = t.nodes["Principled BSDF"]
    b.location, t.nodes["Material Output"].location = (500, 0), (800, 0)

    def node(kind, x, y, **k):
        n = t.nodes.new(kind)
        n.location = (x, y)
        for a, v in k.items():
            setattr(n, a, v)
        return n

    def attr(which, y):
        return node("ShaderNodeAttribute", -900, y, attribute_name=which).outputs["Fac"]

    def mix(fac, a, c, x, y, blend="MIX"):
        n = node("ShaderNodeMix", x, y, data_type="RGBA", blend_type=blend)
        t.links.new(fac, n.inputs[0]) if not isinstance(fac, float) else setattr(n.inputs[0], "default_value", fac)
        for s, v in ((6, a), (7, c)):
            if isinstance(v, tuple):
                n.inputs[s].default_value = v
            else:
                t.links.new(v, n.inputs[s])
        return n.outputs[2]
    tinted = mix(attr("tint", 200), rgb(colour), rgb(tint), -600, 200)
    shaded = mix(attr("shade", -50), tinted, rgb(shade), -350, 150)
    out = shaded
    if name != "Eye_Highlight":
        # Slow variation keeps large areas from looking like plastic.
        pos = node("ShaderNodeTexCoord", -900, -300)
        spots = node("ShaderNodeTexNoise", -650, -300)
        spots.inputs["Scale"].default_value, spots.inputs["Detail"].default_value = 9, 3
        t.links.new(pos.outputs["Object"], spots.inputs["Vector"])
        r = node("ShaderNodeMapRange", -400, -300)
        r.inputs["To Min"].default_value, r.inputs["To Max"].default_value = 0.0, 0.16 if not metal else 0.35
        t.links.new(spots.outputs[0], r.inputs["Value"])
        out = mix(r.outputs[0], shaded, rgb(shade), -100, 100)
        if weave or metal:
            q = node("ShaderNodeMapRange", -100, -200)
            q.inputs["To Min"].default_value, q.inputs["To Max"].default_value = rough - 0.07, rough + 0.09
            t.links.new(spots.outputs[0], q.inputs["Value"])
            t.links.new(q.outputs[0], b.inputs["Roughness"])
    t.links.new(out, b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    if sheen:
        b.inputs["Sheen Weight"].default_value = sheen
        b.inputs["Sheen Roughness"].default_value = 0.5
    if sss:
        b.inputs["Subsurface Weight"].default_value = sss
        b.inputs["Subsurface Radius"].default_value = (1.0, 0.35, 0.2)
        b.inputs["Subsurface Scale"].default_value = 0.012
    if name == "Eye_Highlight":
        b.inputs["Emission Color"].default_value = (1, 1, 1, 1)
        b.inputs["Emission Strength"].default_value = 0.9
    if name == "Eye_Iris":
        t.links.new(out, b.inputs["Emission Color"])
        b.inputs["Emission Strength"].default_value = 0.18
    if weave:
        uv = node("ShaderNodeUVMap", -900, -600, uv_map="UVMap")
        waves = []
        for i, way in enumerate(("X", "Y")):
            w = node("ShaderNodeTexWave", -650, -550 - 250 * i, bands_direction=way)
            w.inputs["Scale"].default_value = 100 * weave / 3.2
            w.inputs["Distortion"].default_value, w.inputs["Detail"].default_value = 0.6, 1
            t.links.new(uv.outputs[0], w.inputs["Vector"])
            waves.append(w.outputs[1])
        k = node("ShaderNodeMath", -400, -600, operation="MAXIMUM")
        t.links.new(waves[0], k.inputs[0])
        t.links.new(waves[1], k.inputs[1])
        u = node("ShaderNodeBump", 200, -450)
        u.inputs["Strength"].default_value, u.inputs["Distance"].default_value = 0.22, 0.0008
        t.links.new(k.outputs[0], u.inputs["Height"])
        t.links.new(u.outputs[0], b.inputs["Normal"])
    return m


def make():
    """All materials, and the material library kept in the file by family."""
    out = {}
    for family, rows in TABLE.items():
        for name, row in rows.items():
            m = build(name, row)
            m.use_fake_user = True
            m["family"] = family
            out[name] = m
    return out
