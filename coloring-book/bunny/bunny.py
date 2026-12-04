"""
Kawaii coloring page: sleepy bunny hugging a strawberry on a tree stump.
Style matched to the reference squirrel page: bold uniform round-capped
lines, simple rounded shapes, large open coloring areas, sparkles & dots.
US Letter portrait, 2550 x 3300.
"""
import math
import sys
import os
sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "lion"))
import numpy as np
from ink import bez_d, rot, unit

W, H = 2550, 3300
SW = 15      # main outline weight (matches reference ~6px @1024 wide)
DW = 11      # inner detail weight
out = []


def shape(pts, sw=SW, fill="#fff"):
    out.append(f'<path d="{bez_d(pts, True)}" fill="{fill}" stroke="#000" stroke-width="{sw}" '
               f'stroke-linejoin="round" vector-effect="non-scaling-stroke"/>')


def line(pts, sw=DW):
    out.append(f'<path d="{bez_d(pts)}" fill="none" stroke="#000" stroke-width="{sw}" '
               f'stroke-linecap="round" stroke-linejoin="round" vector-effect="non-scaling-stroke"/>')


def circle(c, r, sw=SW, fill="#fff"):
    out.append(f'<circle cx="{c[0]:.1f}" cy="{c[1]:.1f}" r="{r:.1f}" fill="{fill}" stroke="#000" stroke-width="{sw}" vector-effect="non-scaling-stroke"/>')


def dot(c, r=14):
    out.append(f'<circle cx="{c[0]:.1f}" cy="{c[1]:.1f}" r="{r}" fill="#000"/>')


def ell(c, rx, ry, a=0.0, n=16):
    return [np.array(c) + rot(np.array([rx * math.cos(t), ry * math.sin(t)]), a)
            for t in np.linspace(0, 2 * math.pi, n, endpoint=False)]


def mir(pts, cx=1275):
    return [(2 * cx - x, y) for x, y in pts]


# ------------------------------------------------------------------ elements
def leaf(base, tip, width, veins=3, sw=SW):
    b, t = np.array(base, float), np.array(tip, float)
    d = t - b
    L = np.linalg.norm(d)
    n = np.array([-d[1], d[0]]) / L
    pts = [b]
    for s in (0.25, 0.55, 0.82):
        pts.append(b + d * s + n * width / 2 * math.sin(math.pi * (s * 0.9 + 0.05)) * 1.05)
    pts.append(t)
    for s in (0.82, 0.55, 0.25):
        pts.append(b + d * s - n * width / 2 * math.sin(math.pi * (s * 0.9 + 0.05)) * 1.05)
    shape(pts, sw)
    line([b + d * 0.04, b + d * 0.5 + n * 4, b + d * 0.86])
    for k in range(veins):
        s = 0.25 + 0.5 * k / max(1, veins - 1)
        for sd in (1, -1):
            p = b + d * s
            line([p, p + d * 0.13 + n * sd * width * 0.30])


def flower(c, r, a0=0.0, petals=5, sw=SW):
    c = np.array(c, float)
    for i in range(petals):
        a = a0 + i * 2 * math.pi / petals
        pc = c + unit(a) * r * 0.55
        pts = ell(pc, r * 0.5, r * 0.42, a, 14)
        shape(pts, sw)
    circle(c, r * 0.24, sw)
    for i in range(petals):
        a = a0 + i * 2 * math.pi / petals
        line([c + unit(a) * r * 0.36, c + unit(a) * r * 0.56])


def butterfly(c, s):
    c = np.array(c, float)
    for sx in (1, -1):
        up = [c + np.array([sx * x, y]) * s for x, y in
              [(10, -10), (60, -110), (140, -150), (200, -120), (195, -50), (120, 0), (20, 0)]]
        lo = [c + np.array([sx * x, y]) * s for x, y in
              [(15, 5), (110, 20), (165, 80), (140, 150), (70, 150), (20, 70)]]
        shape(lo)
        shape(up)
        circle(c + np.array([sx * 130, -80]) * s, 32 * s, DW)
        circle(c + np.array([sx * 95, 80]) * s, 24 * s, DW)
    shape(ell(c + np.array([0, 20]) * s, 22 * s, 95 * s, 0, 14))
    for sx in (1, -1):
        line([c + np.array([sx * 6, -70]) * s, c + np.array([sx * 40, -150]) * s, c + np.array([sx * 75, -175]) * s], DW)
        dot(c + np.array([sx * 78, -178]) * s, 13)


def sparkle(c, r, sw=SW):
    c = np.array(c, float)
    pts = []
    for i in range(8):
        a = -math.pi / 2 + i * math.pi / 4
        rr = r if i % 2 == 0 else r * 0.22
        pts.append(c + unit(a) * rr)
    # concave star: sharp points, curved sides
    d = f"M{pts[0][0]:.1f} {pts[0][1]:.1f}"
    for i in range(0, 8, 2):
        p_in = pts[(i + 1) % 8]
        p_out = pts[(i + 2) % 8]
        d += f"Q{p_in[0]:.1f} {p_in[1]:.1f} {p_out[0]:.1f} {p_out[1]:.1f}"
    out.append(f'<path d="{d}Z" fill="#fff" stroke="#000" stroke-width="{sw}" stroke-linejoin="round"/>')


def seed_petal(c, r, a):
    c = np.array(c, float)
    pts = [c + rot(np.array(p), a) for p in [(-r, 0), (-r * 0.3, -r * 0.55), (r, 0), (-r * 0.3, r * 0.55)]]
    shape(pts, SW * 0.9)
    line([c + rot(np.array([-r * 0.55, 0]), a), c + rot(np.array([r * 0.55, 0]), a)])


# ------------------------------------------------------------------ page
def build(path):
    # ---------- background plants (left): two stems with daisies and leaves
    line([(430, 2560), (420, 2100), (450, 1600), (470, 1120), (470, 860)], SW)
    line([(330, 2560), (310, 2150), (300, 1500)], SW)
    for base, tip in [((440, 2240), (210, 2060)), ((448, 1920), (690, 1760)), ((452, 1500), (230, 1360)),
                      ((468, 1200), (700, 1050)), ((312, 1880), (150, 1700))]:
        leaf(base, tip, 150, veins=3)
    flower((470, 760), 150, 0.3)
    flower((300, 1430), 110, 0.6)
    # ---------- right side: leafy sprig behind
    line([(2140, 2650), (2160, 2200), (2120, 1850)], SW)
    for base, tip in [((2155, 2450), (2380, 2320)), ((2160, 2200), (1950, 2050)), ((2135, 1950), (2330, 1800))]:
        leaf(base, tip, 140, veins=3)
    leaf((2120, 1860), (2100, 1640), 120, veins=2)

    # ---------- stump
    trunk = [(835, 2380), (828, 2600), (812, 2790), (770, 2920), (1275, 2950), (1780, 2920), (1738, 2790),
             (1722, 2600), (1715, 2380), (1500, 2462), (1275, 2478), (1050, 2462)]
    shape(trunk)
    shape(ell((1275, 2380), 440, 96, 0, 32))
    shape(ell((1275, 2384), 320, 62, 0, 28), DW)
    line([(1150, 2380), (1275, 2368), (1390, 2386)], DW)
    for x, y0, y1 in [(930, 2520, 2700), (1050, 2560, 2660), (1180, 2600, 2820), (1330, 2560, 2700),
                      (1460, 2600, 2760), (1600, 2530, 2680), (1110, 2720, 2860), (1520, 2780, 2880)]:
        line([(x, y0), (x + 6, (y0 + y1) / 2), (x - 2, y1)])

    # ---------- bunny: tail, ears, body
    tc = np.array([1700, 2150])
    pts = [tc + unit(k * 2 * math.pi / 8 + 0.2) * 105 for k in range(8)]
    d = f"M{pts[0][0]:.1f} {pts[0][1]:.1f}"
    for k in range(8):
        q = pts[(k + 1) % 8]
        d += f"A48 48 0 0 1 {q[0]:.1f} {q[1]:.1f}"
    out.append(f'<path d="{d}Z" fill="#fff" stroke="#000" stroke-width="{SW}" stroke-linejoin="round"/>')
    out.append('<g transform="translate(1275 1564) scale(1.18) translate(-1275 -1424)">')
    ear_l = [(1120, 960), (1040, 780), (992, 580), (1006, 420), (1066, 366), (1132, 420), (1176, 600),
             (1214, 800), (1246, 930)]
    shape(ear_l)
    line([(1124, 860), (1068, 690), (1050, 530), (1074, 456), (1112, 520), (1146, 690), (1180, 850)])
    ear_r = [(1310, 930), (1350, 760), (1400, 580), (1470, 480), (1570, 470), (1660, 540), (1712, 660),
             (1690, 730), (1630, 690), (1560, 620), (1505, 630), (1478, 760), (1450, 945)]
    shape(ear_r)
    line([(1360, 860), (1395, 720), (1440, 600), (1500, 535), (1575, 530), (1640, 590), (1672, 650)])

    out.append('</g>')
    body = [(1060, 1380), (900, 1590), (845, 1900), (875, 2190), (985, 2362), (1275, 2412), (1565, 2362),
            (1675, 2190), (1705, 1900), (1650, 1590), (1490, 1380)]
    shape(body)
    # thigh curves
    line([(945, 2320), (925, 2170), (1000, 2050)], SW)
    line([(1605, 2320), (1625, 2170), (1550, 2050)], SW)
    # feet
    for cx in (1105, 1445):
        shape(ell((cx, 2348), 128, 72, 0, 18))
        for dx in (-38, 38):
            line([(cx + dx, 2290), (cx + dx * 1.05, 2318)])

    # ---------- head
    out.append('<g transform="translate(1275 1564) scale(1.18) translate(-1275 -1424)">')
    head_r = [(1275, 858), (1440, 882), (1560, 970), (1606, 1100), (1594, 1215), (1636, 1250), (1588, 1272),
              (1612, 1316), (1540, 1340), (1440, 1398)]
    head = head_r + [(1275, 1424)] + mir(head_r[::-1])[:-1]
    shape(head)
    for sx in (1, -1):
        cx = 1275 + sx * 118
        # sleeping eyes with a tiny lash
        line([(cx - 60, 1132), (cx - 32, 1158), (cx, 1166), (cx + 32, 1158), (cx + 60, 1132)], SW)
        line([(cx + sx * 54, 1142), (cx + sx * 80, 1160)], DW)
        # blush
        shape(ell((1275 + sx * 205, 1250), 46, 26, 0, 14), DW)
    out.append('<path d="M1243 1196 Q1275 1186 1307 1196 Q1306 1222 1275 1236 Q1244 1222 1243 1196Z" fill="#000"/>')
    line([(1275, 1232), (1275, 1262)], DW)
    line([(1275, 1262), (1248, 1286), (1218, 1270)], DW)
    line([(1275, 1262), (1302, 1286), (1332, 1270)], DW)

    out.append('</g>')
    # ---------- arms and strawberry
    for sx in (1, -1):
        arm = [(1275 - sx * 290, 1470), (1275 - sx * 200, 1500), (1275 - sx * 160, 1620), (1275 - sx * 160, 1720),
               (1275 - sx * 250, 1800), (1275 - sx * 330, 1700), (1275 - sx * 340, 1570)]
        shape(arm)
    berry_r = [(1275, 1584), (1400, 1556), (1492, 1600), (1512, 1710), (1470, 1850), (1380, 1965), (1310, 2028)]
    berry = berry_r + [(1275, 2040)] + mir(berry_r[::-1])[:-1]
    shape(berry)
    # seeds
    for row, (y, xs) in enumerate([(1680, (-150, -50, 50, 150)), (1780, (-180, -95, 0, 95, 180)),
                                   (1880, (-130, -40, 50, 135)), (1965, (-60, 40))]):
        for x in xs:
            c = np.array([1275 + x + (12 if row % 2 else 0), y])
            shape([c + (0, -18), c + (11, 4), c + (0, 16), c + (-11, 4)], DW)
    line([(1420, 1640), (1452, 1690), (1460, 1750)], DW)
    # calyx
    cal = []
    for k in range(10):
        a = math.pi * (1.0 + k / 9)
        rr = 120 if k % 2 == 0 else 50
        cal.append(np.array([1275, 1600]) + np.array([math.cos(a) * rr * 1.25, math.sin(a) * rr * 0.55 + 20]))
    cal += [(1390, 1632), (1275, 1650), (1160, 1632)]
    shape(cal)
    shape([(1262, 1570), (1256, 1530), (1268, 1496), (1296, 1484), (1296, 1530), (1290, 1570)], SW)
    # paws over the berry
    for sx in (1, -1):
        c = np.array([1275 - sx * 205, 1760])
        shape(ell(c, 78, 64, 0.15 * sx, 16))
        for dy in (-18, 16):
            line([c + (sx * 40, dy), c + (sx * 70, dy + 4)])

    # ---------- foreground leaves & flowers
    for base, tip, wd in [((900, 3030), (520, 2780), 190), ((1650, 3040), (2060, 2780), 190),
                          ((1000, 3080), (780, 3200), 150), ((1600, 3080), (1850, 3190), 150),
                          ((620, 2900), (260, 2860), 160), ((1950, 2950), (2330, 2980), 150)]:
        leaf(base, tip, wd, veins=3)
    flower((640, 2960), 200, 0.4)
    flower((1290, 3010), 220, -0.3)
    flower((1950, 2880), 170, 0.9)
    flower((330, 2690), 120, 0.2)

    # ---------- sparkles, dots, floating seeds, a little butterfly-free sky
    for c, r in [((640, 470), 85), ((2120, 1480), 75), ((1820, 300), 60), ((2300, 2540), 70), ((760, 1300), 55)]:
        sparkle(c, r)
    for c in [(900, 380), (2280, 1100), (700, 2240), (2380, 2160), (1900, 1250), (300, 1050), (1600, 380)]:
        dot(c)
    butterfly((1980, 900), 1.0)
    seed_petal((1930, 1380), 70, -0.6)
    seed_petal((860, 950), 65, 0.7)
    seed_petal((2250, 760), 60, 0.3)

    svg = [f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">',
           '<title>Sleepy Bunny with Strawberry</title>', f'<rect width="{W}" height="{H}" fill="#fff"/>']
    svg += out + ['</svg>']
    open(path, "w").write("\n".join(svg))


if __name__ == "__main__":
    build(sys.argv[1] if len(sys.argv) > 1 else "bunny.svg")
