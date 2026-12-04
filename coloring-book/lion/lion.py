"""
lion.py - the lion: hand-placed facial anatomy in a local face coordinate
system, a four-layer mane of individually shaped locks, body, paws, tail.
"""
import math
import numpy as np
from ink import (A, rot, unit, wrap, smoothstep, sample, resample, normals, arclen01, emit,
                 shape, fill_only, line, ink, dot, circle, ellipse_pts, bez_d, f,
                 OUTER, MED, FINE)

E = np.array([1000.0, 1400.0])     # point between the eyes
S = 0.95                           # face scale


def F(p):
    p = np.asarray(p, float)
    return E + S * p


def FL(pts):
    return [F(p) for p in pts]


def mirror(pts):
    return [(-x, y) for x, y in pts]


# ================================================================ mane locks
def point_in_poly(p, poly):
    x, y = p
    inside = False
    n = len(poly)
    for i in range(n):
        x1, y1 = poly[i]
        x2, y2 = poly[(i + 1) % n]
        if (y1 > y) != (y2 > y):
            if x < (x2 - x1) * (y - y1) / (y2 - y1 + 1e-12) + x1:
                inside = not inside
    return inside


def lock_spine(root, heading, length, bend, curl, wave=0.0, n=60):
    p = A(root)
    h = heading
    ds = length / n
    pts = []
    for i in range(n + 1):
        t = i / n
        pts.append(p.copy())
        k = bend / length + (curl / length) * 3.2 * smoothstep(0.58, 1.0, t) \
            + wave / length * math.sin(t * 2 * math.pi) * 2
        h += k * ds
        p = p + unit(h) * ds
    return np.array(pts)


def lock(root, heading, length, width, bend, curl, rng, sw=MED, strands=2, wave=0.0,
         avoid=(), draw=True, strand_w=FINE * 0.95, fork=False):
    # shorten if the lock would intrude into a protected zone
    for _ in range(12):
        P = lock_spine(root, heading, length, bend, curl, wave)
        bad = any(point_in_poly(P[i], z) for z in avoid for i in range(len(P) // 4, len(P), 3))
        if not bad:
            break
        length *= 0.86
        curl *= 1.08
    P = resample(P, 3)
    t, L = arclen01(P)
    Nn, T = normals(P)
    w = width * (1 - t ** 2.0) ** 1.05 * (1 - 0.12 * t)
    w = np.maximum(w, 0.6)
    left = P + Nn * (w / 2)[:, None]
    right = P - Nn * (w / 2)[:, None]
    # rounded root cap
    a0 = math.atan2(-Nn[0][1], -Nn[0][0])
    cap = [P[0] + (w[0] / 2) * unit(a0 - k * math.pi / 6) for k in range(1, 6)]
    outline = list(left) + list(right[::-1]) + cap
    if not draw:
        return P, w
    shape(outline, sw=sw, dense=True, step=7)
    # inner flowing strands
    offs = {1: [0.0], 2: [-0.32, 0.30], 3: [-0.45, 0.02, 0.42]}[strands]
    for j, o in enumerate(offs):
        t0 = 0.10 + rng.uniform(0, 0.10)
        t1 = rng.uniform(0.62, 0.86) - abs(o) * 0.18
        idx = (t >= t0) & (t <= t1)
        if idx.sum() < 4:
            continue
        sp = P[idx] + Nn[idx] * (w[idx] * o * 0.5)[:, None]
        ink(sp, w=strand_w, taper=(0.25, 0.5), tmin=0.12, raw=True, phase=rng.uniform(0, 6))
    return P, w


def mane_layer(rng, n, c, rx, ry_top, ry_bot, Lfn, Wd, sw, strands, a_from=-math.pi, a_to=math.pi,
               curl_lo=1.4, curl_hi=2.9, bend_amt=0.55, avoid=(), skip=None, jit=0.35):
    items = []
    for i in range(n):
        th = a_from + (a_to - a_from) * (i + 0.5) / n + rng.uniform(-jit, jit) * (a_to - a_from) / n
        if skip and skip(th):
            continue
        ry = ry_top if math.sin(th) < 0 else ry_bot
        root = F(A(c) + np.array([rx * math.cos(th), ry * math.sin(th)]))
        heading = math.atan2(math.sin(th) / ry, math.cos(th) / rx) + rng.uniform(-0.14, 0.14)
        diff = wrap(math.pi / 2 - heading)
        sg = 1 if diff > 0 else -1
        if abs(math.cos(heading)) < 0.25 and math.sin(heading) > 0:   # hanging straight down
            sg = 1 if math.cos(th) > 0 else -1
            sg = sg if rng.random() > 0.35 else -sg
        bend = sg * min(1.0, abs(diff) / (math.pi / 2)) * bend_amt * rng.uniform(0.6, 1.25)
        curl = sg * rng.uniform(curl_lo, curl_hi)
        if rng.random() < 0.22:
            curl = -curl * 0.8
        L = Lfn(th) * rng.uniform(0.88, 1.12) * S
        W = Wd * rng.uniform(0.85, 1.15) * S
        wave = rng.uniform(-0.6, 0.6) if rng.random() < 0.4 else 0.0
        st = strands if rng.random() > 0.3 else max(1, strands - 1)
        items.append((math.sin(th), root, heading, L, W, bend, curl, wave, st))
    # hair from above lies over hair below: draw lower locks first
    items.sort(key=lambda it: -it[0])
    for _, root, heading, L, W, bend, curl, wave, st in items:
        lock(root, heading, L, W, bend, curl, rng, sw=sw, strands=st, wave=wave, avoid=avoid)


# ================================================================ face data
FACE_R = [(0, -184), (58, -182), (112, -168), (160, -138), (198, -92), (222, -28), (232, 42),
          (228, 112), (210, 178), (178, 238), (134, 292), (82, 334), (30, 356)]
FACE = FACE_R + [(0, 362)] + mirror(FACE_R[::-1])[:-1]

EAR = [(102, -150), (112, -212), (148, -256), (200, -264), (238, -232), (248, -176), (228, -112)]
EAR_IN = [(128, -158), (138, -212), (172, -240), (212, -230), (226, -186), (212, -136)]

EYE = [(40, 12), (52, -8), (76, -22), (102, -23), (119, -15), (128, -5), (113, 9), (88, 17), (62, 18), (46, 15)]

NOSE_R = [(0, 145), (30, 146), (57, 151), (68, 160), (66, 176), (55, 190), (40, 198), (22, 203), (10, 208)]
NOSE = NOSE_R + [(0, 216)] + mirror(NOSE_R[::-1])[:-1]


def draw_ears(rng):
    for sd in (1, -1):
        e = [(sd * x, y) for x, y in EAR]
        # close the base deep inside the face (covered later)
        base = [(sd * 150, -90), (sd * 100, -110)]
        shape(FL(e + base), sw=MED * 1.15)
        ei = [(sd * x, y) for x, y in EAR_IN]
        ink(FL(ei), w=MED * 0.9, taper=(0.15, 0.25))
        for k, (x0, y0, x1, y1) in enumerate([(150, -148, 160, -205), (172, -146, 186, -210),
                                              (194, -140, 204, -196), (163, -150, 150, -190)]):
            ink(FL([(sd * x0, y0), (sd * (x0 + x1) / 2 + sd * 3, (y0 + y1) / 2), (sd * x1, y1)]),
                w=FINE, taper=(0.2, 0.7), tmin=0.1)


def draw_face_fill():
    shape(FL(FACE), sw=MED * 1.1)


def draw_features(rng):
    # ---------------------------------------------------------------- eyes
    for sd in (1, -1):
        eye = [(sd * x, y) for x, y in EYE]
        cid = f"eye{'R' if sd > 0 else 'L'}"
        emit(f'<clipPath id="{cid}"><path d="{bez_d(FL(eye), True)}"/></clipPath>')
        shape(FL(eye), sw=MED * 0.9)
        ic = F((sd * 85, 0))
        emit(f'<g clip-path="url(#{cid})">')
        circle(ic, 25.5 * S, sw=FINE * 1.2)
        for k in range(14):
            a = k * 2 * math.pi / 14 + 0.2
            ink([ic + unit(a) * 12.5 * S, ic + unit(a + 0.08) * 22 * S], w=FINE * 0.6, taper=(0.2, 0.5), tmin=0.3)
        dot(ic + np.array([0, 1.5]) * S, 10.0 * S)
        dot(ic + np.array([sd * 4.5, -5.5]) * S, 4.2 * S, fill="#fff")
        emit('</g>')
        # heavy upper lid / lash line, tear mark, outer flick
        ink(FL([(sd * 40, 12), (sd * 52, -8), (sd * 76, -22), (sd * 102, -23), (sd * 119, -15), (sd * 129, -5)]),
            w=MED * 1.35, taper=(0.15, 0.3), tmin=0.35)
        ink(FL([(sd * 46, 16), (sd * 62, 19), (sd * 88, 18), (sd * 113, 10), (sd * 128, -4)]),
            w=MED * 0.75, taper=(0.3, 0.3), tmin=0.3)
        ink(FL([(sd * 129, -5), (sd * 140, -9), (sd * 152, -10)]), w=MED * 0.8, taper=(0.0, 0.9), tmin=0.1)
        ink(FL([(sd * 41, 15), (sd * 44, 36), (sd * 52, 60), (sd * 62, 80)]), w=MED * 0.95, taper=(0.1, 0.8), tmin=0.1)
        # lid crease and the pale under-eye patch
        ink(FL([(sd * 56, -30), (sd * 84, -38), (sd * 114, -33), (sd * 134, -19)]), w=FINE, taper=(0.3, 0.4))
        ink(FL([(sd * 60, 30), (sd * 88, 37), (sd * 116, 30), (sd * 138, 14), (sd * 150, 0)]), w=FINE, taper=(0.3, 0.4))
        # brow ridge with short brow tufts
        ink(FL([(sd * 30, -44), (sd * 64, -58), (sd * 104, -57), (sd * 142, -42), (sd * 166, -20)]),
            w=MED * 0.95, taper=(0.25, 0.45), tmin=0.15)
        for x0, y0, x1, y1 in [(70, -62, 78, -84), (96, -62, 108, -86), (122, -55, 138, -76), (146, -44, 166, -60)]:
            ink(FL([(sd * x0, y0), (sd * x1, y1)]), w=FINE * 0.9, taper=(0.1, 0.8), tmin=0.1)
        # nose bridge
        ink(FL([(sd * 22, 34), (sd * 26, 72), (sd * 36, 112), (sd * 52, 142)]), w=MED * 0.8, taper=(0.35, 0.2))
        ink(FL([(sd * 62, 88), (sd * 72, 118), (sd * 80, 140)]), w=FINE, taper=(0.4, 0.4))
        # muzzle (whisker pad) contour
        ink(FL([(sd * 68, 164), (sd * 100, 178), (sd * 128, 208), (sd * 138, 244), (sd * 128, 266)]),
            w=MED * 0.9, taper=(0.15, 0.35))
        # cheek fur strokes
        for x0, y0, x1, y1 in [(172, 60, 204, 96), (162, 112, 196, 146), (150, 160, 182, 194), (190, 14, 214, 46),
                               (176, -2, 196, 26), (148, 98, 168, 124)]:
            ink(FL([(sd * x0, y0), (sd * (x0 + x1) / 2 + sd * 4, (y0 + y1) / 2), (sd * x1, y1)]),
                w=FINE, taper=(0.15, 0.8), tmin=0.1)
        # forehead fur
        for x0, y0, x1, y1 in [(40, -100, 46, -150), (70, -96, 84, -146), (100, -92, 120, -136),
                               (128, -84, 152, -120), (20, -104, 20, -160)]:
            ink(FL([(sd * x0, y0), (sd * (x0 + x1) / 2 + sd * 2, (y0 + y1) / 2), (sd * x1, y1)]),
                w=FINE, taper=(0.1, 0.8), tmin=0.1)
        # frown furrow between brows
        ink(FL([(sd * 10, -30), (sd * 13, -55), (sd * 12, -84)]), w=FINE, taper=(0.4, 0.4))
        # whisker spots
        for row, (yy, xs) in enumerate([(196, (74, 90, 106)), (216, (64, 82, 100, 116)), (237, (72, 90, 108, 124))]):
            for x in xs:
                dot(F((sd * x, yy + 0.06 * x)), 3.6 * S)
        # chin / lip-corner fur
        ink(FL([(sd * 100, 285), (sd * 112, 300), (sd * 118, 318)]), w=FINE, taper=(0.1, 0.8))

    # ---------------------------------------------------------------- nose & mouth
    shape(FL(NOSE), sw=MED * 1.25)
    for sd in (1, -1):
        nos = [(sd * 58, 174), (sd * 52, 186), (sd * 40, 194), (sd * 26, 197), (sd * 20, 194),
               (sd * 32, 189), (sd * 46, 180)]
        shape(FL(nos), sw=FINE * 0.8, fill="#000")
        ink(FL([(sd * 14, 160), (sd * 34, 158), (sd * 50, 163)]), w=FINE * 0.8, taper=(0.4, 0.4))
    ink(FL([(0, 216), (0, 228), (0, 242)]), w=MED * 1.1, taper=(0.0, 0.2), tmin=0.6)
    for sd in (1, -1):
        ink(FL([(0, 241), (sd * 14, 254), (sd * 36, 266), (sd * 64, 270), (sd * 92, 262), (sd * 114, 247)]),
            w=MED * 1.15, taper=(0.04, 0.35), tmin=0.4)
    # mouth / lower lip and chin
    mouth = [(-58, 270), (-34, 284), (0, 291), (34, 284), (58, 270), (36, 276), (0, 279), (-36, 276)]
    ink(FL([(-62, 268), (-36, 284), (0, 290), (36, 284), (62, 268)]), w=MED * 0.9, taper=(0.3, 0.3))
    ink(FL([(-72, 276), (-62, 302), (-36, 324), (0, 334), (36, 324), (62, 302), (72, 276)]), w=MED * 0.85,
        taper=(0.25, 0.25))
    for x in (-26, 0, 26):
        ink(FL([(x, 300), (x * 1.1, 316)]), w=FINE * 0.8, taper=(0.3, 0.6))


def draw_whiskers(rng):
    for sd in (1, -1):
        for k, (x0, y0, x1, y1, bend) in enumerate([
                (108, 200, 360, 150, -18), (116, 214, 392, 196, -10), (120, 228, 404, 246, 4),
                (122, 242, 386, 296, 14), (114, 252, 350, 330, 20), (96, 204, 300, 120, -24)]):
            mid = ((x0 + x1) / 2, (y0 + y1) / 2 + bend)
            ink(FL([(sd * x0, y0), (sd * mid[0], mid[1]), (sd * x1, y1)]), w=FINE * 1.25, taper=(0.06, 0.85),
                tmin=0.08, halo=9)
    # brow whiskers
    for sd in (1, -1):
        ink(FL([(sd * 120, -58), (sd * 180, -110), (sd * 236, -136)]), w=FINE, taper=(0.06, 0.85), tmin=0.08, halo=8)
        ink(FL([(sd * 110, -62), (sd * 150, -128), (sd * 178, -170)]), w=FINE, taper=(0.06, 0.85), tmin=0.08, halo=8)


# ================================================================ body
BODY = [(1400, 1480), (1560, 1490), (1720, 1515), (1880, 1540), (2010, 1572), (2120, 1630), (2196, 1730),
        (2232, 1850), (2226, 1980), (2186, 2100), (2120, 2196), (1900, 2204), (1600, 2206), (1350, 2205),
        (1200, 2180), (1150, 1800), (1250, 1560)]


def draw_body(rng):
    shape(BODY, sw=OUTER)
    # back fur & shoulder/haunch structure
    # haunch: thigh contour sweeping down to the knee
    ink([(2040, 1590), (1930, 1650), (1850, 1760), (1828, 1890), (1858, 2010), (1930, 2092)], w=MED * 1.15,
        taper=(0.2, 0.25))
    ink([(2120, 1700), (2060, 1790), (2040, 1900)], w=FINE * 1.1, taper=(0.3, 0.6))
    ink([(1960, 1730), (1915, 1820), (1905, 1900)], w=FINE, taper=(0.3, 0.6))
    # ribcage / flank
    ink([(1700, 1600), (1660, 1720), (1665, 1840)], w=FINE * 1.1, taper=(0.4, 0.5))
    # belly fringe
    for x in range(1560, 1760, 34):
        ink([(x, 2160), (x - 10, 2185), (x - 24, 2200)], w=FINE, taper=(0.2, 0.8), tmin=0.1)
    # back ridge fur flicks
    for x, y in [(1640, 1500), (1760, 1520), (1860, 1536), (1990, 1566), (2110, 1622)]:
        ink([(x, y + 8), (x + 22, y + 28)], w=FINE, taper=(0.2, 0.8), tmin=0.1)
    # hind foot lying forward
    hf = [(2160, 2196), (2140, 2128), (2060, 2110), (1940, 2112), (1830, 2118), (1760, 2124), (1718, 2140),
          (1706, 2168), (1716, 2194), (1760, 2206), (1960, 2208)]
    shape(hf, sw=MED * 1.2)
    for x in (1752, 1790):
        ink([(x, 2128), (x - 8, 2160), (x - 4, 2196)], w=FINE * 1.1, taper=(0.15, 0.3))
    ink([(2070, 2120), (2010, 2150), (1900, 2160)], w=FINE, taper=(0.3, 0.6))


def draw_tail(rng):
    spine = [(2205, 1900), (2262, 2010), (2300, 2140), (2312, 2280), (2292, 2400), (2250, 2490), (2190, 2546)]
    P = resample(sample(spine, step=3), 4)
    Nn, T = normals(P)
    u, L = arclen01(P)
    w = 34 - 10 * u
    shape(list(P + Nn * w[:, None]) + list((P - Nn * w[:, None])[::-1]), sw=MED * 1.2, dense=True, step=8)
    for k in range(4, len(P) - 20, 26):
        ink([P[k] + Nn[k] * w[k] * 0.4, P[k + 8] + Nn[k + 8] * w[k + 8] * 0.1], w=FINE, taper=(0.2, 0.8), tmin=0.1)
    # tuft – a small bouquet of locks
    end = P[-1]
    hd = math.atan2(T[-1][1], T[-1][0])
    for k, (da, L, W) in enumerate([(-0.9, 100, 40), (0.7, 96, 38), (-0.35, 125, 46), (0.25, 120, 46), (0.0, 140, 50)]):
        lock(end - unit(hd) * 20, hd + da, L, W, bend=0.2 * (1 if da >= 0 else -1),
             curl=1.6 * (1 if da >= 0 else -1), rng=rng, sw=MED, strands=1)


# ================================================================ paws
def paw(cb, w, h, elbow_l, elbow_r, rng, sw=OUTER * 0.95):
    """Front paw seen from the front: four toe lobes along the bottom."""
    cb = A(cb)
    x0 = cb[0] - w / 2
    top_y = cb[1] - h
    lobe_r = w / 8
    lobes = []
    for i in range(4):
        cx = x0 + w * (i + 0.5) / 4
        cy = cb[1] - lobe_r * (0.95 if i in (1, 2) else 1.25)
        lobes.append((cx, cy))
    pts = [A(elbow_l), (x0 + 10, top_y + h * 0.25), (x0 - 2, cb[1] - lobe_r * 2.0)]
    for i, (cx, cy) in enumerate(lobes):
        rr = lobe_r * (1.02 if i in (1, 2) else 0.95)
        for a in np.linspace(math.pi * 0.98, 0.02 * math.pi, 7):
            pts.append((cx - rr * math.cos(a), cy + rr * math.sin(a) * 1.05))
        if i < 3:
            pts.append(((cx + lobes[i + 1][0]) / 2, cb[1] - lobe_r * 1.0))
    pts += [(x0 + w + 2, cb[1] - lobe_r * 2.0), (x0 + w - 6, top_y + h * 0.25), A(elbow_r)]
    shape(pts, sw=sw, dense=True, step=6)
    # toe separations
    for i in range(3):
        mx = (lobes[i][0] + lobes[i + 1][0]) / 2
        ink([(mx, cb[1] - lobe_r * 1.0), (mx + 1, cb[1] - lobe_r * 1.9), (mx + 4, cb[1] - lobe_r * 2.6)],
            w=MED * 0.85, taper=(0.05, 0.8), tmin=0.12)
    # knuckle fur arc
    ink([(x0 + 18, cb[1] - lobe_r * 2.6), (cb[0], cb[1] - lobe_r * 3.25), (x0 + w - 18, cb[1] - lobe_r * 2.6)],
        w=FINE, taper=(0.3, 0.3))
    for k in range(5):
        x = x0 + w * (0.15 + 0.17 * k)
        ink([(x, top_y + h * 0.15), (x + 8, top_y + h * 0.32)], w=FINE * 0.9, taper=(0.2, 0.8), tmin=0.1)


def draw_paws(rng):
    # far (lion's left) paw, then near paw; elbows tuck under the mane
    paw((1212, 2198), 204, 120, (1120, 1950), (1345, 1965), rng)
    paw((792, 2206), 218, 126, (690, 1965), (930, 1950), rng)


PAW_ZONES = [
    [(665, 2092), (915, 2092), (915, 2240), (665, 2240)],
    [(1095, 2090), (1330, 2090), (1330, 2240), (1095, 2240)],
]


# ================================================================ assemble
def draw_lion(rng):
    emit('<g id="lion-tail">')
    draw_tail(rng)
    emit('</g><g id="lion-body">')
    draw_body(rng)
    emit('</g><g id="lion-paws">')
    draw_paws(rng)
    emit('</g><g id="lion-mane">')
    # base so gaps deep inside the mane never show the body behind
    fill_only(ellipse_pts(F((0, 110)), 520 * S, 500 * S, 0, 40))
    zones = PAW_ZONES
    # outer layer – longest, most expressive locks
    mane_layer(rng, 28, (0, 105), 330, 345, 300,
               lambda th: 345 + 90 * abs(math.cos(th)) ** 1.5 + (30 if math.sin(th) > 0 else 0),
               152, OUTER * 0.95, 3, avoid=zones, curl_lo=2.0, curl_hi=3.6, bend_amt=1.0)
    mane_layer(rng, 30, (0, 105), 275, 295, 268,
               lambda th: 258 + 60 * abs(math.cos(th)), 126, MED * 1.15, 2, avoid=zones,
               curl_lo=1.8, curl_hi=3.2, bend_amt=0.9)
    mane_layer(rng, 30, (0, 96), 214, 240, 246,
               lambda th: 172 + 40 * abs(math.cos(th)), 94, MED, 2, avoid=zones, curl_lo=1.4, curl_hi=2.6,
               bend_amt=0.8)
    emit('</g><g id="lion-head">')
    draw_ears(rng)
    draw_face_fill()
    # cheek ruff, chin beard, crown tufts drawn over the face edge
    for sd in (1, -1):
        for k, a in enumerate(np.linspace(-0.42, 0.66, 6)):
            th = a if sd > 0 else math.pi - a
            root = F((0, 95)) + np.array([206 * math.cos(th), 238 * math.sin(th)]) * S
            hd = th + sd * 0.35
            lock(root, hd, (118 + 14 * math.sin(k * 1.7)) * S, 60 * S, bend=sd * 0.45, curl=sd * 1.9, rng=rng,
                 sw=MED * 0.95, strands=2)
    for x, hd, L in [(-58, 1.95, 108), (58, 1.19, 108), (-22, 1.68, 128), (22, 1.46, 128)]:
        lock(F((x, 362)), hd, L * S, 54 * S, bend=0.25 if x > 0 else -0.25, curl=1.5 if x > 0 else -1.5,
             rng=rng, sw=MED * 0.95, strands=1)
    for x in (-96, -48, 0, 48, 96):
        sg = 1 if x > 0 else (-1 if x < 0 else 1)
        hd = -math.pi / 2 + x / 96 * 0.55 - (0.25 if x == 0 else 0)
        lock(F((x, -166 + abs(x) * 0.1)), hd, (84 + 10 * math.cos(x / 30)) * S, 46 * S,
             bend=sg * 0.7, curl=sg * 2.3, rng=rng, sw=MED * 0.95, strands=1)
    draw_features(rng)
    draw_whiskers(rng)
    emit('</g>')
