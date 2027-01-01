"""Cuts the fonts of the other scripts down to the letters their lists use, into assets/fonts/words.

python3 tools/words/fonts.py DIR   (needs fonttools; DIR holds the full fonts, all from github.com/google/fonts)
"""
import pathlib
import re
import sys

from fontTools import subset
from fontTools.ttLib import TTFont
from fontTools.varLib import instancer

HERE = pathlib.Path(__file__).parent
OUT = HERE.parent.parent / "assets" / "fonts" / "words"
# Language: text, bold and title font, each with its weight and its size beside Alegreya Sans.
FONTS = {
    "ru": {"title": ("RuslanDisplay", 0, 0.92)},
    "uk": {"title": ("RuslanDisplay", 0, 0.92)},
    "th": {"text": ("Sarabun-Medium", 0, 0.92), "bold": ("Sarabun-Bold", 0, 0.92), "title": ("Charm", 0, 0.94)},
    "ja": {"text": ("ZenKaku-Medium", 0, 0.9), "bold": ("ZenKaku-Bold", 0, 0.9), "title": ("KaiseiTokumin", 0, 0.88)},
    "ko": {"text": ("NotoSansKR", 500, 0.9), "bold": ("NotoSansKR", 700, 0.9), "title": ("Hahmlet", 700, 0.92)},
    "zh_CN": {"text": ("NotoSansSC", 500, 0.9), "bold": ("NotoSansSC", 700, 0.9), "title": ("NotoSerifSC", 800, 0.88)},
    "zh_TW": {"text": ("NotoSansTC", 500, 0.9), "bold": ("NotoSansTC", 700, 0.9), "title": ("NotoSerifTC", 800, 0.88)},
}
SQUARE = ["ja", "ko", "zh_CN", "zh_TW"]


def cut(source, name, use, weight, size):
    font = TTFont(source / f"{FONTS[name][use][0]}.ttf")
    if weight:
        font = instancer.instantiateVariableFont(font, {"wght": weight})
    if use == "title" and name in ("ru", "uk"):
        # The licence reserves this font's name for the untouched file, so its letters all stay.
        font.save(OUT / "RuslanDisplay.ttf")
        return
    words = (HERE.parent.parent / "src" / "ui" / "words.gd").read_text(encoding="utf-8")
    text = (HERE / f"{name}.txt").read_text(encoding="utf-8") + re.search(rf'"{name}": "([^"]+)"', words)[1]
    options = subset.Options()
    options.name_IDs = ["*"]
    options.notdef_outline = True
    if name in SQUARE:
        options.layout_features = []
    cutter = subset.Subsetter(options)
    cutter.populate(text=text + "\u0e4d")  # half of the Thai "ำ", which is drawn from two letters
    cutter.subset(font)
    # A larger em draws the same letters smaller. Square letters keep to the line height of Alegreya Sans.
    em = round(font["head"].unitsPerEm / size)
    font["head"].unitsPerEm = em
    line = (0.9, -0.3) if name in SQUARE else (1.36, -0.42) if use == "title" else None  # Thai stacks marks high
    if line:
        above, below = (round(k * em) for k in line)
        font["hhea"].ascent, font["hhea"].descent, font["hhea"].lineGap = above, below, 0
        font["OS/2"].sTypoAscender, font["OS/2"].sTypoDescender, font["OS/2"].sTypoLineGap = above, below, 0
    font.save(OUT / f"{name}-{use}.ttf")


OUT.mkdir(exist_ok=True)
for name, uses in FONTS.items():
    for use, (_, weight, size) in uses.items():
        cut(pathlib.Path(sys.argv[1]), name, use, weight, size)
