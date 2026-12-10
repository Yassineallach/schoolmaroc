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

# the film's marker set (Sumer: clay, reed, mud brick, wool; earthy, no red: red is the star's alone)
INKS = {
    'clay':   (214, 178, 128),   # tablets, fresh clay
    'brick':  (200, 164, 118),   # sun-dried mud brick
    'skin':   (226, 182, 140),
    'hair':   (92, 72, 58),
    'wool':   (220, 200, 160),   # sheepskin kilts, fleeces (visible on the paper)
    'linen':  (222, 210, 182),
    'reed':   (196, 186, 120),   # reed mats, reed boats
    'barley': (232, 200, 112),
    'palm':   (128, 150, 92),
    'leaf':   (156, 172, 104),
    'water':  (150, 182, 196),
    'earth':  (190, 160, 118),
    'sand':   (226, 204, 160),
    'wood':   (170, 128, 86),
    'jar':    (198, 140, 98),    # fired pottery
    'stone':  (172, 166, 154),
    'coat':   (126, 120, 110),   # 19th-century dark wool
    'cloth':  (196, 186, 166),   # the workmen's robes
    'lapis':  (110, 128, 176),
    'gold':   (224, 186, 92),
    'bitumen': (120, 104, 88),
    'cta':    (245, 82, 0),      # the channel orange (the voiced outro's buttons only)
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
    # ---- maps: the land between the rivers green (Mesopotamia), the desert pale linen, the Gulf water
    'M01': [(0.376, 0.334, 'leaf'), (0.293, 0.185, 'leaf'), (0.471, 0.45, 'leaf'), (0.25, 0.10, 'leaf'),
            (0.763, 0.848, 'water'), (0.686, 0.748, 'water'), (0.62, 0.62, 'water'),
            (0.168, 0.483, 'linen'), (0.09, 0.136, 'leaf'), (0.05, 0.30, 'linen'), (0.376, 0.815, 'linen'), (0.10, 0.90, 'linen'),
            (0.584, 0.318, 'linen'), (0.733, 0.483, 'linen'), (0.823, 0.608, 'linen'), (0.90, 0.15, 'linen')],
    # M02: the same palette as M01: the seas water, the land between the rivers green, the rest pale linen
    'M02': [(0.30, 0.07, 'water'), (0.55, 0.06, 'water'), (0.15, 0.55, 'water'), (0.30, 0.62, 'water'), (0.08, 0.45, 'water'),
            (0.43, 0.95, 'linen'), (0.86, 0.90, 'water'), (0.92, 0.95, 'water'),
            (0.47, 0.37, 'leaf'), (0.52, 0.45, 'leaf'), (0.60, 0.50, 'leaf'), (0.66, 0.60, 'leaf'), (0.72, 0.68, 'leaf'),
            (0.20, 0.25, 'linen'), (0.40, 0.20, 'linen'), (0.50, 0.25, 'linen'), (0.46, 0.28, 'linen'), (0.53, 0.29, 'linen'), (0.65, 0.20, 'linen'), (0.90, 0.20, 'linen'), (0.75, 0.45, 'linen'),
            (0.90, 0.60, 'linen'), (0.55, 0.70, 'linen'), (0.60, 0.88, 'linen'), (0.40, 0.55, 'linen'), (0.15, 0.88, 'linen'),
            (0.25, 0.48, 'linen'), (0.39, 0.86, 'linen'), (0.04, 0.10, 'linen'), (0.10, 0.145, 'linen'), (0.80, 0.95, 'linen')],
    # ---- act 1
    'G01': [(0.08, 0.15, 'none'), (0.20, 0.05, 'none'), (0.06, 0.95, 'none'), (0.75, 0.05, 'none'), (0.97, 0.97, 'none'),
            (0.25, 0.68, 'clay'), (0.40, 0.68, 'clay'), (0.55, 0.62, 'clay'), (0.15, 0.60, 'clay'), (0.30, 0.56, 'clay'),
            (0.25, 0.78, 'clay'),
            (0.27, 0.28, 'skin'), (0.33, 0.20, 'skin'), (0.42, 0.42, 'skin'), (0.48, 0.38, 'skin'), (0.55, 0.30, 'skin'),
            (0.65, 0.20, 'skin'), (0.62, 0.12, 'skin'), (0.30, 0.42, 'skin'),
            (0.14, 0.72, 'skin'), (0.30, 0.90, 'skin'), (0.45, 0.80, 'skin'), (0.60, 0.80, 'skin'), (0.72, 0.70, 'skin'),
            (0.70, 0.88, 'skin'), (0.85, 0.78, 'skin'),
            (0.45, 0.15, 'skin'), (0.38, 0.20, 'skin'), (0.45, 0.25, 'skin'), (0.06, 0.69, 'skin'), (0.105, 0.71, 'skin'), (0.10, 0.66, 'skin'), (0.09, 0.67, 'skin'), (0.07, 0.72, 'skin'), (0.68, 0.45, 'none'), (0.72, 0.35, 'none'), (0.05, 0.66, 'skin'),
            (0.82, 0.40, 'wool'), (0.90, 0.15, 'wool'), (0.78, 0.55, 'wool'), (0.92, 0.50, 'wool'), (0.82, 0.10, 'wool')],
    'G02': [(0.30, 0.05, 'none'), (0.75, 0.10, 'none'), (0.03, 0.15, 'none'), (0.50, 0.03, 'none'), (0.97, 0.25, 'none'), (0.97, 0.05, 'none'),
            (0.55, 0.18, 'brick'), (0.66, 0.24, 'brick'), (0.50, 0.25, 'brick'), (0.585, 0.30, 'brick'),
            (0.25, 0.32, 'brick'), (0.35, 0.33, 'brick'), (0.45, 0.33, 'brick'), (0.75, 0.33, 'brick'), (0.85, 0.33, 'brick'),
            (0.20, 0.42, 'brick'), (0.33, 0.42, 'brick'), (0.43, 0.42, 'brick'), (0.55, 0.42, 'brick'), (0.65, 0.42, 'brick'),
            (0.78, 0.42, 'brick'), (0.87, 0.42, 'brick'), (0.95, 0.42, 'brick'), (0.06, 0.42, 'brick'),
            (0.25, 0.49, 'sand'), (0.60, 0.49, 'sand'), (0.85, 0.49, 'sand'), (0.20, 0.60, 'water'), (0.35, 0.605, 'water'), (0.50, 0.61, 'water'), (0.62, 0.605, 'water'), (0.80, 0.61, 'water'),
            (0.25, 0.58, 'water'), (0.50, 0.58, 'water'), (0.85, 0.585, 'water'), (0.95, 0.59, 'water'), (0.06, 0.56, 'water'),
            (0.65, 0.57, 'reed'), (0.72, 0.565, 'reed'), (0.66, 0.535, 'barley'),
            (0.12, 0.15, 'palm'), (0.06, 0.20, 'palm'), (0.18, 0.18, 'palm'), (0.90, 0.24, 'palm'), (0.95, 0.22, 'palm'),
            (0.31, 0.17, 'palm'), (0.27, 0.25, 'palm'), (0.35, 0.24, 'palm'), (0.71, 0.21, 'palm'), (0.78, 0.28, 'palm'),
            (0.11, 0.45, 'wood'), (0.12, 0.62, 'wood'), (0.90, 0.42, 'wood'),
            (0.50, 0.70, 'barley'), (0.62, 0.78, 'barley'), (0.85, 0.70, 'barley'), (0.82, 0.83, 'barley'), (0.92, 0.86, 'barley'),
            (0.45, 0.78, 'barley'), (0.45, 0.66, 'barley'), (0.145, 0.37, 'brick'), (0.135, 0.34, 'brick'), (0.25, 0.87, 'sand'), (0.23, 0.865, 'sand'), (0.25, 0.88, 'sand'), (0.30, 0.875, 'sand'), (0.10, 0.715, 'skin'), (0.16, 0.35, 'brick'), (0.27, 0.86, 'sand'), (0.90, 0.80, 'barley'), (0.93, 0.78, 'barley'), (0.29, 0.645, 'barley'), (0.15, 0.66, 'barley'), (0.40, 0.645, 'earth'), (0.03, 0.30, 'none'), (0.66, 0.15, 'none'), (0.62, 0.10, 'none'), (0.70, 0.21, 'none'), (0.405, 0.335, 'brick'), (0.76, 0.33, 'brick'), (0.80, 0.37, 'brick'), (0.74, 0.37, 'brick'), (0.85, 0.36, 'brick'), (0.40, 0.94, 'sand'), (0.60, 0.95, 'sand'), (0.05, 0.90, 'sand'), (0.15, 0.77, 'sand'), (0.93, 0.68, 'barley'),
            (0.10, 0.82, 'sand'), (0.25, 0.86, 'sand'), (0.45, 0.88, 'sand'), (0.06, 0.70, 'sand'),
            (0.21, 0.715, 'stone'), (0.37, 0.72, 'stone'), (0.12, 0.70, 'barley'), (0.28, 0.665, 'barley'), (0.43, 0.69, 'barley'), (0.30, 0.765, 'barley'),
            (0.19, 0.665, 'linen'), (0.34, 0.68, 'linen'),
            (0.51, 0.71, 'linen'), (0.715, 0.82, 'linen'), (0.365, 0.48, 'linen'), (0.74, 0.48, 'linen')],
    'G03': [(0.60, 0.10, 'none'), (0.30, 0.05, 'none'), (0.75, 0.35, 'none'), (0.03, 0.50, 'none'), (0.32, 0.40, 'skin'), (0.45, 0.44, 'skin'), (0.10, 0.90, 'skin'), (0.17, 0.90, 'skin'), (0.12, 0.94, 'skin'), (0.19, 0.94, 'skin'), (0.29, 0.90, 'skin'), (0.35, 0.90, 'skin'), (0.30, 0.94, 'skin'), (0.37, 0.94, 'skin'), (0.46, 0.90, 'skin'), (0.51, 0.90, 'skin'), (0.47, 0.94, 'skin'), (0.53, 0.94, 'skin'), (0.307, 0.45, 'skin'), (0.486, 0.486, 'skin'), (0.127, 0.41, 'skin'),
            (0.15, 0.25, 'skin'), (0.17, 0.12, 'skin'), (0.20, 0.28, 'skin'), (0.12, 0.33, 'skin'),
            (0.12, 0.88, 'skin'), (0.18, 0.88, 'skin'), (0.30, 0.89, 'skin'), (0.36, 0.89, 'skin'), (0.47, 0.88, 'skin'), (0.52, 0.89, 'skin'),
            (0.29, 0.33, 'skin'), (0.33, 0.20, 'skin'), (0.36, 0.40, 'skin'), (0.44, 0.38, 'skin'),
            (0.46, 0.40, 'skin'), (0.49, 0.27, 'skin'), (0.51, 0.43, 'skin'),
            (0.18, 0.18, 'hair'), (0.12, 0.08, 'hair'), (0.33, 0.25, 'hair'), (0.30, 0.15, 'hair'), (0.50, 0.33, 'hair'), (0.45, 0.25, 'hair'),
            (0.13, 0.55, 'wool'), (0.17, 0.70, 'wool'), (0.12, 0.80, 'wool'), (0.30, 0.55, 'wool'), (0.33, 0.70, 'wool'),
            (0.28, 0.80, 'wool'), (0.47, 0.60, 'wool'), (0.48, 0.72, 'wool'), (0.45, 0.82, 'wool'), (0.09, 0.375, 'wool'),
            (0.28, 0.455, 'wool'), (0.44, 0.51, 'wool'),
            (0.65, 0.70, 'brick'), (0.80, 0.70, 'brick'), (0.90, 0.75, 'brick'), (0.70, 0.85, 'brick'), (0.85, 0.85, 'brick'),
            (0.65, 0.78, 'brick'), (0.95, 0.85, 'brick'), (0.75, 0.78, 'brick'), (0.92, 0.70, 'brick'),
            (0.73, 0.61, 'jar'), (0.72, 0.58, 'barley'), (0.89, 0.57, 'jar'), (0.89, 0.42, 'barley'), (0.84, 0.37, 'barley'), (0.94, 0.38, 'barley')],
    'G04': [(0.05, 0.10, 'none'), (0.95, 0.10, 'none'), (0.04, 0.95, 'none'), (0.96, 0.95, 'none'), (0.50, 0.03, 'none'),
            (0.25, 0.40, 'clay'), (0.50, 0.35, 'clay'), (0.78, 0.40, 'clay'), (0.30, 0.75, 'clay'), (0.60, 0.80, 'clay'), (0.82, 0.80, 'clay'),
            (0.12, 0.85, 'clay'), (0.50, 0.92, 'clay'), (0.90, 0.92, 'clay'), (0.20, 0.25, 'clay'), (0.92, 0.60, 'clay')],
    'G05': [(0.03, 0.05, 'none'), (0.97, 0.05, 'none'), (0.03, 0.95, 'none'), (0.97, 0.95, 'none'),
            (0.30, 0.18, 'clay'), (0.45, 0.30, 'clay'), (0.30, 0.48, 'clay'), (0.30, 0.70, 'clay'), (0.45, 0.80, 'clay'),
            (0.75, 0.15, 'clay'), (0.85, 0.75, 'clay'), (0.85, 0.45, 'clay'), (0.20, 0.90, 'clay'), (0.88, 0.92, 'clay'),
            (0.65, 0.30, 'clay'), (0.56, 0.48, 'clay'), (0.56, 0.75, 'clay'),
            (0.72, 0.46, 'wool'), (0.72, 0.75, 'jar')],
    'G06': [(0.20, 0.10, 'none'), (0.45, 0.30, 'none'), (0.95, 0.15, 'none'), (0.02, 0.60, 'none'), (0.98, 0.70, 'none'), (0.55, 0.95, 'none'),
            (0.21, 0.31, 'skin'), (0.24, 0.42, 'skin'), (0.15, 0.55, 'skin'), (0.28, 0.58, 'skin'), (0.31, 0.65, 'skin'), (0.17, 0.84, 'skin'), (0.34, 0.84, 'skin'),
            (0.20, 0.72, 'linen'), (0.12, 0.75, 'linen'), (0.32, 0.72, 'linen'), (0.25, 0.80, 'linen'),
            (0.29, 0.58, 'clay'),
            (0.15, 0.90, 'reed'), (0.30, 0.92, 'reed'), (0.40, 0.88, 'reed'), (0.08, 0.84, 'reed'),
            (0.64, 0.17, 'skin'), (0.63, 0.30, 'skin'), (0.60, 0.40, 'skin'), (0.69, 0.30, 'skin'), (0.62, 0.55, 'skin'), (0.68, 0.55, 'skin'),
            (0.64, 0.38, 'linen'), (0.67, 0.44, 'linen'), (0.64, 0.27, 'linen'),
            (0.63, 0.04, 'hair'),
            (0.78, 0.40, 'wool'), (0.84, 0.43, 'wool'), (0.92, 0.42, 'wool'), (0.79, 0.32, 'wool'), (0.86, 0.36, 'wool'),
            (0.48, 0.65, 'linen'), (0.48, 0.75, 'linen'), (0.57, 0.72, 'linen'), (0.57, 0.83, 'linen'), (0.67, 0.80, 'linen'), (0.70, 0.90, 'linen'),
            (0.49, 0.57, 'barley'), (0.59, 0.61, 'barley'), (0.68, 0.67, 'barley'),
            (0.78, 0.75, 'jar'), (0.79, 0.62, 'jar'), (0.91, 0.75, 'jar'), (0.90, 0.62, 'jar'),
            (0.85, 0.55, 'sand'), (0.95, 0.56, 'sand'), (0.92, 0.585, 'sand'), (0.905, 0.58, 'sand'), (0.645, 0.08, 'skin')],
    'G07': [(0.20, 0.03, 'none'), (0.60, 0.03, 'none'), (0.95, 0.05, 'none'), (0.98, 0.30, 'none'), (0.03, 0.05, 'none'), (0.15, 0.05, 'none'), (0.28, 0.07, 'none'), (0.66, 0.10, 'none'), (0.70, 0.13, 'none'), (0.99, 0.36, 'none'), (0.08, 0.17, 'earth'), (0.18, 0.18, 'earth'), (0.28, 0.20, 'earth'), (0.12, 0.22, 'earth'), (0.03, 0.95, 'none'), (0.98, 0.92, 'none'),
            (0.12, 0.30, 'brick'), (0.05, 0.34, 'brick'), (0.075, 0.375, 'brick'), (0.06, 0.42, 'brick'), (0.10, 0.48, 'brick'), (0.15, 0.40, 'brick'), (0.08, 0.45, 'brick'), (0.18, 0.28, 'brick'),
            (0.10, 0.15, 'earth'), (0.30, 0.18, 'earth'), (0.05, 0.20, 'earth'), (0.15, 0.12, 'earth'), (0.25, 0.14, 'earth'), (0.35, 0.22, 'earth'), (0.45, 0.30, 'earth'), (0.65, 0.25, 'earth'), (0.70, 0.35, 'earth'), (0.68, 0.45, 'earth'), (0.30, 0.92, 'earth'), (0.50, 0.90, 'earth'), (0.62, 0.80, 'earth'), (0.85, 0.90, 'earth'), (0.95, 0.80, 'earth'), (0.95, 0.40, 'earth'), (0.27, 0.32, 'earth'), (0.42, 0.40, 'earth'), (0.38, 0.28, 'earth'),
            (0.62, 0.45, 'earth'), (0.66, 0.30, 'earth'), (0.06, 0.62, 'earth'), (0.08, 0.78, 'earth'), (0.40, 0.86, 'earth'),
            (0.55, 0.85, 'earth'), (0.70, 0.72, 'earth'), (0.70, 0.90, 'earth'), (0.90, 0.85, 'earth'), (0.20, 0.88, 'earth'),
            (0.29, 0.37, 'linen'), (0.30, 0.42, 'skin'), (0.17, 0.55, 'cloth'), (0.22, 0.62, 'cloth'), (0.13, 0.68, 'cloth'),
            (0.24, 0.73, 'skin'), (0.35, 0.75, 'skin'), (0.30, 0.73, 'clay'),
            (0.43, 0.06, 'linen'), (0.44, 0.17, 'skin'), (0.48, 0.30, 'cloth'), (0.55, 0.35, 'cloth'), (0.58, 0.50, 'cloth'),
            (0.56, 0.62, 'cloth'), (0.47, 0.20, 'hair'), (0.42, 0.50, 'clay'), (0.40, 0.475, 'skin'),
            (0.43, 0.70, 'reed'), (0.50, 0.72, 'reed'), (0.53, 0.66, 'reed'), (0.42, 0.64, 'clay'), (0.48, 0.65, 'clay'),
            (0.75, 0.15, 'coat'), (0.77, 0.09, 'coat'), (0.79, 0.22, 'skin'), (0.84, 0.35, 'coat'), (0.88, 0.45, 'coat'),
            (0.92, 0.55, 'coat'), (0.75, 0.50, 'cloth'), (0.78, 0.62, 'cloth'), (0.72, 0.70, 'cloth'), (0.85, 0.53, 'cloth'),
            (0.70, 0.78, 'bitumen'), (0.71, 0.87, 'bitumen'), (0.81, 0.25, 'linen'), (0.75, 0.42, 'linen'), (0.73, 0.38, 'skin'),
            (0.87, 0.62, 'wood'), (0.88, 0.72, 'wood'), (0.94, 0.65, 'wood'), (0.80, 0.06, 'coat')],
}


FILL_GAP = 9                  # px: the widest gap that takes its neighbour's colour
EDGE_GAP = {'G01': 'frame', 'G02': 'frame', 'G07': 'frame'}       # drawings whose shapes leave the picture with wide gaps along its edge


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


# ---- the user's own colours (assets/colour/CODE.png), laid with the same marker ----------------
COLOUR_DIR = 'colour'
_ODMAP = {}                      # code -> per-pixel optical density of the user's colour
RED_SNAP = 'jar'                 # a saturated red in the user's image becomes fired-pottery ink: red is the motif's


def _colour_path(code):
    from vox import asset
    p = asset(COLOUR_DIR + '/' + code + '.png')
    return p if os.path.exists(p) else None


def _from_colour(code, la, n_inks=22, min_area=40):
    """Regions and seeds read from the user's coloured image: every patch between the lines takes the
    colour the user gave it (lightened like every marker ink); white parts stay bare paper."""
    from scipy import ndimage as ndi
    from scipy.cluster.vq import kmeans2
    import colorsys
    h, w = la.shape
    A = np.asarray(Image.open(_colour_path(code)).convert('RGB').resize((w, h), Image.LANCZOS)).astype(np.float32)
    V, mn = A.max(2), A.min(2)
    ink = (V < 120) | (la > 90)
    paper = mn > 228
    area = ndi.binary_opening(~ink & ~paper, iterations=1)
    lab0, n = ndi.label(area)
    if n == 0:
        return np.zeros((h, w), np.int32), []
    sizes = ndi.sum(np.ones_like(lab0), lab0, range(1, n + 1))
    keep = [k for k in range(1, n + 1) if sizes[k - 1] >= min_area]
    meds = np.array([np.median(A[lab0 == k], axis=0) for k in keep], np.float32)
    k_ = min(n_inks, len(keep))
    cent, labels = kmeans2(meds, k_, minit='++', seed=0) if k_ > 1 else (meds, np.zeros(len(keep), int))
    for j, c in enumerate(cent):
        r, g, b = (float(v) / 255 for v in c)
        hue, sat, val = colorsys.rgb_to_hsv(r, g, b)
        red = (hue < 12 / 360 or hue > 340 / 360) and sat > 0.45
        INKS[f'{code}_{j}'] = INKS[RED_SNAP] if red else _lighten(tuple(int(v) for v in c))
    lab = np.zeros((h, w), np.int32)
    seeds = []
    remap = np.zeros(n + 1, np.int32)
    for i, k in enumerate(keep, 1):
        remap[k] = i
    lab = remap[lab0]
    for i, k in enumerate(keep, 1):
        ys, xs = np.nonzero(lab0 == k)
        seeds.append((xs.mean() / w, ys.mean() / h, f'{code}_{labels[i - 1]}'))
    # the colour under the nib, pixel by pixel: the user's colour (shading smoothed away), red snapped
    # to the pottery ink, lightened like every ink; past the coloured parts, the nearest colour (overspill)
    from scipy.ndimage import median_filter, gaussian_filter
    col = np.where(((V < 165) | paper)[..., None], np.nan, A)        # no line or line-edge grey
    have = ~np.isnan(col[..., 0])
    if have.any():
        _, (jy, jx) = ndi.distance_transform_edt(~have, return_indices=True)
        col = A[jy, jx]
    col = np.dstack([gaussian_filter(median_filter(col[..., i], 9), 2.0) for i in range(3)])
    mx, mn_ = col.max(2), col.min(2)
    sat = (mx - mn_) / np.maximum(mx, 1)
    r, g, b = col[..., 0], col[..., 1], col[..., 2]
    red = (sat > 0.45) & (r > g * 1.9) & (r > b * 1.6)
    col[red] = INKS_DARK[RED_SNAP]
    lum = col @ np.array([0.299, 0.587, 0.114], np.float32)
    lp = _lum(_PAPERW)
    k = np.clip((LIGHT_MIN - lum) / np.maximum(lp - lum, 1e-3), 0, 1)[..., None]
    col = col + (_PAPERW - col) * k
    # the lines and small specks between colours take the nearest colour (never the white parts)
    dist, (iy, ix) = ndi.distance_transform_edt(lab == 0, return_indices=True)
    thin = (lab == 0) & (dist <= FILL_GAP) & ~paper
    lab[thin] = lab[iy[thin], ix[thin]]
    # inside each part, the user's colour point by point; outside it (the overspill past the lines),
    # that part's own colour, never the grey of a line's edge (the user: « the colouring continues
    # outside the outlines » in the colour inside them)
    pure = (lab > 0) & (V >= 150) & ~paper
    nl = lab.max()
    reg = np.zeros((nl + 1, 3), np.float32)
    for i in range(3):
        reg[:, i] = ndi.median(col[..., i], np.where(pure, lab, 0), index=np.arange(nl + 1))
    reg = np.nan_to_num(reg)
    inside = pure
    out = col.copy()
    _, (jy, jx) = ndi.distance_transform_edt(lab == 0, return_indices=True)
    near = lab[jy, jx]
    out[~inside] = reg[near[~inside]]
    _ODMAP[code] = -np.log(np.clip(out / 255, 0.03, 1)).astype(np.float32)
    return lab, seeds


class Colouring:
    """All the strokes of one drawing, and their timing (0..1 of the colouring's duration)."""

    def __init__(self, code, la, seed=7, width=None):
        rng = np.random.default_rng(hash(code) % 2 ** 32 if seed is None else seed + sum(map(ord, code)))
        h, w = la.shape
        width = width or max(14, min(30, round(min(h, w) / 34)))
        self.shape = (h, w)
        if _colour_path(code):                          # the user coloured this drawing: their colours
            self.lab, seeds = _from_colour(code, la)
        else:
            self.lab, seeds = _regions(la, SEEDS[code], EDGE_GAP.get(code, 41)), SEEDS[code]
        self.odmap = None
        if _colour_path(code):                          # one unit ink per area: the colour comes from the map
            od1 = np.exp(-1.0) * 255
            for _, _, ink_ in seeds:
                INKS[ink_] = (od1, od1, od1)
            self.odmap = _ODMAP[code]
        self.strokes = _strokes(la, self.lab, seeds, rng, width)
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
        if self.odmap is not None:
            D = D * self.odmap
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
    if not ON or (entry.code not in SEEDS and not _colour_path(entry.code)):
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
