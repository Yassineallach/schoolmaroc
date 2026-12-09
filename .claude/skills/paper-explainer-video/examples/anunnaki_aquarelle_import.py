"""The user's blue watercolour paintings (assets/aquarelle/src/CODE.png) -> the pen's lines and the wash.

  assets/aquarelle/CODE.png         the lines: the thin dark strokes, black on white (the pen draws them)
  assets/aquarelle/colour/CODE.png  the wash: the painting with its lines lifted out (the ink takes reveal it)

A line is a stroke darker than the paint around it (a black-hat: the painting's local lightest value,
over a few pixels, minus the pixel), so broad deep washes (a canal, a shadow) stay paint, not line.
    python tools/aquarelle_import.py G01 G02 ...
"""
import sys
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

R = 4            # strokes up to about 2R px wide count as lines
K = 5.0          # contrast to line ink


def split(path):
    A = np.asarray(Image.open(path).convert('RGB')).astype(np.float32)
    L = A @ np.array([0.299, 0.587, 0.114], np.float32)
    fp = np.hypot(*np.mgrid[-R:R + 1, -R:R + 1]) <= R
    bh = ndi.grey_closing(ndi.gaussian_filter(L, 0.8), footprint=fp) - ndi.gaussian_filter(L, 0.8)
    line = np.clip((bh - 24) * K, 0, 255)                              # darker than the paint around it
    line = np.maximum(line, np.clip((70 - L) * 4, 0, 255))             # and anything near-black
    lab, n = ndi.label(line > 40)                                      # grain specks are not lines:
    size = ndi.sum(np.ones_like(line), lab, range(1, n + 1))           # keep strokes of some length
    keep = np.concatenate([[False], size >= 40])
    line = line * ndi.binary_dilation(keep[lab], iterations=1)
    lines = Image.fromarray((255 - line).astype(np.uint8)).convert('RGB')
    # the wash: where a line was, the paint around it (an average of the paint nearby, lines left out)
    m = np.clip(ndi.gaussian_filter(line, 1.0) / 80, 0, 1)
    wgt = 1 - m
    num = np.stack([ndi.gaussian_filter(A[..., c] * wgt, 4) for c in range(3)], -1)
    fill = num / np.maximum(ndi.gaussian_filter(wgt, 4), 1e-3)[..., None]
    wash = A * (1 - m[..., None]) + fill * m[..., None]
    return lines, Image.fromarray(np.clip(wash, 0, 255).astype(np.uint8))


if __name__ == '__main__':
    for code in sys.argv[1:]:
        lines, wash = split(f'assets/aquarelle/src/{code}.png')
        lines.save(f'assets/aquarelle/{code}.png')
        wash.save(f'assets/aquarelle/colour/{code}.png')
        print(code)
