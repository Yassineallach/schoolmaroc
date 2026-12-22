#!/usr/bin/env python3
"""Makes the glazier: one rigged glTF character without weapons, with only the moves in use.

Usage: figure.py in.gltf out.glb texture.jpg Drop[,Drop] Move [Move ...]
"""
import base64
import io
import json
import struct
import sys

from PIL import Image


def main(source, out, texture, drop, moves):
    d = json.load(open(source))
    data = [base64.b64decode(b["uri"].split(",", 1)[1]) for b in d["buffers"]]
    drop = drop.split(",")
    d["animations"] = [a for a in d["animations"] if a["name"] in moves]
    body = next(i for i, n in enumerate(d["nodes"]) if "skin" in n)
    skin = d["meshes"][d["nodes"][body]["mesh"]]["primitives"][0]["material"]
    for n in d["nodes"]:
        if n.get("name") in drop:
            n.pop("mesh", None)

    view = d["bufferViews"][d["images"][d["textures"][d["materials"][skin]["pbrMetallicRoughness"]["baseColorTexture"]["index"]]["source"]]["bufferView"]]
    start = view.get("byteOffset", 0)
    picture = Image.open(io.BytesIO(data[view["buffer"]][start:start + view["byteLength"]]))
    picture.convert("RGB").resize((512, 512), Image.LANCZOS).save(texture, quality=92)
    d["materials"] = [{"name": "Glazier"}]
    for key in ("images", "textures", "samplers"):
        d.pop(key, None)

    used = [n["mesh"] for n in d["nodes"] if "mesh" in n]
    d["meshes"] = [d["meshes"][m] for m in used]
    for n in d["nodes"]:
        if "mesh" in n:
            n["mesh"] = used.index(n["mesh"])

    blob, moved, kept = bytearray(), {}, []

    def keep(i):
        if i not in moved:
            a = dict(d["accessors"][i])
            v = dict(d["bufferViews"][a["bufferView"]])
            at = v.get("byteOffset", 0)
            while len(blob) % 4:
                blob.append(0)
            views.append({**v, "buffer": 0, "byteOffset": len(blob)})
            blob.extend(data[v["buffer"]][at:at + v["byteLength"]])
            a["bufferView"] = len(views) - 1
            moved[i] = len(kept)
            kept.append(a)
        return moved[i]

    views = []
    for m in d["meshes"]:
        for p in m["primitives"]:
            p["material"] = 0
            p["attributes"] = {k: keep(v) for k, v in p["attributes"].items()}
            p["indices"] = keep(p["indices"])
    for s in d["skins"]:
        s["inverseBindMatrices"] = keep(s["inverseBindMatrices"])
    for a in d["animations"]:
        for s in a["samplers"]:
            s["input"], s["output"] = keep(s["input"]), keep(s["output"])
    while len(blob) % 4:
        blob.append(0)
    d["accessors"], d["bufferViews"], d["buffers"] = kept, views, [{"byteLength": len(blob)}]
    text = json.dumps(d, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    with open(out, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(blob)))
        f.write(struct.pack("<I4s", len(text), b"JSON") + text)
        f.write(struct.pack("<I4s", len(blob), b"BIN\0") + blob)


if __name__ == "__main__":
    main(*sys.argv[1:5], sys.argv[5:])
