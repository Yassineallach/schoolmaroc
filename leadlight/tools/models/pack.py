#!/usr/bin/env python3
"""Packs chosen models from glTF kits into one .glb that holds shapes only.

The game gives every surface its own material by name, so textures stay outside.
TEXCOORD_1 gets normals that are smooth across hard edges, for the ink outlines.
Usage: pack.py out.glb folder/with/gltf Name [Name ...]
"""
import base64
import json
import struct
import sys
from pathlib import Path

GROW = 1.3
KEEP = ("POSITION", "NORMAL", "TEXCOORD_0", "COLOR_0")


def buffers(d, folder):
    for b in d["buffers"]:
        uri = b["uri"]
        yield base64.b64decode(uri.split(",", 1)[1]) if uri.startswith("data:") else (folder / uri).read_bytes()


def read(d, data, i):
    a = d["accessors"][i]
    v = d["bufferViews"][a["bufferView"]]
    kind = {5121: "B", 5123: "H", 5125: "I", 5126: "f"}[a["componentType"]]
    form = "<" + {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]] * kind
    start, step = v.get("byteOffset", 0) + a.get("byteOffset", 0), v.get("byteStride") or struct.calcsize(form)
    return [struct.unpack_from(form, data[v["buffer"]], start + step * k) for k in range(a["count"])]


def fold(n):
    """A direction as two numbers from 0 to 1, by unfolding an octahedron."""
    size = sum(map(abs, n)) or 1.0
    x, y, z = (c / size for c in n)
    if z < 0:
        x, y = (1 - abs(y)) * (1 if x >= 0 else -1), (1 - abs(x)) * (1 if y >= 0 else -1)
    return x * 0.5 + 0.5, y * 0.5 + 0.5


def round_normals(d, data, parts):
    """The sum of all different normals that meet at each place, per part."""
    met = {}
    for p in parts:
        for at, n in zip(read(d, data, p["attributes"]["POSITION"]), read(d, data, p["attributes"]["NORMAL"])):
            met.setdefault(tuple(round(c, 3) for c in at), set()).add(tuple(round(c, 1) for c in n))
    flat = {at: fold([sum(c) for c in zip(*ns)]) for at, ns in met.items()}
    return [[flat[tuple(round(c, 3) for c in at)] for at in read(d, data, p["attributes"]["POSITION"])] for p in parts]


def thin(at, tris):
    """Keeps every second leaf card and makes it larger. Fewer overlaps are cheaper to draw."""
    root = list(range(len(at)))

    def find(k):
        while root[k] != k:
            root[k] = root[root[k]]
            k = root[k]
        return k

    seen = {}
    for k, p in enumerate(at):
        root[find(k)] = find(seen.setdefault(p, k))
    for t in range(0, len(tris), 3):
        for k in tris[t + 1:t + 3]:
            root[find(k)] = find(tris[t])
    cards = {}
    for k in sorted(set(tris)):
        cards.setdefault(find(k), []).append(k)
    kept, out = set(), list(at)
    for card in list(cards.values())[::2]:
        mid = [sum(at[k][c] for k in card) / len(card) for c in range(3)]
        for k in card:
            out[k] = tuple(m + (c - m) * GROW for m, c in zip(mid, at[k]))
        kept.update(card)
    return out, [k for t in range(0, len(tris), 3) if tris[t] in kept for k in tris[t:t + 3]], len(cards)


def pack(out, folder, names):
    blob = bytearray()
    g = {"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": []}], "nodes": [], "meshes": [],
         "accessors": [], "bufferViews": [], "materials": []}
    materials = {}
    for name in names:
        d = json.loads((folder / f"{name}.gltf").read_text())
        data = list(buffers(d, folder))
        views, moved = {}, {}

        def accessor(i):
            if i not in moved:
                a = dict(d["accessors"][i])
                v = a["bufferView"]
                if v not in views:
                    old = dict(d["bufferViews"][v])
                    start = old.get("byteOffset", 0)
                    while len(blob) % 4:
                        blob.append(0)
                    new = {**old, "buffer": 0, "byteOffset": len(blob)}
                    blob.extend(data[old["buffer"]][start:start + old["byteLength"]])
                    views[v] = len(g["bufferViews"])
                    g["bufferViews"].append(new)
                a["bufferView"] = views[v]
                moved[i] = len(g["accessors"])
                g["accessors"].append(a)
            return moved[i]

        for node in d["nodes"]:
            if "mesh" not in node:
                continue
            parts = []
            raw = d["meshes"][node["mesh"]]["primitives"]
            for p, soft in zip(raw, round_normals(d, data, raw)):
                kind = d["materials"][p["material"]]["name"]
                if kind not in materials:
                    materials[kind] = len(g["materials"])
                    g["materials"].append({"name": kind})
                shape = {k: accessor(v) for k, v in p["attributes"].items() if k in KEEP}
                while len(blob) % 4:
                    blob.append(0)
                g["bufferViews"].append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(soft) * 8})
                soft_view = len(g["bufferViews"]) - 1
                blob.extend(b"".join(struct.pack("<2f", *uv) for uv in soft))
                indices = accessor(p["indices"])
                if kind.startswith("Leaves_"):
                    at, tris, cards = thin(read(d, data, p["attributes"]["POSITION"]), [i[0] for i in read(d, data, p["indices"])])
                    print(name, kind, cards, "cards")
                    shape["POSITION"], indices = len(g["accessors"]), len(g["accessors"]) + 1
                    for flat, form, note in ((sum(at, ()), "f", {"componentType": 5126, "count": len(at), "type": "VEC3",
                                                    "min": [min(c) for c in zip(*at)], "max": [max(c) for c in zip(*at)]}),
                                                   (tris, "I", {"componentType": 5125, "count": len(tris), "type": "SCALAR"})):
                        g["accessors"].append({"bufferView": len(g["bufferViews"]), **note})
                        g["bufferViews"].append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(flat) * 4})
                        blob.extend(struct.pack(f"<{len(flat)}{form}", *flat))
                shape["TEXCOORD_1"] = len(g["accessors"])
                g["accessors"].append({"bufferView": soft_view, "componentType": 5126, "count": len(soft), "type": "VEC2"})
                parts.append({"attributes": shape,
                              "indices": indices, "material": materials[kind]})
            place = {k: node[k] for k in ("translation", "rotation", "scale", "matrix") if k in node}
            g["scenes"][0]["nodes"].append(len(g["nodes"]))
            g["nodes"].append({"name": name, "mesh": len(g["meshes"]), **place})
            g["meshes"].append({"name": name, "primitives": parts})
    while len(blob) % 4:
        blob.append(0)
    g["buffers"] = [{"byteLength": len(blob)}]
    text = json.dumps(g, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    with open(out, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(blob)))
        f.write(struct.pack("<I4s", len(text), b"JSON") + text)
        f.write(struct.pack("<I4s", len(blob), b"BIN\0") + blob)


if __name__ == "__main__":
    pack(sys.argv[1], Path(sys.argv[2]), sys.argv[3:])
