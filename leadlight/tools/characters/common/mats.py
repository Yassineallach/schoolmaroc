"""Materials. Each blends from its colour to a shade colour in the folds, and to a second tint
where the paint asks for it."""
import bpy
import numpy as np
from palette import TABLE


def rgb(h):
    c = np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)])
    return tuple(np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)) + (1.0,)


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
        worn = name in ("Fabric_Tan", "Fabric_Rust", "Leather_Belt", "Leather_Cuff")
        spots.inputs["Scale"].default_value, spots.inputs["Detail"].default_value = 55 if worn else 9, 3
        t.links.new(pos.outputs["Object"], spots.inputs["Vector"])
        r = node("ShaderNodeMapRange", -400, -300)
        if worn:  # small chips with clear edges
            r.inputs["From Min"].default_value, r.inputs["From Max"].default_value = 0.53, 0.62
        r.inputs["To Min"].default_value, r.inputs["To Max"].default_value = 0.0, (0.6 if weave else 0.3) if worn else 0.35 if metal else 0.16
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
    # Dark parts would turn grey in the reflected studio.
    if name in ("Lash", "Brow", "Eye_Pupil", "Eye_Iris"):
        b.inputs["Specular IOR Level"].default_value = 0.08
    if name.startswith("Hair"):
        b.inputs["Specular IOR Level"].default_value = 0.3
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


def make(parts=None):
    """All materials, and the material library kept in the file by family."""
    out = {}
    for family, rows in TABLE.items():
        for name, row in rows.items():
            m = build(name, row)
            m.use_fake_user = True
            m["family"] = family
            out[name] = m
    return out
