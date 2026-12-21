#!/usr/bin/env python3
"""Builds godot/fonts/operand-digits.ttf: OPERAND's own pixel digits 0–9.

Pixelify Sans draws 2, 5, 6, 8 and 9 almost alike, which is no good in a number puzzle. These
are drawn from scratch on a 7 × 9 pixel grid with the same height, width, line metrics and
stroke weight, so they sit in a line of Pixelify text; the game uses this font first and
Pixelify for every other character.

Usage (from operand/): python3 tools/make-digits.py [preview.png]   (needs fonttools; Pillow for the preview)
"""
import os
import sys

from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "godot", "fonts", "operand-digits.ttf")
COLS, ROWS = 7, 9
X0, X1, Y0, Y1, ADVANCE = 61, 542, -11, 638, 603      # Pixelify Sans Bold's digit box
DIGITS = {
    0: ".#####. ##...## ##...## ##...## ##...## ##...## ##...## ##...## .#####.",
    1: "...##.. ..###.. .####.. ...##.. ...##.. ...##.. ...##.. ...##.. .######",
    2: ".#####. ##...## .....## .....## ....##. ...##.. ..##... .##.... #######",
    3: ".#####. ##...## .....## .....## ..####. .....## .....## ##...## .#####.",
    4: "....##. ...###. ..####. .##.##. ##..##. ####### ....##. ....##. ....##.",
    5: "####### ##..... ##..... ######. .....## .....## .....## ##...## .#####.",
    6: "...###. ..##... .##.... ##..... ######. ##...## ##...## ##...## .#####.",
    7: "####### .....## .....## ....##. ....##. ...##.. ...##.. ..##... ..##...",
    8: ".#####. ##...## ##...## ##...## .#####. ##...## ##...## ##...## .#####.",
    9: ".#####. ##...## ##...## ##...## .###### .....## ....##. ...##.. .###...",
}


def outline(rows):
    """Closed outlines around the filled pixels (shared edges cancel, so there are no seams)."""
    edges = {}
    on = {(x, y) for y, r in enumerate(rows) for x, c in enumerate(r) if c == "#"}
    for x, y in on:
        for near, a, b in (((x, y - 1), (x, y), (x + 1, y)), ((x + 1, y), (x + 1, y), (x + 1, y + 1)),
                           ((x, y + 1), (x + 1, y + 1), (x, y + 1)), ((x - 1, y), (x, y + 1), (x, y))):
            if near not in on:
                edges.setdefault(a, []).append(b)
    loops = []
    while edges:
        start = min(edges)
        loop, at, came = [], start, None
        while True:
            outs = edges[at]
            pick = outs[0]
            if len(outs) > 1 and came:       # two pixels touch at a corner: turn, keep them apart
                pick = next(o for o in outs if (o[0] - at[0], o[1] - at[1]) == (-came[1], came[0]))
            outs.remove(pick)
            if not outs:
                del edges[at]
            step = (pick[0] - at[0], pick[1] - at[1])
            if step != came:
                loop.append(at)
            at, came = pick, step
            if at == start:
                break
        loops.append(loop)
    return loops


def glyph(rows):
    pen = TTGlyphPen(None)
    for loop in outline(rows):
        pts = [(round(X0 + x * (X1 - X0) / COLS), round(Y1 - y * (Y1 - Y0) / ROWS)) for x, y in loop]
        pen.moveTo(pts[0])
        for p in pts[1:]:
            pen.lineTo(p)
        pen.closePath()
    return pen.glyph()


def main():
    names = ["zero", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine"]
    fb = FontBuilder(1000, isTTF=True)
    fb.setupGlyphOrder([".notdef"] + names)
    fb.setupCharacterMap({48 + i: n for i, n in enumerate(names)})
    glyphs = {".notdef": TTGlyphPen(None).glyph()}
    for i, n in enumerate(names):
        rows = DIGITS[i].split()
        assert len(rows) == ROWS and all(len(r) == COLS for r in rows), i
        glyphs[n] = glyph(rows)
    fb.setupGlyf(glyphs)
    fb.setupHorizontalMetrics({n: (ADVANCE, glyphs[n].xMin if n != ".notdef" else 0) for n in glyphs})
    fb.setupHorizontalHeader(ascent=920, descent=-280)
    fb.setupNameTable({"familyName": "Operand Digits", "styleName": "Bold"})
    fb.setupOS2(sTypoAscender=920, sTypoDescender=-280, sTypoLineGap=0, usWinAscent=922, usWinDescent=289, usWeightClass=700, sCapHeight=700)
    fb.setupPost()
    fb.font["head"].created = fb.font["head"].modified = 3900000000   # same file every build
    fb.font.recalcTimestamp = False
    fb.save(OUT)
    if len(sys.argv) > 1:
        from PIL import Image, ImageDraw, ImageFont
        im = Image.new("RGB", (1000, 330), "white")
        d = ImageDraw.Draw(im)
        old = ImageFont.truetype(os.path.join(os.path.dirname(OUT), "pixelify-sans-700.woff"), 110)
        d.text((20, 10), "0123456789", font=old, fill=(150, 150, 150))
        d.text((20, 130), "0123456789", font=ImageFont.truetype(OUT, 110), fill="black")
        d.text((20, 270), "22 88 55 68 86 25 52 33 99 480 450", font=ImageFont.truetype(OUT, 34), fill="black")
        im.save(sys.argv[1])


if __name__ == "__main__":
    main()
