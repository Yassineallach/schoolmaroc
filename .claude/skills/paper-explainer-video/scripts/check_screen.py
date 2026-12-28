"""Before a scene picture is used: does it fill a 16:9 screen, and what does the crop take away?

    python check_screen.py OUT.jpg PICTURE [PICTURE...]

Draws each picture whole, with the parts lost at the top, middle and bottom crops, and lists the ones to ask for again
(taller than 3:2, or with a plain paper border around the scene). Look at the sheet: no head, horn, hand or key object may be lost.
"""
import os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont
W = 460; R = 16 / 9
FONT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'fonts', 'Inter600.ttf')
def border(a):
    """Width of a plain margin on each side, as a share of the picture (left, right, top, bottom)."""
    g = np.asarray(a.convert('L').resize((300, 200)), np.float32); res = []
    for v in (g.T, g.T[::-1], g, g[::-1]):
        n = 0
        while n < len(v) // 3 and v[n].std() < 5 and abs(v[n].mean() - v[0].mean()) < 6: n += 1
        res.append(n / len(v))
    return res
def main(out, files):
    f = ImageFont.truetype(FONT, 19); rows = []; bad = 0
    for p in files:
        a = Image.open(p).convert('RGB'); w, h = a.size; r = w / h; keep = min(1, r / R); b = border(a); why = []
        if r < 1.45: why.append(f'too tall ({w}x{h}): the crop would lose {100 * (1 - keep):.0f} % of its height')
        if r > R * 1.12: why.append(f'too wide ({w}x{h}): the sides would be cropped')
        if min(b[0], b[1]) > .03: why.append('plain margins left and right: the scene does not fill the frame')
        if w < 1500: why.append(f'only {w} px wide: soft on a 1920 screen')
        bad += bool(why); t = a.resize((W, round(W / r)), Image.LANCZOS); th = t.height; k = round(th * keep) if r < R else th
        row = Image.new('RGB', (3 * (W + 14) + 14, th + 44), (250, 248, 244)); d = ImageDraw.Draw(row)
        for i, (name, o) in enumerate((('keep the top', 0), ('keep the middle', (th - k) // 2), ('keep the bottom', th - k))):
            x = 14 + i * (W + 14); m = np.asarray(t).copy(); m[:o] = m[:o] // 4 + np.array([120, 0, 0], np.uint8); m[o + k:] = m[o + k:] // 4 + np.array([120, 0, 0], np.uint8)
            row.paste(Image.fromarray(m), (x, 32)); d.text((x, 6), (os.path.basename(p) + ': ' if i == 0 else '') + name, font=f, fill=(180, 30, 20) if why else (40, 40, 40))
        rows.append(row); print(('ASK AGAIN  ' if why else 'ok         ') + os.path.basename(p), f'{w}x{h}', '; '.join(why))
    s = Image.new('RGB', (rows[0].width, sum(q.height for q in rows)), 'white'); y = 0
    for q in rows: s.paste(q, (0, y)); y += q.height
    s.save(out, quality=88); print(f'{len(files)} pictures, {bad} to ask for again; look at {out}'); return bad
if __name__ == '__main__': sys.exit(1 if main(sys.argv[1], sys.argv[2:]) else 0)
