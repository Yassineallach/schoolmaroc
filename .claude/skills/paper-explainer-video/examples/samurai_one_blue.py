"""One blue only: grey, brown, pink or red patches in a ChatGPT painting are redrawn in the film's blue
at the same lightness (the ramp is measured on G247). Usage: one_blue.py CODE... (rewrites src/CODE.png)"""
import os, sys
import numpy as np
from PIL import Image
S = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'aquarelle', 'src')
rd = lambda c: np.asarray(Image.open(os.path.join(S, c + '.png')).convert('RGB')).astype(np.float32)
lum = lambda a: np.clip(a @ np.array([.299, .587, .114], np.float32), 0, 255).astype(np.uint8)
ref = rd('G247'); L = lum(ref); xs = [v for v in range(256) if (L == v).sum() > 200]
RAMP = np.stack([np.interp(np.arange(256), xs, [ref[L == v][:, k].mean() for v in xs]) for k in range(3)], 1)
for c in sys.argv[1:]:
    im = rd(c); t = RAMP[lum(im)]
    sat, ts = im[..., 2] - im[..., 0], t[..., 2] - t[..., 0]
    w = np.clip((ts - sat) / np.maximum(ts * .35, 8), 0, 1)[..., None]
    Image.fromarray(np.clip(im * (1 - w) + t * w, 0, 255).astype(np.uint8)).save(os.path.join(S, c + '.png'))
    print(c, 'recoloured', round(float((w > .3).mean()), 3))
