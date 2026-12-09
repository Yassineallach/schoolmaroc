"""The blue watercolour look (the user's reference: a quill and an inkwell, loose blue ink lines over
soft blue washes with a fine, glittering granulation; a little tan for the cork).

    VOX_LOOK=aquarelle

* The lines take a blue-indigo ink instead of the brown-black one (lines()).
* The colour is one blue pigment: every part of the drawing keeps the VALUE of the user's colour
  (light parts pale, dark parts deep) but in blue (wash()). One pigment only: no other hue.
* It is painted like a watercolour, not filled: the wash is uneven (soft blotches), the pigment pools
  at the edges of each patch (darker rims), it stops short of the lines here and there (thin unpainted
  gaps), leaves a few white highlights, and has a fine granulation, dark and light specks.
The reveal is unchanged (splat.py: the footage's ink takes), only what it reveals.
"""
import os

import numpy as np
from PIL import Image
from scipy import ndimage as ndi

ON = os.environ.get('VOX_LOOK', '') == 'aquarelle'
LINE = (34, 70, 112)                     # the blue-indigo line ink
PALE = np.array([206, 226, 242], np.float32)
MID = np.array([112, 160, 210], np.float32)
DEEP = np.array([34, 74, 126], np.float32)
VIOLET = np.array([150, 160, 205], np.float32)  # a grey-violet the blue drifts toward in places


def _noise(shape, rng, sigma):
    n = ndi.gaussian_filter(rng.normal(0, 1, shape), sigma)
    return (n / (n.std() + 1e-6)).astype(np.float32)


def lines(rgba):
    """The drawing's lines (RGBA, ink in alpha) in the blue ink, a little uneven like a dip pen."""
    a = np.asarray(rgba).copy()
    h, w = a.shape[:2]
    rng = np.random.default_rng(h * 7 + w)
    v = _noise((h, w), rng, 18) * 0.06
    for i, c in enumerate(LINE):
        a[..., i] = np.clip(c * (1 + v), 0, 255).astype(np.uint8)
    return Image.fromarray(a, 'RGBA')


def ramp(t):
    """Darkness 0..1 to the blue: pale, mid, deep."""
    t = np.clip(t, 0, 1)[..., None]
    lo = PALE + (MID - PALE) * np.clip(t / 0.5, 0, 1)
    return np.where(t < 0.5, lo, MID + (DEEP - MID) * np.clip((t - 0.5) / 0.5, 0, 1))


def wash(colour_rgb, la, part, seed=1):
    """The blue watercolour for a drawing: colour_rgb (h, w, 3) the user's colours (or the marker's),
    la the line alpha, part the coloured parts (bool). Returns RGBA uint8."""
    h, w = la.shape
    rng = np.random.default_rng(seed)
    A = colour_rgb.astype(np.float32)
    lum = A @ np.array([0.299, 0.587, 0.114], np.float32)
    lum = ndi.gaussian_filter(lum, 2.0)
    t = np.clip((236 - lum) / 170, 0, 1) ** 1.1 * 0.9 + 0.06     # darkness, never quite white
    # the wash: uneven, blotchy, a drift to violet in places
    blot = _noise((h, w), rng, max(6, w / 60))
    blot2 = _noise((h, w), rng, max(2, w / 300))
    tt = np.clip(t * (1 + 0.16 * blot + 0.06 * blot2), 0, 1)
    col = ramp(tt)
    vio = np.clip(_noise((h, w), rng, max(10, w / 25)) * 0.5, 0, 0.55)[..., None]
    col = col * (1 - vio * 0.35) + VIOLET * (vio * 0.35) * (1 - tt[..., None]) + col * (vio * 0.35) * tt[..., None]
    # patches: between the lines; the pigment pools at their edges
    open_ = part & (la < 110)
    inside = ndi.distance_transform_edt(open_)
    rim = np.exp(-np.maximum(inside - 1.5, 0) / 3.0) * open_
    col = col * (1 - 0.22 * rim[..., None])
    # where it is painted: the parts, short of the lines here and there, a few white highlights
    gap = (_noise((h, w), rng, 4) > 1.6) & (inside < 2.5)
    hs = max(3, w / 240)                            # highlights: a few dry-brush streaks, along the stroke
    hn = ndi.gaussian_filter(rng.normal(0, 1, (h, w)), (hs, hs * 6))
    high = (hn / hn.std() > 2.6) & (t < 0.6) & (inside > 4)
    cov = part & ~gap & ~high
    alpha = ndi.gaussian_filter(cov.astype(np.float32), 1.2)
    alpha *= 0.86 + 0.14 * np.clip(tt, 0, 1)        # lighter washes are a little more transparent
    # granulation: fine specks, dark and glittering light
    g = rng.random((h, w)).astype(np.float32)
    dark = (g < 0.06) * 0.20
    light = (g > 0.955) * 0.35
    gran = ndi.gaussian_filter(rng.normal(0, 1, (h, w)), 0.7).astype(np.float32) * 0.05
    col = col * (1 - dark[..., None] + gran[..., None]) + (255 - col) * light[..., None]
    return np.dstack([np.clip(col, 0, 255), np.clip(alpha * 255, 0, 255)]).astype(np.uint8)


def painted(code, size):
    """The user's own wash (assets/aquarelle/colour/CODE.png, lines lifted out), as a layer that
    multiplies onto the paper: RGBA uint8 of the given size (w, h), or None."""
    from vox import asset
    p = asset('aquarelle/colour/' + code + '.png')
    if not os.path.exists(p):
        return None
    A = np.asarray(Image.open(p).convert('RGB').resize(size, Image.LANCZOS)).astype(np.float32) / 255
    a = np.clip((1 - A.min(2) - 0.03) / 0.97, 0, 1)        # white paper stays clear
    rgb = np.where(a[..., None] > 1e-3, 1 - (1 - A) / np.maximum(a[..., None], 1e-3), 1)
    return np.dstack([np.clip(rgb, 0, 1) * 255, a * 255]).astype(np.uint8)
