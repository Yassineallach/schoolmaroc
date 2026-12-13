"""The board's layout as a map: one box per painting, coloured by act, and the camera's path
through its keys (the format the user sent from the Anunnaki board). Usage: layout_map.py out.png N..."""
import sys, importlib
from PIL import Image, ImageDraw

acts = [int(x) for x in sys.argv[2:]] or [1, 2, 3, 4, 5]
cols = ['#2a5caa', '#8b4513', '#1a8040', '#8b1a6b', '#b8860b', '#555555', '#aa3333']
mods = [importlib.import_module(f'act{n}') for n in acts]
xs = [x for m in mods for x, y in m.POS.values()]; ys = [y for m in mods for x, y in m.POS.values()]
x0, y0, x1, y1 = min(xs) - 800, min(ys) - 1000, max(xs) + 800, max(ys) + 600
S = 2400 / (x1 - x0)
im = Image.new('RGB', (2400, int((y1 - y0) * S)), 'white'); d = ImageDraw.Draw(im)
P = lambda x, y: ((x - x0) * S, (y - y0) * S)
for k, (n, m) in enumerate(zip(acts, mods)):
    c = cols[k % len(cols)]
    for code, (x, y) in m.POS.items():
        d.rectangle([P(x - 660, y - 440), P(x + 660, y + 440)], outline=c, width=2)
        d.text(P(x - 640, y - 430), code, fill=c)
    pts = [P(kk[1], kk[2]) for kk in m.KEYS]
    d.line(pts, fill=c, width=3)
    for p in pts:
        d.ellipse([p[0] - 4, p[1] - 4, p[0] + 4, p[1] + 4], fill=c)
    d.text(P(min(x for x, y in m.POS.values()) - 600, y0 + 150), f'act {n}', fill=c)
im.save(sys.argv[1])
