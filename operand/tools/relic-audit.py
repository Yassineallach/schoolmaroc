#!/usr/bin/env python3
"""Quality audit for Relic sprites (godot/art/relics/*.png), measured against the token they sit in.

For each sprite it reports, and flags what falls outside the house rules:
  fill    share of the hexagon face covered (too small reads as an empty token, too big crowds the rim)
  centre  offset of the silhouette's centre from the face centre, in px
  stray   opaque pixels with no opaque side neighbour (speckle)
  edge    share of silhouette edge pixels that contrast with the face colour (an edge that blends in
          makes the shape melt into the token)
  dark    share of silhouette edge pixels that are dark (the outline that keeps a shape readable at 1x)
  cols    colours used

    python3 tools/relic-audit.py            # every sprite
    python3 tools/relic-audit.py unit factor
"""
import json
import math
import os
import sys

from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
ART = os.path.join(ROOT, "godot", "art", "relics")
RAD, FACE = 39.6, 0.74
RAR = {"common": (0x2F, 0x8F, 0xE8), "uncommon": (0x3D, 0xBB, 0x87), "rare": (0xF0, 0x54, 0x4A), "legendary": (0x8B, 0x64, 0xD6)}

LIMITS = {"fill_min": 0.30, "fill_max": 0.66, "centre_max": 1.5, "stray_max": 0, "edge_min": 0.85, "dark_min": 0.55}


def face_rgb(rarity):
    a = RAR.get(rarity, RAR["common"])
    return tuple(int(a[i] + (255 - a[i]) * 0.7) for i in range(3))


def inside_face(x, y):
    r = RAD * FACE
    x, y = abs(x), abs(y)
    return x <= r * math.cos(math.pi / 6) and y <= r - x * math.tan(math.pi / 6)


def lum(c):
    return 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2]


def dist(a, b):
    return math.sqrt(sum((a[i] - b[i]) ** 2 for i in range(3)))


def audit(path, rarity):
    im = Image.open(path).convert("RGBA")
    w, h = im.size
    p = im.load()
    face = face_rgb(rarity)
    # fill is measured against the face inside a 40 x 40 window, whatever the canvas size, so the
    # limits stay comparable across canvas changes
    face_px = sum(1 for y in range(40) for x in range(40) if inside_face(x + 0.5 - 20, y + 0.5 - 20))
    op = [(x, y) for y in range(h) for x in range(w) if p[x, y][3]]
    if not op:
        return None
    S = set(op)
    fill = len(op) / face_px
    xs = [x for x, _ in op]; ys = [y for _, y in op]
    cx, cy = (min(xs) + max(xs) + 1) / 2, (min(ys) + max(ys) + 1) / 2
    centre = math.hypot(cx - w / 2, cy - h / 2)
    stray = sum(1 for x, y in op if not any((x + dx, y + dy) in S for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))))
    edges = [(x, y) for x, y in op if any((x + dx, y + dy) not in S for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))]
    contrast = sum(1 for x, y in edges if dist(p[x, y][:3], face) > 70) / len(edges)
    dark = sum(1 for x, y in edges if lum(p[x, y][:3]) < lum(face) * 0.62) / len(edges)
    cols = len(set(p[x, y][:3] for x, y in op))
    flags = []
    if fill < LIMITS["fill_min"]: flags.append("small")
    if fill > LIMITS["fill_max"]: flags.append("crowded")
    if centre > LIMITS["centre_max"]: flags.append("off-centre")
    if stray > LIMITS["stray_max"]: flags.append("speckle")
    if contrast < LIMITS["edge_min"]: flags.append("edge blends")
    if dark < LIMITS["dark_min"]: flags.append("weak outline")
    return dict(fill=fill, centre=centre, stray=stray, edge=contrast, dark=dark, cols=cols, flags=flags)


def main(ids):
    cat = json.load(open(os.path.join(ROOT, "godot", "data", "catalog.json")))
    mods = {m["id"]: m for m in cat["modifiers"]}
    names = ids or [m["id"] for m in cat["modifiers"] if os.path.exists(os.path.join(ART, m["id"] + ".png"))]
    bad = 0
    for i in names:
        r = audit(os.path.join(ART, i + ".png"), mods[i]["rarity"])
        f = ", ".join(r["flags"])
        bad += bool(f)
        print(f"{i:22s} fill {r['fill']:.2f}  centre {r['centre']:4.1f}  stray {r['stray']:2d}  edge {r['edge']:.2f}  dark {r['dark']:.2f}  cols {r['cols']:2d}  {f}")
    print(f"\n{bad} of {len(names)} flagged")
    return bad


if __name__ == "__main__":
    sys.exit(1 if main(sys.argv[1:]) else 0)
