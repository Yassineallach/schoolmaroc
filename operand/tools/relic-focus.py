#!/usr/bin/env python3
"""Finds the part of each Relic picture that must stay on its card.

    python3 tools/relic-focus.py            (run it again after changing godot/art/relic_scenes)

Cards are taller than most pictures, so a wide picture would leave empty space above and below.
The game sizes each picture by its focus box (the character and its outlined props) and lets the
glow and sparks around it run off the card's edges. Characters and props have a dark outline and
effects do not, so the box is found by trimming each side while almost no dark pixels are lost.
Writes godot/data/relic_focus.json: id -> [x, y, w, h] in pixels of the trimmed picture
(TokenView.art_texture trims the same way). Needs Pillow.
"""
import json
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent / "godot"
MOST = 0.17           # never trim more than this share of the picture from one side
INK_LOST = 0.006      # share of the dark pixels one side may lose
ALL_LOST = 0.045      # share of all its pixels one side may lose
# Sides (l, r, t, b) where a prop the picture is about would be cut: these are not trimmed.
KEEP = {**dict.fromkeys("""order diminishing_returns dividend abstention patience prime_chip prime_mult
    exact_change shrinking_bound small_target large_target replication trident target_digit mirror
    small_numbers orbit astrolabe exchange leading_digit cantor squares second_pair final_term""".split(), "r"),
    "divisor": "l", "unit": "l", "adjacency": "lr", "even_function": "lr"}


def trim(im):
    box = im.getchannel("A").getbbox()
    if box != (0, 0, *im.size):
        box = (max(0, box[0] - 1), max(0, box[1] - 1), min(im.width, box[2] + 1), min(im.height, box[3] + 1))
    return im.crop(box)


def focus(im, keep=""):
    px = im.load()
    w, h = im.size
    solid = [(x, y) for y in range(h) for x in range(w) if px[x, y][3]]
    dark = [(x, y) for x, y in solid if sum(px[x, y][:3]) < 150]

    def side(axis, size, back):
        ink, every = [0] * size, [0] * size
        for q in dark:
            ink[q[axis]] += 1
        for q in solid:
            every[q[axis]] += 1
        if back:
            ink.reverse()
            every.reverse()
        n = a = b = 0
        while n < int(size * MOST):
            a += ink[n]
            b += every[n]
            if a > INK_LOST * len(dark) or b > ALL_LOST * len(solid):
                break
            n += 1
        return n
    left = 0 if "l" in keep else side(0, w, False)
    right = 0 if "r" in keep else side(0, w, True)
    top = 0 if "t" in keep else side(1, h, False)
    bottom = 0 if "b" in keep else side(1, h, True)
    return [left, top, w - left - right, h - top - bottom]


def main():
    out = {}
    for f in sorted((ROOT / "art/relic_scenes").glob("*.png")):
        out[f.stem] = focus(trim(Image.open(f).convert("RGBA")), KEEP.get(f.stem, ""))
    lines = ",\n".join(f'\t"{k}": {json.dumps(v)}' for k, v in out.items())
    (ROOT / "data/relic_focus.json").write_text("{\n" + lines + "\n}\n")
    print(len(out), "focus boxes")


if __name__ == "__main__":
    main()
