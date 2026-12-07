"""Camera keys drawn on the board: every drawing at its place, every key as a numbered frame,
the path between them (go = solid, drift = dotted).  python tools/camera_map.py out/camera"""
import sys, importlib, numpy as np
from PIL import Image, ImageDraw, ImageFont
import board as BD

OUT = sys.argv[1]
F = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', 22)
FS = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf', 18)
acts = [importlib.import_module(f'act{i}') for i in range(1, 7)]
COL = [(200, 40, 40), (30, 110, 200), (20, 140, 70), (170, 90, 10), (130, 50, 170), (0, 130, 140)]


def sheet(ai, act, k=0.17, pad=700):
    ents = [e for e in act.ENTRIES if not e.look]
    keys = act.KEYS
    xs, ys = [], []
    for e in ents:
        w, h = e.d.layers(e.scale)[0].size; x, y = BD.LAYOUT[e.code]
        xs += [x - w / 2, x + w / 2]; ys += [y - h / 2, y + h / 2]
    for kk in keys:
        xs += [kk[1] - 960 / kk[3], kk[1] + 960 / kk[3]]; ys += [kk[2] - 540 / kk[3], kk[2] + 540 / kk[3]]
    x0, y0, x1, y1 = min(xs) - pad, min(ys) - pad, max(xs) + pad, max(ys) + pad
    rows = (len(keys) + 2) // 3
    W, H = max(1500, int((x1 - x0) * k)), int((y1 - y0) * k) + 60 + 40 + rows * 30
    im = Image.new('RGB', (W, H), (246, 241, 230)); d = ImageDraw.Draw(im)
    P = lambda x, y: ((x - x0) * k, (y - y0) * k + 60)
    for e in ents:
        lines = e.d.layers(e.scale)[0]; x, y = BD.LAYOUT[e.code]
        t = lines.resize((max(1, int(lines.width * k)), max(1, int(lines.height * k))), Image.LANCZOS)
        px, py = P(x - lines.width / 2, y - lines.height / 2)
        bg = Image.new('RGBA', t.size, (255, 255, 255, 255)); bg.alpha_composite(t)
        im.paste(bg.convert('RGB'), (int(px), int(py)))
        d.text((px + 4, py + 2), e.code, fill=(60, 60, 60), font=FS)
    c = COL[ai]
    pts = [P(kk[1], kk[2]) for kk in keys]
    for i in range(1, len(keys)):
        mode = keys[i][4] if len(keys[i]) > 4 else 'go'
        a, b = pts[i - 1], pts[i]
        if mode == 'drift':
            n = max(2, int(np.hypot(b[0] - a[0], b[1] - a[1]) / 8))
            for j in range(0, n, 2):
                p = (a[0] + (b[0] - a[0]) * j / n, a[1] + (b[1] - a[1]) * j / n)
                q = (a[0] + (b[0] - a[0]) * (j + 1) / n, a[1] + (b[1] - a[1]) * (j + 1) / n)
                d.line([p, q], fill=c, width=3)
        else:
            d.line([a, b], fill=c, width=4)
    for i, kk in enumerate(keys):
        t, x, y, z = kk[:4]
        fw, fh = 1920 / z, 1080 / z
        r0 = P(x - fw / 2, y - fh / 2); r1 = P(x + fw / 2, y + fh / 2)
        d.rectangle([r0, r1], outline=c + (0,), width=1)
        px, py = pts[i]
        same = [j for j in range(i) if abs(pts[j][0] - px) < 20 and abs(pts[j][1] - py) < 20]
        px, py = px + 26 * len(same), py
        d.ellipse((px - 13, py - 13, px + 13, py + 13), fill=c)
        d.text((px, py), str(i + 1), fill='white', font=FS, anchor='mm')
        mode = kk[4] if len(kk) > 4 else 'départ'
        ty = int((y1 - y0) * k) + 60 + 40 + (i % rows) * 30
        tx = 20 + (i // rows) * (W // 3)
        d.ellipse((tx, ty, tx + 24, ty + 24), fill=c)
        d.text((tx + 12, ty + 12), str(i + 1), fill='white', font=FS, anchor='mm')
        d.text((tx + 34, ty + 2), f'{t:6.2f} s   zoom {z:.2f}   {mode}   ({x:.0f}, {y:.0f})', fill=(30, 30, 30), font=FS)
    d.text((10, 14), f'Acte {ai + 1} : clés de caméra ({len(keys)}), trait plein = go, pointillé = drift, cadres = image 16:9 à chaque clé',
           fill=(30, 30, 30), font=F)
    im.save(f'{OUT}/camera_act{ai + 1}.png')
    return im


ims = [sheet(i, a) for i, a in enumerate(acts)]
print('ok', [im.size for im in ims])
