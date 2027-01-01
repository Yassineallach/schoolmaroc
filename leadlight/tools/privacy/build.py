"""Puts the game's fonts and the window of its icon into page.html and writes store/privacy-policy.html.

python3 tools/privacy/build.py (needs fonttools with brotli, Pillow, numpy and scipy)
The page loads nothing from other sites, so reading it tells nobody anything.
"""
import base64
import io
from pathlib import Path

import numpy as np
from fontTools import subset
from fontTools.ttLib import TTFont
from fontTools.varLib import instancer
from PIL import Image, ImageFilter
from scipy import ndimage

HERE = Path(__file__).parent
ROOT = HERE.parent.parent


def font(name, weight=None):
    f = TTFont(ROOT / "assets/fonts" / f"{name}.ttf")
    if weight:
        f = instancer.instantiateVariableFont(f, {"wght": weight})
    options = subset.Options(flavor="woff2", layout_features=["kern", "liga", "calt", "locl", "mark"])
    s = subset.Subsetter(options)
    s.populate(unicodes=range(0x20, 0x17f))
    s.subset(f)
    out = io.BytesIO()
    f.flavor = "woff2"
    f.save(out)
    return base64.b64encode(out.getvalue()).decode()


def window():
    """The icon without its sky: everything inside the pale rim."""
    im = Image.open(ROOT / "store/icon-512.png").convert("RGB")
    rim, _ = ndimage.label(np.asarray(im).min(axis=2) > 150)
    outer = max(range(1, rim.max() + 1), key=lambda n: np.ptp(np.where(rim == n)[0]))
    inside = ndimage.binary_fill_holes(rim == outer)
    im.putalpha(Image.fromarray((inside * 255).astype("uint8")).filter(ImageFilter.GaussianBlur(.7)))
    out = io.BytesIO()
    im.crop(im.getbbox()).save(out, "WEBP", quality=88)
    return base64.b64encode(out.getvalue()).decode()


page = (HERE / "page.html").read_text(encoding="utf-8")
for key, value in {"GOTISCH": font("GrenzeGotisch", 500), "MEDIUM": font("AlegreyaSans-Medium"), "BOLD": font("AlegreyaSans-Bold"), "WINDOW": window()}.items():
    page = page.replace("{{%s}}" % key, value)
assert "{{" not in page
(ROOT / "store/privacy-policy.html").write_text(page, encoding="utf-8")
print(len(page) // 1000, "kB")
