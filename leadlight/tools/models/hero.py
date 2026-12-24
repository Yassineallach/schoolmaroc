#!/usr/bin/env python3
"""Packs the Adventurer for the game: the light meshes, only the clips and expressions in use, no materials.

Usage: hero.py art/adventurer/game assets/models Clip [Clip ...]
"""
import json
import struct
import sys

from PIL import Image, ImageEnhance

FACES = ["Blink_L", "Blink_R", "Smile"]


def read(path):
    b = open(path, "rb").read()
    n = struct.unpack("<I", b[12:16])[0]
    return json.loads(b[20:20 + n]), b[28 + n:]


def main(source, out, clips):
    d, data = read(source + "/adventurer_light.glb")
    full, moving = read(source + "/adventurer.glb")
    if [n.get("name") for n in d["nodes"]] != [n.get("name") for n in full["nodes"]]:
        sys.exit("The two files have different bones.")
    blob, views, kept, moved = bytearray(), [], [], {}

    def keep(i, doc, raw):
        key = (doc is full, i)
        if key not in moved:
            a = dict(doc["accessors"][i])
            if "bufferView" in a:
                a["bufferView"] = view(a["bufferView"], doc, raw)
            if "sparse" in a:  # most points of an expression do not move
                a["sparse"] = {**a["sparse"], **{k: {**a["sparse"][k], "bufferView": view(a["sparse"][k]["bufferView"], doc, raw)} for k in ("indices", "values")}}
            moved[key] = len(kept)
            kept.append(a)
        return moved[key]

    def view(i, doc, raw):
        v = doc["bufferViews"][i]
        at = v.get("byteOffset", 0)
        blob.extend(b"\0" * (-len(blob) % 4))
        views.append({**v, "buffer": 0, "byteOffset": len(blob)})
        blob.extend(raw[at:at + v["byteLength"]])
        return len(views) - 1

    for m in d["meshes"]:
        names = m.get("extras", {}).get("targetNames", [])
        used = [names.index(f) for f in FACES] if names else []
        for p in m["primitives"]:
            p.pop("material", None)
            p["attributes"] = {k: keep(v, d, data) for k, v in p["attributes"].items()}
            p["indices"] = keep(p["indices"], d, data)
            if names:
                p["targets"] = [{k: keep(v, d, data) for k, v in p["targets"][i].items()} for i in used]
        if names:
            m["extras"]["targetNames"], m["weights"] = FACES, [0] * len(FACES)
    for s in d["skins"]:
        s["inverseBindMatrices"] = keep(s["inverseBindMatrices"], d, data)
    d["animations"] = [a for a in full["animations"] if a["name"].removesuffix("-loop") in clips]
    if len(d["animations"]) != len(clips):
        sys.exit("Some clips are missing.")
    for a in d["animations"]:
        for s in a["samplers"]:
            s["input"], s["output"] = keep(s["input"], full, moving), keep(s["output"], full, moving)
    for k in ("materials", "textures", "images", "samplers"):
        d.pop(k, None)
    blob.extend(b"\0" * (-len(blob) % 4))
    d["accessors"], d["bufferViews"], d["buffers"] = kept, views, [{"byteLength": len(blob)}]
    text = json.dumps(d, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    with open(out + "/adventurer.glb", "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(blob)))
        f.write(struct.pack("<I4s", len(text), b"JSON") + text)
        f.write(struct.pack("<I4s", len(blob), b"BIN\0") + blob)
    skin = Image.open(source + "/adventurer_colour.png").convert("RGB").resize((1024, 1024), Image.LANCZOS)
    # The paint of the islands brings out colour, and his red would glare.
    ImageEnhance.Color(skin).enhance(0.84).save(out + "/adventurer.jpg", quality=92)


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2], sys.argv[3:])
