"""Camera options for the next act, drawn as layout maps: boxes are paintings (1320x880 units),
the line is the camera's path. Usage: camera_options.py out.png N_PAINTINGS"""
import sys
from PIL import Image, ImageDraw, ImageFont

N = int(sys.argv[2])
F = lambda s: ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf', s)

def meander(n):      # A: two rows, straight up/down, level steps right
    p, x, y = [], 0, 700
    for i in range(n):
        p.append((x, y))
        if i % 2 == 0: x += 1800
        else: y = -600 if y == 700 else 700; x -= 0
    return p

def scroll(n):       # B: one row, like an unrolled hand scroll
    return [(i * 1700, (-80, 80)[i % 2]) for i in range(n)]

def stairs(n):       # C: diagonal down then diagonal up (a V)
    h = (n + 1) // 2
    return [(i * 1500, (i if i < h else 2 * (h - 1) - i) * 1000) for i in range(n)]

def columns(n):      # D: columns, down three, step right, up three (a hanging scroll)
    p = []
    for i in range(n):
        c, r = divmod(i, 3)
        p.append((c * 1800, (r if c % 2 == 0 else 2 - r) * 1100))
    return p

OPTS = [('A — Méandre (actes 3–9)', 'two rows; each painting straight above or below, then a level step right', meander),
        ('B — Rouleau (emakimono)', 'one row; the camera slides right from painting to painting, like a scroll unrolling', scroll),
        ('C — Escalier', 'a diagonal down, then a diagonal back up; each move goes right and down/up at once', stairs),
        ('D — Colonnes (kakemono)', 'columns of three; the camera travels down, steps right, travels up', columns)]

W, H = 1900, 720
im = Image.new('RGB', (W, H * len(OPTS)), 'white'); d = ImageDraw.Draw(im)
for k, (name, desc, fn) in enumerate(OPTS):
    pts = fn(N)
    xs = [x for x, y in pts]; ys = [y for x, y in pts]
    x0, x1, y0, y1 = min(xs) - 760, max(xs) + 760, min(ys) - 500, max(ys) + 500
    S = min((W - 80) / (x1 - x0), (H - 150) / (y1 - y0))
    ox, oy = 40 + ((W - 80) - (x1 - x0) * S) / 2, k * H + 120
    P = lambda x, y: (ox + (x - x0) * S, oy + (y - y0) * S)
    d.text((40, k * H + 25), name, fill='#1d3f8a', font=F(40))
    d.text((40, k * H + 75), desc, fill='#555', font=F(24))
    for i, (x, y) in enumerate(pts):
        d.rectangle([P(x - 660, y - 440), P(x + 660, y + 440)], outline='#2a5caa', width=3, fill='#eef3fb')
        cx, cy = P(x, y); d.text((cx - 22, cy - 14), str(i + 1), fill='#2a5caa', font=F(26))
    for a, b in zip(pts, pts[1:]):
        d.line([P(*a), P(*b)], fill='#c0392b', width=4)
        bx, by = P(*b); d.ellipse([bx - 7, by - 7, bx + 7, by + 7], fill='#c0392b')
    if k: d.line([(0, k * H), (W, k * H)], fill='#bbb', width=2)
im.save(sys.argv[1])
