#!/usr/bin/env python3
"""The three corrections made to the generated pictures after cutting them.

    python3 tools/fix-cuts.py <dir of large (512x512) cuts> <godot/art dir>

1. Theorems: the 18 stronger versions get the gold star their sheet left out, in the emptier top
   corner; a picture that fills that corner is shrunk a little to make room.
2. Construct: the generator drew cubes; the hammer and sparks stay, over a purple Relic hexagon
   taken from the Clone picture.
3. Tile Lemma: the packet showed a hexagon (a Relic); it gets the cell with a 3 from the Tile Pack.
The directory needs <each strong theorem>, construct, clone, tile_l and tile_p. Needs Pillow.
"""
import math
import sys
from pathlib import Path

from PIL import Image, ImageDraw

STRONG = ("pigeonhole_2 halving fine_structure recursive_step anomaly_detector celestial_mechanics "
          "strong_induction recycling tool_monopoly sky_survey unbounded_growth power_set coated_market "
          "deep_regression reformulation extended_memory nested_brackets error_bound").split()
INK, GOLD, LIGHT, DARK = (24, 22, 34, 255), (242, 181, 68, 255), (250, 222, 140, 255), (201, 138, 34, 255)


def hard(im):
    """No half-transparent pixels, like every other cut."""
    im.putalpha(im.getchannel("A").point(lambda v: 255 if v >= 128 else 0))
    return im


def shrink(im, size):
    return hard(im.convert("RGBa").resize(size, Image.BOX).convert("RGBA"))


def star(size):
    k = 16
    im = Image.new("RGBA", (size * k, size * k), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    c = size * k / 2

    def points(outer):
        return [(c + (outer if i % 2 == 0 else outer * 0.5) * math.sin(math.pi * i / 5),
                 c * 1.05 - (outer if i % 2 == 0 else outer * 0.5) * math.cos(math.pi * i / 5)) for i in range(10)]
    d.polygon(points(c * 0.98), fill=INK)
    d.polygon(points(c * 0.72), fill=GOLD)
    p = points(c * 0.72)
    d.polygon([p[0], p[1], (c, c * 1.05), p[9]], fill=LIGHT)
    d.polygon([p[4], p[5], p[6], (c, c * 1.05)], fill=DARK)
    return shrink(im, (size, size))


def add_star(big, size=128, badge=28):
    pic = big.crop(big.getbbox())
    st = star(badge)
    for step in range(12):
        k = min(size / pic.width, size / pic.height) * (1 - 0.025 * step)
        small = shrink(pic, (max(1, round(pic.width * k)), max(1, round(pic.height * k))))
        best = None
        for left in (False, True):
            out = Image.new("RGBA", (size, size), (0, 0, 0, 0))
            out.paste(small, (size - small.width if left else 0, size - small.height if step else (size - small.height) // 2))
            x = 0 if left else size - badge
            under = sum(out.crop((x, 0, x + badge, badge)).getchannel("A").histogram()[1:])
            if best is None or under < best[0]:
                best = (under, out, x)
        if best[0] <= badge * badge * 0.06:
            break
    best[1].alpha_composite(st, (best[2], 0))
    return best[1]


def construct(hammer, clone):
    im = hammer.copy()
    p = im.load()
    for y in range(236, 512):                    # the cubes: everything low that is not spark or handle
        for x in range(340):
            r, g, b, a = p[x, y]
            if a and not (r > 200 and b < 150 and y < 300):
                p[x, y] = (0, 0, 0, 0)
    relic = clone.crop((31, 164, 252, 440))      # the left hexagon of the front pair
    rp = relic.load()
    for y in range(relic.height):                # its own outline only, not its neighbours' pixels
        cut = max(0, 66 - y, y - 206) * 1.62
        for x in range(relic.width):
            if abs(x - 110) > 110 - cut + 6:
                rp[x, y] = (0, 0, 0, 0)
    relic = shrink(relic, (210, 262))
    im.alpha_composite(relic, (92, 246))
    return im


def tile_lemma(packet, pack):
    im = packet.copy()
    d = ImageDraw.Draw(im)
    d.rectangle([108, 138, 326, 384], fill=im.getpixel((100, 292)))
    cell = pack.crop((186, 137, 324, 291))
    mask = Image.new("L", cell.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle([2, 2, cell.width - 3, cell.height - 3], 26, fill=255)
    cell.putalpha(mask)
    cell = hard(cell.resize((198, 220), Image.LANCZOS))
    im.alpha_composite(cell, (116, 152))
    return im


def main():
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    src, art = Path(sys.argv[1]), Path(sys.argv[2])
    big = {p.stem: Image.open(p).convert("RGBA") for p in src.glob("*.png")}
    for n in STRONG:
        add_star(big[n]).save(art / "theorems" / f"{n}.png")
    shrink(construct(big["construct"], big["clone"]), (128, 128)).save(art / "tools" / "construct.png")
    shrink(tile_lemma(big["tile_l"], big["tile_p"]), (128, 128)).save(art / "lemmas" / "tile_l.png")
    print(f"{len(STRONG)} stars, Construct and the Tile Lemma fixed")


if __name__ == "__main__":
    main()
