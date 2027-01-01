#!/usr/bin/env python3
"""Packs chosen models from glTF kits into one .glb that holds shapes only.

The game gives every surface its own material by name, so textures stay outside.
TEXCOORD_1 gets normals that are smooth across hard edges, for the ink outlines.
Usage: pack.py out.glb folder/with/gltf Name[:share] [Name ...]
A share such as 0.4 keeps about that part of a model's triangles.
"""
import base64
import heapq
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


def simplify(at, uv, tris, share):
    """Collapses the edges that matter least. Every corner left is one of the old ones, so nothing else changes."""
    group, places = {}, []
    of = [group.setdefault(tuple(round(c, 4) for c in p), len(group)) for p in at]
    places = list(group)
    faces = {f: list(tris[f * 3:f * 3 + 3]) for f in range(len(tris) // 3)}
    faces = {f: t for f, t in faces.items() if len({of[k] for k in t}) == 3}
    around, quad = {}, {g: [0.0] * 10 for g in range(len(places))}

    def sub(a, b):
        return a[0] - b[0], a[1] - b[1], a[2] - b[2]

    def cross(a, b):
        return a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]

    def normal(a, b, c):
        n = cross(sub(b, a), sub(c, a))
        size = sum(k * k for k in n) ** 0.5
        return tuple(k / size for k in n) if size > 1e-12 else (0.0, 0.0, 0.0), size

    def plane(g, n, p, weight):
        v = (*n, -sum(a * b for a, b in zip(n, p)))
        k = 0
        for i in range(4):
            for j in range(i, 4):
                quad[g][k] += v[i] * v[j] * weight
                k += 1

    sides = {}
    for f, t in faces.items():
        gs = [of[k] for k in t]
        n, size = normal(*(places[g] for g in gs))
        for g in gs:
            around.setdefault(g, set()).add(f)
            plane(g, n, places[g], size)
        for i in range(3):
            sides.setdefault(frozenset((gs[i], gs[i - 1])), []).append((n, size))
    for side, of_faces in sides.items():
        if len(of_faces) == 1:  # an open edge keeps its place
            a, b = side
            m, size = normal((0, 0, 0), sub(places[b], places[a]), of_faces[0][0])
            for g in side:
                plane(g, m, places[g], size * 2 + of_faces[0][1])

    def cost(u, v):
        q = [a + b for a, b in zip(quad[u], quad[v])]
        x, y, z = places[v]
        e = q[0] * x * x + q[4] * y * y + q[7] * z * z + q[9] + 2 * (q[1] * x * y + q[2] * x * z + q[3] * x + q[5] * y * z + q[6] * y + q[8] * z)
        return max(e, 0.0) + 1e-7 * sum(c * c for c in sub(places[u], places[v]))

    heap = [(cost(u, v), u, v) for side in sides for u, v in (tuple(side), tuple(side)[::-1])]
    heapq.heapify(heap)
    want = max(4, int(len(faces) * share))
    gone = set()
    while heap and len(faces) > want:
        e, u, v = heapq.heappop(heap)
        if u in gone or v in gone or not any(v in (of[k] for k in faces[f]) for f in around[u]):
            continue
        now = cost(u, v)
        if now > e * 1.0001 + 1e-12:
            heapq.heappush(heap, (now, u, v))
            continue
        shared = [f for f in around[u] if v in (of[k] for k in faces[f])]
        new, ok = {}, True
        corners = [k for k in {k for f in around[v] for k in faces[f]} if of[k] == v]
        for f in around[u]:
            if f in shared:
                continue
            t = [min(corners, key=lambda c: sum((a - b) ** 2 for a, b in zip(uv[c], uv[k]))) if of[k] == u else k for k in faces[f]]
            before, _ = normal(*(places[of[k]] for k in faces[f]))
            after, size = normal(*(places[of[k]] for k in t))
            if size < 1e-12 or sum(a * b for a, b in zip(before, after)) < 0.35:
                ok = False
                break
            new[f] = t
        if not ok:
            continue
        for f in shared:
            for k in faces.pop(f):
                around[of[k]].discard(f)
        faces.update(new)
        around[v] |= set(new)
        quad[v] = [a + b for a, b in zip(quad[u], quad[v])]
        gone.add(u)
        for w in {of[k] for f in around[v] for k in faces[f]} - {v}:
            heapq.heappush(heap, (cost(v, w), v, w))
            heapq.heappush(heap, (cost(w, v), w, v))
    return [k for t in faces.values() for k in t]


def pack(out, folder, names):
    blob = bytearray()
    g = {"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": []}], "nodes": [], "meshes": [],
         "accessors": [], "bufferViews": [], "materials": []}
    materials = {}
    for name in names:
        name, _, share = name.partition(":")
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
                elif share:
                    old = [i[0] for i in read(d, data, p["indices"])]
                    tris = simplify(read(d, data, p["attributes"]["POSITION"]), read(d, data, p["attributes"]["TEXCOORD_0"]), old, float(share))
                    print(name, kind, len(old) // 3, "->", len(tris) // 3)
                    while len(blob) % 4:
                        blob.append(0)
                    indices = len(g["accessors"])
                    g["accessors"].append({"bufferView": len(g["bufferViews"]), "componentType": 5125, "count": len(tris), "type": "SCALAR"})
                    g["bufferViews"].append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(tris) * 4})
                    blob.extend(struct.pack(f"<{len(tris)}I", *tris))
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
