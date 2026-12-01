"""Helpers for placing marker colours (section 21). Run from the project folder with
VOX_LANG, VOX_PROJECT and PYTHONPATH=SK/scripts:. set, after copying himiko_marker.py as marker.py.

  python marker_tools.py grid OUT_DIR G01 G02 ...     # each drawing with a 0.05 grid: read seed fractions off it
  python marker_tools.py regions OUT_DIR G01 1.35     # the region map: every region in its ink, seeds in red
  python marker_tools.py sheet OUT.png act4           # every drawing of an act, fully coloured, on the paper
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
    entries = [e for e in importlib.import_module(act).ENTRIES if e.code in MK.SEEDS]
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


if __name__ == '__main__':
    cmd = sys.argv[1]
    if cmd == 'grid':
        grid(sys.argv[2], sys.argv[3:])
    elif cmd == 'regions':
        regions(sys.argv[2], sys.argv[3], float(sys.argv[4]) if len(sys.argv) > 4 else 1.0)
    elif cmd == 'sheet':
        sheet(sys.argv[2], sys.argv[3])
