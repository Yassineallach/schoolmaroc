#!/usr/bin/env python3
"""Makes the paving of the squares: red is the distance to the next joint, green a shade per stone.

The picture repeats without a seam. Usage: cobble.py out.png
"""
import random
import sys

import numpy as np
from PIL import Image

SIDE, ACROSS = 256, 7

rng = random.Random(4)
stones = [((x + 0.5 + (y % 2) * 0.5 + rng.uniform(-0.22, 0.22)) / ACROSS, (y + 0.5 + rng.uniform(-0.2, 0.2)) / ACROSS)
          for y in range(ACROSS + 1) for x in range(ACROSS) if y < ACROSS]
shade = np.array([rng.random() for _ in stones])
grid = (np.arange(SIDE) + 0.5) / SIDE
u, v = np.meshgrid(grid, grid)
away = []
for x, y in stones:
    dx, dy = np.abs(u - x % 1), np.abs(v - y)
    away.append(np.hypot(np.minimum(dx, 1 - dx), np.minimum(dy, 1 - dy)))
away = np.array(away)
order = np.argsort(away, axis=0)
near = np.take_along_axis(away, order[:2], axis=0)
joint = np.clip((near[1] - near[0]) * ACROSS * 1.6, 0, 1)
out = np.dstack([joint, shade[order[0]], np.zeros_like(joint)])
Image.fromarray((out * 255).astype("uint8")).save(sys.argv[1])
