#!/usr/bin/env python3
"""Review sheet for Relic art: each sprite in the game's exact hexagon token (ui/token_view.gd
_draw_relic: radius 39.6, inner face 0.74, rarity colours), enlarged 2x with its name, and a row
at actual size underneath.

    python3 tools/relic-sheet.py out.png unit factor summand ...
"""
import json
import math
import os
import sys

from PIL import Image, ImageDraw

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
RAR = {"common": (0x2F, 0x8F, 0xE8), "uncommon": (0x3D, 0xBB, 0x87), "rare": (0xF0, 0x54, 0x4A),
       "legendary": (0x8B, 0x64, 0xD6)}
RAD, FACE = 39.6, 0.74


def hexagon(cx, cy, r):
    return [(cx + math.cos(math.tau * i / 6 + math.pi / 6) * r, cy + math.sin(math.tau * i / 6 + math.pi / 6) * r) for i in range(6)]


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def token(path, rarity, k):
    ss = 4
    w = int(RAD * 2.4 * k)
    im = Image.new("RGBA", (w * ss, w * ss), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    acc = RAR.get(rarity, RAR["common"])
    c, r = w * ss / 2, RAD * k * ss
    d.polygon(hexagon(c + ss * k, c + 1.3 * ss * k, r), fill=(0, 0, 0, 80))
    d.polygon(hexagon(c, c, r), fill=lerp(acc, (0, 0, 0), 0.25))
    d.polygon(hexagon(c, c, r * 0.9), fill=acc)
    d.polygon(hexagon(c, c, r * FACE), fill=lerp(acc, (255, 255, 255), 0.7))
    im = im.resize((w, w), Image.LANCZOS)
    spr = Image.open(path).convert("RGBA")
    spr = spr.resize((spr.width * k, spr.height * k), Image.NEAREST)
    im.alpha_composite(spr, (w // 2 - spr.width // 2, w // 2 - spr.height // 2))
    return im


def main():
    out, ids = sys.argv[1], sys.argv[2:]
    cat = json.load(open(os.path.join(ROOT, "godot", "data", "catalog.json")))
    mods = {m["id"]: m for m in cat["modifiers"]}
    art = os.path.join(ROOT, "godot", "art", "relics")
    cols = 6
    big = [token(os.path.join(art, i + ".png"), mods[i]["rarity"], 2) for i in ids]
    small = [token(os.path.join(art, i + ".png"), mods[i]["rarity"], 1) for i in ids]
    bw, bh = big[0].width, big[0].height + 18
    rows = math.ceil(len(ids) / cols)
    sw = small[0].width
    per = max(1, (bw * cols - 20) // (sw + 6))
    srows = math.ceil(len(ids) / per)
    sheet = Image.new("RGBA", (bw * cols, bh * rows + 30 + srows * (sw + 4)), (0x24, 0x2B, 0x33, 255))
    d = ImageDraw.Draw(sheet)
    for n, im in enumerate(big):
        x, y = (n % cols) * bw, (n // cols) * bh
        sheet.alpha_composite(im, (x, y))
        name = mods[ids[n]]["name"]
        d.text((x + bw // 2 - len(name) * 3, y + bh - 20), name, fill=(235, 235, 235))
    y0 = bh * rows + 24
    d.text((10, y0 - 18), "actual game size:", fill=(190, 190, 190))
    for n, im in enumerate(small):
        sheet.alpha_composite(im, (10 + (n % per) * (sw + 6), y0 + (n // per) * (sw + 4)))
    sheet.save(out)
    print(out, sheet.size)


if __name__ == "__main__":
    main()
