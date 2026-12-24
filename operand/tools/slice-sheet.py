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

Detailed characters (the Relics) lose their faces on a 64-pixel grid. `--fine` before the sheet
keeps far more: each picture is trimmed and shrunk on its own to fill <size>, averaging the
colours under every pixel, with no colour limit (the <grid> value is ignored):

    python3 tools/slice-sheet.py --fine relics_01.png godot/art/relic_scenes 3x3 - 104x112 <names...>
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


def whole_pieces(img, xe, ye):
    """One picture per cell without straight cuts: every connected piece of drawing goes whole
    to the cell its middle lies in, so a scroll or flag that reaches past the line survives.
    Loose sparks near a line go to the nearest picture. A piece that joins two pictures (over a third of it in each of two cells) is cut on the line."""
    w, h = img.size
    px = img.load()
    todo_ink = bytearray(w * h)
    for y in range(h):
        for x in range(w):
            if not is_background(px[x, y]):
                todo_ink[y * w + x] = 1
    col = [max(i for i in range(len(xe) - 1) if x >= xe[i]) for x in range(w)]
    row = [max(i for i in range(len(ye) - 1) if y >= ye[i]) for y in range(h)]
    n = len(xe) - 1
    pics = [Image.new("RGBA", img.size, (0, 0, 0, 0)) for _ in range(n * (len(ye) - 1))]
    out = [p.load() for p in pics]
    blobs = []
    for start in range(w * h):
        if not todo_ink[start]:
            continue
        todo_ink[start] = 0
        blob, todo = [], [start]
        while todo:
            i = todo.pop()
            blob.append(i)
            x = i % w
            for j, ok in ((i + 1, x < w - 1), (i - 1, x > 0), (i + w, i + w < w * h), (i - w, i >= w)):
                if ok and todo_ink[j]:
                    todo_ink[j] = 0
                    todo.append(j)
        blobs.append(blob)
    blobs.sort(key=len, reverse=True)
    main_ = {}                                  # cell: (size, sampled points) of its largest piece
    reach = 0.12 * min(w / n, h / (len(ye) - 1))
    for blob in blobs:
        share = {}
        for i in blob:
            c = row[i // w] * n + col[i % w]
            share[c] = share.get(c, 0) + 1
        top = sorted(share, key=share.get, reverse=True)
        joined = len(top) > 1 and share[top[1]] > len(blob) / 3 and len(blob) > w * h / 400
        home = top[0]
        if home not in main_:
            main_[home] = (len(blob), [(i % w, i // w) for i in blob if i % w % 6 == 0 and i // w % 6 == 0])
        elif len(blob) < 0.03 * main_[home][0]:
            x, y = blob[len(blob) // 2] % w, blob[len(blob) // 2] // w
            if min(abs(x - v) for v in xe[1:-1] + [-w]) < reach or min(abs(y - v) for v in ye[1:-1] + [-h]) < reach:
                home = min((c for c in main_ if main_[c][1]),
                           key=lambda c: min((x - q[0]) ** 2 + (y - q[1]) ** 2 for q in main_[c][1]))
        for i in blob:
            c = row[i // w] * n + col[i % w] if joined else home
            out[c][i % w, i // w] = px[i % w, i // w]
        if joined:
            print(f"warning: two pictures touch (cells {top[0] + 1} and {top[1] + 1}); cut on the line")
    return pics


def fine(cell, w, h):
    """The cell's picture, trimmed and shrunk to fit w x h: averaged colours, hard edges."""
    px = cell.load()
    for y in range(cell.height):
        for x in range(cell.width):
            if is_background(px[x, y]):
                px[x, y] = (0, 0, 0, 0)
            else:
                px[x, y] = (*px[x, y][:3], 255)
    # A neighbour's stray sparks would shrink the picture: small pieces well clear of the main
    # drawing are left out.
    small = cell.resize((max(1, cell.width // 4), max(1, cell.height // 4)), Image.BOX)
    sp = small.load()
    ink = {(x, y) for y in range(small.height) for x in range(small.width) if sp[x, y][3] >= 128}
    total, blobs = len(ink), []
    while ink:
        todo = [ink.pop()]
        blob = []
        while todo:
            x, y = todo.pop()
            blob.append((x, y))
            for q in ((x + i, y + j) for i in (-1, 0, 1) for j in (-1, 0, 1)):
                if q in ink:
                    ink.remove(q)
                    todo.append(q)
        xs, ys = [q[0] for q in blob], [q[1] for q in blob]
        blobs.append((len(blob), min(xs), min(ys), max(xs) + 1, max(ys) + 1))
    main_ = [b for b in blobs if b[0] >= 0.02 * total]
    bb = [f(b[i] for b in main_) for i, f in ((1, min), (2, min), (3, max), (4, max))]
    far = 0.07 * max(bb[2] - bb[0], bb[3] - bb[1])
    near = [b for b in blobs if b[0] > 6 and max(bb[0] - b[3], b[1] - bb[2], bb[1] - b[4], b[2] - bb[3]) <= far]
    bb = [f(b[i] for b in near + main_) for i, f in ((1, min), (2, min), (3, max), (4, max))]
    box = (max(0, bb[0] * 4 - 2), max(0, bb[1] * 4 - 2), min(cell.width, bb[2] * 4 + 2), min(cell.height, bb[3] * 4 + 2))
    pic = cell.crop(box)
    k = min(w / pic.width, h / pic.height)
    size = (max(1, round(pic.width * k)), max(1, round(pic.height * k)))
    pic = pic.convert("RGBa").resize(size, Image.BOX).convert("RGBA")     # weighted by alpha: no dark fringe
    p = pic.load()
    for y in range(pic.height):
        for x in range(pic.width):
            p[x, y] = (*p[x, y][:3], 255) if p[x, y][3] >= 128 else (0, 0, 0, 0)
    pic = _ia.despeckle(pic, 3)
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    out.paste(pic, ((w - pic.width) // 2, (h - pic.height) // 2))
    return out


def main():
    detailed = "--fine" in sys.argv
    if detailed:
        sys.argv.remove("--fine")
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
    gw, gh = (1, 1) if detailed else (int(v) for v in grid.lower().split("x"))
    largest = 0
    for n, name in enumerate(names):
        if name == "-" or detailed:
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
    pieces = whole_pieces(img, xe, ye) if detailed else []
    if not detailed:
        print(f"one drawn-pixel size for the sheet: {float(block):.2f}px")
    done = []
    with tempfile.TemporaryDirectory() as tmp:
        for n, name in enumerate(names):
            if name == "-":
                continue
            c, r = n % cols, n // cols
            cell = drop_strays(img.crop((xe[c], ye[r], xe[c + 1], ye[r + 1])))
            if detailed:
                fine(pieces[n], *(int(v) for v in size.lower().split("x"))).save(os.path.join(out, name + ".png"))
                done.append(name)
                continue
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
