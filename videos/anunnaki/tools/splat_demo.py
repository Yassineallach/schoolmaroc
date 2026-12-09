"""Demo reel of the footage's eight ink behaviours (splat.py) on one drawing, the original take inset.

    python tools/splat_demo.py CODE out/splat_demo.mp4 [takes...]
"""
import subprocess, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage as ndi
import splat

code, out = sys.argv[1], sys.argv[2]
takes = [int(k) for k in sys.argv[3:]] or list(range(1, 9))
W, H, FPS, DUR, HOLD = 1920, 1080, 30, 3.5, 1.0
la = 255 - np.asarray(Image.open(f'assets/{code}.png').convert('L'))
h, w = la.shape
k = min(1500 / w, 860 / h)
dw, dh = int(w * k), int(h * k)
x0, y0 = (W - dw) // 2 - 120, (H - dh) // 2 + 30
rng = np.random.default_rng(3)
g = ndi.gaussian_filter(rng.normal(0, 1, (H, W)), 1.2)
paper = np.clip(np.array([241, 232, 212], np.float32) + (g / g.std() * 3.5)[..., None], 0, 255).astype(np.uint8)
PAPER = Image.fromarray(paper).convert('RGBA')
lines = Image.new('RGBA', (w, h), (34, 28, 22, 0)); lines.putalpha(Image.fromarray(la.astype(np.uint8)))
lines = lines.resize((dw, dh), Image.LANCZOS)
FD = '/home/user/schoolmaroc/.claude/skills/paper-explainer-video/assets/fonts/'
F, Fs = ImageFont.truetype(FD + 'Fraunces700.ttf', 46), ImageFont.truetype(FD + 'Inter400.ttf', 22)
M = splat.mattes()
IW, IH = 384, 216
ff = subprocess.Popen(['ffmpeg', '-y', '-v', 'error', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', f'{W}x{H}', '-r', str(FPS), '-i', '-',
                       '-c:v', 'libx264', '-crf', '20', '-preset', 'medium', '-pix_fmt', 'yuv420p', '-movflags', '+faststart', out], stdin=subprocess.PIPE)
for kk in takes:
    S = splat.Splat(code, la, kk)
    s, e, _ = splat.info(kk)
    print(kk, splat.NAMES[kk], flush=True)
    for f in range(int((DUR + HOLD + 0.5) * FPS)):
        t = f / FPS - 0.5
        p = min(1.0, max(0.0, t / DUR))
        fr = PAPER.copy()
        if t > 0:
            lay = S.layer(p).resize((dw, dh), Image.BILINEAR)
            fr.alpha_composite(lay, (x0, y0))
        fr.alpha_composite(lines, (x0, y0))
        u = min(1.0, p / splat.PLAY)
        src = 255 - M[s + int(round(u * (e - s)))] if t > 0 else 255 - M[s] * 0
        ins = Image.fromarray(np.ascontiguousarray(src)).resize((IW, IH), Image.BILINEAR).convert('RGBA')
        fr.alpha_composite(ins, (W - IW - 50, H - IH - 50))
        d = ImageDraw.Draw(fr)
        d.rectangle((W - IW - 51, H - IH - 51, W - 50, H - 50), outline=(60, 45, 35, 255), width=2)
        d.text((W - IW - 50, H - IH - 84), 'vidéo d’origine', font=Fs, fill=(60, 45, 35, 255))
        d.text((70, 48), f'{kk} · {splat.TITLES[kk]}', font=F, fill=(60, 45, 35, 255))
        ff.stdin.write(np.asarray(fr.convert('RGB')).tobytes())
ff.stdin.close(); ff.wait()
print('done', out)
