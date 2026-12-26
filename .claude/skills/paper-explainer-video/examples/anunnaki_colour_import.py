"""The user's coloured drawings (assets/colour/CODE.png) -> the line drawing the pen draws (assets/CODE.png).

The lines are the dark pixels of the coloured image; the colours are read back from the same image by
marker._from_colour, so lines and colour always line up. The ink-only originals stay in assets/ink/.
  python tools/colour_import.py G01 G02 ...
"""
import sys, os
import numpy as np
from PIL import Image

V_INK = 150          # max channel below this is line ink


def lines(path):
    A = np.asarray(Image.open(path).convert('RGB')).astype(np.float32)
    V = A.max(2)
    dark = np.clip((V_INK - V) * 3.0, 0, 255)
    return Image.fromarray((255 - dark).astype(np.uint8)).convert('RGB')


if __name__ == '__main__':
    for code in sys.argv[1:]:
        lines(f'assets/colour/{code}.png').save(f'assets/{code}.png')
        print(code)
