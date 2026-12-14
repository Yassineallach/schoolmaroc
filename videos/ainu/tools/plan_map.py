"""Side by side: Himiko act 1's spread (the model) and a planned act's spread. Boxes sized by scale,
the camera's path through the landing points. Usage: plan_map.py out.png"""
import sys
from PIL import Image, ImageDraw, ImageFont
F = lambda s: ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf', s)
# Himiko act 5 (the pattern of its acts 2-6): every move a diagonal between two rows, a slow push on each
HIM = [('M02', 50400, 1700, 1.05), ('G32', 52500, 2750, 1.05), ('G33', 54300, 1700, 1.05), ('G34', 56200, 2700, 1.0),
       ('G35', 58400, 1700, 1.3), ('G36', 60700, 2750, 1.05), ('G37', 62450, 1650, 1.0), ('G38', 64200, 2650, 1.05),
       ('G39', 66200, 1650, 1.05), ('G40', 68200, 2600, 1.15), ('G41', 70400, 1600, 1.15), ('G42', 72600, 2600, 1.15)]
HIM_PATH = [(x, y) for c, x, y, s in HIM]
import importlib.util
spec = importlib.util.spec_from_file_location('p', sys.argv[2]); p = importlib.util.module_from_spec(spec); spec.loader.exec_module(p)
PLAN = [(c, x, y, s) for c, (x, y, s, _) in p.PLAN.items()]
PLAN_PATH = [(x, y) for c, (x, y, s, _) in p.PLAN.items()]
W, H = 2000, 760
im = Image.new('RGB', (W, H * 2), 'white'); d = ImageDraw.Draw(im)
for k, (title, boxes, path, notes) in enumerate([
        ('Himiko, act 5 (the model)', HIM, HIM_PATH, None),
        (getattr(p, 'TITLE', 'planned act'), PLAN, PLAN_PATH, p.PLAN)]):
    xs = [b[1] for b in boxes]; ys = [b[2] for b in boxes]
    x0, x1, y0, y1 = min(xs) - 900, max(xs) + 900, min(ys) - 650, max(ys) + 650
    S = min((W - 60) / (x1 - x0), (H - 110) / (y1 - y0)); ox, oy = 30, k * H + 90
    P = lambda x, y: (ox + (x - x0) * S, oy + (y - y0) * S)
    d.text((30, k * H + 25), title, fill='#1d3f8a', font=F(38))
    for c, x, y, s in boxes:
        d.rectangle([P(x - 660 * s, y - 440 * s), P(x + 660 * s, y + 440 * s)], outline='#2a5caa', width=3, fill='#eef3fb')
        cx, cy = P(x - 600 * s, y - 420 * s); d.text((cx, cy), c, fill='#2a5caa', font=F(22))
        if notes: d.text(P(x - 600 * s, y + 250 * s), notes[c][3], fill='#666', font=F(17))
    for a, b in zip(path, path[1:]):
        d.line([P(*a), P(*b)], fill='#c0392b', width=4)
    for q in path:
        X, Y = P(*q); d.ellipse([X - 7, Y - 7, X + 7, Y + 7], fill='#c0392b')
im.save(sys.argv[1])
