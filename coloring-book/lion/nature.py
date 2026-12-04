"""
nature.py - botanical and natural elements built on ink.py.

Each element is drawn back-to-front with white-filled silhouettes so that
nearer parts cleanly occlude farther ones (no tangled overlapping lines).
"""
import math
import numpy as np
from ink import (A, rot, unit, wrap, smoothstep, sample, resample, normals, arclen01,
                 shape, fill_only, line, ink, dot, circle, ellipse_pts, emit,
                 OUTER, MED, FINE)


# ======================================================================= leaves
def _profile(kind, t):
    if kind == "lance":
        f = np.sin(np.pi * t) ** 0.85 * (1 - 0.30 * t)
    elif kind == "ovate":
        f = t ** 0.42 * (1 - t) ** 0.80
    elif kind == "oblong":
        f = np.clip(1 - np.abs(2 * t - 1) ** 5, 0, 1) ** 0.55
    elif kind == "cordate":
        f = np.sin(np.pi * (0.16 + 0.84 * t)) ** 0.75 * (1 - 0.15 * t)
    elif kind == "banana":
        f = np.sin(np.pi * np.clip(t, 0, 1)) ** 0.45 * (1 - 0.25 * t ** 3)
    elif kind == "elliptic":
        f = np.sin(np.pi * t) ** 0.7
    elif kind == "blade":      # grass / iris
        f = (1 - t) ** 0.9 * smoothstep(0, 0.05, t) ** 0.3
    else:
        raise ValueError(kind)
    return f / f.max()


def leaf(base, tip, width, bend=0.1, kind="lance", veins=7, rng=None, sw=MED, vsw=FINE,
         mid="double", slits=(), holes=(), asym=0.06, petiole=0.0, pet_bend=0.0,
         vein_lean=0.10, vein_reach=0.80, pattern=None, wave=0.0, midw=None, s_bend=0.0,
         draw_veins=True):
    """General botanical leaf along a curved midrib.
    slits: list of (t, side, depth, gap) – notches (monstera splits, banana tears)
    holes: list of (t, side, frac, size)   – monstera fenestrations
    """
    rng = rng or np.random.default_rng(1)
    base, tip = A(base), A(tip)
    ax = tip - base
    L = np.linalg.norm(ax)
    d = ax / L
    n = np.array([-d[1], d[0]])
    c1 = base + ax * 0.33 + n * bend * L * 1.2 + n * s_bend * L
    c2 = base + ax * 0.66 + n * bend * L * 1.2 - n * s_bend * L
    t = np.linspace(0, 1, 160)[:, None]
    M = (1 - t) ** 3 * base + 3 * (1 - t) ** 2 * t * c1 + 3 * (1 - t) * t ** 2 * c2 + t ** 3 * tip
    t = t[:, 0]
    Nn, T = normals(M)
    prof = _profile(kind, t)
    hw = width / 2 * prof
    midw = midw if midw is not None else max(2.5, width * 0.022)

    def side_margin(sd):
        k = 1 + sd * asym * np.sin(np.pi * t)
        wv = 1 + wave * np.sin(t * 9 * np.pi + (0.7 if sd > 0 else 2.1)) * np.sin(np.pi * t)
        return M + sd * Nn * (hw * k * wv)[:, None]

    def Mt(tt):
        i = np.clip(tt, 0, 1) * (len(t) - 1)
        i0 = int(math.floor(i))
        i1 = min(i0 + 1, len(t) - 1)
        fr = i - i0
        return M[i0] * (1 - fr) + M[i1] * fr, Nn[i0] * (1 - fr) + Nn[i1] * fr, \
            hw[i0] * (1 - fr) + hw[i1] * fr

    margins = {}
    for sd in (1, -1):
        mg = side_margin(sd)
        sl = sorted(s[0] for s in slits if s[1] == sd)
        if sl:
            edges = [0.0] + sl + [1.0]
            fac = np.ones_like(t)
            for a_, b_ in zip(edges[:-1], edges[1:]):
                m_ = (t >= a_) & (t <= b_)
                x_ = (t[m_] - a_) / (b_ - a_)
                g_ = 0.90 + 0.14 * np.sin(np.pi * x_) ** 0.5
                if a_ == 0.0:
                    g_ = np.where(x_ > 0.5, g_, 1.04)
                fac[m_] = g_
            mg = M + sd * Nn * ((mg - M) * sd / Nn).mean(axis=1, keepdims=True).clip(0) * fac[:, None]
        pts = [mg[i] for i in range(len(t))]
        tt = list(t)
        for (ts, side, depth, gap) in sorted(slits, key=lambda s: -s[0]):
            if side != sd:
                continue
            lo, hi = ts - gap / 2, ts + gap / 2
            keep = [(p, x) for p, x in zip(pts, tt) if x < lo or x > hi]
            before = [k for k in keep if k[1] < lo]
            after = [k for k in keep if k[1] > hi]
            m0, n0, h0 = Mt(ts - 0.045)
            bottom = m0 + sd * n0 * h0 * (1 - depth)
            m1, n1, h1 = Mt(ts - 0.045 - gap * 0.25)
            m2, n2, h2 = Mt(ts - 0.045 + gap * 0.25)
            ba = m1 + sd * n1 * h1 * (1 - depth) * 1.08 + sd * n1 * 2
            bb = m2 + sd * n2 * h2 * (1 - depth) * 1.08 + sd * n2 * 2
            ins = [(ba, ts), (bottom, ts), (bb, ts)]
            merged = before + ins + after
            pts = [p for p, _ in merged]
            tt = [x for _, x in merged]
        margins[sd] = pts

    outline = margins[1] + margins[-1][::-1]
    # petiole first (beneath blade)
    if petiole > 0:
        pb = base - d * petiole + n * pet_bend * petiole
        pc = (base + pb) / 2 + n * pet_bend * petiole * 0.5
        sp = sample([base + d * 10, pc, pb], step=4)
        sp = resample(sp, 6)
        pn, _ = normals(sp)
        wpet = np.linspace(width * 0.055 + 3, width * 0.035 + 3, len(sp))
        strip = list(sp + pn * wpet[:, None]) + list((sp - pn * wpet[:, None])[::-1])
        shape(strip, sw=sw * 0.8, dense=True, step=7)
        ink(sample([base - d * petiole * 0.1, pc, pb], step=3), w=vsw * 0.8, taper=(0.3, 0.3))
    shape(outline, sw=sw, dense=True, step=8)

    # holes
    for (th, side, frac, size) in holes:
        m0, n0, h0 = Mt(th)
        c = m0 + side * n0 * h0 * frac
        ang = math.atan2(n0[1] * side, n0[0] * side) + side * 0.5
        rx, ry = size, size * 0.42
        shape(ellipse_pts(c, rx, ry, ang + 0.35 * side, 14, 0.12, rng), sw=sw * 0.75)

    # midrib
    tm = 0.92 if kind != "oblong" else 0.96
    k_end = int(tm * (len(t) - 1))
    if mid == "double":
        for sd in (1, -1):
            pts = M[:k_end] + sd * Nn[:k_end] * (midw * (1 - 0.7 * t[:k_end] / tm))[:, None]
            ink(pts[::3], w=vsw * 1.15, taper=(0.02, 0.35), raw=False)
    elif mid == "single":
        ink(M[:k_end][::3], w=vsw * 1.4, taper=(0.05, 0.45))

    # veins
    if veins and draw_veins:
        for sd in (1, -1):
            sl = sorted([s[0] for s in slits if s[1] == sd])
            if sl:
                edges = [0.0] + sl + [1.0]
                vts = []
                for a, b in zip(edges[:-1], edges[1:]):
                    if b - a > 0.05:
                        vts.append((a + b) / 2 - vein_lean * 0.6)
            else:
                vts = list(np.linspace(0.08, 0.86, veins) + rng.uniform(-0.012, 0.012, veins))
                vts = [v + (0.5 / veins) * 0.35 * (sd > 0) for v in vts]
            for v in vts:
                if v < 0.03 or v + vein_lean > 0.97:
                    continue
                ma, na, ha = Mt(v)
                mb, nb, hb = Mt(v + vein_lean * 0.45)
                mc, nc, hc = Mt(v + vein_lean)
                p0 = ma + sd * na * (midw + 1.5)
                p1 = mb + sd * nb * hb * vein_reach * 0.5
                p2 = mc + sd * nc * hc * vein_reach
                ink([p0, p1, p2], w=vsw, taper=(0.12, 0.55), tmin=0.12)
                if pattern == "calathea":
                    pass

    # decorative pattern (calathea-like feathering) – closed coloring cells
    if pattern == "calathea":
        for sd in (1, -1):
            for i, v in enumerate(np.linspace(0.12, 0.82, 7)):
                if i % 2:
                    continue
                pts = []
                for fr in np.linspace(0.0, 1.0, 7):
                    m, nn, h = Mt(v + 0.06 * fr)
                    pts.append(m + sd * nn * (midw + 4 + h * 0.62 * fr))
                back = []
                for fr in np.linspace(1.0, 0.0, 7):
                    m, nn, h = Mt(v + 0.06 * fr + 0.035 * math.sin(math.pi * fr))
                    back.append(m + sd * nn * (midw + 4 + h * 0.62 * fr))
                shape(pts + back[1:-1], sw=vsw)
    return M, Nn, hw


# ======================================================================== fern
def fern(pts, size, n=16, rng=None, angle=1.05, sw=MED * 0.8, vsw=FINE, tip_curl=0.0,
         start=0.04, min_frac=0.12):
    rng = rng or np.random.default_rng(2)
    R = resample(sample(pts, step=3), 3)
    u, L = arclen01(R)
    Nn, T = normals(R)
    items = []
    for i in range(n):
        for sd in (1, -1):
            ui = start + (0.93 - start) * (i + (0.5 if sd < 0 else 0)) / n
            k = int(ui * (len(R) - 1))
            sz = size * ((1 - ui) ** 0.75 * 0.85 + min_frac) * (0.55 + 0.45 * smoothstep(0, 0.2, ui))
            sz *= rng.uniform(0.92, 1.06)
            dirv = rot(T[k], sd * angle * rng.uniform(0.92, 1.05))
            # pinnae sweep slightly toward the tip
            p = R[k]
            items.append((p, p + dirv * sz, sz, sd))
    for (p, tp, sz, sd) in items[::-1]:
        lobed_leaflet(p, tp, sz * 0.30, rng, sw=sw * 0.75, vsw=vsw * 0.8, bend=-sd * 0.10)
    ink(R[::2], w=sw * 1.25, taper=(0.02, 0.6), tmin=0.25)


def lobed_leaflet(base, tip, width, rng, sw=FINE * 1.3, vsw=FINE * 0.8, bend=0.0, lobes=None):
    base, tip = A(base), A(tip)
    ax = tip - base
    L = np.linalg.norm(ax)
    if L < 6:
        return
    d = ax / L
    n = np.array([-d[1], d[0]])
    lobes = lobes or max(0, int(L / 26))
    ts = np.linspace(0, 1, 60)
    pts_l, pts_r = [], []
    for tt in ts:
        m = base + ax * tt + n * bend * L * math.sin(math.pi * tt)
        h = width / 2 * math.sin(math.pi * min(1, tt * 1.05)) ** 0.7 * (1 - 0.35 * tt)
        if lobes:
            h *= 1 + 0.16 * abs(math.sin(math.pi * tt * lobes))
        pts_l.append(m + n * h)
        pts_r.append(m - n * h)
    shape(pts_l + pts_r[::-1], sw=sw, dense=True, step=5)
    if L > 40:
        mpts = [base + ax * tt + n * bend * L * math.sin(math.pi * tt) for tt in np.linspace(0.05, 0.8, 6)]
        ink(mpts, w=vsw, taper=(0.1, 0.6))


def fiddlehead(c, r, a0, turns=1.6, sw=MED * 0.8, stem=None, rng=None):
    """Unfurling fern crozier: spiral rachis with tiny rolled pinnae."""
    pts = []
    for i in range(80):
        tt = i / 79
        ang = a0 + tt * turns * 2 * math.pi
        rr = r * (1 - 0.82 * tt)
        pts.append(A(c) + rr * unit(ang))
    if stem is not None:
        pts = list(stem) + pts
    P = resample(sample(pts, step=2), 2.5)
    Nn, T = normals(P)
    u, L = arclen01(P)
    # tube
    w = 9 * (1 - 0.6 * u) + 3
    left = P + Nn * w[:, None]
    right = P - Nn * w[:, None]
    shape(list(left) + list(right[::-1]), sw=sw, dense=True, step=5)
    # bumps of curled pinnae along outer side
    for k in range(int(len(P) * 0.35), len(P) - 25, 22):
        b = P[k] - Nn[k] * w[k]
        circle(b - Nn[k] * 7, 7 * (1 - 0.5 * u[k]), sw=FINE)
    circle(P[-1], 6, sw=FINE)


# ===================================================================== flowers
def hibiscus(c, R, a0=0.0, rng=None, column_dir=None, sw=MED, tilt=1.0):
    rng = rng or np.random.default_rng(3)
    c = A(c)
    angs = [a0 + i * 2 * math.pi / 5 + rng.uniform(-0.12, 0.12) for i in range(5)]
    petals = []
    for i, a in enumerate(angs):
        RR = R * rng.uniform(0.92, 1.05)
        pts = []
        # one side
        pts += [(0.10 * RR, 0.05 * RR), (0.30 * RR, 0.20 * RR), (0.52 * RR, 0.40 * RR)]
        ph = rng.uniform(0, 6)
        for phi in np.linspace(math.radians(110), math.radians(-110), 34):
            rr = 1 + 0.045 * math.sin(6.5 * phi + ph) + 0.02 * math.sin(13 * phi + ph * 2)
            pts.append((0.58 * RR + 0.42 * RR * math.cos(phi) * rr, 0.53 * RR * math.sin(phi) * rr))
        pts += [(0.52 * RR, -0.36 * RR), (0.30 * RR, -0.17 * RR), (0.10 * RR, -0.04 * RR)]
        Pg = [c + rot(np.array([p[0], p[1] * tilt]), a) for p in pts]
        petals.append((a, RR, Pg, ph))
    for a, RR, Pg, ph in petals:
        shape(Pg, sw=sw, dense=True, step=6)
        # veins radiate from the throat and fork
        for k, yy in enumerate(np.linspace(-0.36, 0.40, 7)):
            p0 = np.array([0.33 * RR, yy * 0.42 * RR])
            p2 = np.array([0.33 * RR + 0.5 * RR * math.cos(yy * 1.2), yy * 0.95 * RR])
            p1 = (p0 + p2) / 2 + np.array([0, yy * 0.1 * RR])
            g = [c + rot(np.array([p[0], p[1] * tilt]), a) for p in (p0, p1, p2)]
            ink(g, w=FINE * 0.85, taper=(0.1, 0.6), tmin=0.1)
    # star-shaped eye covering the petal bases
    eye = []
    for k in range(20):
        a = a0 + k * 2 * math.pi / 20
        rr = R * (0.30 if k % 4 == 0 else (0.22 if k % 2 == 0 else 0.25))
        eye.append(c + unit(a) * rr)
    shape(eye, sw=FINE * 1.4)
    for k in range(5):
        a = a0 + k * 2 * math.pi / 5
        ink([c + unit(a) * R * 0.08, c + unit(a) * R * 0.27], w=FINE * 0.8, taper=(0.2, 0.6))
    # staminal column
    cd = column_dir if column_dir is not None else a0 + 0.5
    v = unit(cd)
    nv = np.array([-v[1], v[0]])
    Lc = R * 0.95
    col = [c + nv * 5.5, c + v * Lc * 0.4 + nv * 4.5 + v * 0, c + v * Lc * 0.75 + nv * 3.2, c + v * Lc * 0.75 - nv * 3.2, c + v * Lc * 0.4 - nv * 4.5, c - nv * 5.5]
    shape(col, sw=FINE * 1.3)
    for k in range(9):
        tt = 0.42 + 0.33 * k / 8
        side = 1 if k % 2 else -1
        b = c + v * Lc * tt + nv * side * 5
        e = b + rot(v, side * 0.9) * R * 0.09
        ink([b, e], w=FINE * 0.8, taper=(0.0, 0.0), tmin=1)
        circle(e, R * 0.028, sw=FINE * 0.8)
    for k in range(5):
        e = c + v * Lc * 0.78 + rot(v, (k - 2) * 0.45) * R * 0.17
        ink([c + v * Lc * 0.74, e], w=FINE * 0.8, taper=(0, 0), tmin=1)
        circle(e, R * 0.035, sw=FINE)


def plumeria(c, R, a0=0.0, rng=None, sw=MED * 0.9):
    rng = rng or np.random.default_rng(4)
    c = A(c)
    loc = [(0, 0), (0.25, -0.16), (0.58, -0.31), (0.90, -0.30), (1.04, -0.10),
           (0.98, 0.14), (0.75, 0.26), (0.45, 0.22), (0.18, 0.10)]
    for i in range(5):
        a = a0 + i * 2 * math.pi / 5 + rng.uniform(-0.06, 0.06)
        s = R * rng.uniform(0.94, 1.04)
        pts = [c + rot(np.array([x * s, y * s]), a) for x, y in loc]
        shape(pts, sw=sw, dense=True, step=5)
        crease = [c + rot(np.array([x * s, y * s]), a) for x, y in [(0.16, 0.0), (0.45, 0.02), (0.78, -0.04)]]
        ink(crease, w=FINE * 0.9, taper=(0.1, 0.6))
    circle(c, R * 0.13, sw=FINE * 1.2)
    for i in range(5):
        a = a0 + i * 2 * math.pi / 5 + 0.6
        ink([c + unit(a) * R * 0.13, c + unit(a + 0.15) * R * 0.30], w=FINE * 0.8, taper=(0, 0.7))


def orchid(c, R, a0=0.0, rng=None, sw=MED * 0.9):
    """Moth orchid: dorsal + lateral sepals, two broad petals, lobed lip, column."""
    rng = rng or np.random.default_rng(5)
    c = A(c)
    u = lambda a: unit(a0 + a)
    # sepals
    for ang, ln, wd in [(-math.pi / 2, 1.0, 0.44), (math.pi / 2 + 0.55, 0.92, 0.40), (math.pi / 2 - 0.55, 0.92, 0.40)]:
        leaf(c, c + u(ang) * R * ln, R * wd, bend=0.02, kind="elliptic", veins=0, mid=None, sw=sw, rng=rng)
        ink([c + u(ang) * R * 0.15, c + u(ang) * R * 0.75], w=FINE * 0.8, taper=(0.2, 0.6))
    # petals (broad, rounded)
    for sd in (1, -1):
        ang = (0.0 if sd > 0 else math.pi) + sd * 0.12
        pts = []
        for phi in np.linspace(-math.pi * 0.95, math.pi * 0.95, 30):
            r = 1 + 0.02 * math.sin(5 * phi)
            pts.append(np.array([R * 0.55 + R * 0.5 * math.cos(phi) * r, R * 0.52 * math.sin(phi) * r]))
        pts = [np.array([0.05 * R, 0.0])] + pts
        g = [c + rot(p, a0 + ang) for p in pts]
        shape(g, sw=sw, dense=True, step=6)
        for k in range(5):
            yy = (k - 2) * 0.17
            ink([c + rot(np.array([0.18 * R, yy * 0.2 * R]), a0 + ang),
                 c + rot(np.array([0.55 * R, yy * 0.75 * R]), a0 + ang),
                 c + rot(np.array([0.9 * R, yy * 1.05 * R]), a0 + ang)], w=FINE * 0.75, taper=(0.1, 0.7), tmin=0.1)
    # lip
    lip = [(0, 0.08), (-0.20, 0.10), (-0.30, 0.22), (-0.22, 0.34), (-0.10, 0.30), (-0.08, 0.42),
           (-0.12, 0.55), (0, 0.62), (0.12, 0.55), (0.08, 0.42), (0.10, 0.30), (0.22, 0.34),
           (0.30, 0.22), (0.20, 0.10)]
    shape([c + rot(np.array([x * R, y * R]), a0) for x, y in lip], sw=sw)
    for sd in (1, -1):
        ink([c + rot(np.array([sd * 0.04 * R, 0.62 * R]), a0),
             c + rot(np.array([sd * 0.12 * R, 0.74 * R]), a0),
             c + rot(np.array([sd * 0.22 * R, 0.70 * R]), a0),
             c + rot(np.array([sd * 0.20 * R, 0.62 * R]), a0)], w=FINE, taper=(0.1, 0.5))
        circle(c + rot(np.array([sd * 0.18 * R, 0.24 * R]), a0), R * 0.035, sw=FINE * 0.8)
    # column
    col = [(0, -0.12), (-0.07, -0.05), (-0.06, 0.08), (0, 0.12), (0.06, 0.08), (0.07, -0.05)]
    shape([c + rot(np.array([x * R, y * R]), a0) for x, y in col], sw=FINE * 1.3)


def small_flower(c, r, n=5, a0=0.0, sw=FINE * 1.3, rng=None):
    rng = rng or np.random.default_rng(6)
    c = A(c)
    for i in range(n):
        a = a0 + i * 2 * math.pi / n
        rr = r * rng.uniform(0.9, 1.05)
        pts = [c + rot(np.array([x * rr, y * rr]), a) for x, y in
               [(0.15, 0), (0.45, -0.25), (0.85, -0.22), (1.0, 0), (0.85, 0.22), (0.45, 0.25)]]
        shape(pts, sw=sw, dense=True, step=4)
    circle(c, r * 0.24, sw=sw)


def bud(base, tip, w, sw=FINE * 1.4, rng=None):
    base, tip = A(base), A(tip)
    leaf(base, tip, w, bend=0.0, kind="ovate", veins=0, mid=None, sw=sw, rng=rng)
    d = (tip - base)
    ink([base + d * 0.15, base + d * 0.55 + rot(d, 1.57) * 0.08, tip - d * 0.08], w=FINE * 0.8, taper=(0.2, 0.5))


def strelitzia(stem_pts, scale=1.0, flip=1, rng=None):
    """Bird-of-paradise: stem, beak-like spathe, fan of pointed sepals and arrow petals."""
    rng = rng or np.random.default_rng(7)
    S = resample(sample(stem_pts, step=3), 4)
    Nn, T = normals(S)
    w = 11 * scale
    shape(list(S + Nn * w) + list((S - Nn * w)[::-1]), sw=MED, dense=True, step=8)
    top = S[-1]
    d = unit(math.atan2(T[-1][1], T[-1][0]))
    # spathe direction: bends sideways (horizontal beak)
    sp_dir = rot(d, flip * 1.35)
    tip = top + sp_dir * 300 * scale
    nrm = rot(sp_dir, -flip * math.pi / 2)  # points "up" from spathe
    # sepals (behind)
    base = top + sp_dir * 120 * scale + nrm * 18 * scale
    for k, (ang, ln, wd) in enumerate([(-0.55, 300, 52), (-0.15, 330, 56), (0.25, 290, 48)]):
        dd = rot(nrm, -flip * ang * 1.0 - flip * 0.25)
        leaf(base, base + dd * ln * scale, wd * scale, bend=flip * 0.06, kind="lance", veins=0,
             mid="single", sw=MED * 0.9, rng=rng)
    # arrow petal
    pb = base + sp_dir * 18 * scale
    leaf(pb, pb + rot(nrm, -flip * 0.75) * 260 * scale, 30 * scale, bend=-flip * 0.05, kind="lance",
         veins=0, mid="single", sw=MED * 0.9, rng=rng)
    # spathe (beak)
    sp = []
    for tt in np.linspace(0, 1, 22):
        p = top + sp_dir * (300 * scale * tt) + nrm * (42 * scale * math.sin(math.pi * min(1, tt * 1.15)) ** 0.8)
        sp.append(p)
    lower = []
    for tt in np.linspace(1, 0, 22):
        p = top + sp_dir * (300 * scale * tt) - nrm * (26 * scale * math.sin(math.pi * tt) ** 1.2)
        lower.append(p)
    shape(sp + lower[1:-1], sw=MED * 1.1, dense=True, step=6)
    ink([top + sp_dir * 30 * scale, top + sp_dir * 160 * scale + nrm * 6, tip - sp_dir * 25 * scale],
        w=FINE, taper=(0.2, 0.6))
    for k in range(4):
        tt = 0.18 + 0.18 * k
        ink([top + sp_dir * 300 * scale * tt - nrm * 20 * scale * math.sin(math.pi * tt),
             top + sp_dir * 300 * scale * (tt + 0.06) + nrm * 2],
            w=FINE * 0.8, taper=(0.2, 0.5))


# =================================================================== butterfly
def butterfly(c, size, ang=0.0, style=0, open_=1.0, rng=None, sw=MED * 0.9):
    rng = rng or np.random.default_rng(8)
    c = A(c)
    fw = [(4, -6), (22, -40), (55, -78), (100, -104), (140, -112), (162, -100), (166, -78),
          (154, -48), (128, -18), (90, -2), (45, 4), (10, 2)]
    hw_ = [(6, 6), (40, 12), (82, 30), (112, 62), (118, 96), (100, 126), (72, 140), (46, 132),
           (28, 104), (14, 66), (5, 30)]
    if style == 1:   # swallowtail hind wing with tail
        hw_ = [(6, 6), (42, 12), (88, 34), (114, 70), (108, 104), (92, 120), (86, 168), (74, 172),
               (66, 132), (44, 128), (24, 98), (12, 60), (5, 28)]
    s = size / 170.0

    def G(p, sd):
        x, y = p
        return c + rot(np.array([sd * x * s * (open_ if sd > 0 else 1.0), y * s]), ang)

    for sd in (1, -1):
        # hind wing first
        HW = [G(p, sd) for p in hw_]
        shape(HW, sw=sw, dense=True, step=5)
        inner = [G((x * 0.62 + 6, y * 0.62 + 10), sd) for x, y in hw_]
        shape(inner, sw=FINE * 1.1, dense=True, step=5)
        # border spots in hind band
        for k in range(1, len(hw_) - 2):
            x, y = hw_[k]
            x2, y2 = hw_[k + 1]
            mx, my = (x + x2) / 2, (y + y2) / 2
            q = (mx * 0.82 + 3, my * 0.82 + 5)
            circle(G(q, sd), 6.5 * s, sw=FINE * 0.9)
        # veins inside inner hind cell
        for vx, vy in [(60, 40), (70, 75), (50, 100)]:
            ink([G((10, 20), sd), G((vx * 0.55, vy * 0.6), sd)], w=FINE * 0.8, taper=(0.1, 0.5))
        if style in (0, 2):
            circle(G((62, 92), sd), 13 * s, sw=FINE * 1.1)
            circle(G((62, 92), sd), 6 * s, sw=FINE)
        # fore wing
        FW = [G(p, sd) for p in fw]
        shape(FW, sw=sw, dense=True, step=5)
        inner = [G((x * 0.66 + 8, y * 0.66 - 6), sd) for x, y in fw]
        shape(inner, sw=FINE * 1.1, dense=True, step=5)
        for k in range(2, len(fw) - 3):
            x, y = fw[k]
            x2, y2 = fw[k + 1]
            q = ((x + x2) / 2 * 0.84 + 4, (y + y2) / 2 * 0.84 - 4)
            if style == 2:
                circle(G(q, sd), 7 * s, sw=FINE * 0.9)
            else:
                e = ((x + x2) / 2 * 0.95, (y + y2) / 2 * 0.95)
                ink([G(((x * 0.66 + 8 + x2 * 0.66 + 8) / 2, (y * 0.66 - 6 + y2 * 0.66 - 6) / 2), sd), G(e, sd)],
                    w=FINE * 0.85, taper=(0.1, 0.4))
        # veins in inner fore cell
        for vx, vy in [(100, -80), (120, -50), (80, -30)]:
            ink([G((12, -6), sd), G((vx * 0.58, vy * 0.58), sd)], w=FINE * 0.8, taper=(0.1, 0.5))
        # discal cell decoration
        if style == 0:
            circle(G((80, -58), sd), 11 * s, sw=FINE)
        elif style == 1:
            ell = [G((x, y), sd) for x, y in [(60, -50), (88, -70), (104, -62), (80, -44)]]
            shape(ell, sw=FINE)
        else:
            for q in [(70, -42), (96, -64)]:
                circle(G(q, sd), 6 * s, sw=FINE)
    # body
    bpts = [(0, -20), (6, -10), (7, 10), (5, 45), (2, 70), (0, 76), (-2, 70), (-5, 45), (-7, 10), (-6, -10)]
    shape([c + rot(np.array([x * s, y * s]), ang) for x, y in bpts], sw=FINE * 1.5)
    for yy in (18, 30, 42, 54, 64):
        ink([c + rot(np.array([-5 * s, yy * s]), ang), c + rot(np.array([5 * s, yy * s]), ang)],
            w=FINE * 0.8, taper=(0.2, 0.2))
    circle(c + rot(np.array([0, -26 * s]), ang), 8 * s, sw=FINE * 1.3)
    for sd in (1, -1):
        a = [c + rot(np.array([sd * x * s, y * s]), ang) for x, y in [(3, -32), (14, -62), (30, -86), (44, -96)]]
        ink(a, w=FINE * 1.1, taper=(0.1, 0.1), tmin=0.5)
        circle(a[-1], 4.5 * s, sw=FINE, fill="#000")


# ==================================================================== mushroom
def mushroom(base, h, capw, tilt=0.0, rng=None, spots=5, sw=MED, style=0):
    rng = rng or np.random.default_rng(9)
    b = A(base)
    up = unit(-math.pi / 2 + tilt)
    rt = np.array([-up[1], up[0]]) * -1  # right
    rt = rot(up, math.pi / 2)
    top = b + up * h
    sw_ = capw * 0.17
    # stem (slight S curve)
    left = [b - rt * sw_ * 1.15, b + up * h * 0.35 - rt * sw_ * 0.95 + rt * 4, b + up * h * 0.75 - rt * sw_ * 0.8,
            top - rt * sw_ * 0.75]
    right = [top + rt * sw_ * 0.75, b + up * h * 0.75 + rt * sw_ * 0.8, b + up * h * 0.35 + rt * sw_ * 0.95 + rt * 4,
             b + rt * sw_ * 1.15]
    bottom = [b + rt * sw_ * 0.5 - up * 7, b - rt * sw_ * 0.5 - up * 7]
    shape(left + right + bottom, sw=sw, dense=True, step=6)
    # stem fibres
    for k in (-0.4, 0.15, 0.5):
        ink([b + rt * sw_ * k + up * 18, b + up * h * 0.5 + rt * sw_ * k * 0.9 + rt * 3,
             top - up * 25 + rt * sw_ * k * 0.7], w=FINE * 0.75, taper=(0.3, 0.4))
    # ring (annulus)
    if style == 0:
        rc = b + up * h * 0.72
        ring = [rc - rt * sw_ * 1.05, rc - rt * sw_ * 1.2 - up * 14, rc - up * 8, rc + rt * sw_ * 1.2 - up * 14,
                rc + rt * sw_ * 1.05, rc + rt * sw_ * 0.5 + up * 6, rc - rt * sw_ * 0.5 + up * 6]
        shape(ring, sw=FINE * 1.3)
    # cap underside (gills)
    rim = capw / 2
    ul = top - rt * rim + up * 2
    ur = top + rt * rim + up * 2
    under = [ul, top - up * capw * 0.07 - rt * rim * 0.4, top - up * capw * 0.10, top - up * capw * 0.07 + rt * rim * 0.4, ur,
             top + rt * rim * 0.55 + up * capw * 0.06, top + up * capw * 0.08, top - rt * rim * 0.55 + up * capw * 0.06]
    shape(under, sw=sw * 0.9)
    for k in np.linspace(-0.9, 0.9, 11):
        p_out = top + rt * rim * k * 0.96 + up * capw * 0.055 * (1 - k * k) ** 0.5 + up * 3
        ink([top - up * capw * 0.07 + rt * rim * k * 0.25, p_out], w=FINE * 0.7, taper=(0.3, 0.2))
    # cap dome
    ch = capw * (0.52 if style == 0 else 0.36)
    cap = []
    for phi in np.linspace(0, math.pi, 26):
        x = -math.cos(phi)
        yy = math.sin(phi) ** 0.85
        cap.append(top + rt * rim * x * 1.02 + up * (ch * yy + 4))
    cap += [top + rt * rim * 0.6 + up * 2, top + up * 0, top - rt * rim * 0.6 + up * 2]
    shape(cap, sw=sw, dense=True, step=6)
    # spots
    placed = []
    for i in range(spots * 3):
        if len(placed) >= spots:
            break
        x = rng.uniform(-0.72, 0.72)
        yy = rng.uniform(0.25, 0.85) * math.sin(math.acos(min(0.99, abs(x)))) ** 0.85
        p = top + rt * rim * x + up * (ch * yy + 4)
        r = capw * rng.uniform(0.045, 0.085) * (1 - abs(x) * 0.4)
        if all(np.linalg.norm(p - q) > r + rq + 8 for q, rq in placed):
            placed.append((p, r))
            shape(ellipse_pts(p, r * (1 - abs(x) * 0.35), r * 0.8, 0.0, 12, 0.10, rng), sw=FINE * 1.2)


# ======================================================================= stones
def stone(c, rx, ry, ang=0.0, style=0, rng=None, sw=MED):
    rng = rng or np.random.default_rng(10)
    c = A(c)
    pts = ellipse_pts(c, rx, ry, ang, 18, 0.05, rng)
    # flatten the base
    pts = [p if p[1] < c[1] + ry * 0.6 else np.array([p[0], c[1] + ry * 0.6 + (p[1] - c[1] - ry * 0.6) * 0.4]) for p in pts]
    shape(pts, sw=sw)
    if style == 0:   # agate bands
        for k, sc in enumerate((0.72, 0.48, 0.25)):
            q = [c + (p - c) * sc + np.array([rx * 0.06 * k, -ry * 0.05 * k]) for p in pts]
            shape(q, sw=FINE * 1.1)
    elif style == 1:  # spiral + dotted ring
        sp = [c + np.array([rx * 0.5 * (1 - t) * math.cos(t * 13), ry * 0.5 * (1 - t) * math.sin(t * 13)]) for t in np.linspace(0, 0.92, 60)]
        ink(sp, w=FINE * 1.2, taper=(0.05, 0.3))
        for t in np.linspace(0, 2 * math.pi, 15, endpoint=False):
            dot(c + np.array([rx * 0.75 * math.cos(t), ry * 0.72 * math.sin(t)]), 3.2)
    elif style == 2:  # strata stripes
        for k in (-0.45, -0.1, 0.25):
            ink([c + np.array([-rx * 0.85 * (1 - k * k) ** 0.5, ry * k - 5]),
                 c + np.array([0, ry * k + 8]),
                 c + np.array([rx * 0.85 * (1 - k * k) ** 0.5, ry * k - 4])], w=FINE * 1.1, taper=(0.15, 0.15))
    elif style == 3:  # leaf-vein carving
        ink([c + np.array([-rx * 0.6, ry * 0.2]), c + np.array([0, -ry * 0.05]), c + np.array([rx * 0.6, -ry * 0.25])],
            w=FINE * 1.2, taper=(0.1, 0.3))
        for k in np.linspace(-0.4, 0.4, 5):
            p = c + np.array([rx * k, -ry * 0.04 - ry * 0.2 * k])
            ink([p, p + np.array([rx * 0.1, -ry * 0.32])], w=FINE, taper=(0.1, 0.5))
            ink([p, p + np.array([rx * 0.14, ry * 0.25])], w=FINE, taper=(0.1, 0.5))


# ======================================================================== grass
def grass(base, n, h, spread, rng, sw=FINE * 1.5, lean=0.0):
    base = A(base)
    blades = []
    for i in range(n):
        x = base[0] + (i / max(1, n - 1) - 0.5) * spread
        ang = -math.pi / 2 + (i / max(1, n - 1) - 0.5) * 1.1 + rng.uniform(-0.15, 0.15) + lean
        hh = h * rng.uniform(0.6, 1.0)
        blades.append((x, ang, hh))
    rng.shuffle(blades)
    for x, ang, hh in blades:
        b = np.array([x, base[1]])
        bendv = rng.uniform(-0.45, 0.45)
        tip = b + unit(ang + bendv * 0.6) * hh
        leaf(b, tip, hh * 0.09, bend=bendv * 0.25, kind="blade", veins=0, mid=None, sw=sw, rng=rng)


# ========================================================================= vine
def vine(pts, rng, leaf_every=95, leaf_size=70, sw=MED * 0.9, tendrils=True, flowers=None, start=0.05):
    P = resample(sample(pts, step=3), 3)
    u, L = arclen01(P)
    Nn, T = normals(P)
    ink(P[::2], w=sw * 1.3, taper=(0.05, 0.4), tmin=0.35)
    k = int(start * len(P))
    side = 1
    while k < len(P) - 10:
        p = P[k]
        tv = T[k]
        a = math.atan2(tv[1], tv[0]) + side * rng.uniform(0.7, 1.1)
        sz = leaf_size * (0.6 + 0.4 * (1 - u[k])) * rng.uniform(0.85, 1.1)
        pb = p + unit(a) * sz * 0.22
        ink([p, pb], w=FINE * 1.2, taper=(0.0, 0.3), tmin=0.6)
        leaf(pb, pb + unit(a + side * 0.25) * sz, sz * 0.72, bend=side * 0.06, kind="cordate", veins=3,
             mid="single", sw=MED * 0.8, rng=rng, vein_lean=0.2, vein_reach=0.7)
        if tendrils and rng.random() < 0.4:
            a2 = math.atan2(tv[1], tv[0]) - side * 0.9
            spiral(p, a2, sz * 0.55, side, rng)
        side *= -1
        k += int(leaf_every / 3 * rng.uniform(0.85, 1.15))


def spiral(p, a, length, sd, rng, w=FINE * 1.1):
    pts = []
    h = a
    q = A(p)
    ds = length / 40
    for i in range(48):
        pts.append(q.copy())
        kk = (0.004 + 0.06 * (i / 48) ** 2) * sd * 40 / length * 3
        h += kk
        q = q + unit(h) * ds * (1 - 0.6 * i / 48)
    ink(pts, w=w, taper=(0.05, 0.4), tmin=0.3)
