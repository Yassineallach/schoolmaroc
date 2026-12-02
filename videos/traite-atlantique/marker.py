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
INKS = {                     # La traite atlantique: earthy markers of the period, no red (the motif's colour)
    'skin':    (118, 80, 56),    # dark brown skin (kept dark: see LIGHT_MIN_INK)
    'rope':    (214, 186, 132),  # plant-fibre rope
    'sea':     (156, 184, 200),
    'earth':   (206, 178, 126),  # land on the globe and on shores
    'brass':   (214, 176, 96),   # the globe's meridian ring
    'wood':    (176, 132, 88),
    'bone':    (240, 230, 204),  # paper pages, sails' highlights
    'leather': (160, 112, 76),   # the ledger's cover
    'stone':   (150, 150, 150),  # the inkpot's glass
    'feather': (214, 210, 200),
    'linen':   (232, 220, 190),  # sails and flags
    'pine':    (110, 140, 96),
    'moss':    (150, 168, 104),
    'cane':    (200, 196, 120),
    'straw':   (232, 198, 110),  # thatch, millet heads, baskets
    'ochre':   (214, 160, 72),   # dyed cloth, beads, the king's parasol
    'indigo':  (92, 112, 156),   # indigo cloth, European coats
    'metal':   (160, 160, 156),  # iron: fetters, gun barrels, bars
    'mud':     (204, 170, 130),  # banco walls
    'tan':     (186, 136, 98),   # Taíno skin
    'pale':    (240, 214, 190),  # European skin
    'fire':    (236, 176, 70),
}

# the user: « don't use colours that could cover the drawing lines, like the blue one »: every marker is
# light enough that the black ink always reads through it, and overlaps never darken past that
LIGHT_MIN = float(os.environ.get('VOX_MARKER_LIGHT', 188))   # min luminance (0-255) of one coat
_PAPERW = np.array((250, 246, 236), np.float32)


def _lum(c):
    return 0.299 * c[0] + 0.587 * c[1] + 0.114 * c[2]


LIGHT_MIN_INK = {'skin': 120}   # historical accuracy first: dark skin stays dark (the hatching still reads)


def _lighten(c, lo=None):
    c = np.array(c, np.float32)
    LIGHT_MIN_ = LIGHT_MIN if lo is None else lo
    if _lum(c) >= LIGHT_MIN_:
        return tuple(int(v) for v in c)
    k = (LIGHT_MIN_ - _lum(c)) / (_lum(_PAPERW) - _lum(c))
    return tuple(int(round(v)) for v in c + (_PAPERW - c) * k)


INKS_DARK = dict(INKS)
INKS = {k: _lighten(v, LIGHT_MIN_INK.get(k)) for k, v in INKS.items()}


# per drawing: (fx, fy, ink) in fractions of the drawing's box
SEEDS = {
    # ---- act 1 (fractions of the drawing's box, read off tools/marker_tools.py grid)
    'G01': [(0.2, 0.08, 'skin'), (0.3, 0.1, 'skin'), (0.7, 0.1, 'skin'), (0.8, 0.08, 'skin'), (0.22, 0.22, 'skin'), (0.78, 0.22, 'skin'), (0.35, 0.2, 'skin'), (0.65, 0.2, 'skin'), (0.04, 0.04, 'none'), (0.96, 0.04, 'none'), (0.5, 0.08, 'none'), (0.04, 0.35, 'none'), (0.96, 0.35, 'none'),
            (0.5, 0.6, 'none'), (0.5, 0.9, 'none'), (0.04, 0.96, 'none'), (0.96, 0.96, 'none'), (0.05, 0.75, 'none'), (0.95, 0.75, 'none'),
            (0.25, 0.15, 'skin'), (0.75, 0.15, 'skin'), (0.3, 0.5, 'skin'), (0.65, 0.5, 'skin'), (0.2, 0.45, 'skin'), (0.8, 0.45, 'skin'),
            (0.13, 0.62, 'skin'), (0.16, 0.75, 'skin'), (0.26, 0.8, 'skin'), (0.36, 0.75, 'skin'), (0.44, 0.68, 'skin'),
            (0.88, 0.6, 'skin'), (0.84, 0.8, 'skin'), (0.74, 0.85, 'skin'), (0.62, 0.82, 'skin'), (0.55, 0.75, 'skin'),
            (0.3, 0.3, 'rope'), (0.7, 0.3, 'rope'), (0.5, 0.22, 'rope'), (0.48, 0.4, 'rope'), (0.45, 0.3, 'rope'),
            (0.75, 0.36, 'rope'), (0.22, 0.31, 'rope'), (0.6, 0.27, 'rope')],
    'G02': [(0.1, 0.1, 'none'), (0.9, 0.9, 'none'), (0.1, 0.9, 'none'), (0.92, 0.1, 'none'), (0.2, 0.72, 'none'), (0.8, 0.72, 'none'),
            (0.45, 0.3, 'sea'), (0.62, 0.48, 'sea'), (0.22, 0.4, 'sea'), (0.52, 0.55, 'sea'), (0.3, 0.14, 'sea'), (0.55, 0.12, 'sea'), (0.72, 0.5, 'sea'),
            (0.35, 0.4, 'earth'), (0.4, 0.33, 'earth'), (0.3, 0.22, 'earth'), (0.33, 0.15, 'earth'), (0.42, 0.14, 'earth'),
            (0.62, 0.3, 'earth'), (0.65, 0.4, 'earth'), (0.6, 0.24, 'earth'), (0.6, 0.18, 'earth'),
            (0.78, 0.3, 'brass'), (0.79, 0.45, 'brass'), (0.6, 0.04, 'brass'), (0.34, 0.64, 'brass'), (0.7, 0.58, 'brass'),
            (0.5, 0.7, 'wood'), (0.5, 0.78, 'wood'), (0.5, 0.9, 'wood'), (0.38, 0.88, 'wood'), (0.62, 0.88, 'wood')],
    'G03': [(0.1, 0.1, 'none'), (0.5, 0.15, 'none'), (0.7, 0.2, 'none'), (0.96, 0.6, 'none'), (0.05, 0.96, 'none'), (0.6, 0.95, 'none'),
            (0.96, 0.96, 'none'), (0.05, 0.3, 'none'), (0.95, 0.85, 'none'),
            (0.25, 0.55, 'bone'), (0.35, 0.5, 'bone'), (0.17, 0.5, 'bone'), (0.3, 0.7, 'bone'), (0.6, 0.5, 'bone'), (0.7, 0.55, 'bone'),
            (0.8, 0.55, 'bone'), (0.55, 0.65, 'bone'), (0.45, 0.5, 'bone'), (0.78, 0.68, 'bone'),
            (0.5, 0.8, 'bone'), (0.25, 0.85, 'leather'), (0.05, 0.55, 'leather'), (0.75, 0.8, 'leather'), (0.4, 0.88, 'leather'),
            (0.82, 0.6, 'stone'), (0.8, 0.52, 'stone'), (0.88, 0.2, 'feather'), (0.85, 0.3, 'feather'), (0.92, 0.12, 'feather')],
    'G05': [(0.355, 0.3, 'none'), (0.35, 0.36, 'none'), (0.38, 0.15, 'none'), (0.46, 0.2, 'none'), (0.17, 0.64, 'none'), (0.72, 0.63, 'none'), (0.7, 0.76, 'none'), (0.74, 0.75, 'none'), (0.1, 0.1, 'none'), (0.3, 0.15, 'none'), (0.75, 0.1, 'none'), (0.9, 0.3, 'none'), (0.1, 0.45, 'none'), (0.8, 0.55, 'none'),
            (0.97, 0.45, 'none'), (0.2, 0.6, 'none'),
            (0.25, 0.45, 'linen'), (0.33, 0.55, 'linen'), (0.5, 0.4, 'linen'), (0.55, 0.55, 'linen'), (0.43, 0.5, 'linen'),
            (0.6, 0.3, 'linen'), (0.62, 0.45, 'linen'), (0.7, 0.4, 'linen'), (0.68, 0.55, 'linen'),
            (0.45, 0.08, 'linen'), (0.26, 0.28, 'linen'), (0.72, 0.24, 'linen'),
            (0.4, 0.82, 'wood'), (0.6, 0.8, 'wood'), (0.3, 0.8, 'wood'), (0.65, 0.72, 'wood'), (0.45, 0.76, 'wood'), (0.3, 0.7, 'wood'),
            (0.2, 0.88, 'sea'), (0.5, 0.92, 'sea'), (0.8, 0.88, 'sea'), (0.1, 0.9, 'sea'),
            (0.75, 0.78, 'earth'), (0.88, 0.73, 'earth'), (0.95, 0.7, 'earth'),
            (0.85, 0.48, 'pine'), (0.81, 0.64, 'pine'), (0.92, 0.58, 'pine')],
    'G06': [(0.3, 0.33, 'pine'), (0.28, 0.3, 'pine'), (0.87, 0.52, 'none'), (0.865, 0.6, 'none'), (0.34, 0.25, 'none'), (0.76, 0.57, 'none'), (0.74, 0.6, 'none'), (0.4, 0.1, 'none'), (0.7, 0.2, 'none'), (0.38, 0.4, 'none'), (0.7, 0.45, 'none'), (0.95, 0.1, 'none'), (0.05, 0.9, 'none'),
            (0.95, 0.9, 'none'), (0.37, 0.85, 'none'), (0.68, 0.9, 'none'), (0.05, 0.1, 'none'),
            (0.17, 0.65, 'cane'), (0.22, 0.6, 'cane'), (0.27, 0.7, 'cane'), (0.25, 0.45, 'cane'), (0.2, 0.8, 'cane'),
            (0.1, 0.4, 'pine'), (0.15, 0.15, 'pine'), (0.33, 0.2, 'pine'), (0.3, 0.4, 'pine'), (0.07, 0.6, 'pine'), (0.35, 0.5, 'pine'),
            (0.4, 0.7, 'moss'), (0.47, 0.53, 'moss'), (0.63, 0.58, 'moss'), (0.62, 0.75, 'moss'), (0.47, 0.37, 'moss'),
            (0.6, 0.42, 'moss'), (0.56, 0.35, 'moss'),
            (0.53, 0.07, 'bone'), (0.48, 0.14, 'bone'), (0.45, 0.25, 'bone'), (0.62, 0.15, 'bone'),
            (0.8, 0.15, 'none'), (0.75, 0.35, 'none'), (0.88, 0.4, 'none'), (0.9, 0.57, 'none'), (0.79, 0.68, 'none'),
            (0.93, 0.27, 'moss'), (0.74, 0.53, 'moss'), (0.77, 0.82, 'moss'), (0.92, 0.75, 'moss'),
            (0.25, 0.94, 'earth'), (0.5, 0.94, 'earth'), (0.85, 0.94, 'earth')],
}


# ---- acts 2-6 (fractions of the drawing's box, read off tools/marker_tools.py grid)
def _S(**kw):
    SEEDS.update(kw)


_S(
G04=[(0.36, 0.45, 'linen'), (0.35, 0.3, 'linen'), (0.57, 0.22, 'linen'), (0.5, 0.3, 'linen'), (0.55, 0.45, 'linen'), (0.42, 0.2, 'linen'), (0.92, 0.54, 'linen'),
     (0.4, 0.82, 'wood'), (0.6, 0.8, 'wood'), (0.25, 0.75, 'wood'), (0.8, 0.68, 'wood'), (0.8, 0.63, 'wood'),
     (0.1, 0.9, 'sea'), (0.5, 0.92, 'sea'), (0.95, 0.88, 'sea'), (0.08, 0.62, 'earth'), (0.25, 0.63, 'earth'),
     (0.17, 0.5, 'pine'), (0.2, 0.54, 'pine'),
     (0.1, 0.2, 'none'), (0.2, 0.4, 'none'), (0.7, 0.15, 'none'), (0.9, 0.3, 'none'), (0.3, 0.6, 'none'),
     (0.6, 0.6, 'none'), (0.7, 0.55, 'none'), (0.35, 0.4, 'none'), (0.05, 0.05, 'none'), (0.95, 0.05, 'none')],
G07=[(0.25, 0.55, 'earth'), (0.45, 0.5, 'earth'), (0.55, 0.65, 'earth'), (0.8, 0.55, 'earth'), (0.95, 0.6, 'earth'), (0.35, 0.8, 'earth'), (0.85, 0.85, 'earth'), (0.9, 0.3, 'pine'), (0.3, 0.7, 'earth'), (0.5, 0.8, 'earth'), (0.7, 0.6, 'earth'), (0.9, 0.75, 'earth'), (0.15, 0.85, 'earth'),
     (0.6, 0.9, 'earth'), (0.4, 0.6, 'earth'), (0.15, 0.41, 'pine'), (0.35, 0.42, 'pine'), (0.6, 0.4, 'pine'),
     (0.8, 0.38, 'pine'), (0.95, 0.4, 'pine'), (0.85, 0.3, 'pine'), (0.26, 0.55, 'indigo'), (0.43, 0.54, 'indigo'),
     (0.1, 0.1, 'none'), (0.5, 0.15, 'none'), (0.3, 0.25, 'none'), (0.7, 0.2, 'none'), (0.95, 0.1, 'none')],
G08=[(0.15, 0.78, 'earth'), (0.3, 0.8, 'earth'), (0.4, 0.45, 'moss'), (0.2, 0.4, 'tan'), (0.21, 0.6, 'tan'), (0.2, 0.68, 'tan'), (0.22, 0.32, 'tan'), (0.23, 0.52, 'bone'),
     (0.48, 0.38, 'straw'), (0.6, 0.45, 'straw'), (0.35, 0.47, 'straw'), (0.83, 0.47, 'straw'),
     (0.5, 0.55, 'wood'), (0.82, 0.57, 'wood'), (0.97, 0.57, 'wood'), (0.6, 0.12, 'pine'), (0.8, 0.2, 'pine'),
     (0.93, 0.36, 'pine'), (0.4, 0.25, 'moss'), (0.7, 0.3, 'moss'), (0.08, 0.55, 'moss'),
     (0.68, 0.83, 'wood'), (0.55, 0.84, 'wood'), (0.62, 0.9, 'sea'), (0.85, 0.88, 'sea'),
     (0.4, 0.72, 'earth'), (0.75, 0.72, 'earth'), (0.1, 0.9, 'earth'), (0.3, 0.92, 'earth'),
     (0.05, 0.1, 'none'), (0.3, 0.15, 'none'), (0.95, 0.1, 'none'), (0.95, 0.3, 'none'), (0.45, 0.15, 'none')],
G09=[(0.47, 0.6, 'mud'), (0.58, 0.6, 'mud'), (0.83, 0.42, 'wood'), (0.95, 0.42, 'moss'), (0.15, 0.3, 'straw'), (0.15, 0.45, 'wood'), (0.33, 0.47, 'straw'), (0.53, 0.43, 'straw'), (0.72, 0.48, 'straw'),
     (0.92, 0.54, 'straw'), (0.3, 0.58, 'mud'), (0.5, 0.58, 'mud'), (0.68, 0.6, 'mud'), (0.9, 0.6, 'mud'), (0.06, 0.6, 'mud'),
     (0.81, 0.4, 'wood'), (0.83, 0.5, 'wood'), (0.65, 0.12, 'moss'), (0.9, 0.12, 'moss'), (0.55, 0.2, 'moss'), (0.4, 0.32, 'moss'),
     (0.33, 0.7, 'skin'), (0.29, 0.8, 'skin'), (0.65, 0.68, 'ochre'), (0.66, 0.75, 'ochre'), (0.64, 0.58, 'skin'),
     (0.63, 0.42, 'straw'), (0.85, 0.8, 'skin'), (0.78, 0.86, 'straw'), (0.15, 0.71, 'earth'), (0.97, 0.8, 'earth'),
     (0.5, 0.9, 'earth'), (0.1, 0.92, 'earth'), (0.75, 0.92, 'earth'),
     (0.05, 0.1, 'none'), (0.3, 0.1, 'none'), (0.45, 0.15, 'none'), (0.97, 0.3, 'none'), (0.05, 0.3, 'none')],
G10=[(0.55, 0.15, 'skin'), (0.4, 0.3, 'skin'), (0.6, 0.35, 'skin'), (0.75, 0.1, 'skin'), (0.3, 0.65, 'skin'),
     (0.6, 0.7, 'skin'), (0.2, 0.68, 'skin'), (0.5, 0.78, 'skin'), (0.75, 0.62, 'skin'), (0.38, 0.6, 'skin'),
     (0.45, 0.33, 'bone'), (0.52, 0.36, 'bone'), (0.48, 0.43, 'bone'), (0.43, 0.58, 'bone'), (0.5, 0.53, 'bone'),
     (0.55, 0.63, 'bone'), (0.6, 0.66, 'bone'),
     (0.1, 0.1, 'none'), (0.1, 0.4, 'none'), (0.85, 0.4, 'none'), (0.9, 0.85, 'none'), (0.1, 0.9, 'none'),
     (0.6, 0.95, 'none'), (0.3, 0.2, 'none')],
G11=[(0.4, 0.7, 'earth'), (0.6, 0.75, 'earth'), (0.9, 0.78, 'earth'), (0.85, 0.2, 'mud'), (0.05, 0.75, 'earth'), (0.5, 0.05, 'bone'), (0.53, 0.12, 'skin'), (0.22, 0.3, 'bone'), (0.2, 0.45, 'bone'), (0.33, 0.2, 'bone'),
     (0.15, 0.75, 'skin'), (0.3, 0.75, 'skin'), (0.58, 0.88, 'metal'),
     (0.72, 0.6, 'moss'), (0.88, 0.6, 'moss'), (0.95, 0.5, 'moss'), (0.05, 0.6, 'moss'), (0.6, 0.62, 'moss'),
     (0.7, 0.42, 'straw'), (0.77, 0.4, 'straw'), (0.93, 0.45, 'straw'), (0.72, 0.3, 'earth'), (0.85, 0.32, 'earth'),
     (0.7, 0.2, 'mud'), (0.4, 0.92, 'earth'), (0.7, 0.92, 'earth'), (0.1, 0.9, 'earth'),
     (0.05, 0.1, 'none'), (0.6, 0.08, 'none'), (0.95, 0.15, 'none'), (0.08, 0.3, 'none'), (0.95, 0.3, 'none')],
G12=[(0.2, 0.3, 'wood'), (0.85, 0.25, 'straw'), (0.2, 0.15, 'wood'), (0.15, 0.05, 'moss'), (0.45, 0.05, 'moss'), (0.6, 0.08, 'moss'), (0.17, 0.25, 'wood'), (0.5, 0.33, 'straw'),
     (0.9, 0.2, 'straw'), (0.53, 0.45, 'mud'), (0.92, 0.33, 'mud'), (0.68, 0.5, 'bone'), (0.7, 0.7, 'bone'),
     (0.68, 0.18, 'skin'), (0.4, 0.5, 'bone'), (0.4, 0.3, 'skin'), (0.22, 0.5, 'ochre'), (0.25, 0.38, 'skin'),
     (0.06, 0.5, 'indigo'), (0.08, 0.33, 'skin'), (0.12, 0.6, 'skin'), (0.55, 0.65, 'skin'), (0.87, 0.8, 'skin'),
     (0.13, 0.78, 'bone'), (0.55, 0.83, 'bone'), (0.87, 0.88, 'bone'), (0.9, 0.5, 'ochre'), (0.9, 0.35, 'skin'),
     (0.5, 0.12, 'none'), (0.85, 0.05, 'none'), (0.97, 0.55, 'none'), (0.6, 0.42, 'none'), (0.03, 0.2, 'none')],
G13=[(0.3, 0.35, 'linen'), (0.25, 0.5, 'linen'), (0.15, 0.6, 'wood'), (0.3, 0.62, 'wood'), (0.2, 0.7, 'wood'),
     (0.8, 0.45, 'wood'), (0.8, 0.6, 'wood'), (0.72, 0.7, 'wood'), (0.15, 0.88, 'metal'), (0.25, 0.82, 'metal'),
     (0.42, 0.85, 'wood'), (0.55, 0.9, 'wood'), (0.92, 0.5, 'ochre'), (0.85, 0.92, 'ochre'),
     (0.1, 0.1, 'none'), (0.4, 0.15, 'none'), (0.95, 0.1, 'none'), (0.05, 0.4, 'none'), (0.97, 0.97, 'none'),
     (0.05, 0.97, 'none'), (0.6, 0.98, 'none')],
G14=[(0.05, 0.55, 'wood'), (0.5, 0.6, 'indigo'), (0.25, 0.1, 'ochre'), (0.4, 0.12, 'ochre'), (0.15, 0.3, 'skin'), (0.07, 0.35, 'skin'), (0.08, 0.55, 'bone'),
     (0.3, 0.6, 'indigo'), (0.45, 0.55, 'indigo'), (0.25, 0.75, 'indigo'), (0.33, 0.27, 'skin'), (0.29, 0.21, 'ochre'),
     (0.33, 0.38, 'ochre'), (0.15, 0.65, 'wood'), (0.18, 0.85, 'wood'), (0.75, 0.4, 'indigo'), (0.85, 0.6, 'indigo'),
     (0.66, 0.27, 'pale'), (0.67, 0.2, 'leather'), (0.8, 0.67, 'bone'), (0.78, 0.8, 'bone'), (0.66, 0.65, 'wood'),
     (0.52, 0.33, 'wood'),
     (0.6, 0.1, 'none'), (0.9, 0.1, 'none'), (0.95, 0.5, 'none'), (0.6, 0.8, 'none'), (0.97, 0.9, 'none'),
     (0.05, 0.05, 'none'), (0.5, 0.7, 'none')],
G15=[(0.56, 0.45, 'none'), (0.58, 0.7, 'none'), (0.65, 0.88, 'moss'), (0.27, 0.25, 'skin'), (0.46, 0.28, 'skin'), (0.6, 0.3, 'skin'), (0.77, 0.3, 'skin'), (0.25, 0.75, 'skin'),
     (0.42, 0.75, 'skin'), (0.58, 0.68, 'skin'), (0.76, 0.6, 'skin'), (0.25, 0.5, 'bone'), (0.43, 0.5, 'bone'),
     (0.55, 0.47, 'bone'), (0.75, 0.4, 'bone'), (0.12, 0.65, 'moss'), (0.7, 0.85, 'moss'), (0.93, 0.6, 'moss'),
     (0.15, 0.85, 'moss'), (0.45, 0.9, 'earth'), (0.7, 0.95, 'earth'),
     (0.1, 0.1, 'none'), (0.5, 0.08, 'none'), (0.9, 0.1, 'none'), (0.1, 0.35, 'none'), (0.95, 0.35, 'none'),
     (0.35, 0.6, 'none'), (0.5, 0.65, 'none')],
G16=[(0.2, 0.15, 'straw'), (0.38, 0.2, 'straw'), (0.15, 0.05, 'pine'), (0.35, 0.05, 'pine'), (0.25, 0.4, 'skin'),
     (0.48, 0.35, 'skin'), (0.5, 0.42, 'skin'), (0.25, 0.55, 'bone'), (0.52, 0.65, 'bone'), (0.08, 0.4, 'ochre'),
     (0.05, 0.65, 'earth'), (0.38, 0.6, 'earth'), (0.45, 0.6, 'earth'), (0.6, 0.83, 'earth'), (0.05, 0.8, 'earth'),
     (0.15, 0.85, 'straw'), (0.35, 0.78, 'indigo'), (0.45, 0.8, 'indigo'), (0.78, 0.55, 'wood'), (0.8, 0.48, 'wood'),
     (0.83, 0.42, 'wood'), (0.7, 0.38, 'sea'), (0.9, 0.36, 'sea'), (0.82, 0.27, 'linen'), (0.75, 0.75, 'earth'),
     (0.9, 0.68, 'earth'), (0.6, 0.95, 'earth'),
     (0.6, 0.1, 'none'), (0.9, 0.1, 'none'), (0.75, 0.2, 'none'), (0.5, 0.05, 'none')],
G17=[(0.15, 0.45, 'bone'), (0.2, 0.6, 'bone'), (0.4, 0.8, 'earth'), (0.72, 0.38, 'straw'), (0.15, 0.75, 'bone'), (0.22, 0.07, 'straw'), (0.2, 0.33, 'skin'), (0.23, 0.55, 'bone'), (0.25, 0.7, 'bone'), (0.45, 0.55, 'indigo'),
     (0.38, 0.6, 'indigo'), (0.43, 0.38, 'skin'), (0.57, 0.55, 'skin'), (0.65, 0.55, 'ochre'), (0.7, 0.55, 'ochre'),
     (0.62, 0.35, 'straw'), (0.73, 0.33, 'straw'), (0.86, 0.4, 'straw'), (0.85, 0.55, 'mud'), (0.6, 0.47, 'mud'),
     (0.75, 0.12, 'moss'), (0.5, 0.8, 'earth'), (0.85, 0.75, 'earth'), (0.15, 0.95, 'earth'),
     (0.05, 0.1, 'none'), (0.4, 0.1, 'none'), (0.55, 0.2, 'none'), (0.95, 0.25, 'none'), (0.05, 0.5, 'none'),
     (0.3, 0.25, 'none')],
G18=[(0.83, 0.45, 'wood'), (0.15, 0.3, 'wood'), (0.5, 0.3, 'wood'), (0.85, 0.3, 'wood'), (0.08, 0.7, 'wood'), (0.85, 0.75, 'wood'),
     (0.5, 0.88, 'wood'), (0.2, 0.75, 'wood'), (0.32, 0.75, 'wood'), (0.42, 0.75, 'wood'), (0.53, 0.75, 'wood'),
     (0.63, 0.75, 'wood'), (0.73, 0.72, 'wood'), (0.24, 0.15, 'metal'), (0.36, 0.15, 'metal'), (0.47, 0.15, 'metal'),
     (0.57, 0.15, 'metal'), (0.67, 0.15, 'metal'), (0.79, 0.15, 'metal'), (0.9, 0.5, 'bone'),
     (0.05, 0.05, 'none'), (0.95, 0.05, 'none'), (0.05, 0.5, 'none'), (0.95, 0.9, 'none'), (0.3, 0.95, 'none'),
     (0.6, 0.95, 'none')],
G19=[(0.24, 0.25, 'mud'), (0.88, 0.28, 'mud'), (0.07, 0.6, 'mud'), (0.7, 0.62, 'mud'), (0.92, 0.85, 'earth'), (0.95, 0.5, 'mud'), (0.2, 0.6, 'mud'), (0.3, 0.55, 'mud'), (0.8, 0.55, 'mud'), (0.9, 0.6, 'mud'), (0.25, 0.3, 'mud'), (0.85, 0.3, 'mud'),
     (0.25, 0.2, 'straw'), (0.85, 0.2, 'straw'), (0.05, 0.2, 'straw'), (0.12, 0.33, 'skin'), (0.95, 0.33, 'skin'),
     (0.1, 0.12, 'pine'), (0.95, 0.15, 'pine'), (0.1, 0.7, 'moss'), (0.95, 0.75, 'moss'), (0.5, 0.75, 'earth'),
     (0.3, 0.85, 'earth'), (0.7, 0.85, 'earth'),
     (0.5, 0.2, 'none'), (0.4, 0.4, 'none'), (0.6, 0.4, 'none'), (0.3, 0.1, 'none'), (0.7, 0.1, 'none')],
G20=[(0.3, 0.3, 'stone'), (0.45, 0.3, 'stone'), (0.05, 0.35, 'stone'), (0.55, 0.25, 'stone'), (0.3, 0.8, 'sea'), (0.6, 0.75, 'sea'), (0.15, 0.85, 'sea'), (0.3, 0.5, 'stone'), (0.55, 0.5, 'stone'), (0.15, 0.48, 'stone'), (0.72, 0.48, 'stone'), (0.3, 0.22, 'stone'),
     (0.4, 0.15, 'stone'), (0.4, 0.07, 'earth'), (0.1, 0.7, 'stone'), (0.3, 0.75, 'stone'), (0.55, 0.82, 'sea'),
     (0.8, 0.72, 'sea'), (0.9, 0.6, 'sea'), (0.4, 0.9, 'sea'), (0.88, 0.35, 'linen'),
     (0.1, 0.05, 'none'), (0.6, 0.1, 'none'), (0.9, 0.1, 'none'), (0.7, 0.25, 'none'), (0.05, 0.3, 'none')],
G21=[(0.08, 0.3, 'bone'), (0.08, 0.55, 'bone'), (0.95, 0.4, 'bone'), (0.5, 0.85, 'earth'), (0.3, 0.92, 'earth'), (0.27, 0.25, 'skin'), (0.27, 0.45, 'skin'), (0.42, 0.3, 'skin'), (0.55, 0.33, 'skin'), (0.65, 0.38, 'skin'),
     (0.25, 0.8, 'skin'), (0.42, 0.75, 'skin'), (0.55, 0.7, 'skin'), (0.3, 0.6, 'bone'), (0.45, 0.55, 'bone'),
     (0.57, 0.55, 'bone'), (0.68, 0.55, 'bone'), (0.4, 0.2, 'wood'), (0.58, 0.27, 'wood'), (0.1, 0.2, 'skin'),
     (0.1, 0.4, 'bone'), (0.92, 0.48, 'bone'), (0.92, 0.25, 'skin'), (0.5, 0.9, 'earth'), (0.8, 0.85, 'earth'),
     (0.15, 0.9, 'earth'),
     (0.05, 0.05, 'none'), (0.5, 0.05, 'none'), (0.9, 0.05, 'none'), (0.95, 0.7, 'none'), (0.03, 0.6, 'none'),
     (0.75, 0.15, 'none')],
G39=[(0.3, 0.65, 'metal'), (0.5, 0.68, 'metal'), (0.15, 0.85, 'metal'), (0.55, 0.85, 'metal'), (0.25, 0.55, 'fire'),
     (0.45, 0.55, 'fire'), (0.55, 0.3, 'metal'), (0.85, 0.1, 'wood'), (0.78, 0.15, 'wood'),
     (0.05, 0.05, 'none'), (0.6, 0.5, 'none'), (0.9, 0.5, 'none'), (0.05, 0.9, 'none'), (0.8, 0.9, 'none'),
     (0.4, 0.15, 'none'), (0.25, 0.25, 'none')],
G22=[(0.78, 0.2, 'linen'), (0.6, 0.75, 'sea'), (0.4, 0.85, 'sea'), (0.17, 0.25, 'skin'), (0.3, 0.45, 'skin'), (0.35, 0.45, 'skin'), (0.42, 0.5, 'skin'), (0.48, 0.5, 'skin'),
     (0.53, 0.5, 'skin'), (0.63, 0.35, 'skin'), (0.1, 0.45, 'bone'), (0.6, 0.45, 'bone'), (0.25, 0.7, 'wood'),
     (0.5, 0.72, 'wood'), (0.78, 0.65, 'wood'), (0.5, 0.85, 'sea'), (0.2, 0.85, 'sea'), (0.85, 0.75, 'sea'),
     (0.95, 0.6, 'sea'), (0.7, 0.6, 'sea'), (0.85, 0.2, 'linen'), (0.8, 0.25, 'linen'), (0.85, 0.43, 'wood'),
     (0.05, 0.05, 'none'), (0.4, 0.1, 'none'), (0.6, 0.2, 'none'), (0.7, 0.05, 'none'), (0.97, 0.4, 'none')],
G24=[(0.1, 0.7, 'sea'), (0.5, 0.75, 'sea'), (0.3, 0.8, 'sea'), (0.47, 0.17, 'linen'), (0.55, 0.25, 'linen'), (0.63, 0.25, 'linen'), (0.42, 0.3, 'linen'), (0.52, 0.5, 'wood'),
     (0.5, 0.58, 'wood'), (0.2, 0.7, 'sea'), (0.5, 0.85, 'sea'), (0.8, 0.7, 'sea'), (0.35, 0.95, 'sea'), (0.9, 0.9, 'sea'),
     (0.1, 0.2, 'none'), (0.3, 0.4, 'none'), (0.8, 0.3, 'none'), (0.9, 0.5, 'none'), (0.2, 0.1, 'none')],
G25=[(0.95, 0.75, 'wood'), (0.9, 0.82, 'wood'), (0.3, 0.6, 'bone'), (0.55, 0.55, 'bone'), (0.65, 0.6, 'bone'), (0.08, 0.6, 'leather'), (0.25, 0.88, 'leather'),
     (0.6, 0.83, 'leather'), (0.4, 0.25, 'metal'), (0.4, 0.1, 'metal'), (0.8, 0.6, 'stone'), (0.85, 0.2, 'feather'),
     (0.85, 0.78, 'wood'), (0.95, 0.7, 'wood'), (0.56, 0.7, 'ochre'),
     (0.1, 0.2, 'none'), (0.6, 0.2, 'none'), (0.95, 0.1, 'none'), (0.05, 0.95, 'none'), (0.95, 0.95, 'none'),
     (0.25, 0.3, 'none')],
G26=[(0.4, 0.85, 'none'), (0.55, 0.75, 'none'), (0.6, 0.45, 'sea'), (0.15, 0.35, 'linen'), (0.2, 0.9, 'wood'), (0.4, 0.12, 'skin'), (0.35, 0.35, 'skin'), (0.45, 0.45, 'skin'), (0.32, 0.65, 'bone'), (0.05, 0.4, 'wood'),
     (0.05, 0.8, 'wood'), (0.1, 0.3, 'rope'), (0.12, 0.85, 'wood'), (0.93, 0.8, 'wood'),
     (0.6, 0.55, 'sea'), (0.8, 0.6, 'sea'), (0.7, 0.75, 'sea'), (0.5, 0.75, 'sea'), (0.9, 0.8, 'sea'),
     (0.6, 0.1, 'none'), (0.85, 0.2, 'none'), (0.25, 0.15, 'none'), (0.25, 0.5, 'none')],
G27=[(0.5, 0.45, 'sea'), (0.3, 0.65, 'bone'), (0.1, 0.6, 'skin'), (0.7, 0.55, 'sea'), (0.12, 0.5, 'skin'), (0.18, 0.4, 'skin'), (0.3, 0.4, 'skin'), (0.45, 0.6, 'skin'), (0.57, 0.7, 'skin'),
     (0.73, 0.75, 'skin'), (0.1, 0.65, 'skin'), (0.1, 0.7, 'bone'), (0.18, 0.65, 'bone'), (0.3, 0.7, 'bone'),
     (0.45, 0.73, 'bone'), (0.55, 0.83, 'bone'), (0.75, 0.86, 'bone'), (0.1, 0.05, 'pine'), (0.07, 0.3, 'moss'),
     (0.45, 0.45, 'sea'), (0.85, 0.5, 'sea'), (0.95, 0.6, 'sea'), (0.6, 0.55, 'sea'), (0.55, 0.15, 'linen'),
     (0.55, 0.3, 'wood'), (0.75, 0.48, 'wood'), (0.1, 0.95, 'earth'), (0.5, 0.95, 'earth'), (0.9, 0.9, 'earth'),
     (0.35, 0.1, 'none'), (0.85, 0.1, 'none'), (0.75, 0.25, 'none'), (0.95, 0.3, 'none')],
G28=[(0.65, 0.5, 'bone'), (0.6, 0.35, 'bone'), (0.95, 0.3, 'wood'), (0.1, 0.6, 'bone'), (0.6, 0.75, 'bone'), (0.25, 0.2, 'skin'), (0.2, 0.45, 'skin'), (0.35, 0.5, 'skin'), (0.2, 0.65, 'skin'), (0.25, 0.8, 'bone'),
     (0.4, 0.82, 'bone'), (0.7, 0.12, 'pale'), (0.85, 0.3, 'leather'), (0.75, 0.35, 'bone'), (0.9, 0.6, 'bone'),
     (0.72, 0.05, 'leather'), (0.43, 0.47, 'wood'), (0.05, 0.75, 'wood'), (0.55, 0.78, 'wood'),
     (0.05, 0.2, 'none'), (0.5, 0.1, 'none'), (0.45, 0.3, 'none'), (0.55, 0.6, 'none')],
G29=[(0.2, 0.4, 'wood'), (0.5, 0.45, 'wood'), (0.8, 0.6, 'wood'), (0.35, 0.7, 'wood'), (0.38, 0.2, 'metal'), (0.63, 0.2, 'metal'), (0.12, 0.5, 'metal'), (0.38, 0.5, 'metal'), (0.6, 0.55, 'metal'),
     (0.85, 0.52, 'metal'), (0.1, 0.85, 'wood'), (0.5, 0.85, 'wood'), (0.8, 0.8, 'wood'), (0.2, 0.35, 'wood'),
     (0.85, 0.3, 'wood'), (0.5, 0.4, 'wood'), (0.1, 0.1, 'none'), (0.9, 0.1, 'none')],
G30=[(0.4, 0.7, 'wood'), (0.6, 0.75, 'wood'), (0.3, 0.6, 'wood'), (0.85, 0.15, 'none'), (0.2, 0.35, 'skin'), (0.35, 0.35, 'skin'), (0.55, 0.35, 'skin'), (0.22, 0.65, 'skin'), (0.38, 0.7, 'skin'),
     (0.55, 0.65, 'skin'), (0.18, 0.55, 'bone'), (0.35, 0.55, 'bone'), (0.52, 0.53, 'bone'), (0.08, 0.4, 'ochre'),
     (0.22, 0.3, 'ochre'), (0.35, 0.3, 'ochre'), (0.77, 0.4, 'indigo'), (0.76, 0.22, 'pale'), (0.92, 0.5, 'skin'),
     (0.88, 0.7, 'wood'), (0.02, 0.6, 'wood'), (0.5, 0.85, 'wood'), (0.7, 0.8, 'wood'), (0.1, 0.85, 'wood'),
     (0.6, 0.4, 'wood'), (0.5, 0.1, 'none'), (0.7, 0.05, 'none'), (0.1, 0.1, 'none')],
G31=[(0.15, 0.65, 'leather'), (0.25, 0.65, 'leather'), (0.33, 0.65, 'leather'), (0.43, 0.65, 'leather'),
     (0.52, 0.65, 'leather'), (0.6, 0.65, 'leather'), (0.7, 0.65, 'leather'), (0.8, 0.67, 'leather'),
     (0.2, 0.05, 'leather'), (0.15, 0.25, 'leather'), (0.9, 0.25, 'leather'), (0.55, 0.15, 'bone'), (0.7, 0.15, 'bone'),
     (0.5, 0.35, 'wood'), (0.5, 0.95, 'wood'), (0.03, 0.6, 'wood'), (0.95, 0.6, 'wood'),
     (0.5, 0.02, 'none'), (0.97, 0.05, 'none')],
G32=[(0.15, 0.45, 'mud'), (0.85, 0.4, 'mud'), (0.35, 0.42, 'mud'), (0.1, 0.6, 'mud'), (0.15, 0.75, 'earth'), (0.25, 0.25, 'skin'), (0.53, 0.25, 'skin'), (0.3, 0.38, 'skin'), (0.55, 0.38, 'skin'), (0.25, 0.6, 'bone'),
     (0.55, 0.6, 'bone'), (0.13, 0.55, 'skin'), (0.3, 0.8, 'skin'), (0.95, 0.55, 'skin'), (0.13, 0.75, 'bone'),
     (0.95, 0.75, 'bone'), (0.75, 0.6, 'bone'), (0.75, 0.48, 'skin'), (0.45, 0.75, 'wood'), (0.38, 0.3, 'wood'),
     (0.07, 0.35, 'straw'), (0.4, 0.37, 'straw'), (0.83, 0.2, 'straw'), (0.07, 0.55, 'mud'), (0.4, 0.52, 'mud'),
     (0.83, 0.45, 'mud'), (0.15, 0.07, 'moss'), (0.65, 0.88, 'straw'), (0.5, 0.95, 'earth'), (0.85, 0.85, 'earth'),
     (0.05, 0.85, 'earth'), (0.3, 0.05, 'none'), (0.55, 0.05, 'none'), (0.97, 0.1, 'none'), (0.65, 0.2, 'none')],
G33=[(0.75, 0.5, 'mud'), (0.7, 0.6, 'stone'), (0.72, 0.4, 'mud'), (0.95, 0.75, 'earth'), (0.15, 0.55, 'mud'), (0.35, 0.55, 'mud'), (0.5, 0.4, 'mud'), (0.75, 0.45, 'mud'), (0.92, 0.5, 'mud'), (0.2, 0.2, 'mud'),
     (0.5, 0.75, 'stone'), (0.6, 0.7, 'stone'), (0.1, 0.85, 'moss'), (0.85, 0.9, 'moss'), (0.4, 0.88, 'earth'),
     (0.7, 0.85, 'earth'), (0.5, 0.05, 'none'), (0.6, 0.25, 'none'), (0.75, 0.1, 'none'), (0.95, 0.1, 'none'),
     (0.05, 0.05, 'none')],
G34=[(0.65, 0.25, 'bone'), (0.75, 0.8, 'wood'), (0.6, 0.4, 'bone'), (0.13, 0.5, 'wood'), (0.37, 0.3, 'wood'), (0.4, 0.7, 'wood'), (0.18, 0.15, 'wood'), (0.25, 0.88, 'wood'),
     (0.24, 0.2, 'metal'), (0.27, 0.52, 'metal'), (0.65, 0.75, 'wood'), (0.55, 0.72, 'wood'), (0.65, 0.6, 'bone'),
     (0.7, 0.25, 'bone'), (0.55, 0.1, 'none'), (0.95, 0.5, 'none'), (0.95, 0.9, 'none'), (0.5, 0.45, 'none'),
     (0.05, 0.05, 'none'), (0.95, 0.05, 'none'), (0.47, 0.85, 'none')],
G35=[(0.3, 0.5, 'wood'), (0.22, 0.75, 'wood'), (0.55, 0.75, 'wood'), (0.38, 0.78, 'wood'), (0.3, 0.4, 'wood'),
     (0.75, 0.55, 'wood'), (0.65, 0.15, 'metal'), (0.6, 0.4, 'wood'), (0.1, 0.1, 'none'), (0.9, 0.1, 'none'),
     (0.1, 0.7, 'none'), (0.9, 0.8, 'none'), (0.4, 0.65, 'none'), (0.45, 0.95, 'none')],
G36=[(0.55, 0.3, 'none'), (0.5, 0.4, 'none'), (0.45, 0.2, 'none'), (0.2, 0.3, 'stone'), (0.6, 0.9, 'stone'), (0.3, 0.6, 'bone'), (0.15, 0.4, 'stone'), (0.2, 0.2, 'stone'), (0.13, 0.75, 'stone'), (0.2, 0.85, 'wood'), (0.22, 0.65, 'wood'),
     (0.2, 0.47, 'bone'), (0.3, 0.47, 'bone'), (0.5, 0.65, 'wood'), (0.6, 0.75, 'wood'), (0.85, 0.7, 'wood'),
     (0.75, 0.2, 'sea'), (0.85, 0.4, 'stone'), (0.95, 0.2, 'stone'), (0.5, 0.9, 'stone'), (0.9, 0.9, 'stone'),
     (0.5, 0.3, 'none'), (0.6, 0.45, 'none'), (0.35, 0.15, 'none')],
G37=[(0.3, 0.6, 'wood'), (0.5, 0.6, 'wood'), (0.7, 0.6, 'wood'), (0.25, 0.25, 'bone'), (0.3, 0.3, 'bone'), (0.15, 0.47, 'leather'), (0.1, 0.55, 'leather'), (0.55, 0.3, 'bone'),
     (0.7, 0.3, 'bone'), (0.25, 0.55, 'metal'), (0.88, 0.45, 'metal'), (0.5, 0.62, 'wood'), (0.4, 0.75, 'wood'),
     (0.1, 0.9, 'wood'), (0.8, 0.9, 'wood'), (0.88, 0.15, 'none'), (0.05, 0.1, 'none'), (0.4, 0.05, 'none'),
     (0.6, 0.05, 'none'), (0.97, 0.3, 'none'), (0.5, 0.95, 'none'), (0.3, 0.9, 'none')],
G38=[(0.1, 0.25, 'stone'), (0.9, 0.25, 'stone'), (0.1, 0.55, 'stone'), (0.9, 0.55, 'stone'), (0.15, 0.85, 'stone'), (0.85, 0.85, 'stone'), (0.3, 0.08, 'stone'), (0.7, 0.08, 'stone'), (0.1, 0.4, 'stone'), (0.1, 0.7, 'stone'), (0.9, 0.4, 'stone'), (0.9, 0.7, 'stone'), (0.4, 0.05, 'stone'),
     (0.6, 0.05, 'stone'), (0.2, 0.15, 'stone'), (0.8, 0.15, 'stone'), (0.35, 0.35, 'wood'), (0.55, 0.35, 'wood'),
     (0.45, 0.7, 'wood'), (0.65, 0.6, 'wood'), (0.3, 0.6, 'wood'), (0.45, 0.27, 'metal'), (0.45, 0.75, 'metal'),
     (0.45, 0.45, 'metal'), (0.52, 0.55, 'metal'), (0.5, 0.95, 'earth'), (0.02, 0.05, 'none'), (0.98, 0.05, 'none')],
G44=[(0.48, 0.88, 'skin'), (0.47, 0.93, 'skin'), (0.49, 0.84, 'skin'), (0.53, 0.9, 'skin'), (0.5, 0.82, 'skin'), (0.25, 0.15, 'skin'), (0.75, 0.15, 'skin'), (0.3, 0.5, 'skin'), (0.7, 0.5, 'skin'), (0.1, 0.6, 'skin'),
     (0.15, 0.75, 'skin'), (0.25, 0.8, 'skin'), (0.35, 0.75, 'skin'), (0.45, 0.7, 'skin'), (0.9, 0.6, 'skin'),
     (0.85, 0.8, 'skin'), (0.75, 0.85, 'skin'), (0.62, 0.8, 'skin'), (0.55, 0.75, 'skin'), (0.2, 0.08, 'skin'),
     (0.8, 0.08, 'skin'), (0.3, 0.3, 'skin'), (0.7, 0.3, 'skin'),
     (0.04, 0.04, 'none'), (0.96, 0.04, 'none'), (0.5, 0.08, 'none'), (0.5, 0.5, 'none'), (0.5, 0.9, 'none'),
     (0.04, 0.96, 'none'), (0.96, 0.96, 'none'), (0.04, 0.35, 'none'), (0.96, 0.35, 'none')],
)

SEEDS['G05b'] = SEEDS['G05']          # the caravel and the plants, shown again large in act 2
SEEDS['G06b'] = SEEDS['G06']

FILL_GAP = 9                  # px: the widest gap that takes its neighbour's colour
EDGE_GAP = {}       # drawings whose shapes leave the picture with wide gaps along its edge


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
