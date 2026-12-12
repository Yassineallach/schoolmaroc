#!/usr/bin/env python3
"""Turns a generated picture into a game art file (docs/07-mechanics-and-assets.md).

    python3 tools/import-art.py <image> <output .png> <grid WxH> <size WxH>
    e.g. python3 tools/import-art.py chips.png art/ui/chips_panel.png 32x16 128x64

The prompts ask for a pixel sprite on a flat magenta (#FF00FF) background. This:
1. makes the magenta background (and its blurred fringe) transparent;
2. finds the size of one drawn pixel block in the picture and samples one colour per block,
   so a picture with blurred or uneven blocks becomes clean pixels;
3. snaps every colour to the game palette;
4. centres the sprite on the pixel grid (shrinking it with nearest-neighbour if it was drawn
   larger than the grid) and scales it up by a whole number to the file size.
Needs Pillow (pip install pillow).
"""
import sys
from collections import Counter
from pathlib import Path

from PIL import Image

PALETTE = ["33444B", "2F8FE8", "F0544A", "F2B544", "3DBB87", "F5971C", "8B64D6", "F3EFE4",
           "343A46", "FFFFFF", "2F5FC4", "CF3F36",
           # one darker shadow step of each main colour, which the prompts ask for
           "1F5FAA", "B03A32", "C98A22", "2A8A62", "C06F0E", "6646A6", "C9C1AE", "253036"]
PAL = [tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) for h in PALETTE]


def is_background(p):
    r, g, b = p[:3]
    # magenta and its blurred mixes: much more red and blue than green
    return r > 120 and b > 120 and g < min(r, b) * 0.55


def nearest(p):
    return min(PAL, key=lambda q: (q[0] - p[0]) ** 2 + (q[1] - p[1]) ** 2 + (q[2] - p[2]) ** 2)


def block_size(img, box, gw, gh):
    """The size of one drawn pixel block. The prompt draws the grid across the whole picture, so
    it is near width / grid width; the exact size is the one whose block boundaries (starting
    at the sprite's edge) fall on the strongest colour edges."""
    x0, y0, x1, y1 = box
    px = img.load()
    w, h = img.size
    # colour-edge strength per column and per row inside the sprite
    colg = [0.0] * w
    rowg = [0.0] * h
    step = max(1, (y1 - y0) // 60)
    for y in range(y0, y1, step):
        for x in range(x0 + 1, x1):
            a, c = px[x - 1, y], px[x, y]
            colg[x] += abs(a[0] - c[0]) + abs(a[1] - c[1]) + abs(a[2] - c[2]) + abs(a[3] - c[3])
    step = max(1, (x1 - x0) // 60)
    for x in range(x0, x1, step):
        for y in range(y0 + 1, y1):
            a, c = px[x, y - 1], px[x, y]
            rowg[y] += abs(a[0] - c[0]) + abs(a[1] - c[1]) + abs(a[2] - c[2]) + abs(a[3] - c[3])
    guess = min(w / gw, h / gh)
    best, best_score = guess, -1.0
    b = guess * 0.5
    while b <= guess * 1.6:
        score, n = 0.0, 0
        k = 1
        while x0 + k * b < x1 - 1:
            xi = int(round(x0 + k * b))
            score += max(colg[max(0, xi - 1):xi + 2])
            n += 1
            k += 1
        k = 1
        while y0 + k * b < y1 - 1:
            yi = int(round(y0 + k * b))
            score += max(rowg[max(0, yi - 1):yi + 2])
            n += 1
            k += 1
        # blocks must also tile the sprite's size
        fit = abs((x1 - x0) / b - round((x1 - x0) / b)) + abs((y1 - y0) / b - round((y1 - y0) / b))
        if n:
            s = score / n * (1.0 - min(0.9, fit))
            if s > best_score:
                best, best_score = b, s
        b += 0.25
    return best


def main():
    if len(sys.argv) != 5:
        sys.exit(__doc__)
    src, dst = sys.argv[1], Path(sys.argv[2])
    gw, gh = (int(v) for v in sys.argv[3].lower().split("x"))
    sw, sh = (int(v) for v in sys.argv[4].lower().split("x"))
    if sw % gw or sh % gh or sw // gw != sh // gh:
        sys.exit("size must be the grid times a whole number")
    img = Image.open(src).convert("RGBA")
    px = img.load()
    for y in range(img.height):
        for x in range(img.width):
            if is_background(px[x, y]) or px[x, y][3] < 128:
                px[x, y] = (0, 0, 0, 0)
    box = img.getbbox()
    if not box:
        sys.exit("nothing found: the whole picture looks like background")
    b = block_size(img, box, gw, gh)
    cols = max(1, round((box[2] - box[0]) / b))
    rows = max(1, round((box[3] - box[1]) / b))
    sprite = Image.new("RGBA", (cols, rows), (0, 0, 0, 0))
    sp = sprite.load()
    bw = (box[2] - box[0]) / cols
    bh = (box[3] - box[1]) / rows
    for j in range(rows):
        for i in range(cols):
            # the most common colour in the middle half of the block (edges may be blurred)
            votes = Counter()
            for yy in range(int(box[1] + (j + 0.25) * bh), int(box[1] + (j + 0.75) * bh) + 1):
                for xx in range(int(box[0] + (i + 0.25) * bw), int(box[0] + (i + 0.75) * bw) + 1):
                    if 0 <= xx < img.width and 0 <= yy < img.height:
                        p = px[xx, yy]
                        votes[nearest(p[:3]) if p[3] else None] += 1
            c, _ = votes.most_common(1)[0]
            sp[i, j] = (*c, 255) if c else (0, 0, 0, 0)
    if cols > gw or rows > gh:
        f = min(gw / cols, gh / rows)
        sprite = sprite.resize((max(1, int(cols * f)), max(1, int(rows * f))), Image.NEAREST)
    grid = Image.new("RGBA", (gw, gh), (0, 0, 0, 0))
    grid.paste(sprite, ((gw - sprite.width) // 2, (gh - sprite.height) // 2))
    dst.parent.mkdir(parents=True, exist_ok=True)
    grid.resize((sw, sh), Image.NEAREST).save(dst)
    print(f"{dst}: drawn pixel ≈ {b:.2f}px, sprite {sprite.width}x{sprite.height} on a {gw}x{gh} grid, saved {sw}x{sh}")


if __name__ == "__main__":
    main()
