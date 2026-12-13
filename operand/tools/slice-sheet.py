#!/usr/bin/env python3
"""Cuts a generated sheet of many assets into one game file per asset (docs/09-sheet-prompts.md).

    python3 tools/slice-sheet.py <sheet image> <out dir> <cols>x<rows> <grid WxH> <size WxH> <names...>
    e.g. python3 tools/slice-sheet.py tools_a.png godot/art/tools 4x4 64x64 128x128 recall probability ...

The sheet prompts ask for a grid of pictures on a transparent background (or, in older prompts,
flat magenta #FF00FF), each picture alone in its cell, with clear empty gaps between cells. This:
1. finds the gaps: the column and row bands that are (almost) all magenta, and cuts the sheet
   along the widest ones into <cols> x <rows> cells, so a picture drawn as several separate
   pieces (sparks, coins, motion lines) stays in one cell. If the gaps can't be found it falls
   back to an even split and says so;
2. picks ONE drawn-pixel size for the whole sheet, so every picture keeps the scale it has on
   the sheet (generators rarely keep a true pixel grid, and per-picture detection would make some
   pictures big and others small): the size at which the largest picture just fits the grid;
3. passes each cell through tools/import-art.py with that size (magenta removed, pixels snapped,
   colours cleaned, scaled up to the file size) and names it, in reading order, from <names>;
   "-" skips a cell;
4. writes <out dir>/_contact.png, every result with its name, to check each picture landed
   under the right name before using them.
Needs Pillow.
"""
import os
import subprocess
import sys
import tempfile

from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import importlib.util  # noqa: E402

_spec = importlib.util.spec_from_file_location("import_art", os.path.join(HERE, "import-art.py"))
_ia = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(_ia)
_magenta = _ia.is_background


TRANSPARENT = False    # set per sheet in main(): a sheet with a transparent background ignores magenta


def is_background(p):
    """Background: transparent (alpha under half), or flat magenta on sheets without transparency
    (magenta keying would also remove strong purples, so it is off for transparent sheets)."""
    if len(p) > 3 and p[3] < 128:
        return True
    return not TRANSPARENT and _magenta(p)


def ink_profile(img, axis):
    """Share of non-background pixels in each column (axis 0) or row (axis 1)."""
    px = img.load()
    w, h = img.size
    if axis == 0:
        return [sum(1 for y in range(0, h, 2) if not is_background(px[x, y])) / (h / 2) for x in range(w)]
    return [sum(1 for x in range(0, w, 2) if not is_background(px[x, y])) / (w / 2) for y in range(h)]


def cuts(profile, n):
    """Cut positions splitting the line into n parts along the widest empty bands."""
    length = len(profile)
    empty = [v < 0.004 for v in profile]
    bands, start = [], None
    for i, e in enumerate(empty + [False]):
        if e and start is None:
            start = i
        elif not e and start is not None:
            if start > 0 and i < length:          # inner gaps only, not the margins
                bands.append((i - start, (start + i) // 2))
            start = None
    if len(bands) < n - 1:
        return [round(length * k / n) for k in range(1, n)], False
    # the n-1 widest gaps, in order; each must leave a part of reasonable size
    chosen = sorted(c for _, c in sorted(bands, reverse=True)[:n - 1])
    edges = [0] + chosen + [length]
    parts = [b - a for a, b in zip(edges, edges[1:])]
    if min(parts) < 0.4 * (length / n):
        return [round(length * k / n) for k in range(1, n)], False
    return chosen, True


def drop_strays(cell):
    """Remove pieces of a neighbouring picture that cross into this cell: blobs that touch the
    cell's edge and hold under 6% of the cell's drawing. A picture's own loose pieces (sparks,
    coins) stay, since they don't touch the edge."""
    w, h = cell.size
    px = cell.load()
    ink = [[not is_background(px[x, y]) for x in range(w)] for y in range(h)]
    total = sum(map(sum, ink)) or 1
    seen = [[False] * w for _ in range(h)]
    for y0 in range(h):
        for x0 in range(w):
            if not ink[y0][x0] or seen[y0][x0]:
                continue
            blob, todo, edge = [], [(x0, y0)], False
            seen[y0][x0] = True
            while todo:
                x, y = todo.pop()
                blob.append((x, y))
                edge = edge or x in (0, w - 1) or y in (0, h - 1)
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    X, Y = x + dx, y + dy
                    if 0 <= X < w and 0 <= Y < h and ink[Y][X] and not seen[Y][X]:
                        seen[Y][X] = True
                        todo.append((X, Y))
            if edge and len(blob) < 0.06 * total:
                for x, y in blob:
                    px[x, y] = (0, 0, 0, 0)
    return cell


def main():
    if len(sys.argv) < 7:
        sys.exit(__doc__)
    sheet, out = sys.argv[1], sys.argv[2]
    cols, rows = (int(v) for v in sys.argv[3].lower().split("x"))
    grid, size = sys.argv[4], sys.argv[5]
    names = sys.argv[6:]
    if len(names) > cols * rows:
        sys.exit(f"{len(names)} names for {cols * rows} cells")
    img = Image.open(sheet).convert("RGBA")
    global TRANSPARENT
    TRANSPARENT = _ia.has_transparency(img)
    print("background:", "transparent" if TRANSPARENT else "magenta")
    xs, okx = cuts(ink_profile(img, 0), cols)
    ys, oky = cuts(ink_profile(img, 1), rows)
    if not (okx and oky):
        print("warning: the empty gaps between cells were not clear; cut the sheet evenly instead. Check _contact.png.")
    xe = [0] + xs + [img.width]
    ye = [0] + ys + [img.height]
    os.makedirs(out, exist_ok=True)
    gw, gh = (int(v) for v in grid.lower().split("x"))
    largest = 0
    for n, name in enumerate(names):
        if name == "-":
            continue
        c, r = n % cols, n // cols
        cell = drop_strays(img.crop((xe[c], ye[r], xe[c + 1], ye[r + 1])))
        px = cell.load()
        mask = Image.new("L", cell.size, 0)
        mp = mask.load()
        for y in range(0, cell.height):
            for x in range(0, cell.width):
                if not is_background(px[x, y]):
                    mp[x, y] = 255
        bb = mask.getbbox()
        if bb:
            largest = max(largest, (bb[2] - bb[0]) / gw, (bb[3] - bb[1]) / gh)
    block = f"{largest / 0.94:.3f}"            # the largest picture fills 94% of its grid
    print(f"one drawn-pixel size for the sheet: {float(block):.2f}px")
    done = []
    with tempfile.TemporaryDirectory() as tmp:
        for n, name in enumerate(names):
            if name == "-":
                continue
            c, r = n % cols, n // cols
            cell = drop_strays(img.crop((xe[c], ye[r], xe[c + 1], ye[r + 1])))
            src = os.path.join(tmp, f"{n}.png")
            cell.save(src)
            dst = os.path.join(out, name + ".png")
            res = subprocess.run([sys.executable, os.path.join(HERE, "import-art.py"), src, dst, grid, size, block],
                                 capture_output=True, text=True)
            msg = (res.stdout or res.stderr).strip().splitlines()[-1] if (res.stdout or res.stderr) else ""
            print(f"cell {n + 1:2d} ({c + 1},{r + 1}) -> {name}: {msg}")
            if res.returncode == 0:
                done.append(name)
    # contact sheet: every result with its name, for checking the order
    sw, sh = (int(v) for v in size.lower().split("x"))
    k = max(1, 160 // max(sw, sh))
    tw, th = sw * k, sh * k + 16
    pc = min(6, max(1, len(done)))
    contact = Image.new("RGBA", (pc * (tw + 8) + 8, ((len(done) + pc - 1) // pc) * (th + 8) + 8), (0x24, 0x2B, 0x33, 255))
    d = ImageDraw.Draw(contact)
    for i, name in enumerate(done):
        x, y = 8 + (i % pc) * (tw + 8), 8 + (i // pc) * (th + 8)
        a = Image.open(os.path.join(out, name + ".png")).convert("RGBA").resize((sw * k, sh * k), Image.NEAREST)
        d.rectangle([x, y, x + tw - 1, y + sh * k - 1], fill=(0xC9, 0xD6, 0xEA, 255))
        contact.alpha_composite(a, (x, y))
        d.text((x + 2, y + sh * k + 2), name, fill=(235, 235, 235))
    contact.save(os.path.join(out, "_contact.png"))
    print(f"{len(done)} of {len([n for n in names if n != '-'])} saved; check {os.path.join(out, '_contact.png')}")


if __name__ == "__main__":
    main()
