"""Makes the files Android and the stores want out of the two renders of icon.py. Needs Pillow.

    python3 tools/icon/icon.py STORE.png 1024 44 1
    python3 tools/icon/icon.py WIDE.png 864 32 1.5
    python3 tools/icon/launcher.py STORE.png WIDE.png

A launcher shows the middle two thirds of its picture and cuts that to a shape, so it gets the wide one.
"""
import math
import os
import sys

from PIL import Image, ImageDraw

HERE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
store, wide = (Image.open(p).convert("RGB") for p in sys.argv[1:3])
best = Image.Resampling.LANCZOS


def save(image, path):
    image.save(os.path.join(HERE, path), optimize=True)


save(store, "docs/store/icon-1024.png")
save(store.resize((512, 512), best), "docs/store/icon-512.png")
save(store.resize((512, 512), best), "assets/icon/icon.png")
save(wide.resize((432, 432), best), "assets/icon/foreground.png")
save(Image.new("RGB", (432, 432), "#f98a06"), "assets/icon/background.png")

# One colour, for phones that tint their icons. Measured on the 512 pixel icon.
BIG = 4
shape = Image.new("L", (432 * BIG, 432 * BIG), 0)


def block(centre, half, r, turn, fill):
    """A rounded square, turned clockwise."""
    size = 512
    tile = Image.new("L", (size * BIG, size * BIG), 0)
    ImageDraw.Draw(tile).rounded_rectangle([(c - half) * BIG for c in centre] + [(c + half) * BIG for c in centre], r * BIG, fill=255)
    stamp(tile.rotate(-turn, Image.Resampling.BICUBIC, center=[c * BIG for c in centre]), fill)


def oval(centre, w, h, turn, fill, tall=(-1, 1)):
    tile = Image.new("L", (512 * BIG, 512 * BIG), 0)
    a = math.radians(turn)
    points = []
    for i in range(90):
        t = 2 * math.pi * i / 90
        x, y = w * math.cos(t), h * max(tall[0], min(tall[1], math.sin(t)))
        points.append(tuple(BIG * (c + d) for c, d in zip(centre, (x * math.cos(a) - y * math.sin(a), x * math.sin(a) + y * math.cos(a)))))
    ImageDraw.Draw(tile).polygon(points, fill=255)
    stamp(tile, fill)


def stamp(tile, fill):
    part = tile.resize((256 * BIG, 256 * BIG), best)  # inside every launcher shape
    shape.paste(fill, (88 * BIG, 88 * BIG), part)


block((250, 275), 172, 46, 4, 255)
block((250, 268), 124, 26, 4, 0)
block((252, 222), 143, 42, -10, 0)
block((252, 222), 129, 34, -10, 255)
oval((188, 212), 45, 52, -9, 0, tall=(-0.45, 1))
oval((296, 183), 47, 57, -9, 0)
oval((196, 205), 24, 27, -9, 255, tall=(-0.72, 1))
oval((304, 176), 26, 33, -9, 255)
oval((262, 274), 40, 30, -22, 0, tall=(-0.1, 1))
flat = Image.new("RGBA", (432, 432), (255, 255, 255, 0))
flat.putalpha(shape.resize((432, 432), best))
save(flat, "assets/icon/monochrome.png")
