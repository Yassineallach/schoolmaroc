"""
compose.py - builds the full page "Lion in the Enchanted Garden".
US Letter portrait at 300 dpi: 2550 x 3300 user units.
"""
import math
import sys
import numpy as np
import ink
from ink import (A, rot, unit, sample, resample, normals, shape, fill_only, line, ink as inkline,
                 dot, circle, ellipse_pts, emit, take, OUTER, MED, FINE, f)
from nature import (leaf, fern, fiddlehead, hibiscus, plumeria, orchid, small_flower, bud, strelitzia,
                    butterfly, mushroom, stone, grass, vine, spiral, lobed_leaflet)
import lion

W, H = 2550, 3300
M = 150                      # half-inch printable margin
FX0, FY0, FX1, FY1 = M, M, W - M, H - M


# ===================================================================== rock
ROCK = [(330, 2420), (352, 2300), (420, 2222), (560, 2182), (800, 2172), (1100, 2178), (1500, 2182),
        (1900, 2178), (2150, 2170), (2290, 2196), (2352, 2270), (2372, 2420), (2360, 2570), (2312, 2700),
        (2210, 2790), (2000, 2850), (1500, 2885), (900, 2885), (560, 2850), (400, 2770), (342, 2600)]


def draw_rock(rng):
    shape(ROCK, sw=OUTER)
    # front edge of the flat top
    inkline([(352, 2310), (520, 2272), (760, 2262), (1040, 2272), (1380, 2280), (1700, 2272), (2000, 2266),
             (2220, 2262), (2352, 2296)], w=MED * 1.15, taper=(0.05, 0.05), tmin=0.5)
    # facets and fissures on the face
    facets = [
        [(560, 2266), (540, 2350), (575, 2460), (548, 2580), (590, 2720), (560, 2850)],
        [(1010, 2271), (1040, 2380), (1008, 2500), (1050, 2640), (1030, 2760)],
        [(1460, 2280), (1430, 2400), (1470, 2520), (1440, 2700)],
        [(1880, 2268), (1910, 2390), (1878, 2510), (1920, 2650), (1900, 2770)],
        [(2200, 2264), (2186, 2380), (2220, 2520), (2200, 2650)],
    ]
    for fc in facets:
        inkline(fc, w=MED, taper=(0.05, 0.6), tmin=0.15)
    # secondary cracks & strata
    for pts in [[(548, 2470), (700, 2490), (820, 2470), (1020, 2490)],
                [(1040, 2620), (1200, 2645), (1330, 2630), (1450, 2650)],
                [(1470, 2440), (1600, 2420), (1760, 2445), (1890, 2425)],
                [(1900, 2600), (2030, 2580), (2140, 2600), (2215, 2580)],
                [(380, 2420), (450, 2440), (560, 2420)],
                [(575, 2620), (680, 2640), (760, 2610)],
                [(1210, 2380), (1300, 2350), (1350, 2390)],
                [(2020, 2380), (2080, 2410), (2140, 2390)],
                [(700, 2340), (780, 2330), (840, 2350)],
                [(1660, 2330), (1720, 2350), (1800, 2338)]]:
        inkline(pts, w=FINE * 1.2, taper=(0.3, 0.4))
    # little pits
    for p, r in [((760, 2560), 12), ((1250, 2500), 10), ((1700, 2560), 14), ((2080, 2500), 9), ((1180, 2740), 11),
                 ((450, 2560), 9), ((1620, 2720), 10)]:
        shape(ellipse_pts(p, r * 1.6, r, 0.1, 10, 0.12, rng), sw=FINE * 1.1)
    # moss cushions spilling over the top edge
    for cx, cy, wd in [(470, 2262, 120), (1260, 2276, 150), (2100, 2262, 120)]:
        pts = []
        for k in range(14):
            x = cx - wd / 2 + wd * k / 13
            y = cy - 16 + (9 if k % 2 else 0)
            pts.append((x, y))
        for k in range(14):
            x = cx + wd / 2 - wd * k / 13
            y = cy + 24 + 18 * math.sin(math.pi * k / 13) + (7 if k % 2 else 0)
            pts.append((x, y))
        shape(pts, sw=FINE * 1.4)
        for k in range(5):
            dot((cx - wd * 0.3 + wd * 0.15 * k, cy + 8 + (k % 2) * 8), 3)


def rock_sprouts(rng):
    """Tiny plants rooted in the rock's fissures."""
    for base, n, h in [((1030, 2760), 5, 80), ((1905, 2770), 5, 70)]:
        grass(base, n, h, 50, rng, sw=FINE * 1.3)
    small_flower((1044, 2705), 18, 5, 0.3, rng=rng)
    small_flower((1888, 2718), 16, 5, 0.9, rng=rng)
    for (b, t) in [((548, 2580), (480, 2530)), ((548, 2580), (520, 2510)), ((548, 2580), (600, 2530))]:
        leaf(b, t, 34, bend=0.1, kind="ovate", veins=0, mid="single", sw=FINE * 1.4, rng=rng)


# ===================================================================== background
def background(rng):
    # far canopy layer – large, simpler leaves
    leaf((2480, 1250), (1830, 560), 340, bend=-0.10, kind="banana", veins=16, rng=rng, sw=MED,
         vein_lean=0.05, vein_reach=0.9, mid="double", midw=7, wave=0.025)
    leaf((70, 1180), (640, 520), 320, bend=0.10, kind="banana", veins=15, rng=rng, sw=MED,
         vein_lean=0.05, vein_reach=0.9, mid="double", midw=7, wave=0.025)
    # monstera, upper right
    mon_slits = [(t, sd, 0.62, 0.03) for t in (0.30, 0.47, 0.63, 0.78) for sd in (1, -1)]
    leaf((2440, 330), (1880, 260), 560, bend=0.06, kind="cordate", veins=5, rng=rng, sw=MED * 1.1,
         slits=mon_slits, holes=[(0.38, 1, 0.42, 26), (0.55, -1, 0.40, 24), (0.70, 1, 0.38, 20),
                                 (0.40, -1, 0.42, 24)], vein_lean=0.08, vein_reach=0.86, mid="double", midw=8)
    # palm-ish fern frond sweeping from the top-left corner
    fern([(120, 200), (380, 260), (640, 360), (860, 500)], 230, n=14, rng=rng, angle=1.15)
    # large heart leaves behind the lion, left
    leaf((150, 1980), (560, 1500), 330, bend=-0.08, kind="cordate", veins=6, rng=rng, sw=MED,
         vein_lean=0.12, mid="double", petiole=60)
    leaf((120, 1560), (470, 1160), 260, bend=0.10, kind="lance", veins=8, rng=rng, sw=MED,
         pattern="calathea", mid="double")
    # right side, between body and frame
    leaf((2440, 1880), (2280, 1360), 250, bend=-0.12, kind="lance", veins=8, rng=rng, sw=MED,
         pattern="calathea", mid="double")
    leaf((2440, 1480), (2000, 1000), 270, bend=0.10, kind="cordate", veins=6, rng=rng, sw=MED,
         vein_lean=0.12, mid="double")


def canopy(rng):
    # draping vine swag across the top, with smaller hanging strands
    vine([(150, 330), (520, 520), (900, 640), (1250, 660), (1600, 600), (1950, 470), (2400, 350)], rng,
         leaf_every=150, leaf_size=82)
    vine([(760, 590), (790, 760), (760, 900), (790, 1000)], rng, leaf_every=120, leaf_size=60, start=0.2)
    vine([(1700, 560), (1680, 720), (1720, 860)], rng, leaf_every=120, leaf_size=58, start=0.25)
    # orchids hanging from the swag
    orchid((560, 760), 70, a0=0.15, rng=rng)
    orchid((1460, 790), 64, a0=-0.1, rng=rng)
    bud((1400, 700), (1380, 744), 30, rng=rng)
    # plumerias
    plumeria((1080, 690), 70, a0=0.4, rng=rng)
    plumeria((1980, 560), 62, a0=1.1, rng=rng)
    plumeria((360, 470), 58, a0=2.0, rng=rng)


def butterflies(rng):
    butterfly((1250, 980), 130, ang=0.25, style=0, rng=rng)
    butterfly((330, 1330), 105, ang=-0.35, style=1, open_=0.8, rng=rng)
    butterfly((2080, 1180), 95, ang=0.5, style=2, open_=0.75, rng=rng)


# ===================================================================== foreground
def foreground(rng):
    # rear foreground: ferns and leaves rising behind the base of the rock edges
    fern([(170, 3150), (230, 2850), (380, 2620), (560, 2470)], 150, n=13, rng=rng, angle=1.1)
    fern([(2420, 3100), (2330, 2850), (2200, 2700), (2050, 2620)], 140, n=12, rng=rng, angle=1.05)
    # big monstera, bottom left
    mon_slits = [(t, sd, 0.6, 0.032) for t in (0.32, 0.50, 0.66, 0.80) for sd in (1, -1)]
    leaf((120, 3260), (760, 2760), 600, bend=0.05, kind="cordate", veins=5, rng=rng, sw=OUTER * 0.9,
         slits=mon_slits, holes=[(0.42, 1, 0.42, 28), (0.58, -1, 0.40, 26), (0.74, 1, 0.38, 22),
                                 (0.44, -1, 0.42, 26)], vein_lean=0.08, vein_reach=0.86, mid="double", midw=9)
    # strelitzia and leaves, bottom right
    leaf((2430, 3200), (2000, 2840), 240, bend=0.12, kind="lance", veins=9, rng=rng, sw=MED * 1.1,
         mid="double")
    strelitzia([(2190, 3180), (2200, 3000), (2220, 2860)], scale=0.82, flip=-1, rng=rng)
    leaf((2440, 3000), (2360, 2560), 200, bend=-0.1, kind="lance", veins=8, rng=rng, sw=MED,
         pattern="calathea", mid="double")
    # mushrooms at the foot of the rock
    mushroom((1215, 3010), 190, 190, tilt=-0.10, rng=rng, spots=6)
    mushroom((1355, 3040), 130, 140, tilt=0.12, rng=rng, spots=4)
    mushroom((1110, 3060), 95, 100, tilt=-0.25, rng=rng, spots=3, style=1)
    mushroom((1460, 3070), 70, 74, tilt=0.30, rng=rng, spots=2, style=1)
    # decorative stones
    stone((1640, 3050), 110, 70, 0.05, style=0, rng=rng)
    stone((1800, 3085), 80, 55, -0.1, style=1, rng=rng)
    stone((930, 3080), 95, 60, 0.1, style=2, rng=rng)
    stone((1530, 3110), 60, 40, 0.0, style=3, rng=rng)
    # hibiscus over the monstera
    hibiscus((560, 2930), 175, a0=0.5, rng=rng, column_dir=-0.6)
    leaf((700, 3090), (890, 2960), 90, bend=0.1, kind="lance", veins=5, rng=rng, sw=MED, mid="single")
    hibiscus((1980, 3010), 120, a0=1.3, rng=rng, column_dir=-2.3)
    # grass tufts and tiny flowers along the ground
    for base, n, h in [((1010, 3150), 7, 120), ((1560, 3150), 8, 110), ((2060, 3150), 7, 120),
                       ((800, 3150), 6, 100), ((1890, 3150), 5, 80)]:
        grass(base, n, h, 90, rng)
    for p, r, a in [((860, 3010), 22, 0.2), ((1720, 2970), 20, 0.7), ((1480, 2965), 16, 1.1),
                    ((2140, 2950), 18, 0.4)]:
        small_flower(p, r, 5, a, rng=rng)
    fiddlehead((1020, 2930), 34, 0.5, stem=[(1000, 3140), (985, 3040), (1000, 2970)])
    fiddlehead((1900, 2930), 30, 2.6, stem=[(1925, 3140), (1940, 3040), (1930, 2960)])


# ===================================================================== page
def build(path_svg):
    rng = np.random.default_rng(20261204)
    body = []
    emit(f'<clipPath id="page"><rect x="{FX0}" y="{FY0}" width="{FX1 - FX0}" height="{FY1 - FY0}" rx="36"/></clipPath>')
    defs = take()
    emit('<g clip-path="url(#page)">')
    emit('<g id="background">'); background(rng); emit('</g>')
    emit('<g id="canopy">'); canopy(rng); emit('</g>')
    emit('<g id="butterflies">'); butterflies(rng); emit('</g>')
    emit('<g id="rock">'); draw_rock(rng); emit('</g>')
    lion.draw_lion(rng)
    emit('<g id="rock-sprouts">'); rock_sprouts(rng); emit('</g>')
    emit('<g id="foreground">'); foreground(rng); emit('</g>')
    emit('</g>')
    emit(f'<rect x="{FX0}" y="{FY0}" width="{FX1 - FX0}" height="{FY1 - FY0}" rx="36" fill="none" '
         f'stroke="#000" stroke-width="{OUTER * 1.1}"/>')
    content = take()
    svg = [f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">',
           '<title>Lion in the Enchanted Garden</title>',
           f'<rect width="{W}" height="{H}" fill="#fff"/>',
           '<defs>'] + defs + ['</defs>'] + content + ['</svg>']
    with open(path_svg, "w") as fh:
        fh.write("\n".join(svg))


if __name__ == "__main__":
    build(sys.argv[1] if len(sys.argv) > 1 else "lion.svg")
