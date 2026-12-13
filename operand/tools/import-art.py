#!/usr/bin/env python3
"""Turns a generated picture into a game art file (docs/07-mechanics-and-assets.md).

    python3 tools/import-art.py <image> <output .png> <grid WxH> <size WxH> [block px]
    e.g. python3 tools/import-art.py chips.png art/ui/chips_panel.png 32x16 128x64

The prompts ask for a pixel sprite on a flat magenta (#FF00FF) background. This:
1. makes the magenta background (and its blurred fringe) transparent;
2. finds the size of one drawn pixel block in the picture and samples one colour per block,
   so a picture with blurred or uneven blocks becomes clean pixels;
3. merges the near-identical shades a generator leaves into a few clean colours;
4. removes stray specks of one or two pixels (broken sparkles, dust);
5. centres the sprite on the pixel grid and scales it up by a whole number to the file size.
   A sprite drawn with more pixels than its grid keeps all of them, at the largest whole-number
   scale that fits the file size.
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


def has_transparency(img):
    """True when at least 5% of the picture is transparent: its background is transparency,
    not magenta."""
    a = img.getchannel("A")
    h = a.histogram()
    return sum(h[:128]) >= 0.05 * img.width * img.height


def is_background(p):
    r, g, b = p[:3]
    # magenta and its blurred mixes: much more red and blue than green
    return r > 120 and b > 120 and g < min(r, b) * 0.55


def nearest(p):
    return min(PAL, key=lambda q: (q[0] - p[0]) ** 2 + (q[1] - p[1]) ** 2 + (q[2] - p[2]) ** 2)


def block_size(img, box, gw, gh):
    """The size of one drawn pixel block: the largest size whose block boundaries (counted from
    the sprite's edge) account for nearly every sharp colour edge in the sprite. A double size
    misses half the edges; a half size explains them all but is smaller."""
    x0, y0, x1, y1 = box
    px = img.load()
    w, h = img.size

    def diff(a, c):
        return abs(a[0] - c[0]) + abs(a[1] - c[1]) + abs(a[2] - c[2]) + abs(a[3] - c[3])

    colg = [0.0] * (w + 1)
    rowg = [0.0] * (h + 1)
    for y in range(y0, y1, max(1, (y1 - y0) // 80)):
        for x in range(x0 + 1, x1):
            colg[x] += diff(px[x - 1, y], px[x, y])
    for x in range(x0, x1, max(1, (x1 - x0) // 80)):
        for y in range(y0 + 1, y1):
            rowg[y] += diff(px[x, y - 1], px[x, y])

    def peaks(g, lo, hi):
        top = max(g[lo:hi] or [0])
        out = []
        for i in range(lo + 1, hi - 1):
            if g[i] >= top * 0.15 and g[i] >= g[i - 1] and g[i] >= g[i + 1]:
                if not out or i - out[-1] > 2:
                    out.append(i)
        return out

    # Gaps between neighbouring edges are whole numbers of blocks. Using gaps (not distances
    # from the sprite's edge) ignores the slow drift of a generator's uneven blocks.
    gaps = []
    for ps in (peaks(colg, x0, x1 + 1), peaks(rowg, y0, y1 + 1)):
        gaps += [b - a for a, b in zip(ps, ps[1:]) if b - a >= 3]
    guess = min(w / gw, h / gh)
    if not gaps:
        return guess
    best_b, best_err = guess, 9.0
    b = 3.0
    while b <= guess * 2.0:
        err = sum(abs(g / b - max(1, round(g / b))) for g in gaps) / len(gaps)
        if err <= best_err + 0.01:                 # near-ties go to the larger size
            best_b, best_err = b, min(err, best_err)
        b += 0.25
    return best_b


def clean_colours(sprite, most=32):
    """Merges the near-identical shades a generator leaves into at most `most` colours (32: enough for shading and dithering), keeping
    each colour's own value (highlights and shadows stay)."""
    px = sprite.load()
    counts = Counter(px[x, y][:3] for y in range(sprite.height) for x in range(sprite.width) if px[x, y][3])
    keep = []
    for c, _ in counts.most_common():
        if all(sum((a - b) ** 2 for a, b in zip(c, k)) > 18 ** 2 for k in keep):
            keep.append(c)
        if len(keep) >= most:
            break
    for y in range(sprite.height):
        for x in range(sprite.width):
            p = px[x, y]
            if p[3]:
                c = min(keep, key=lambda k: sum((a - b) ** 2 for a, b in zip(p[:3], k)))
                px[x, y] = (*c, 255)
    return sprite


def despeckle(sprite, most=2):
    """Remove stray specks: groups of at most <most> touching pixels (side or corner) that a
    generator's tiny sparkles and dust turn into when snapped to the grid."""
    w, h = sprite.size
    p = sprite.load()
    seen = set()
    for y in range(h):
        for x in range(w):
            if (x, y) in seen or not p[x, y][3]:
                continue
            group, todo = [], [(x, y)]
            seen.add((x, y))
            while todo:
                cx, cy = todo.pop()
                group.append((cx, cy))
                for dx in (-1, 0, 1):
                    for dy in (-1, 0, 1):
                        q = (cx + dx, cy + dy)
                        if 0 <= q[0] < w and 0 <= q[1] < h and q not in seen and p[q][3]:
                            seen.add(q)
                            todo.append(q)
            if len(group) <= most:
                for q in group:
                    p[q] = (0, 0, 0, 0)
    return sprite


def main():
    if len(sys.argv) not in (5, 6):
        sys.exit(__doc__)
    src, dst = sys.argv[1], Path(sys.argv[2])
    gw, gh = (int(v) for v in sys.argv[3].lower().split("x"))
    sw, sh = (int(v) for v in sys.argv[4].lower().split("x"))
    if sw % gw or sh % gh or sw // gw != sh // gh:
        sys.exit("size must be the grid times a whole number")
    img = Image.open(src).convert("RGBA")
    px = img.load()
    # A picture with a real transparent background uses its transparency alone: magenta keying
    # would also remove strong purples such as (160, 64, 224).
    transparent = has_transparency(img)
    for y in range(img.height):
        for x in range(img.width):
            if px[x, y][3] < 128 or (not transparent and is_background(px[x, y])):
                px[x, y] = (0, 0, 0, 0)
    box = img.getbbox()
    if not box:
        sys.exit("nothing found: the whole picture looks like background")
    # a given block size (one for a whole sheet, so its pictures keep one scale) or a detected one
    b = float(sys.argv[5]) if len(sys.argv) == 6 else block_size(img, box, gw, gh)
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
                        votes[(p[0] // 6 * 6, p[1] // 6 * 6, p[2] // 6 * 6) if p[3] else None] += 1
            c, _ = votes.most_common(1)[0]
            sp[i, j] = (*c, 255) if c else (0, 0, 0, 0)
    sprite = clean_colours(sprite)
    sprite = despeckle(sprite)
    dst.parent.mkdir(parents=True, exist_ok=True)
    out = Image.new("RGBA", (sw, sh), (0, 0, 0, 0))
    if cols <= gw and rows <= gh:
        grid = Image.new("RGBA", (gw, gh), (0, 0, 0, 0))
        grid.paste(sprite, ((gw - cols) // 2, (gh - rows) // 2))
        out = grid.resize((sw, sh), Image.NEAREST)
        note = f"on its {gw}x{gh} grid"
    else:
        # Drawn with more pixels than asked: keep every one, at the largest whole-number scale
        # that fits the file size (a smaller scale than the grid's, so it stays crisp).
        k = max(1, min(sw // cols, sh // rows))
        big = sprite.resize((cols * k, rows * k), Image.NEAREST)
        if big.width > sw or big.height > sh:
            big = big.resize((min(sw, big.width), min(sh, big.height)), Image.NEAREST)
        out.paste(big, ((sw - big.width) // 2, (sh - big.height) // 2))
        note = f"drawn larger than the {gw}x{gh} grid, kept at x{k}"
    out.save(dst)
    print(f"{dst}: drawn pixel {b:.2f}px, sprite {cols}x{rows} ({note}), saved {sw}x{sh}")


if __name__ == "__main__":
    main()
