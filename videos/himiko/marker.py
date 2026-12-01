"""Felt-tip marker colouring, laid in code over the pen's ink lines (the user's « real felt-tip marker
application » style: broad chisel strokes, visible parallel nib streaks, uneven pressure, overlaps that
darken, colouring that runs outside the lines; the black lines stay on top).

Colours are chosen per drawing: a few seed points, each with a colour name, are spread to the black
lines by a watershed over the ink (`SEEDS` below). The marker then fills each region with parallel strokes
at a hand angle; each stroke overshoots its region by a few px (sometimes much more), so colour crosses
the contours the way a real hand does. Strokes are laid one by one, back and forth, one colour (one
marker) at a time, and the board reveals them in that order after the pen has drawn the lines.
"""
import math
import os
from functools import lru_cache
import numpy as np
from PIL import Image

# the film's marker set (Yayoi Japan, earthy; no red: red is the sun's alone)
INKS = {
    'hemp':   (226, 204, 160),   # undyed hemp, Himiko's robe
    'linen':  (214, 200, 172),   # greyer cloth
    'skin':   (242, 210, 178),
    'hair':   (104, 80, 62),
    'indigo': (92, 112, 156),    # faded indigo
    'straw':  (232, 198, 110),   # thatch, rice
    'wood':   (176, 132, 88),
    'greywood': (150, 134, 112),
    'ochre':  (214, 160, 72),
    'bronze': (150, 160, 110),   # greenish bronze
    'pine':   (110, 140, 96),
    'moss':   (150, 168, 104),
    'stone':  (168, 164, 154),
    'earth':  (190, 160, 118),
    'fire':   (236, 176, 70),
    'smoke':  (190, 190, 186),
    'polish': (214, 214, 190),   # a mirror's polished face
    'bone':   (236, 224, 196),
    'grey':   (170, 166, 160),   # greying hair
    'sea':    (156, 184, 200),
    'chinese': (196, 150, 84),   # the Wei officials' robes (ochre-gold)
}

# the user: « don't use colours that could cover the drawing lines, like the blue one »: every marker is
# light enough that the black ink always reads through it, and overlaps never darken past that
LIGHT_MIN = float(os.environ.get('VOX_MARKER_LIGHT', 188))   # min luminance (0-255) of one coat
_PAPERW = np.array((250, 246, 236), np.float32)


def _lum(c):
    return 0.299 * c[0] + 0.587 * c[1] + 0.114 * c[2]


def _lighten(c):
    c = np.array(c, np.float32)
    if _lum(c) >= LIGHT_MIN:
        return tuple(int(v) for v in c)
    k = (LIGHT_MIN - _lum(c)) / (_lum(_PAPERW) - _lum(c))
    return tuple(int(round(v)) for v in c + (_PAPERW - c) * k)


INKS_DARK = dict(INKS)
INKS = {k: _lighten(v) for k, v in INKS.items()}


# per drawing: (fx, fy, ink) in fractions of the drawing's box
SEEDS = {
    # ---- act 1
    'G01': [(0.80, 0.03, 'none'), (0.70, 0.03, 'none'), (0.30, 0.03, 'none'), (0.04, 0.04, 'none'), (0.96, 0.04, 'none'), (0.06, 0.45, 'none'), (0.94, 0.45, 'none'), (0.15, 0.20, 'none'),
            (0.85, 0.20, 'none'), (0.40, 0.15, 'hair'), (0.60, 0.15, 'hair'), (0.32, 0.30, 'hair'), (0.67, 0.30, 'hair'), (0.66, 0.42, 'hair'),
            (0.45, 0.33, 'skin'), (0.55, 0.33, 'skin'), (0.50, 0.45, 'skin'), (0.45, 0.55, 'skin'),
            (0.20, 0.70, 'hemp'), (0.80, 0.70, 'hemp'), (0.30, 0.85, 'hemp'), (0.70, 0.85, 'hemp'), (0.40, 0.95, 'hemp'),
            (0.62, 0.95, 'hemp'), (0.25, 0.60, 'hemp'), (0.75, 0.60, 'hemp'), (0.50, 0.80, 'polish'),
            (0.40, 0.87, 'stone'), (0.12, 0.62, 'hemp'), (0.88, 0.62, 'hemp'), (0.65, 0.78, 'hemp'), (0.15, 0.93, 'wood'), (0.85, 0.93, 'wood'), (0.44, 0.97, 'wood'),
            (0.90, 0.88, 'hemp'), (0.07, 0.77, 'hemp'), (0.05, 0.86, 'hemp'), (0.96, 0.71, 'hemp'),
            (0.92, 0.96, 'hemp')],
    'G02': [(0.20, 0.70, 'straw'), (0.16, 0.45, 'straw'), (0.24, 0.30, 'straw'), (0.42, 0.40, 'straw'), (0.62, 0.60, 'straw'),
            (0.48, 0.26, 'straw'), (0.36, 0.21, 'straw'), (0.40, 0.48, 'wood'), (0.62, 0.69, 'wood'), (0.45, 0.58, 'wood'),
            (0.75, 0.70, 'wood'), (0.50, 0.85, 'moss'), (0.30, 0.92, 'moss'), (0.75, 0.82, 'moss'), (0.20, 0.10, 'moss'),
            (0.35, 0.12, 'moss'), (0.80, 0.42, 'sea'), (0.70, 0.25, 'sea'), (0.92, 0.55, 'sea'), (0.60, 0.40, 'sea'),
            (0.87, 0.36, 'wood'), (0.43, 0.81, 'ochre'), (0.46, 0.80, 'ochre'), (0.05, 0.25, 'pine'), (0.05, 0.80, 'pine')],
    'G03': [(0.57, 0.20, 'hemp'), (0.55, 0.35, 'hemp'), (0.60, 0.35, 'hemp'), (0.565, 0.06, 'skin'),
            (0.45, 0.45, 'wood'), (0.70, 0.42, 'wood'), (0.62, 0.47, 'wood'),
            (0.10, 0.45, 'linen'), (0.17, 0.60, 'linen'), (0.27, 0.65, 'linen'), (0.45, 0.70, 'linen'), (0.65, 0.70, 'linen'),
            (0.83, 0.60, 'linen'), (0.92, 0.52, 'linen'), (0.45, 0.85, 'linen'), (0.65, 0.85, 'linen'), (0.25, 0.80, 'linen'),
            (0.046, 0.59, 'linen'), (0.127, 0.715, 'linen'), (0.92, 0.59, 'linen'), (0.55, 0.25, 'hemp'), (0.535, 0.35, 'hemp')],
    'G04': [(0.20, 0.40, 'hemp'), (0.30, 0.60, 'hemp'), (0.25, 0.80, 'hemp'), (0.40, 0.70, 'hemp'), (0.45, 0.35, 'hemp'),
            (0.15, 0.50, 'hemp'), (0.38, 0.90, 'hemp'), (0.12, 0.90, 'hemp'), (0.30, 0.40, 'indigo'), (0.27, 0.40, 'indigo'), (0.30, 0.75, 'hemp'), (0.37, 0.80, 'hemp'), (0.22, 0.65, 'hemp'), (0.28, 0.55, 'hemp'),
            (0.29, 0.15, 'skin'), (0.10, 0.08, 'skin'), (0.52, 0.05, 'skin'), (0.21, 0.14, 'hair'),
            (0.146, 0.29, 'hemp'), (0.155, 0.415, 'hemp')],
    'G05': [(0.15, 0.47, 'hemp'), (0.33, 0.47, 'hemp'), (0.50, 0.47, 'hemp'), (0.68, 0.47, 'hemp'), (0.84, 0.47, 'hemp'),
            (0.06, 0.58, 'hemp'), (0.22, 0.58, 'hemp'), (0.40, 0.60, 'hemp'), (0.60, 0.60, 'hemp'), (0.78, 0.58, 'hemp'),
            (0.95, 0.62, 'hemp'), (0.07, 0.71, 'skin'), (0.27, 0.75, 'skin'), (0.42, 0.77, 'skin'), (0.56, 0.77, 'skin'),
            (0.72, 0.74, 'skin'), (0.92, 0.72, 'skin')],
    'G06': [(0.30, 0.40, 'linen'), (0.40, 0.55, 'linen'), (0.30, 0.70, 'linen'), (0.50, 0.80, 'linen'), (0.22, 0.50, 'linen'),
            (0.45, 0.33, 'linen'), (0.55, 0.55, 'linen'), (0.40, 0.90, 'linen'), (0.40, 0.44, 'ochre'), (0.36, 0.47, 'ochre'),
            (0.40, 0.19, 'skin'), (0.60, 0.62, 'skin'), (0.10, 0.28, 'skin'), (0.36, 0.12, 'hair'), (0.48, 0.30, 'hair'),
            (0.04, 0.40, 'stone'), (0.05, 0.85, 'stone'), (0.30, 0.04, 'stone'), (0.20, 0.92, 'stone'), (0.03, 0.62, 'stone'),
            (0.087, 0.56, 'stone'), (0.05, 0.215, 'stone'), (0.04, 0.81, 'stone')],
    'G07': [(0.20, 0.45, 'indigo'), (0.15, 0.75, 'indigo'), (0.30, 0.75, 'indigo'), (0.43, 0.45, 'indigo'), (0.43, 0.70, 'indigo'),
            (0.56, 0.45, 'indigo'), (0.58, 0.62, 'indigo'), (0.68, 0.48, 'indigo'), (0.70, 0.62, 'indigo'), (0.79, 0.50, 'indigo'),
            (0.80, 0.58, 'indigo'), (0.86, 0.52, 'indigo'), (0.90, 0.52, 'indigo'), (0.25, 0.58, 'ochre'), (0.46, 0.55, 'ochre'),
            (0.60, 0.53, 'ochre'), (0.71, 0.53, 'ochre'), (0.79, 0.53, 'ochre'),
            (0.25, 0.31, 'hair'), (0.46, 0.35, 'hair'), (0.61, 0.39, 'hair'), (0.72, 0.41, 'hair'), (0.80, 0.44, 'hair'), (0.87, 0.45, 'hair'), (0.915, 0.46, 'hair'),
            (0.89, 0.55, 'indigo'), (0.857, 0.57, 'indigo'), (0.34, 0.83, 'indigo'), (0.57, 0.86, 'indigo')],
    'G08': [(0.14, 0.15, 'earth'), (0.35, 0.24, 'earth'), (0.50, 0.23, 'earth'), (0.65, 0.24, 'earth'), (0.86, 0.14, 'earth'),
            (0.29, 0.36, 'earth'), (0.49, 0.36, 'earth'), (0.68, 0.36, 'earth'), (0.36, 0.48, 'earth'), (0.52, 0.50, 'earth'),
            (0.66, 0.46, 'earth'), (0.11, 0.79, 'earth'), (0.88, 0.82, 'earth'), (0.33, 0.27, 'earth'), (0.38, 0.27, 'earth'),
            (0.63, 0.47, 'earth'), (0.70, 0.40, 'earth'), (0.85, 0.85, 'earth'), (0.92, 0.80, 'earth'), (0.47, 0.30, 'earth'),
            (0.55, 0.40, 'earth'), (0.30, 0.45, 'earth'), (0.40, 0.42, 'earth'),
            (0.494, 0.295, 'earth'), (0.656, 0.62, 'earth'), (0.564, 0.54, 'earth'), (0.794, 0.675, 'earth')],
    'G09': [(0.06, 0.50, 'hemp'), (0.20, 0.45, 'hemp'), (0.30, 0.42, 'hemp'), (0.12, 0.70, 'hemp'), (0.24, 0.70, 'hemp'),
            (0.17, 0.55, 'wood'), (0.27, 0.50, 'wood'), (0.355, 0.48, 'wood'), (0.40, 0.55, 'wood'),
            (0.63, 0.55, 'wood'), (0.69, 0.50, 'wood'), (0.77, 0.50, 'wood'), (0.87, 0.50, 'wood'),
            (0.66, 0.40, 'greywood'), (0.80, 0.40, 'greywood'), (0.93, 0.45, 'greywood'), (0.82, 0.75, 'greywood'), (0.95, 0.60, 'greywood'),
            (0.15, 0.22, 'skin'), (0.25, 0.27, 'skin'), (0.33, 0.33, 'skin'), (0.37, 0.37, 'skin'),
            (0.66, 0.30, 'skin'), (0.77, 0.27, 'skin'), (0.87, 0.27, 'skin'),
            (0.50, 0.76, 'sea'), (0.55, 0.86, 'sea'), (0.45, 0.80, 'sea'), (0.30, 0.88, 'stone'), (0.62, 0.88, 'stone'),
            (0.046, 0.457, 'hemp'), (0.046, 0.68, 'hemp'), (0.09, 0.82, 'hemp'), (0.22, 0.32, 'hemp'), (0.92, 0.80, 'greywood'), (0.44, 0.72, 'sea'), (0.50, 0.70, 'sea'), (0.56, 0.66, 'sea'), (0.60, 0.68, 'sea'), (0.52, 0.80, 'sea'), (0.40, 0.78, 'sea')],
    # ---- act 2
    'G10': [(0.30, 0.50, 'hemp'), (0.60, 0.50, 'hemp'), (0.45, 0.75, 'hemp'), (0.30, 0.70, 'hemp'), (0.62, 0.70, 'hemp'),
            (0.52, 0.45, 'hemp'), (0.43, 0.61, 'indigo'), (0.48, 0.62, 'indigo'), (0.43, 0.15, 'skin'), (0.43, 0.42, 'polish'),
            (0.12, 0.58, 'polish'), (0.12, 0.76, 'wood'), (0.80, 0.82, 'straw'), (0.10, 0.86, 'straw'), (0.72, 0.86, 'straw'), (0.40, 0.80, 'hemp'), (0.55, 0.80, 'hemp'), (0.35, 0.83, 'hemp'),
            (0.50, 0.96, 'wood'), (0.90, 0.93, 'wood')],
    'G11': [(0.05, 0.70, 'linen'), (0.15, 0.60, 'linen'), (0.25, 0.60, 'linen'), (0.33, 0.60, 'linen'), (0.10, 0.45, 'linen'),
            (0.20, 0.80, 'linen'), (0.30, 0.80, 'linen'), (0.15, 0.27, 'skin'), (0.24, 0.27, 'skin'), (0.32, 0.30, 'skin'),
            (0.47, 0.40, 'greywood'), (0.55, 0.40, 'greywood'), (0.66, 0.40, 'greywood'), (0.52, 0.70, 'greywood'),
            (0.62, 0.70, 'greywood'), (0.48, 0.70, 'greywood'), (0.49, 0.18, 'skin'), (0.58, 0.17, 'skin'), (0.65, 0.20, 'skin'),
            (0.86, 0.40, 'hemp'), (0.95, 0.40, 'hemp'), (0.90, 0.70, 'hemp'), (0.90, 0.17, 'skin'),
            (0.368, 0.34, 'linen'), (0.38, 0.58, 'linen'), (0.011, 0.29, 'linen'), (0.483, 0.82, 'greywood'), (0.587, 0.875, 'greywood'), (0.667, 0.58, 'greywood'), (0.449, 0.58, 'greywood'), (0.909, 0.89, 'hemp'), (0.85, 0.82, 'hemp')],
    'G12': [(0.35, 0.30, 'hemp'), (0.40, 0.55, 'hemp'), (0.55, 0.47, 'hemp'), (0.45, 0.65, 'hemp'), (0.60, 0.30, 'hemp'),
            (0.53, 0.15, 'skin'), (0.50, 0.425, 'wood'), (0.47, 0.37, 'bone'), (0.27, 0.40, 'wood'), (0.27, 0.70, 'wood'),
            (0.82, 0.40, 'wood'), (0.82, 0.70, 'wood'), (0.30, 0.86, 'wood'), (0.70, 0.88, 'wood'), (0.15, 0.05, 'straw')],
    'G13': [(0.55, 0.65, 'hemp'), (0.75, 0.55, 'hemp'), (0.60, 0.80, 'hemp'), (0.85, 0.85, 'hemp'), (0.48, 0.55, 'hemp'),
            (0.70, 0.40, 'hemp'), (0.57, 0.20, 'skin'), (0.59, 0.48, 'skin'), (0.52, 0.10, 'hair'), (0.67, 0.12, 'hair'),
            (0.15, 0.60, 'polish'), (0.03, 0.60, 'bronze'), (0.15, 0.80, 'wood'), (0.06, 0.74, 'wood'), (0.36, 0.83, 'bronze'),
            (0.36, 0.73, 'fire'), (0.60, 0.41, 'bronze'),
            (0.47, 0.66, 'hemp'), (0.62, 0.71, 'hemp'), (0.14, 0.935, 'none'), (0.645, 0.94, 'none')],
    'G14': [(0.13, 0.22, 'straw'), (0.43, 0.30, 'straw'), (0.30, 0.38, 'straw'), (0.90, 0.32, 'straw'), (0.12, 0.45, 'wood'),
            (0.89, 0.48, 'wood'), (0.10, 0.72, 'wood'), (0.30, 0.72, 'wood'), (0.85, 0.72, 'wood'), (0.60, 0.48, 'wood'),
            (0.45, 0.72, 'hemp'), (0.70, 0.71, 'hemp'),
            (0.173, 0.45, 'wood'), (0.564, 0.78, 'none')],
    'G15': [(0.07, 0.50, 'linen'), (0.20, 0.62, 'linen'), (0.40, 0.65, 'linen'), (0.10, 0.75, 'linen'), (0.40, 0.85, 'linen'),
            (0.75, 0.50, 'hemp'), (0.70, 0.65, 'hemp'), (0.80, 0.62, 'hemp'), (0.13, 0.27, 'skin'), (0.71, 0.27, 'skin'),
            (0.53, 0.38, 'skin'), (0.35, 0.33, 'wood'), (0.45, 0.30, 'wood'), (0.57, 0.40, 'wood'), (0.90, 0.40, 'wood'),
            (0.65, 0.05, 'wood'),
            (0.736, 0.145, 'none'), (0.978, 0.35, 'wood'), (0.68, 0.87, 'hemp'), (0.805, 0.73, 'hemp'), (0.058, 0.525, 'linen'), (0.034, 0.87, 'linen'), (0.115, 0.835, 'linen'), (0.17, 0.905, 'linen'), (0.31, 0.44, 'wood'), (0.49, 0.525, 'wood'), (0.97, 0.525, 'wood'),
            (0.955, 0.58, 'wood'), (0.53, 0.05, 'wood'), (0.60, 0.67, 'wood')],
    'G16': [(0.60, 0.40, 'indigo'), (0.66, 0.42, 'indigo'), (0.52, 0.30, 'indigo'), (0.56, 0.15, 'skin'), (0.33, 0.28, 'skin'),
            (0.12, 0.55, 'linen'), (0.45, 0.62, 'linen'), (0.88, 0.50, 'linen'), (0.15, 0.80, 'linen'), (0.45, 0.85, 'linen'),
            (0.85, 0.80, 'linen'), (0.30, 0.56, 'wood'), (0.70, 0.62, 'wood'), (0.30, 0.48, 'straw'), (0.67, 0.57, 'wood'),
            (0.058, 0.835, 'linen')],
    'G17': [(0.30, 0.20, 'straw'), (0.50, 0.20, 'straw'), (0.70, 0.25, 'straw'), (0.20, 0.35, 'straw'), (0.85, 0.38, 'straw'),
            (0.20, 0.50, 'wood'), (0.40, 0.52, 'wood'), (0.55, 0.50, 'wood'), (0.75, 0.52, 'wood'), (0.85, 0.50, 'wood'),
            (0.11, 0.82, 'wood'), (0.22, 0.82, 'wood'), (0.35, 0.82, 'wood'), (0.48, 0.82, 'wood'), (0.73, 0.82, 'wood'),
            (0.87, 0.82, 'wood'), (0.62, 0.75, 'wood'), (0.30, 0.67, 'wood'),
            (0.17, 0.79, 'none'), (0.40, 0.79, 'none'), (0.80, 0.79, 'none')],
    # ---- act 3
    'G18': [(0.20, 0.60, 'chinese'), (0.35, 0.50, 'chinese'), (0.70, 0.50, 'chinese'), (0.85, 0.65, 'chinese'),
            (0.45, 0.62, 'chinese'), (0.55, 0.10, 'greywood'), (0.50, 0.28, 'skin'), (0.33, 0.66, 'skin'), (0.60, 0.75, 'skin'),
            (0.30, 0.90, 'wood'), (0.80, 0.86, 'wood'), (0.50, 0.82, 'straw'), (0.13, 0.80, 'stone'),
            (0.158, 0.61, 'chinese'), (0.574, 0.044, 'greywood')],
    'G19': [(0.10, 0.55, 'chinese'), (0.20, 0.50, 'chinese'), (0.35, 0.55, 'chinese'), (0.30, 0.38, 'chinese'),
            (0.25, 0.25, 'skin'), (0.28, 0.80, 'skin'), (0.30, 0.86, 'straw'), (0.10, 0.87, 'straw'),
            (0.70, 0.55, 'hemp'), (0.75, 0.45, 'hemp'), (0.57, 0.70, 'linen'), (0.85, 0.80, 'linen'), (0.95, 0.65, 'linen'),
            (0.70, 0.30, 'skin'), (0.92, 0.42, 'skin'), (0.65, 0.65, 'hemp'), (0.78, 0.62, 'hemp'),
            (0.54, 0.62, 'linen'), (0.587, 0.71, 'linen')],
    'G20': [(0.04, 0.60, 'chinese'), (0.05, 0.80, 'chinese'), (0.10, 0.45, 'chinese'), (0.07, 0.55, 'chinese'), (0.12, 0.72, 'chinese'), (0.27, 0.55, 'chinese'), (0.25, 0.78, 'chinese'),
            (0.20, 0.27, 'greywood'), (0.34, 0.26, 'greywood'), (0.70, 0.50, 'indigo'), (0.75, 0.75, 'indigo'),
            (0.82, 0.50, 'indigo'), (0.66, 0.62, 'indigo'), (0.73, 0.22, 'skin'), (0.40, 0.50, 'wood'), (0.45, 0.72, 'wood'),
            (0.50, 0.40, 'wood'), (0.92, 0.45, 'wood'), (0.60, 0.12, 'straw'), (0.80, 0.12, 'straw'), (0.60, 0.35, 'wood'),
            (0.034, 0.73, 'chinese'), (0.208, 0.81, 'chinese'), (0.07, 0.92, 'chinese'), (0.78, 0.73, 'indigo'), (0.794, 0.85, 'indigo'), (0.70, 0.78, 'indigo'), (0.46, 0.26, 'wood'), (0.978, 0.47, 'wood'), (0.932, 0.55, 'wood')],
    'G21': [(0.10, 0.60, 'chinese'), (0.25, 0.70, 'chinese'), (0.12, 0.85, 'chinese'), (0.65, 0.45, 'indigo'),
            (0.50, 0.75, 'indigo'), (0.70, 0.88, 'indigo'), (0.15, 0.55, 'chinese'), (0.20, 0.80, 'chinese'), (0.25, 0.45, 'chinese'), (0.22, 0.15, 'greywood'),
            (0.26, 0.25, 'skin'), (0.35, 0.50, 'skin'), (0.48, 0.55, 'indigo'), (0.60, 0.80, 'indigo'), (0.70, 0.60, 'indigo'),
            (0.55, 0.40, 'indigo'), (0.58, 0.18, 'skin'), (0.42, 0.30, 'straw'), (0.70, 0.12, 'straw'), (0.90, 0.60, 'straw'),
            (0.44, 0.80, 'straw'),
            (0.62, 0.55, 'indigo'), (0.65, 0.75, 'indigo'), (0.68, 0.45, 'indigo'), (0.72, 0.80, 'indigo'),
            (0.17, 0.525, 'chinese'), (0.115, 0.87, 'chinese'), (0.29, 0.78, 'chinese'), (0.207, 0.35, 'chinese'), (0.345, 0.54, 'skin'), (0.506, 0.87, 'indigo'), (0.632, 0.78, 'indigo'), (0.736, 0.87, 'indigo'), (0.483, 0.70, 'indigo')],
    'G22': [(0.75, 0.40, 'hemp'), (0.68, 0.50, 'hemp'), (0.85, 0.50, 'hemp'), (0.80, 0.42, 'indigo'), (0.75, 0.12, 'skin'),
            (0.60, 0.27, 'skin'), (0.76, 0.30, 'polish'), (0.93, 0.43, 'polish'), (0.93, 0.62, 'bronze'),
            (0.60, 0.66, 'wood'), (0.80, 0.70, 'wood'), (0.85, 0.80, 'wood'), (0.40, 0.65, 'indigo'), (0.25, 0.80, 'indigo'),
            (0.50, 0.90, 'indigo'), (0.30, 0.60, 'indigo'), (0.08, 0.60, 'linen'), (0.20, 0.50, 'linen'), (0.30, 0.45, 'linen'),
            (0.10, 0.75, 'linen'),
            (0.035, 0.577, 'linen'), (0.047, 0.66, 'linen'), (0.242, 0.94, 'indigo'), (0.61, 0.77, 'none'), (0.898, 0.78, 'none')],
    'G23': [(0.48, 0.70, 'hemp'), (0.55, 0.55, 'hemp'), (0.40, 0.60, 'hemp'), (0.60, 0.42, 'hemp'), (0.48, 0.90, 'hemp'),
            (0.48, 0.76, 'indigo'), (0.65, 0.10, 'pine'), (0.66, 0.20, 'skin'),
            (0.10, 0.65, 'linen'), (0.22, 0.60, 'linen'), (0.30, 0.70, 'linen'), (0.75, 0.70, 'linen'), (0.90, 0.70, 'linen'),
            (0.10, 0.85, 'linen'), (0.30, 0.85, 'linen'), (0.80, 0.85, 'linen'), (0.13, 0.58, 'skin'), (0.25, 0.57, 'skin'),
            (0.77, 0.58, 'skin'), (0.92, 0.58, 'skin'),
            (0.943, 0.807, 'linen'), (0.966, 0.67, 'linen'), (0.46, 0.91, 'hemp'), (0.552, 0.89, 'hemp'), (0.345, 0.89, 'hemp'), (0.023, 0.72, 'linen')],
    # ---- act 4
    'G24': [
        (0.37, 0.30, 'wood'), (0.44, 0.30, 'wood'), (0.52, 0.30, 'wood'), (0.45, 0.50, 'wood'),
        (0.55, 0.55, 'wood'), (0.62, 0.62, 'wood'),
        (0.30, 0.11, 'stone'), (0.37, 0.07, 'stone'), (0.45, 0.08, 'stone'),
        (0.62, 0.35, 'greywood'), (0.70, 0.45, 'greywood'), (0.75, 0.60, 'greywood'), (0.67, 0.28, 'greywood'), (0.72, 0.68, 'greywood'), (0.67, 0.70, 'greywood'),
        (0.27, 0.60, 'bronze'), (0.37, 0.62, 'bronze'), (0.45, 0.55, 'bronze'), (0.30, 0.72, 'bronze'),
        (0.40, 0.70, 'bronze'), (0.24, 0.52, 'bronze'),
        (0.12, 0.80, 'indigo'), (0.25, 0.90, 'indigo'), (0.50, 0.90, 'indigo'), (0.75, 0.88, 'indigo'),
        (0.90, 0.84, 'indigo'), (0.60, 0.76, 'indigo'), (0.40, 0.93, 'indigo'), (0.08, 0.76, 'indigo'),
        (0.42, 0.82, 'moss'), (0.49, 0.85, 'moss'), (0.56, 0.87, 'moss'), (0.62, 0.85, 'moss'),
        (0.69, 0.83, 'moss'), (0.76, 0.81, 'moss'),
    ],
    'G26': [
        (0.30, 0.35, 'bronze'), (0.70, 0.35, 'bronze'), (0.50, 0.27, 'bronze'), (0.50, 0.60, 'bronze'),
        (0.28, 0.50, 'bronze'), (0.72, 0.50, 'bronze'),
        (0.50, 0.42, 'polish'), (0.40, 0.42, 'polish'), (0.60, 0.45, 'polish'),
        (0.23, 0.47, 'skin'), (0.28, 0.60, 'skin'), (0.75, 0.47, 'skin'), (0.70, 0.60, 'skin'),
        (0.31, 0.68, 'skin'), (0.66, 0.68, 'skin'),
        (0.15, 0.80, 'hemp'), (0.25, 0.90, 'hemp'), (0.85, 0.80, 'hemp'), (0.75, 0.90, 'hemp'),
        (0.10, 0.85, 'hemp'), (0.90, 0.86, 'hemp'),
            (0.77, 0.77, 'hemp'), (0.30, 0.83, 'hemp')],
    'G27': [
        (0.48, 0.08, 'straw'), (0.56, 0.08, 'straw'), (0.50, 0.15, 'wood'), (0.36, 0.18, 'wood'),
        (0.62, 0.18, 'wood'),
        (0.30, 0.32, 'none'), (0.50, 0.25, 'none'), (0.70, 0.30, 'none'), (0.40, 0.30, 'none'),
        (0.60, 0.32, 'none'), (0.80, 0.34, 'none'), (0.20, 0.36, 'none'),
        (0.08, 0.46, 'straw'), (0.38, 0.50, 'straw'), (0.42, 0.52, 'straw'), (0.36, 0.53, 'straw'), (0.92, 0.50, 'straw'),
        (0.06, 0.54, 'wood'), (0.36, 0.57, 'wood'), (0.92, 0.57, 'wood'),
        (0.20, 0.53, 'none'), (0.52, 0.53, 'none'), (0.82, 0.56, 'none'), (0.19, 0.47, 'none'),
        (0.22, 0.58, 'none'), (0.51, 0.48, 'none'), (0.54, 0.58, 'none'), (0.82, 0.50, 'none'), (0.84, 0.60, 'none'),
        (0.155, 0.525, 'bronze'), (0.49, 0.525, 'bronze'), (0.792, 0.545, 'bronze'),
        (0.24, 0.40, 'pine'), (0.56, 0.41, 'pine'), (0.86, 0.43, 'pine'),
        (0.05, 0.70, 'hemp'), (0.12, 0.73, 'hemp'), (0.17, 0.77, 'hemp'), (0.22, 0.72, 'hemp'),
        (0.26, 0.71, 'hemp'), (0.37, 0.72, 'hemp'), (0.45, 0.72, 'hemp'), (0.50, 0.77, 'hemp'),
        (0.55, 0.72, 'hemp'), (0.61, 0.72, 'hemp'), (0.73, 0.70, 'hemp'), (0.80, 0.73, 'hemp'),
        (0.88, 0.72, 'hemp'), (0.94, 0.72, 'hemp'),
            (0.15, 0.54, 'none'), (0.494, 0.61, 'none')],
    'G28': [
        (0.08, 0.43, 'greywood'), (0.18, 0.43, 'greywood'), (0.08, 0.31, 'stone'), (0.17, 0.31, 'stone'),
        (0.06, 0.62, 'linen'), (0.17, 0.62, 'linen'), (0.06, 0.76, 'greywood'), (0.17, 0.76, 'greywood'),
        (0.09, 0.36, 'skin'), (0.18, 0.35, 'skin'), (0.37, 0.31, 'skin'), (0.92, 0.52, 'skin'),
        (0.30, 0.55, 'indigo'), (0.40, 0.60, 'indigo'), (0.35, 0.80, 'indigo'), (0.45, 0.85, 'indigo'),
        (0.44, 0.45, 'indigo'), (0.48, 0.40, 'indigo'), (0.36, 0.52, 'ochre'),
        (0.60, 0.20, 'hemp'), (0.62, 0.32, 'hemp'), (0.67, 0.30, 'hemp'), (0.62, 0.06, 'hair'),
        (0.60, 0.42, 'wood'), (0.75, 0.42, 'wood'), (0.85, 0.42, 'wood'), (0.52, 0.58, 'wood'),
        (0.70, 0.55, 'wood'), (0.82, 0.58, 'wood'), (0.48, 0.32, 'wood'),
        (0.58, 0.82, 'straw'), (0.66, 0.80, 'straw'), (0.73, 0.80, 'straw'), (0.80, 0.78, 'straw'),
        (0.87, 0.77, 'straw'), (0.72, 0.72, 'straw'), (0.62, 0.74, 'straw'),
        (0.92, 0.62, 'hemp'), (0.88, 0.70, 'hemp'), (0.90, 0.47, 'hair'),
            (0.047, 0.44, 'linen'), (0.139, 0.44, 'linen')],
    'G29': [
        (0.12, 0.25, 'skin'), (0.15, 0.32, 'skin'), (0.82, 0.42, 'skin'), (0.86, 0.50, 'skin'),
        (0.04, 0.12, 'hemp'), (0.95, 0.25, 'hemp'),
        (0.38, 0.45, 'bone'), (0.55, 0.48, 'bone'), (0.70, 0.62, 'bone'), (0.62, 0.52, 'bone'),
        (0.48, 0.65, 'fire'), (0.55, 0.72, 'fire'), (0.45, 0.72, 'fire'),
        (0.38, 0.77, 'wood'), (0.60, 0.80, 'wood'), (0.42, 0.84, 'wood'),
        (0.20, 0.88, 'stone'), (0.30, 0.90, 'stone'), (0.70, 0.88, 'stone'), (0.78, 0.82, 'stone'),
        (0.45, 0.95, 'stone'), (0.62, 0.92, 'stone'),
            (0.344, 0.624, 'none')],
    'G30': [
        (0.55, 0.30, 'skin'), (0.62, 0.25, 'skin'), (0.50, 0.45, 'skin'),
        (0.82, 0.15, 'hemp'), (0.88, 0.30, 'hemp'), (0.75, 0.10, 'hemp'),
        (0.20, 0.62, 'linen'), (0.45, 0.60, 'linen'), (0.70, 0.50, 'linen'), (0.85, 0.75, 'linen'),
        (0.30, 0.78, 'linen'), (0.60, 0.85, 'linen'),
        (0.30, 0.58, 'moss'), (0.25, 0.55, 'moss'), (0.38, 0.60, 'moss'), (0.48, 0.74, 'moss'),
        (0.58, 0.73, 'moss'), (0.78, 0.62, 'moss'), (0.72, 0.73, 'moss'), (0.85, 0.63, 'moss'),
        (0.30, 0.52, 'stone'), (0.47, 0.75, 'stone'), (0.70, 0.59, 'stone'), (0.51, 0.55, 'stone'),
    ],
    'G31': [
        (0.46, 0.37, 'skin'), (0.45, 0.42, 'skin'), (0.47, 0.45, 'skin'), (0.48, 0.80, 'skin'),
        (0.55, 0.80, 'skin'),
        (0.40, 0.32, 'grey'), (0.36, 0.42, 'grey'), (0.33, 0.36, 'grey'),
        (0.30, 0.60, 'hemp'), (0.60, 0.60, 'hemp'), (0.45, 0.55, 'hemp'), (0.20, 0.85, 'hemp'),
        (0.60, 0.88, 'hemp'), (0.40, 0.90, 'hemp'), (0.65, 0.75, 'hemp'), (0.35, 0.75, 'hemp'),
        (0.42, 0.67, 'indigo'), (0.48, 0.68, 'indigo'), (0.44, 0.72, 'indigo'),
        (0.82, 0.80, 'bronze'), (0.86, 0.88, 'bronze'), (0.88, 0.78, 'bronze'), (0.85, 0.82, 'polish'),
        (0.86, 0.91, 'wood'),
    ],
    # ---- act 5
    'G32': [(0.12, 0.55, 'hemp'), (0.10, 0.75, 'hemp'), (0.25, 0.65, 'hemp'), (0.30, 0.80, 'hemp'), (0.20, 0.72, 'hemp'),
            (0.40, 0.53, 'indigo'), (0.38, 0.50, 'indigo'), (0.24, 0.45, 'indigo'), (0.20, 0.30, 'hair'), (0.33, 0.37, 'hair'),
            (0.33, 0.47, 'skin'), (0.21, 0.40, 'skin'), (0.44, 0.56, 'skin'),
            (0.75, 0.55, 'chinese'), (0.82, 0.45, 'chinese'), (0.85, 0.65, 'chinese'), (0.70, 0.62, 'chinese'), (0.78, 0.35, 'chinese'),
            (0.80, 0.17, 'skin'), (0.80, 0.07, 'hair'),
            (0.62, 0.75, 'wood'), (0.70, 0.88, 'wood'), (0.92, 0.80, 'wood'), (0.60, 0.83, 'wood'), (0.95, 0.55, 'wood'),
            (0.794, 0.90, 'wood'), (0.46, 0.81, 'wood')],
    'G33': [(0.15, 0.65, 'hemp'), (0.25, 0.75, 'hemp'), (0.12, 0.85, 'hemp'), (0.30, 0.60, 'hemp'), (0.25, 0.38, 'hair'),
            (0.62, 0.75, 'chinese'), (0.72, 0.70, 'chinese'), (0.85, 0.55, 'chinese'), (0.68, 0.85, 'chinese'), (0.80, 0.85, 'chinese'),
            (0.86, 0.70, 'chinese'), (0.73, 0.14, 'skin'), (0.73, 0.04, 'hair'),
            (0.59, 0.36, 'none'), (0.355, 0.40, 'wood'), (0.83, 0.38, 'wood'),
            (0.645, 0.21, 'chinese'), (0.46, 0.52, 'chinese'), (0.43, 0.24, 'chinese')],
    'G34': [(0.20, 0.60, 'ochre'), (0.25, 0.55, 'ochre'), (0.18, 0.37, 'ochre'),
            (0.18, 0.75, 'indigo'), (0.10, 0.70, 'indigo'), (0.28, 0.72, 'indigo'),
            (0.78, 0.65, 'wood'), (0.85, 0.55, 'wood'), (0.70, 0.15, 'wood'), (0.55, 0.20, 'wood'), (0.75, 0.05, 'wood'), (0.40, 0.62, 'wood'),
            (0.47, 0.40, 'bronze'), (0.60, 0.32, 'bronze'), (0.70, 0.28, 'bronze'), (0.78, 0.38, 'bronze'), (0.67, 0.45, 'bronze'),
            (0.45, 0.32, 'bronze'), (0.58, 0.66, 'polish'),
            (0.552, 0.077, 'wood'), (0.794, 0.085, 'wood')],
    'G35': [(0.23, 0.24, 'straw'), (0.30, 0.17, 'straw'), (0.52, 0.19, 'straw'), (0.83, 0.27, 'straw'), (0.92, 0.18, 'straw'),
            (0.06, 0.38, 'wood'), (0.28, 0.37, 'wood'), (0.38, 0.40, 'wood'), (0.58, 0.40, 'wood'), (0.71, 0.40, 'wood'), (0.95, 0.40, 'wood'),
            (0.07, 0.07, 'pine'), (0.60, 0.10, 'pine'), (0.81, 0.13, 'pine'),
            (0.13, 0.55, 'indigo'), (0.42, 0.57, 'indigo'), (0.80, 0.57, 'indigo'),
            (0.04, 0.55, 'hemp'), (0.19, 0.52, 'hemp'), (0.22, 0.62, 'hemp'), (0.25, 0.60, 'hemp'),
            (0.37, 0.55, 'hemp'), (0.51, 0.55, 'hemp'), (0.56, 0.60, 'hemp'), (0.60, 0.62, 'hemp'), (0.52, 0.48, 'hemp'),
            (0.70, 0.55, 'hemp'), (0.84, 0.50, 'hemp'), (0.86, 0.60, 'hemp'), (0.94, 0.58, 'hemp'), (0.89, 0.47, 'hemp'),
            (0.138, 0.247, 'straw'), (0.196, 0.43, 'hemp'), (0.23, 0.66, 'hemp'), (0.276, 0.66, 'hemp'), (0.127, 0.83, 'none'), (0.38, 0.68, 'hemp'), (0.53, 0.68, 'hemp'), (0.449, 0.85, 'none'), (0.713, 0.64, 'hemp'), (0.886, 0.46, 'hemp'),
            (0.196, 0.41, 'hemp'), (0.224, 0.75, 'hemp'), (0.898, 0.455, 'hemp')],
    'G36': [(0.27, 0.50, 'indigo'), (0.25, 0.75, 'indigo'), (0.33, 0.40, 'indigo'),
            (0.70, 0.50, 'pine'), (0.72, 0.75, 'pine'), (0.64, 0.40, 'pine'),
            (0.50, 0.30, 'polish'), (0.445, 0.30, 'bronze'),
            (0.50, 0.75, 'stone'), (0.42, 0.85, 'stone'), (0.58, 0.85, 'stone'),
            (0.46, 0.62, 'straw'), (0.54, 0.60, 'earth'), (0.58, 0.64, 'earth'),
            (0.07, 0.65, 'hemp'), (0.15, 0.55, 'hemp'), (0.10, 0.50, 'hemp'), (0.82, 0.50, 'hemp'), (0.88, 0.62, 'hemp'),
            (0.93, 0.75, 'hemp'), (0.80, 0.65, 'hemp'),
            (0.50, 0.46, 'none'), (0.44, 0.50, 'none'), (0.56, 0.50, 'none'), (0.50, 0.12, 'none'),
            (0.081, 0.79, 'hemp'), (0.932, 0.77, 'hemp'), (0.84, 0.48, 'hemp'), (0.494, 0.807, 'stone'), (0.253, 0.84, 'hemp')],
    'G37': [(0.40, 0.65, 'indigo'), (0.60, 0.65, 'indigo'), (0.35, 0.45, 'indigo'), (0.65, 0.45, 'indigo'), (0.27, 0.50, 'indigo'),
            (0.75, 0.50, 'indigo'), (0.40, 0.85, 'hemp'), (0.60, 0.85, 'hemp'), (0.50, 0.13, 'skin'), (0.50, 0.31, 'polish'),
            (0.21, 0.20, 'stone'), (0.77, 0.15, 'pine'), (0.72, 0.20, 'pine'), (0.82, 0.25, 'pine'),
            (0.23, 0.31, 'skin'), (0.76, 0.31, 'skin')],
    'G38': [(0.60, 0.45, 'wood'), (0.62, 0.30, 'wood'), (0.56, 0.55, 'wood'),
            (0.30, 0.15, 'pine'), (0.50, 0.07, 'pine'), (0.75, 0.10, 'pine'), (0.85, 0.18, 'pine'),
            (0.60, 0.18, 'wood'), (0.55, 0.20, 'wood'), (0.66, 0.20, 'wood'), (0.59, 0.66, 'straw'), (0.61, 0.61, 'earth'), (0.56, 0.70, 'stone'),
            (0.23, 0.45, 'hemp'), (0.23, 0.55, 'hemp'), (0.06, 0.62, 'hemp'), (0.86, 0.62, 'hemp'), (0.42, 0.57, 'hemp'),
            (0.93, 0.52, 'hemp'), (0.27, 0.56, 'moss'),
            (0.10, 0.80, 'none'), (0.30, 0.85, 'none'), (0.50, 0.90, 'none'), (0.75, 0.90, 'none'), (0.90, 0.80, 'none'), (0.20, 0.70, 'none'), (0.80, 0.70, 'none'), (0.45, 0.75, 'none'), (0.70, 0.75, 'none'), (0.38, 0.62, 'none'), (0.75, 0.62, 'none'),
            (0.322, 0.105, 'pine'), (0.414, 0.07, 'pine'), (0.713, 0.14, 'pine'), (0.173, 0.78, 'none')],
    'G39': [(0.80, 0.30, 'stone'), (0.85, 0.55, 'stone'), (0.72, 0.55, 'stone'), (0.85, 0.75, 'stone'), (0.65, 0.73, 'stone'),
            (0.80, 0.08, 'stone'), (0.75, 0.05, 'stone'), (0.86, 0.10, 'stone'), (0.73, 0.62, 'earth'), (0.64, 0.64, 'straw'), (0.68, 0.68, 'straw'),
            (0.45, 0.58, 'indigo'), (0.40, 0.70, 'indigo'), (0.48, 0.48, 'indigo'), (0.55, 0.45, 'indigo'), (0.56, 0.55, 'indigo'), (0.33, 0.55, 'hemp'), (0.465, 0.29, 'skin'), (0.60, 0.27, 'skin'),
            (0.12, 0.80, 'hemp'), (0.25, 0.68, 'hemp'), (0.22, 0.75, 'hemp'), (0.10, 0.60, 'hemp'), (0.15, 0.45, 'hemp'), (0.32, 0.62, 'hemp'),
            (0.023, 0.54, 'hemp'), (0.345, 0.66, 'hemp'), (0.644, 0.835, 'none'), (0.78, 0.89, 'none'), (0.61, 0.35, 'indigo'),
            (0.628, 0.36, 'indigo')],
    'G40': [(0.50, 0.60, 'hemp'), (0.46, 0.45, 'hemp'), (0.56, 0.45, 'hemp'), (0.50, 0.35, 'hair'), (0.53, 0.14, 'polish'),
            (0.20, 0.55, 'sea'), (0.85, 0.55, 'sea'), (0.30, 0.60, 'sea'), (0.75, 0.62, 'sea'), (0.10, 0.52, 'sea'), (0.92, 0.52, 'sea'),
            (0.15, 0.75, 'linen'), (0.28, 0.80, 'linen'), (0.45, 0.80, 'linen'), (0.72, 0.80, 'linen'), (0.86, 0.75, 'linen'), (0.50, 0.88, 'linen'), (0.65, 0.78, 'linen'), (0.63, 0.70, 'linen'), (0.07, 0.75, 'linen'), (0.18, 0.73, 'linen'),
            (0.88, 0.73, 'linen'), (0.33, 0.78, 'linen'), (0.05, 0.82, 'linen'), (0.93, 0.82, 'linen'),
            (0.38, 0.61, 'sea'), (0.265, 0.51, 'sea'), (0.23, 0.835, 'hemp'),
            (0.38, 0.556, 'sea'), (0.345, 0.67, 'sea')],
    'G41': [(0.50, 0.27, 'straw'), (0.47, 0.33, 'wood'), (0.53, 0.33, 'wood'), (0.40, 0.38, 'wood'), (0.60, 0.38, 'wood'),
            (0.50, 0.48, 'moss'), (0.35, 0.45, 'moss'), (0.65, 0.47, 'moss'), (0.25, 0.50, 'moss'), (0.73, 0.50, 'moss'),
            (0.76, 0.47, 'moss'), (0.70, 0.44, 'moss'), (0.40, 0.60, 'moss'), (0.60, 0.60, 'moss'),
            (0.25, 0.53, 'straw'), (0.75, 0.56, 'straw'), (0.20, 0.70, 'straw'), (0.52, 0.73, 'straw'), (0.85, 0.70, 'straw'),
            (0.25, 0.575, 'wood'), (0.75, 0.61, 'wood'), (0.17, 0.75, 'wood'), (0.52, 0.795, 'wood'), (0.85, 0.765, 'wood'),
            (0.10, 0.85, 'none'), (0.35, 0.90, 'none'), (0.65, 0.88, 'none'), (0.90, 0.88, 'none'), (0.35, 0.64, 'none'), (0.66, 0.67, 'none'), (0.05, 0.70, 'none'), (0.95, 0.68, 'none'),
            (0.127, 0.565, 'none'), (0.15, 0.69, 'none')],
    'G42': [(0.50, 0.07, 'polish'), (0.50, 0.165, 'wood'), (0.43, 0.17, 'wood'),
            (0.50, 0.30, 'indigo'), (0.44, 0.33, 'indigo'), (0.56, 0.33, 'indigo'), (0.50, 0.215, 'skin'),
            (0.30, 0.45, 'stone'), (0.72, 0.45, 'stone'), (0.35, 0.30, 'stone'), (0.65, 0.30, 'stone'), (0.40, 0.37, 'stone'),
            (0.60, 0.37, 'stone'), (0.30, 0.40, 'stone'), (0.70, 0.40, 'stone'), (0.15, 0.60, 'stone'), (0.86, 0.60, 'stone'),
            (0.37, 0.44, 'pine'), (0.50, 0.44, 'pine'), (0.63, 0.44, 'pine'),
            (0.10, 0.75, 'hemp'), (0.20, 0.85, 'hemp'), (0.35, 0.90, 'hemp'), (0.50, 0.88, 'hemp'), (0.65, 0.90, 'hemp'),
            (0.80, 0.85, 'hemp'), (0.90, 0.76, 'hemp'), (0.27, 0.75, 'hemp'), (0.43, 0.75, 'hemp'), (0.58, 0.75, 'hemp'), (0.73, 0.75, 'hemp'),
            (0.357, 0.738, 'hemp'), (0.494, 0.823, 'hemp'), (0.78, 0.738, 'hemp'), (0.208, 0.738, 'hemp'), (0.15, 0.76, 'hemp'), (0.26, 0.76, 'hemp'), (0.41, 0.76, 'hemp'), (0.62, 0.76, 'hemp'), (0.73, 0.76, 'hemp'), (0.86, 0.76, 'hemp'), (0.30, 0.58, 'stone'), (0.50, 0.58, 'stone'), (0.70, 0.58, 'stone'), (0.30, 0.645, 'stone'), (0.50, 0.645, 'stone'), (0.70, 0.645, 'stone'), (0.40, 0.62, 'stone'), (0.60, 0.62, 'stone'), (0.081, 0.82, 'hemp'), (0.737, 0.84, 'hemp'), (0.92, 0.86, 'hemp'), (0.184, 0.50, 'stone'), (0.817, 0.50, 'stone'), (0.242, 0.41, 'stone'), (0.76, 0.43, 'stone'),
            (0.46, 0.727, 'hemp'), (0.667, 0.727, 'hemp'), (0.127, 0.69, 'hemp'), (0.506, 0.553, 'pine')],
    'G25': [
        (0.47, 0.17, 'skin'), (0.43, 0.19, 'skin'), (0.53, 0.15, 'skin'), (0.47, 0.24, 'skin'),   # face, neck
        (0.45, 0.71, 'skin'), (0.51, 0.73, 'skin'),                                             # hands
        (0.43, 0.06, 'hair'), (0.55, 0.06, 'hair'), (0.41, 0.11, 'hair'), (0.57, 0.13, 'hair'),
        (0.60, 0.25, 'hair'), (0.63, 0.29, 'hair'),
        (0.60, 0.21, 'indigo'),                                                                 # ribbon
        (0.45, 0.56, 'indigo'), (0.55, 0.56, 'indigo'), (0.50, 0.62, 'indigo'),                 # sash
        (0.35, 0.40, 'hemp'), (0.62, 0.40, 'hemp'), (0.30, 0.65, 'hemp'), (0.68, 0.65, 'hemp'),
        (0.18, 0.85, 'hemp'), (0.85, 0.88, 'hemp'), (0.50, 0.85, 'hemp'), (0.55, 0.42, 'hemp'),
        (0.48, 0.30, 'hemp'), (0.40, 0.85, 'hemp'), (0.62, 0.85, 'hemp'),
    ],
}


FILL_GAP = 9                  # px: the widest gap that takes its neighbour's colour
EDGE_GAP = {'G01': 'frame'}       # drawings whose shapes leave the picture with wide gaps along its edge


def _regions(la, seeds, gap=41, raw=False):
    """Label map: 0 = paper, k = seed k's region (a watershed over the ink, inside the silhouette)."""
    from scipy import ndimage as ndi
    from skimage.segmentation import watershed
    from skimage.morphology import disk
    P = 12                                           # morphology erodes at the array's border: pad first
    h0, w0 = la.shape
    la = np.pad(la, P)
    seeds = [((fx * w0 + P) / (w0 + 2 * P), (fy * h0 + P) / (h0 + 2 * P), ink_) for fx, fy, ink_ in seeds]
    ink = la > 60
    # shapes cut by the picture's edge (sleeves leaving the frame): close them along that edge, only
    # where ink reaches it
    edge = np.zeros_like(ink)
    ys_, xs_ = np.nonzero(ink)
    if len(ys_):
        t_, b_, l_, r_ = ys_.min(), ys_.max(), xs_.min(), xs_.max()   # the picture's edge is the ink's box
        near = ndi.binary_dilation(ink, iterations=8)
        edge[t_, l_:r_ + 1] = near[t_, l_:r_ + 1]; edge[b_, l_:r_ + 1] = near[b_, l_:r_ + 1]
        edge[t_:b_ + 1, l_] = near[t_:b_ + 1, l_]; edge[t_:b_ + 1, r_] = near[t_:b_ + 1, r_]
        if gap == 'frame':                          # a close-up cut on every side: the whole border closes it
            edge[t_, l_:r_ + 1] = edge[b_, l_:r_ + 1] = True
            edge[t_:b_ + 1, l_] = edge[t_:b_ + 1, r_] = True
        else:
            edge = ndi.binary_closing(edge, structure=np.ones((1, gap))) | ndi.binary_closing(edge, structure=np.ones((gap, 1)))
        edge = ndi.binary_dilation(edge, iterations=1)
    ink = ink | edge
    sil = ndi.binary_closing(ink, structure=disk(6), iterations=1)
    sil = ndi.binary_fill_holes(sil)
    sil = ndi.binary_opening(sil, structure=disk(2))
    h, w = la.shape
    markers = np.zeros((h, w), np.int32)
    markers[~ndi.binary_dilation(sil, iterations=3)] = len(seeds) + 1      # the paper around
    for k, (fx, fy, _) in enumerate(seeds, 1):
        x, y = int(fx * w), int(fy * h)
        markers[max(0, y - 3):y + 4, max(0, x - 3):x + 4] = k
    elev = ndi.gaussian_filter(la.astype(np.float32), 1.2)
    lab = watershed(elev, markers)
    lab[lab == len(seeds) + 1] = 0
    lab[~sil] = 0
    # parts no seed reached (a figure standing apart, an object of its own): the colour of the
    # nearest coloured part, so nothing in a drawing is left uncoloured (the user: « some objects and
    # characters are not finished colouring »)
    missing = sil & (lab == 0)
    if raw:
        return lab[P:-P, P:-P], missing[P:-P, P:-P]
    if missing.any() and (lab > 0).any():
        # only thin gaps (along a line, between hatching) take the nearest colour; a whole figure or
        # object with no seed of its own is never given a neighbour's colour (the user: « you confuse
        # two elements and colour the second with the first one's colour »): it gets its own seed
        dist, (iy, ix) = ndi.distance_transform_edt(lab == 0, return_indices=True)
        thin = missing & (dist <= FILL_GAP)
        lab[thin] = lab[iy[thin], ix[thin]]
    return lab[P:-P, P:-P]


def _noise1(n, rng, scale):
    """Smooth 1-D noise of length n, features about `scale` samples wide, around 0 (std ~1)."""
    m = max(2, int(n / max(scale, 1)) + 3)
    pts = rng.normal(0, 1, m)
    xs = np.linspace(0, m - 1, n)
    i = np.floor(xs).astype(int).clip(0, m - 2)
    f = xs - i
    f = f * f * (3 - 2 * f)
    return pts[i] * (1 - f) + pts[i + 1] * f


class Stroke:
    __slots__ = ('y0', 'x0', 'dens', 'frac', 'ink', 'length', 'x')


def _strokes(la, lab, seeds, rng, width):
    """Every marker stroke: a density patch (how much ink), and for each pixel the fraction of the
    stroke's length at which the nib passes it."""
    h, w = la.shape
    yy, xx = np.mgrid[0:h, 0:w]
    out = []
    by_ink = {}
    for k, (_, _, ink) in enumerate(seeds, 1):
        by_ink.setdefault(ink, []).append(k)
    by_ink.pop('none', None)                         # regions left as bare paper
    order = sorted(by_ink, key=lambda i: -sum((lab == k).sum() for k in by_ink[i]))
    from scipy import ndimage as ndi
    for ink in order:
        col = np.array(INKS[ink], np.float32) / 255
        od = -np.log(np.clip(col, 0.03, 1))             # optical density of one coat
        mask = np.isin(lab, by_ink[ink])
        if mask.sum() < 30:
            continue
        theta = math.radians(rng.uniform(22, 48) * (1 if rng.random() < 0.75 else -1))
        u = np.array([math.cos(theta), math.sin(theta)])
        nrm = np.array([-u[1], u[0]])
        grown = ndi.binary_dilation(mask, iterations=2)
        # one thing, one colour: a stroke may run past its own lines onto the bare paper, but never
        # into a neighbour's colour (the user: « many colours for one thing, like the rock and the tree »)
        allowed = ndi.gaussian_filter((ndi.binary_dilation(mask, iterations=5) | (lab == 0)).astype(np.float32), 1.5)
        # the marker's size follows the thing coloured (the user: « change the size of the brush depending
        # on the size of the object or character »): each connected part of this colour gets a nib about
        # half its own thickness, from a fine tip on a hand or a face to the broad chisel on a robe
        # parts: split this colour along the black lines (each person, sleeve, face, object), then give
        # every pixel of the colour to its nearest part, so the coverage stays complete
        outline = ndi.binary_opening(la > 90, structure=np.ones((3, 3)))   # the bold contours, not the hatching
        core = mask & ~ndi.binary_dilation(outline, iterations=1)
        comp, n = ndi.label(core)
        if n == 0:
            comp, n = ndi.label(mask)
            if n == 0:
                continue
        sizes = ndi.sum(np.ones_like(comp), comp, range(1, n + 1))
        keep = np.zeros(n + 1, bool); keep[1:] = sizes >= 400
        if not keep.any():
            keep[1:] = True
        seedlab = np.where(keep[comp], comp, 0)
        _, (iy, ix) = ndi.distance_transform_edt(seedlab == 0, return_indices=True)
        comp = np.where(mask, seedlab[iy, ix], 0)
        edt = ndi.distance_transform_edt(np.where(keep[seedlab], seedlab, 0) > 0)
        n = comp.max()
        for ci in range(1, n + 1):
            part = comp == ci
            npx = int(part.sum())
            if npx < 30:
                continue
            ce = edt[part & (seedlab == ci)]
            thick = 2 * float(np.percentile(ce, 92)) if ce.size else 2 * float(np.sqrt(npx / np.pi))
            wd_ = float(np.clip(thick * 0.75, max(10.0, width * 0.3), width))
            ov = wd_ / width
            ys, xs = np.nonzero(ndi.binary_dilation(part, iterations=2) & grown)
            sig = xs * nrm[0] + ys * nrm[1]
            tau = xs * u[0] + ys * u[1]
            s = sig.min() + wd_ * 0.36
            flip = False
            while s < sig.max():
                sel = np.abs(sig - s) < 0.6
                if sel.any():
                    ts = np.sort(tau[sel])
                    gaps = np.nonzero(np.diff(ts) > 3.0)[0]
                    runs = np.split(ts, gaps + 1)
                    for r in runs:
                        if r[-1] - r[0] < 3:
                            continue
                        ov0 = (rng.uniform(2, 8) if rng.random() > 0.12 else rng.uniform(12, 26)) * max(0.4, ov)
                        ov1 = (rng.uniform(2, 8) if rng.random() > 0.12 else rng.uniform(12, 26)) * max(0.4, ov)
                        a_, b_ = r[0] - ov0, r[-1] + ov1
                        st = _one(s + rng.normal(0, 0.8 * ov), a_, b_, u, nrm, wd_ * rng.uniform(0.9, 1.05),
                                  od, rng, flip, h, w)
                        if st is not None:
                            hh, ww = st.dens.shape[:2]
                            st.dens = (st.dens.astype(np.float32) * allowed[st.y0:st.y0 + hh, st.x0:st.x0 + ww, None]).astype(np.float16)
                            st.ink = ink
                            out.append(st)
                        flip = not flip
                s += wd_ * rng.uniform(0.58, 0.86)
    return out


def _one(s, a, b, u, nrm, wd, od, rng, flip, h, w):
    """One chisel stroke along u, centred s across, from a to b along."""
    L = b - a
    corners = []
    for t_ in (a, b):
        for o in (-wd / 2 - 2, wd / 2 + 2):
            corners.append((t_ * u[0] + (s + o) * nrm[0], t_ * u[1] + (s + o) * nrm[1]))
    cx = [c[0] for c in corners]; cy = [c[1] for c in corners]
    x0, x1 = max(0, int(min(cx)) - 1), min(w, int(max(cx)) + 2)
    y0, y1 = max(0, int(min(cy)) - 1), min(h, int(max(cy)) + 2)
    if x1 <= x0 or y1 <= y0:
        return None
    yy, xx = np.mgrid[y0:y1, x0:x1]
    sg = xx * nrm[0] + yy * nrm[1] - s
    tt = xx * u[0] + yy * u[1] - a
    n_t = max(4, int(L) + 1)
    wob = _noise1(n_t, rng, 40) * 1.2                   # the hand's small wander across
    press = 1 + 0.10 * _noise1(n_t, rng, 30)            # pressure along the stroke
    ti = np.clip(tt, 0, n_t - 1).astype(int)
    half = wd / 2 * (0.94 + 0.06 * press[ti])
    over = np.maximum(np.maximum(-tt, tt - L), 0)
    d = np.hypot(sg - wob[ti], over * 1.6)              # nib ends: slightly rounded, a little squared
    inside = d <= half
    if not inside.any():
        return None
    edge = np.clip(1 - (half - d) / 2.2, 0, 1)          # ink pools at the nib's two edges
    soft = np.clip((half + 0.8 - d) / 1.6, 0, 1)        # anti-aliased side
    n_s = int(wd) + 6
    streak = 0.86 + 0.14 * np.tanh(_noise1(n_s, rng, 2.2))   # the nib's fibres: parallel streaks
    si = np.clip(sg - wob[ti] + n_s / 2, 0, n_s - 1).astype(int)
    f = tt / max(L, 1)
    if flip:
        f = 1 - f
    start = 1 + 0.35 * np.exp(-np.clip(f * L, 0, None) / 4)      # a little blot where the nib lands
    tail = np.where(f > 0.86, 1 - (f - 0.86) / 0.14 * 0.45, 1.0)  # it runs drier as it lifts
    sp_ = streak[si]
    dry = np.where(f > 0.86, sp_ ** 3, sp_)
    amt = 0.78 * press[ti] * start * tail * dry * (1 + 0.22 * edge) * soft
    amt = np.where(inside | (soft > 0), amt, 0).astype(np.float32)
    st = Stroke()
    st.y0, st.x0 = y0, x0
    st.dens = (amt[..., None] * od[None, None, :]).astype(np.float16)
    st.frac = np.clip(f, 0, 1).astype(np.float16)
    st.length = L
    st.x = (x0 + x1) / 2
    return st


class Colouring:
    """All the strokes of one drawing, and their timing (0..1 of the colouring's duration)."""

    def __init__(self, code, la, seed=7, width=None):
        rng = np.random.default_rng(hash(code) % 2 ** 32 if seed is None else seed + sum(map(ord, code)))
        h, w = la.shape
        width = width or max(14, min(30, round(min(h, w) / 34)))
        self.shape = (h, w)
        self.lab = _regions(la, SEEDS[code], EDGE_GAP.get(code, 41))
        self.strokes = _strokes(la, self.lab, SEEDS[code], rng, width)
        lift = 0.012                                    # pen-lift between strokes, as a share of the length
        tot = sum(s.length for s in self.strokes) * (1 + lift) + 1e-6
        t = 0.0
        self.times = []
        for s in self.strokes:
            d = s.length / tot
            self.times.append((t, t + d))
            t += d * (1 + lift)
        self._state = (-1.0, 0, np.zeros((h, w, 3), np.float32))
        self._final = None

    def density(self, p):
        """Optical density laid down by progress p (0..1)."""
        h, w = self.shape
        if p >= 1 and self._final is not None:
            return self._final
        lp, k, D = self._state
        if p < lp:
            k, D = 0, np.zeros((h, w, 3), np.float32)
        D = D.copy() if k == 0 else D
        while k < len(self.strokes) and self.times[k][1] <= p:
            s = self.strokes[k]
            hh, ww = s.dens.shape[:2]
            D[s.y0:s.y0 + hh, s.x0:s.x0 + ww] += s.dens.astype(np.float32)
            k += 1
        self._state = (p, k, D)
        out = D
        if k < len(self.strokes) and self.times[k][0] < p:
            s = self.strokes[k]
            a, b = self.times[k]
            q = (p - a) / (b - a)
            hh, ww = s.dens.shape[:2]
            out = D.copy()
            out[s.y0:s.y0 + hh, s.x0:s.x0 + ww] += s.dens.astype(np.float32) * (s.frac[..., None] <= q)
        if p >= 1:
            self._final = out
        return out

    def layer(self, p):
        """The marker colour as an RGBA layer (multiply-like: transparent where no ink)."""
        D = self.density(p)
        col = np.exp(-D)                                # what the paper would look like under the ink
        lum = col @ np.array([0.299, 0.587, 0.114], np.float32)
        floor = (LIGHT_MIN - 14) / 255                  # overlaps darken a little, never enough to hide a line
        k = np.where(lum < floor, (1 - floor) / np.maximum(1 - lum, 1e-4), 1.0)
        col = 1 - (1 - col) * k[..., None]
        a = 1 - col.min(axis=2)                          # coverage, so it composites over any paper
        a = np.clip(a * 1.0, 0, 1)
        rgb = np.where(a[..., None] > 1e-4, 1 - (1 - col) / np.maximum(a[..., None], 1e-4), 1)
        img = np.dstack([np.clip(rgb, 0, 1) * 255, a * 255]).astype(np.uint8)
        return Image.fromarray(img, 'RGBA')


WIDTH = 48                  # the user chose C: a broad chisel marker (48 px at scale 1)
ON = os.environ.get('VOX_MARKER', '1') == '1'      # VOX_MARKER=0: the ink-only film, unchanged


def colour(entry, dur=2.2, gap=0.1):
    """Colour a board Entry with markers once the pen has drawn its lines: an extra laid UNDER the
    lines (and under any later mark: the sun, words), with the felt-tip's squeak, stroke by stroke."""
    if not ON or entry.code not in SEEDS:
        return
    st = {}

    def get():
        if 'c' not in st:
            lines = entry.d.layers(entry.scale)[0]
            st['c'] = Colouring(entry.code, np.asarray(lines)[..., 3], width=round(WIDTH * entry.scale))
        return st['c']

    def fn(c, lt, e):
        t0 = e.dur + gap
        if lt < t0:
            return
        p = min(1.0, (lt - t0) / dur)
        lay = get().layer(p)
        x0, y0 = e.d.box[0], e.d.box[1]
        base = Image.new('RGBA', c.size, (0, 0, 0, 0))
        base.alpha_composite(lay, (x0, y0))
        base.alpha_composite(c)
        c.paste(base)

    start = entry.start + entry.dur + gap
    fn.sound = (start, dur, lambda: ((0.0, 1.0),))

    def scratches():
        C = get()
        out, a = [], None
        for (t0, t1) in C.times:                       # one squeak per ~0.25 s of strokes
            if a is None:
                a = t0
            if t1 - a >= 0.25 / dur or t1 >= C.times[-1][1]:
                out.append((start + a * dur, max(0.12, (t1 - a) * dur)))
                a = None
        return out
    fn.scratches = scratches
    entry.extras.insert(0, fn)
