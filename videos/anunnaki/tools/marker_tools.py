"""Helpers for placing marker colours (section 21). Run from the project folder with
VOX_LANG, VOX_PROJECT and PYTHONPATH=SK/scripts:. set, after copying himiko_marker.py as marker.py.

  python marker_tools.py grid OUT_DIR G01 G02 ...     # each drawing with a 0.05 grid: read seed fractions off it
  python marker_tools.py regions OUT_DIR G01 1.35     # the region map: every region in its ink, seeds in red
  python marker_tools.py sheet OUT.png act4           # every drawing of an act, fully coloured, on the paper
  python marker_tools.py audit OUT.png G01 G02 ...    # parts no seed reached, striped magenta: seed each one
  python marker_tools.py compare OLD_marker.py OUT.png G01 ...   # before / after, side by side
"""
import sys
import numpy as np
from PIL import Image, ImageDraw
import plates as PL
import marker as MK

PAPER = (238, 230, 212)


def grid(out_dir, codes):
    for code in codes:
        lines = PL.Drawing(code, code, backed=False).ink(1.0)
        im = Image.new('RGBA', lines.size, (255, 255, 255, 255)); im.alpha_composite(lines)
        d = ImageDraw.Draw(im); w, h = im.size
        for i in range(1, 20):
            c = (255, 0, 0, 255) if i % 2 == 0 else (255, 160, 160, 255)
            d.line([(w * i / 20, 0), (w * i / 20, h)], fill=c); d.line([(0, h * i / 20), (w, h * i / 20)], fill=c)
            if i % 2 == 0:
                d.text((w * i / 20 + 2, 2), f'{i / 20:.1f}', fill=c); d.text((2, h * i / 20 + 2), f'{i / 20:.1f}', fill=c)
        im.convert('RGB').save(f'{out_dir}/grid_{code}.png')


def regions(out_dir, code, scale):
    lines = PL.Drawing(code, code, backed=False).ink(scale)
    la = np.asarray(lines)[..., 3]
    seeds = MK.SEEDS[code]
    lab = MK._regions(la, seeds, MK.EDGE_GAP.get(code, 41))
    cols = np.array([(255, 255, 255)] + [(230, 230, 230) if s[2] == 'none' else MK.INKS[s[2]] for s in seeds])
    im = Image.fromarray(cols[lab].astype(np.uint8)).convert('RGBA'); im.alpha_composite(lines)
    d = ImageDraw.Draw(im); h, w = la.shape
    for fx, fy, _ in seeds:
        d.ellipse((fx * w - 5, fy * h - 5, fx * w + 5, fy * h + 5), fill=(255, 0, 0, 255))
    im.convert('RGB').save(f'{out_dir}/regions_{code}.png')


def sheet(out, act):
    import importlib
    entries = [e for e in importlib.import_module(act).ENTRIES if e.code in MK.SEEDS or MK._colour_path(e.code)]
    tiles = []
    for e in entries:
        lines = PL.Drawing(e.code, e.code, backed=False).ink(e.scale)
        C = MK.Colouring(e.code, np.asarray(lines)[..., 3], width=round(MK.WIDTH * e.scale))
        bg = Image.new('RGBA', lines.size, PAPER + (255,)); bg.alpha_composite(C.layer(1.0)); bg.alpha_composite(lines)
        im = bg.convert('RGB'); im.thumbnail((900, 700))
        t = Image.new('RGB', (900, 700), PAPER); t.paste(im, ((900 - im.width) // 2, (700 - im.height) // 2)); tiles.append(t)
    rows = (len(tiles) + 1) // 2
    o = Image.new('RGB', (1800, 700 * rows), PAPER)
    for i, t in enumerate(tiles):
        o.paste(t, ((i % 2) * 900, (i // 2) * 700))
    o.save(out)


def audit(out, codes):
    """Every part of each drawing that no seed reached is striped magenta (the colours are the seeded
    ones at full strength, seeds red, bare-paper seeds blue). A striped figure or object needs its own
    seed: never leave it to take a neighbour's colour."""
    from scipy import ndimage as ndi
    from skimage.morphology import disk
    tiles = []
    for c in codes:
        lines = PL.Drawing(c, c, backed=False).ink(1.0)
        la = np.asarray(lines)[..., 3]; h, w = la.shape
        seeds = MK.SEEDS[c]
        full = MK._regions(la, seeds, MK.EDGE_GAP.get(c, 41))
        cols = np.array([(255, 255, 255)] + [(255, 255, 255) if s[2] == 'none' else MK.INKS_DARK[s[2]] for s in seeds], np.uint8)
        img = cols[full].copy()
        ink = la > 60
        sil = ndi.binary_fill_holes(ndi.binary_closing(ink, structure=disk(6)))
        gap = sil & (full == 0) & ~ndi.binary_dilation(ink, iterations=2)
        comp, n = ndi.label(gap); sz = ndi.sum(gap, comp, range(1, n + 1))
        big = np.isin(comp, [i + 1 for i in range(n) if sz[i] > 1500])
        yy, xx = np.mgrid[0:h, 0:w]
        img[big & (((xx + yy) // 5) % 2 == 0)] = (255, 0, 200)
        im = Image.fromarray(img).convert('RGBA'); im.alpha_composite(lines)
        d = ImageDraw.Draw(im)
        for fx, fy, ink_ in seeds:
            d.ellipse((fx * w - 5, fy * h - 5, fx * w + 5, fy * h + 5), fill=(0, 160, 255, 255) if ink_ == 'none' else (255, 0, 0, 255))
        im = im.convert('RGB'); im.thumbnail((900, 660))
        t = Image.new('RGB', (900, 690), 'white'); t.paste(im, (0, 30)); ImageDraw.Draw(t).text((5, 2), c, fill='black')
        tiles.append(t)
    o = Image.new('RGB', (1800, 690 * ((len(tiles) + 1) // 2)), 'white')
    for i, t in enumerate(tiles):
        o.paste(t, ((i % 2) * 900, (i // 2) * 690))
    o.save(out)


def compare(old_path, out, codes):
    import importlib.util
    spec = importlib.util.spec_from_file_location('marker_old', old_path)
    OLD = importlib.util.module_from_spec(spec); spec.loader.exec_module(OLD)
    rows = []
    for c in codes:
        lines = PL.Drawing(c, c, backed=False).ink(1.0)
        la = np.asarray(lines)[..., 3]
        pair = []
        for M in (OLD, MK):
            C = M.Colouring(c, la, width=M.WIDTH)
            bg = Image.new('RGBA', lines.size, PAPER + (255,)); bg.alpha_composite(C.layer(1.0)); bg.alpha_composite(lines)
            im = bg.convert('RGB'); im.thumbnail((880, 620)); pair.append(im)
        r = Image.new('RGB', (1800, 680), 'white'); d = ImageDraw.Draw(r)
        d.text((10, 8), f'{c}  AVANT', fill='black'); d.text((910, 8), f'{c}  APRÈS', fill='black')
        r.paste(pair[0], (0, 52)); r.paste(pair[1], (910, 52)); rows.append(r)
    o = Image.new('RGB', (1800, 680 * len(rows)), 'white')
    for i, r in enumerate(rows):
        o.paste(r, (0, i * 680))
    o.save(out)


if __name__ == '__main__':
    cmd = sys.argv[1]
    if cmd == 'grid':
        grid(sys.argv[2], sys.argv[3:])
    elif cmd == 'regions':
        regions(sys.argv[2], sys.argv[3], float(sys.argv[4]) if len(sys.argv) > 4 else 1.0)
    elif cmd == 'sheet':
        sheet(sys.argv[2], sys.argv[3])
    elif cmd == 'audit':
        audit(sys.argv[2], sys.argv[3:])
    elif cmd == 'compare':
        compare(sys.argv[2], sys.argv[3], sys.argv[4:])
