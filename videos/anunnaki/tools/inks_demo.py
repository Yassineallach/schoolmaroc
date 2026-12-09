"""Demo reel of the ten ink/watercolour behaviours (inks.py) on one drawing.

    python tools/inks_demo.py CODE out/inks_demo.mp4 [kinds...]
"""
import subprocess, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage as ndi
import inks

code, out = sys.argv[1], sys.argv[2]
kinds = [int(k) for k in sys.argv[3:]] or list(range(1, 11))
W, H, FPS, DUR, HOLD = 1920, 1080, 30, 3.0, 1.0
la = 255 - np.asarray(Image.open(f'assets/{code}.png').convert('L'))
h, w = la.shape
k = min(1600 / w, 900 / h)
dw, dh = int(w * k), int(h * k)
x0, y0 = (W - dw) // 2, (H - dh) // 2 + 30
rng = np.random.default_rng(3)
g = ndi.gaussian_filter(rng.normal(0, 1, (H, W)), 1.2)
paper = np.clip(np.array([241, 232, 212], np.float32) + (g / g.std() * 3.5)[..., None], 0, 255).astype(np.uint8)
PAPER = Image.fromarray(paper).convert('RGBA')
lines = Image.new('RGBA', (w, h), (34, 28, 22, 0)); lines.putalpha(Image.fromarray(la.astype(np.uint8)))
lines = lines.resize((dw, dh), Image.LANCZOS)
try:
    F = ImageFont.truetype('/home/user/schoolmaroc/.claude/skills/paper-explainer-video/assets/fonts/Fraunces700.ttf', 46)
except Exception:
    F = ImageFont.load_default()
ff = subprocess.Popen(['ffmpeg', '-y', '-v', 'error', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', f'{W}x{H}', '-r', str(FPS), '-i', '-',
                       '-c:v', 'libx264', '-crf', '20', '-preset', 'medium', '-pix_fmt', 'yuv420p', '-movflags', '+faststart', out], stdin=subprocess.PIPE)
for kk in kinds:
    kind = inks.NAMES[kk]
    I = inks.Ink(code, la, kind)
    print(kk, kind, flush=True)
    for f in range(int((DUR + HOLD + 0.5) * FPS)):
        t = f / FPS - 0.5
        fr = PAPER.copy()
        if t > 0:
            lay = I.layer(min(1.0, t / DUR)).resize((dw, dh), Image.BILINEAR)
            fr.alpha_composite(lay, (x0, y0))
        fr.alpha_composite(lines, (x0, y0))
        d = ImageDraw.Draw(fr)
        d.text((70, 48), f'{kk} · {inks.TITLES[kind]}', font=F, fill=(60, 45, 35, 255))
        ff.stdin.write(np.asarray(fr.convert('RGB')).tobytes())
ff.stdin.close(); ff.wait()
print('done', out)
