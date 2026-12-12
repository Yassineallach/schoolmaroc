#!/usr/bin/env python3
"""Pixel-level review: each Relic sprite at 4x on its token face colour (face outline drawn),
with the 1x sprite beside it, 4 per row.

    python3 tools/relic-zoom.py out.png unit factor ...
"""
import json
import math
import os
import sys

from PIL import Image, ImageDraw

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
ART = os.path.join(ROOT, "godot", "art", "relics")
RAR = {"common": (0x2F, 0x8F, 0xE8), "uncommon": (0x3D, 0xBB, 0x87), "rare": (0xF0, 0x54, 0x4A), "legendary": (0x8B, 0x64, 0xD6)}
RAD, FACE, Z = 39.6, 0.74, 4


def main():
    out, ids = sys.argv[1], sys.argv[2:]
    mods = {m["id"]: m for m in json.load(open(os.path.join(ROOT, "godot", "data", "catalog.json")))["modifiers"]}
    cw, ch, cols = 44 * Z + 74, 40 * Z + 22, 4
    sheet = Image.new("RGBA", (cw * cols, ch * math.ceil(len(ids) / cols)), (0x24, 0x2B, 0x33, 255))
    d = ImageDraw.Draw(sheet)
    for n, i in enumerate(ids):
        acc = RAR.get(mods[i]["rarity"], RAR["common"])
        face = tuple(int(acc[k] + (255 - acc[k]) * 0.7) for k in range(3))
        x0, y0 = (n % cols) * cw + 4, (n // cols) * ch + 4
        d.rectangle([x0, y0, x0 + 44 * Z - 1, y0 + 40 * Z - 1], fill=face)
        r = RAD * FACE * Z
        c = (x0 + 22 * Z, y0 + 20 * Z)
        d.polygon([(c[0] + math.cos(math.tau * k / 6 + math.pi / 6) * r, c[1] + math.sin(math.tau * k / 6 + math.pi / 6) * r) for k in range(6)], outline=acc)
        spr = Image.open(os.path.join(ART, i + ".png")).convert("RGBA")
        sheet.alpha_composite(spr.resize((spr.width * Z, spr.height * Z), Image.NEAREST), (x0, y0))
        d.rectangle([x0 + 44 * Z + 6, y0, x0 + 44 * Z + 49, y0 + 39], fill=face)
        sheet.alpha_composite(spr, (x0 + 44 * Z + 6, y0))
        d.text((x0, y0 + 40 * Z + 3), mods[i]["name"], fill=(235, 235, 235))
    sheet.save(out)
    print(out, sheet.size)


if __name__ == "__main__":
    main()
